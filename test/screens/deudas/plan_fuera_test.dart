import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/screens/deudas/deudas_screen.dart';
import 'package:valtiq/services/plan_pago_preferencias.dart';
import 'package:valtiq/utils/format.dart';

import 'deudas_pantallas_comun.dart';

void main() {
  late AppDatabase db;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  const orden = ValueKey('plan-orden');
  const tarjetaFuera = ValueKey('plan-fuera');

  /// Todo el texto dentro de [llave], para comparar antes y después.
  String textos(WidgetTester t, Key llave) => t
      .widgetList<Text>(
        find.descendant(of: find.byKey(llave), matching: find.byType(Text)),
      )
      .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
      .join(' | ');

  bool enOrden(String nombre) => find
      .descendant(of: find.byKey(orden), matching: find.text(nombre))
      .evaluate()
      .isNotEmpty;

  /// Deja pasar el aviso de abajo ("Sacaste… del plan"): en celular tapa
  /// los botones del final de la pantalla.
  Future<void> esperarAviso(WidgetTester t) async {
    await t.pump(const Duration(seconds: 5));
    await asentar(t);
  }

  Future<void> sacar(WidgetTester t, int id) async {
    await t.ensureVisible(find.byKey(ValueKey('plan-menu-$id')));
    await tocar(t, find.byKey(ValueKey('plan-menu-$id')));
    await tocar(t, find.text('Sacar del plan'));
    await esperarAviso(t);
  }

  Future<void> volver(WidgetTester t, int id) async {
    await t.ensureVisible(find.byKey(ValueKey('plan-volver-$id')));
    await tocar(t, find.byKey(ValueKey('plan-volver-$id')));
    await esperarAviso(t);
  }

  /// Una hipoteca larga y una tarjeta corta.
  Future<({int hipoteca, int tarjeta})> sembrar() async {
    final hipoteca = await insertarDeuda(
      db,
      nombre: 'Hipoteca',
      monto: 200000000,
      cuota: 1500000,
    );
    final tarjeta = await insertarDeuda(
      db,
      nombre: 'Tarjeta',
      monto: 1000000,
      cuota: 200000,
    );
    return (hipoteca: hipoteca, tarjeta: tarjeta);
  }

  for (final (nombre, tamano) in [
    ('celular', const Size(360, 640)),
    ('PC', const Size(1366, 900)),
  ]) {
    testWidgets('$nombre: sacar la hipoteca recalcula el plan, la lista '
        'aparte y la nota de este mes; devolverla lo deja como antes', (
      t,
    ) async {
      final ids = await sembrar();
      await montarApp(t, DeudasScreen(db: db), size: tamano);
      await irAlPlan(t);
      final libreAntes = textos(t, const ValueKey('plan-libre'));
      expect(enOrden('Hipoteca'), isTrue);
      expect(find.byKey(tarjetaFuera), findsNothing);

      await sacar(t, ids.hipoteca);
      expect(t.takeException(), isNull);
      expect(enOrden('Hipoteca'), isFalse);
      expect(enOrden('Tarjeta'), isTrue);
      expect(find.byKey(tarjetaFuera), findsOneWidget);
      expect(textos(t, tarjetaFuera), contains('mínimo ${formatCOP(1500000)}'));
      expect(textos(t, const ValueKey('plan-libre')), isNot(libreAntes));
      expect(
        find.text(
          'Aparte, ${formatCOP(1500000)} al mes de Hipoteca, fuera del plan.',
        ),
        findsOneWidget,
      );
      // Con una sola deuda en el plan no se comparan estrategias.
      expect(find.text('Avalancha'), findsNothing);
      expect(await (PreferenciasPlan.leer()).then((p) => p.excluidas), {
        ids.hipoteca,
      });

      await volver(t, ids.hipoteca);
      expect(enOrden('Hipoteca'), isTrue);
      expect(find.byKey(tarjetaFuera), findsNothing);
      expect(find.byKey(const ValueKey('plan-aparte')), findsNothing);
      expect(textos(t, const ValueKey('plan-libre')), libreAntes);
      await desmontar(t);
    });
  }

  testWidgets('todas fuera: lo dice y deja devolverlas', (t) async {
    final ids = await sembrar();
    SharedPreferences.setMockInitialValues({
      PreferenciasPlan.claveExcluidas: ['${ids.hipoteca}', '${ids.tarjeta}'],
    });
    await montarApp(t, DeudasScreen(db: db), size: const Size(360, 640));
    await irAlPlan(t);
    expect(find.byKey(const ValueKey('plan-todas-fuera')), findsOneWidget);
    expect(find.byKey(tarjetaFuera), findsOneWidget);
    expect(find.byKey(orden), findsNothing);

    await volver(t, ids.tarjeta);
    expect(find.byKey(const ValueKey('plan-todas-fuera')), findsNothing);
    expect(enOrden('Tarjeta'), isTrue);
    await desmontar(t);
  });

  testWidgets('una deuda fuera sin pago mínimo no genera el aviso de mínimo', (
    t,
  ) async {
    final sinMinimo = await insertarDeuda(db, nombre: 'Prima', monto: 500000);
    await insertarDeuda(db, nombre: 'Tarjeta', monto: 1000000, cuota: 200000);
    await montarApp(t, DeudasScreen(db: db));
    await irAlPlan(t);
    expect(find.byKey(const ValueKey('plan-sin-minimo')), findsOneWidget);

    await sacar(t, sinMinimo);
    expect(textos(t, tarjetaFuera), contains('sin pago mínimo'));
    expect(find.byKey(const ValueKey('plan-sin-minimo')), findsNothing);
    expect(find.byKey(const ValueKey('plan-aparte')), findsNothing);
    await desmontar(t);
  });

  testWidgets('terminar una deuda fuera del plan no ofrece seguir pagando su '
      'cuota', (t) async {
    final ids = await sembrar();
    await insertarPago(db, ids.tarjeta, 1000000, mesesAtras(0));
    await db.deudasDao.marcarComoPagada(ids.tarjeta, mesesAtras(0));
    SharedPreferences.setMockInitialValues({
      PreferenciasPlan.claveExcluidas: ['${ids.tarjeta}'],
    });
    await montarApp(t, DeudasScreen(db: db));
    await irAlPlan(t);
    expect(find.textContaining('Terminaste'), findsNothing);
    // Pagada, no aparece en la lista de fuera del plan.
    expect(find.byKey(tarjetaFuera), findsNothing);
    await desmontar(t);
  });

  testWidgets('reabrir una deuda que estaba fuera la deja fuera', (t) async {
    final ids = await sembrar();
    await db.deudasDao.marcarComoPagada(ids.tarjeta, mesesAtras(0));
    SharedPreferences.setMockInitialValues({
      PreferenciasPlan.claveExcluidas: ['${ids.tarjeta}'],
    });
    await db.deudasDao.marcarComoActiva(ids.tarjeta);
    await montarApp(t, DeudasScreen(db: db));
    await irAlPlan(t);
    expect(enOrden('Tarjeta'), isFalse);
    expect(textos(t, tarjetaFuera), contains('Tarjeta'));
    await desmontar(t);
  });

  testWidgets('detalle de una deuda fuera: lo dice, sin "Ver en plan" ni '
      '"Lo del plan", y "Volver al plan" la devuelve', (t) async {
    final ids = await sembrar();
    await PreferenciasPlan.guardarExtra(100000);
    SharedPreferences.setMockInitialValues({
      PreferenciasPlan.claveExtra: 100000,
      PreferenciasPlan.claveExcluidas: ['${ids.hipoteca}'],
    });
    await montarApp(t, DeudasScreen(db: db));
    await tocar(t, find.text('Hipoteca'));
    await asentar(t);
    expect(
      find.byKey(const ValueKey('detalle-fuera-del-plan')),
      findsOneWidget,
    );
    expect(find.text('Ver en plan'), findsNothing);
    expect(
      find.textContaining('El Plan de pago puede dar otra fecha'),
      findsNothing,
    );

    await tocar(t, find.text('Registrar pago'));
    await asentar(t);
    expect(find.byKey(const ValueKey('pago-del-plan')), findsNothing);
    await tocar(t, find.text('Cancelar'));

    await tocar(t, find.text('Volver al plan'));
    await asentar(t);
    expect(find.byKey(const ValueKey('detalle-fuera-del-plan')), findsNothing);
    expect(find.text('Ver en plan'), findsOneWidget);
    expect((await PreferenciasPlan.leer()).excluidas, isEmpty);
    await desmontar(t);
  });

  testWidgets('360 px con texto al 130 %: el orden con su menú y la tarjeta '
      'fuera del plan no se desbordan', (t) async {
    final ids = await sembrar();
    await insertarDeuda(
      db,
      nombre: 'Crédito de libre inversión con un nombre larguísimo',
      monto: 999999999999,
      tasa: 2.75,
      tipoInteres: 'mensual',
      amortizacion: 'saldo_insoluto',
      cuota: 30000000000,
    );
    SharedPreferences.setMockInitialValues({
      PreferenciasPlan.claveExcluidas: ['${ids.hipoteca}'],
    });
    await montarApp(
      t,
      DeudasScreen(db: db),
      size: const Size(360, 640),
      escala: 1.3,
    );
    await irAlPlan(t);
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.byKey(tarjetaFuera));
    await asentar(t);
    expect(t.takeException(), isNull);
    await desmontar(t);
  });
}
