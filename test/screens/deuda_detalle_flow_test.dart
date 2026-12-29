import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/screens/deudas/deuda_detalle.dart';
import 'package:valtiq/screens/deudas/registrar_pago_dialog.dart';
import 'package:valtiq/utils/fecha_civil.dart';

import 'deudas/deudas_pantallas_comun.dart';

AppDatabase _createInMemoryDb() => AppDatabase(NativeDatabase.memory());

// Ver presupuestos_flow_test.dart: los StreamBuilder de drift dejan un Timer
// de limpieza pendiente al desmontarse; este pump adicional lo drena para
// que el test no falle por un timer "colgado" aunque la app funcione bien.
Future<void> _cerrar(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(Duration.zero);
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = _createInMemoryDb();
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'Registrar un abono por el saldo exacto marca la deuda como pagada '
    '(saldoPendienteActual <= 0, sin margen de redondeo)',
    (tester) async {
      final deudaId = await db.deudasDao.insertDeuda(
        DeudasCompanion.insert(
          acreedorNombre: 'Banco Test',
          montoOriginal: 100000,
          fechaPrestamo: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: DeudaDetalle(db: db, deudaId: deudaId)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Registrar pago'));
      await tester.pumpAndSettle();

      // Abono por el 100% del saldo pendiente (sin interés: saldo == monto
      // original == 100000 exactos, aritmética entera sin residuo posible).
      await tester.enterText(find.byType(TextFormField).first, '100000');
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      // pumpAndSettle() aquí avanzaría el reloj virtual hasta que el SnackBar
      // de éxito (dura 4s) aparezca Y se cierre solo, así que el texto ya no
      // estaría cuando se verifica. Un pump puntual lo captura mientras está
      // visible; el pumpAndSettle final más abajo lo deja terminar su ciclo.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
      expect(find.textContaining('ha sido pagada por completo'), findsOneWidget);

      final deuda = await db.deudasDao.getDeudaById(deudaId);
      expect(deuda!.estado, 'pagada');
      // La fecha de pago se guarda como fecha civil (medianoche UTC de HOY),
      // no como el instante crudo: con el instante, un abono hecho de noche
      // en UTC-5 se leía como el día siguiente y la deuda pagada mostraba un
      // día de interés de más.
      expect(
        deuda.fechaPagoReal!.isAtSameMomentAs(
          normalizarFechaCivil(DateTime.now()),
        ),
        isTrue,
      );

      await tester.pumpAndSettle();
      await _cerrar(tester);
    },
  );

  testWidgets(
    r'Registrar un abono $1 por debajo del saldo NO marca la deuda como pagada',
    (tester) async {
      final deudaId = await db.deudasDao.insertDeuda(
        DeudasCompanion.insert(
          acreedorNombre: 'Banco Test',
          montoOriginal: 100000,
          fechaPrestamo: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: DeudaDetalle(db: db, deudaId: deudaId)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Registrar pago'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '99999');
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('ha sido pagada por completo'), findsNothing);

      final deuda = await db.deudasDao.getDeudaById(deudaId);
      expect(deuda!.estado, 'activa');

      await _cerrar(tester);
    },
  );

  group('detalle de una deuda', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<void> abrirRegistrarPago(WidgetTester t, int id) async {
      await montarApp(t, DeudaDetalle(db: db, deudaId: id));
      await t.tap(find.text('Registrar pago'));
      await t.pumpAndSettle();
    }

    testWidgets('Registrar pago recibe el saldo de cada fecha: a dos meses '
        'del inicio, dos meses de interés al 3 %', (t) async {
      final id = await insertarDeuda(
        db,
        nombre: 'Banco',
        tasa: 3,
        tipoInteres: 'mensual',
        amortizacion: 'saldo_insoluto',
        inicio: mesesAtras(3),
      );
      await abrirRegistrarPago(t, id);
      final dialogo = t.widget<RegistrarPagoDialog>(
        find.byType(RegistrarPagoDialog),
      );
      expect(dialogo.saldoEnFecha!(mesesAtras(1)), 1060000);
      expect(fechaCivilGuardada(dialogo.fechaInicio!), mesesAtras(3));
      await desmontar(t);
    });

    testWidgets('tras un pago parcial este mes, "Mínimo" ofrece lo que falta', (
      t,
    ) async {
      final id = await insertarDeuda(db, monto: 1000000, cuota: 100000);
      await insertarPago(db, id, 30000, normalizarFechaCivil(DateTime.now()));
      await abrirRegistrarPago(t, id);
      expect(find.text(r'Mínimo $70.000'), findsOneWidget);
      await desmontar(t);
    });

    testWidgets('sin pagos no dice "lo que vienes pagando"', (t) async {
      final id = await insertarDeuda(db, monto: 600000, cuota: 100000);
      await montarApp(t, DeudaDetalle(db: db, deudaId: id));
      expect(find.textContaining('lo que vienes pagando'), findsNothing);
      await desmontar(t);
    });

    testWidgets('aclara que la fecha de fin es a tu ritmo actual', (t) async {
      final id = await insertarDeuda(db, monto: 600000, cuota: 100000);
      await montarApp(t, DeudaDetalle(db: db, deudaId: id));
      expect(find.text('Fin a tu ritmo actual'), findsOneWidget);
      expect(find.textContaining('A tu ritmo actual'), findsOneWidget);
      await desmontar(t);
    });
  });
}
