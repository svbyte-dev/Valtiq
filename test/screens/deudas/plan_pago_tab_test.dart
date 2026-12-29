import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/screens/deudas/deuda_detalle.dart';
import 'package:valtiq/screens/deudas/deudas_screen.dart';
import 'package:valtiq/services/backup_service.dart';
import 'package:valtiq/services/plan_pago_preferencias.dart';
import 'package:valtiq/utils/fecha_civil.dart';

import 'deudas_pantallas_comun.dart';

void main() {
  late AppDatabase db;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  final hoy = normalizarFechaCivil(DateTime.now());

  testWidgets('una deuda activa ya en \$0 no rompe el Plan y se puede '
      'pasar a Pagadas', (t) async {
    final id = await insertarDeuda(
      db,
      nombre: 'Cero',
      monto: 100000,
      cuota: 50000,
    );
    await insertarPago(db, id, 100000, mesesAtras(1));
    await montarApp(t, DeudasScreen(db: db));
    await irAlPlan(t);
    expect(t.takeException(), isNull);
    expect(find.text('Cero ya no debe nada'), findsOneWidget);
    await t.tap(find.byKey(ValueKey('plan-en-cero-$id')));
    await t.pumpAndSettle();
    expect((await db.deudasDao.getDeudaById(id))!.estado, 'pagada');
    await desmontar(t);
  });

  testWidgets('pasar a Pagadas desde el Plan usa la fecha del último pago', (
    t,
  ) async {
    final a = await insertarDeuda(
      db,
      nombre: 'Cero',
      monto: 200000,
      cuota: 50000,
    );
    await insertarPago(db, a, 200000, mesesAtras(2));
    await insertarDeuda(db, nombre: 'Otra', monto: 900000, cuota: 100000);
    await montarApp(t, DeudasScreen(db: db));
    await irAlPlan(t);
    await tocar(t, find.byKey(ValueKey('plan-en-cero-$a')));
    final d = (await db.deudasDao.getDeudaById(a))!;
    expect(fechaCivilGuardada(d.fechaPagoReal!), mesesAtras(2));
    expect(find.textContaining('Terminaste'), findsNothing);
    await desmontar(t);
  });

  testWidgets('sin pagos y con el primer pago el mes que viene, no dice que '
      'lo de este mes ya está pago', (t) async {
    await insertarDeuda(db, monto: 600000, cuota: 100000, inicio: hoy);
    await montarApp(t, DeudasScreen(db: db));
    await irAlPlan(t);
    expect(find.textContaining('Lo de este mes ya está pago'), findsNothing);
    expect(find.textContaining('tu primer pago es'), findsOneWidget);
    await desmontar(t);
  });

  testWidgets('una deuda que no baja: el aviso dice que el extra debe '
      'empezar este mes', (t) async {
    await db.deudasDao.insertDeuda(
      DeudasCompanion.insert(
        acreedorNombre: 'No Baja',
        montoOriginal: 1000000,
        tasaInteres: const Value(5),
        tipoInteres: const Value('mensual'),
        tipoAmortizacion: const Value('saldo_insoluto'),
        fechaPrestamo: hoy,
        cuotaMensual: const Value(10000),
      ),
    );
    await montarApp(t, DeudasScreen(db: db));
    await irAlPlan(t);
    expect(find.textContaining('Cuenta con que abones'), findsOneWidget);
    expect(find.textContaining('este mes, ('), findsNothing);
    expect(find.textContaining('si empiezas el mes que viene'), findsOneWidget);
    await desmontar(t);
  });

  testWidgets('una deuda sin interés que no termina no culpa al interés, ni '
      'en el detalle ni en el Plan', (t) async {
    final id = await insertarDeuda(
      db,
      nombre: 'Lenta',
      monto: 900000000,
      cuota: 1,
    );
    await montarApp(t, DeudaDetalle(db: db, deudaId: id));
    expect(find.textContaining('el interés'), findsNothing);
    expect(find.textContaining('más de 50 años'), findsOneWidget);
    await desmontar(t);
    await montarApp(t, DeudasScreen(db: db));
    await irAlPlan(t);
    expect(find.text('Lenta no termina'), findsOneWidget);
    expect(find.textContaining('el interés crece'), findsNothing);
    await desmontar(t);
  });

  testWidgets('si ninguna estrategia termina, no promete que la otra sí', (
    t,
  ) async {
    for (final (nombre, monto) in const [('A', 10000000), ('B', 5000000)]) {
      await insertarDeuda(
        db,
        nombre: nombre,
        monto: monto,
        tasa: 5,
        tipoInteres: 'mensual',
        amortizacion: 'saldo_insoluto',
        cuota: 1000,
      );
    }
    await montarApp(t, DeudasScreen(db: db));
    await irAlPlan(t);
    await t.tap(find.text('Bola de nieve').first);
    await t.pumpAndSettle();
    expect(find.textContaining('sí terminas de pagar'), findsNothing);
    expect(find.textContaining('Con ninguna de las dos'), findsOneWidget);
    await desmontar(t);
  });

  testWidgets('con varias fechas límite vencidas el aviso va en plural', (
    t,
  ) async {
    for (final (nombre, monto) in const [('A', 500000), ('B', 400000)]) {
      await insertarDeuda(
        db,
        nombre: nombre,
        monto: monto,
        cuota: 100000,
        limite: mesesAtras(1),
      );
    }
    await montarApp(t, DeudasScreen(db: db));
    await irAlPlan(t);
    expect(find.textContaining('Las fechas límite de'), findsOneWidget);
    expect(find.textContaining('ya pasaron'), findsOneWidget);
    await desmontar(t);
  });

  testWidgets('al terminar una deuda pagada este mes, el aviso dice cuándo '
      'terminas si no sigues pagando su cuota', (t) async {
    final a = await insertarDeuda(
      db,
      nombre: 'A',
      monto: 100000,
      cuota: 100000,
    );
    final b = await insertarDeuda(
      db,
      nombre: 'B',
      monto: 1000000,
      cuota: 100000,
    );
    await insertarPago(db, a, 100000, hoy);
    await insertarPago(db, b, 100000, hoy);
    await db.deudasDao.marcarComoPagada(a, hoy);
    await montarApp(t, DeudasScreen(db: db));
    await irAlPlan(t);
    expect(find.text('Terminaste A'), findsOneWidget);
    expect(find.textContaining('Si no los sigues pagando'), findsOneWidget);
    await desmontar(t);
  });

  group('restaurar un respaldo con el Plan abierto', () {
    testWidgets('recarga el extra del respaldo', (t) async {
      await insertarDeuda(db, monto: 2000000, cuota: 100000);
      await montarApp(t, DeudasScreen(db: db));
      await irAlPlan(t);
      await t.enterText(find.byKey(const ValueKey('plan-extra')), '50000');
      await t.pumpAndSettle();
      final deudas = (await db.deudasDao.getAllDeudas())
          .map((e) => e.toJson())
          .toList();
      await BackupService(db).importarDatos({
        'datos': {'deudas': deudas},
        'planPago': {'estrategia': 'bola_de_nieve', 'extra': 300000},
      });
      await t.pumpAndSettle();
      final texto = t
          .widget<TextField>(find.byKey(const ValueKey('plan-extra')))
          .controller!
          .text;
      expect(texto, '300.000');
      await desmontar(t);
    });

    testWidgets('conserva las preferencias del respaldo aunque una deuda '
        'llegue pagada', (t) async {
      final a = await insertarDeuda(
        db,
        nombre: 'A',
        monto: 100000,
        cuota: 100000,
      );
      await insertarDeuda(db, nombre: 'B', monto: 1000000, cuota: 100000);
      final deudas = (await db.deudasDao.getAllDeudas())
          .map((e) => Map<String, dynamic>.from(e.toJson()))
          .toList();
      final ja = deudas.firstWhere((d) => d['id'] == a);
      ja['estado'] = 'pagada';
      ja['fechaPagoReal'] = hoy.millisecondsSinceEpoch;
      await montarApp(t, DeudasScreen(db: db));
      await irAlPlan(t);
      await BackupService(db).importarDatos({
        'datos': {'deudas': deudas},
        'planPago': {
          'estrategia': 'automatica',
          'extra': 100000,
          'liberadas': [
            {
              'deudaId': a,
              'monto': 100000,
              'desdeMes': hoy.year * 12 + hoy.month,
            },
          ],
        },
      });
      await t.pumpAndSettle();
      final p = await PreferenciasPlan.leer();
      expect(p.extra, 100000);
      expect(p.liberadas, hasLength(1));
      await desmontar(t);
    });
  });
}
