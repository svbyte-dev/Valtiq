import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/screens/deudas/deuda_form.dart';
import 'package:valtiq/theme/theme.dart';
import 'package:valtiq/utils/currency_input.dart';
import 'package:valtiq/utils/fecha_civil.dart';
import 'package:valtiq/utils/form_widgets.dart';
import 'package:valtiq/utils/tasa_input.dart';

import 'deudas_pantallas_comun.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> montar(WidgetTester tester, Size tamano, {Deuda? deuda}) async {
    tester.view.physicalSize = tamano;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: RepaintBoundary(
          // Clave por deuda: al montar otra, el formulario arranca de cero.
          child: DeudaForm(key: ValueKey(deuda?.id), db: db, deuda: deuda),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Desliza el formulario hasta [objetivo]. Antes suelta el campo que se
  /// estaba escribiendo: si no, el campo con el cursor vuelve a traerse a
  /// la vista y deshace el desplazamiento.
  Future<void> irA(WidgetTester tester, Finder objetivo) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(objetivo);
    await tester.pumpAndSettle();
  }

  /// Guarda una captura si se pide con CAPTURAS=<carpeta>.
  Future<void> captura(WidgetTester tester, String nombre) async {
    final carpeta = Platform.environment['CAPTURAS'];
    if (carpeta == null) return;
    await tester.runAsync(() async {
      final limite =
          tester.renderObject(find.byType(RepaintBoundary).first)
              as RenderRepaintBoundary;
      final imagen = await limite.toImage();
      final bytes = await imagen.toByteData(format: ImageByteFormat.png);
      File('$carpeta/$nombre.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  for (final (nombre, tamano) in const [
    ('celular', Size(360, 640)),
    ('PC', Size(1366, 768)),
  ]) {
    testWidgets('formulario de deuda en $nombre: se dibuja sin desbordarse, '
        'nuevo y editando', (tester) async {
      await montar(tester, tamano);
      expect(tester.takeException(), isNull);
      expect(find.text('Nueva deuda'), findsOneWidget);
      expect(find.text('Guardar deuda'), findsOneWidget);
      await captura(tester, 'form-nueva-${tamano.width.round()}');

      final id = await db.deudasDao.insertDeuda(
        DeudasCompanion.insert(
          acreedorNombre: 'Crédito del carro con un nombre bastante largo',
          descripcion: const Value('Banco de Bogotá, crédito de vehículo'),
          tipo: const Value('banco'),
          diaPago: const Value(5),
          montoOriginal: 45000000,
          tasaInteres: const Value(1.5),
          tipoInteres: const Value('mensual'),
          tipoAmortizacion: const Value('saldo_insoluto'),
          fechaPrestamo: normalizarFechaCivil(DateTime(2026, 3, 1)),
          cuotaMensual: const Value(1200000),
        ),
      );
      await montar(
        tester,
        tamano,
        deuda: (await db.deudasDao.getDeudaById(id))!,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Editar deuda'), findsOneWidget);
      expect(find.text('Guardar cambios'), findsOneWidget);
      await captura(tester, 'form-editar-${tamano.width.round()}');
    });
  }

  testWidgets('una deuda nueva no trae un "0" en la tasa, y sin tasa se '
      'guarda sin interés', (tester) async {
    await montar(tester, const Size(1366, 768));
    final tasa = tester.widget<TextFormField>(find.byType(TextFormField).at(3));
    expect(tasa.controller!.text, isEmpty);
    await tester.enterText(find.byType(TextFormField).at(0), 'Juan');
    await tester.enterText(find.byType(TextFormField).at(2), '50000');
    await irA(tester, find.text('Guardar deuda'));
    await tester.tap(find.text('Guardar deuda'));
    await tester.pumpAndSettle();
    final deuda = (await db.deudasDao.getAllDeudas()).single;
    expect(deuda.tasaInteres, 0);
    expect(deuda.tipoInteres, 'ninguno');
  });

  testWidgets('el tipo de interés es obligatorio si hay tasa; con píldoras '
      'se elige y se guarda', (tester) async {
    await montar(tester, const Size(1366, 768));
    await tester.enterText(find.byType(TextFormField).at(0), 'Tarjeta Nu');
    await tester.enterText(find.byType(TextFormField).at(2), '1000000');
    // Tasa > 0 enciende las opciones de interés.
    await tester.enterText(find.byType(TextFormField).at(3), '2');
    await tester.pump();
    // Con tasa y sin decir si es mensual o anual, no deja guardar.
    await irA(tester, find.text('Guardar deuda'));
    await tester.tap(find.text('Guardar deuda'));
    await tester.pump();
    expect(await db.deudasDao.getAllDeudas(), isEmpty);
    expect(find.text(errorTipoInteres), findsOneWidget);
    // El aviso flotante tapa el botón de guardar: se espera a que se vaya.
    // (Termina de entrar, cumple sus 4 segundos y termina de salir.)
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);

    await irA(tester, find.text('Mensual'));
    await tester.tap(find.text('Mensual'));
    await tester.tap(find.text('Compuesto'));
    await tester.pump();
    await irA(tester, find.text('Guardar deuda'));
    await tester.tap(find.text('Guardar deuda'));
    await tester.pumpAndSettle();

    final deudas = await db.deudasDao.getAllDeudas();
    expect(deudas, hasLength(1));
    expect(deudas.single.acreedorNombre, 'Tarjeta Nu');
    expect(deudas.single.montoOriginal, 1000000);
    expect(deudas.single.tasaInteres, 2);
    expect(deudas.single.tipoInteres, 'mensual');
    expect(deudas.single.modalidadCalculo, 'compuesto');
  });

  Finder campoCuota() => find.descendant(
    of: find.widgetWithText(CampoEtiquetado, 'Pago mínimo al mes (opcional)'),
    matching: find.byType(TextFormField),
  );

  String textoCuota(WidgetTester tester) =>
      tester.widget<TextFormField>(campoCuota()).controller!.text;

  testWidgets('pago mínimo sin interés: un pago diminuto no habla de '
      'interés', (tester) async {
    await montar(tester, const Size(1366, 768));
    await tester.enterText(find.byType(TextFormField).at(0), 'Amigo');
    await tester.enterText(find.byType(TextFormField).at(2), '100000');
    await tester.pump();
    await irA(tester, campoCuota());
    await tester.enterText(campoCuota(), '1');
    await tester.pump();
    final efecto = find.byKey(const ValueKey('cuota-efecto'));
    expect(
      find.descendant(of: efecto, matching: find.textContaining('50 años')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: efecto, matching: find.textContaining('interés')),
      findsNothing,
    );
  });

  testWidgets('pago mínimo: sugiere dos cuotas, avisa si el pago no alcanza '
      'ni para el interés y al tocar una sugerencia la pone', (tester) async {
    await montar(tester, const Size(1366, 768));
    await tester.enterText(find.byType(TextFormField).at(0), 'Banco');
    await tester.enterText(find.byType(TextFormField).at(2), '5000000');
    await tester.enterText(find.byType(TextFormField).at(3), '1');
    await tester.pump();
    await irA(tester, find.text('Mensual'));
    await tester.tap(find.text('Mensual'));
    await tester.pump();

    await irA(tester, campoCuota());
    await tester.enterText(campoCuota(), '1000');
    await tester.pump();
    expect(find.byKey(const ValueKey('cuota-sugerencias')), findsOneWidget);
    expect(find.textContaining('nunca se termina'), findsOneWidget);
    expect(find.textContaining('50.000 al mes'), findsOneWidget);
    await captura(tester, 'form-cuota-aviso');

    await irA(tester, find.byKey(const ValueKey('cuota-minima')));
    await tester.tap(find.byKey(const ValueKey('cuota-minima')));
    await tester.pump();
    expect(textoCuota(tester), isNot('1.000'));
    expect(find.textContaining('nunca se termina'), findsNothing);
    expect(find.textContaining('Con este pago terminas en'), findsOneWidget);

    // El aviso no bloquea: con un pago que no alcanza igual se guarda.
    await irA(tester, campoCuota());
    await tester.enterText(campoCuota(), '1000');
    await irA(tester, find.text('Guardar deuda'));
    await tester.tap(find.text('Guardar deuda'));
    await tester.pumpAndSettle();
    expect((await db.deudasDao.getAllDeudas()).single.cuotaMensual, 1000);
  });

  testWidgets('calculadora del pago mínimo: sin interés también funciona y '
      'calcula con lo que se debe', (tester) async {
    await montar(tester, const Size(1366, 768));
    await tester.enterText(find.byType(TextFormField).at(2), '360000');
    await tester.pump();
    final boton = find.byTooltip('Calcular la cuota para terminar en N meses');
    await irA(tester, boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '12');
    await tester.tap(find.text('Calcular'));
    await tester.pumpAndSettle();
    // Empieza hoy, sin interés: 360.000 en 12 meses.
    expect(textoCuota(tester), formatCOPInput(30000));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('el nombre sugiere nombres conocidos y al elegir uno pone su '
      'tipo', (tester) async {
    await montar(tester, const Size(412, 1400));
    expect(find.text('Persona'), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('deuda-nombre')),
        matching: find.byType(TextFormField),
      ),
      'bancol',
    );
    await tester.pumpAndSettle();
    expect(find.text('Bancolombia'), findsOneWidget);
    await tester.tap(find.text('Bancolombia'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const ValueKey('deuda-nombre')),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      'Bancolombia',
    );
    expect(find.text('Banco o crédito'), findsOneWidget);
    expect(find.text('Persona'), findsNothing);
  });

  group('guardar y editar', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<Deuda> leer(int id) async => (await db.deudasDao.getDeudaById(id))!;

    Future<void> editar(WidgetTester t, int id) async =>
        montarApp(t, DeudaForm(db: db, deuda: await leer(id)));

    /// Llena una deuda nueva al 5 % mensual y calcula la cuota para
    /// terminarla en [meses] pagos.
    Future<void> calcularCuota(WidgetTester t, String meses) async {
      await escribir(t, 'Nombre', 'Banco X');
      await escribir(t, 'Monto original', '1000000');
      await escribir(t, 'Tasa de interés', '5');
      await tocar(t, find.text('Mensual'));
      await tocar(
        t,
        find.byTooltip('Calcular la cuota para terminar en N meses'),
      );
      await t.enterText(find.byType(TextField).last, meses);
      await t.tap(find.text('Calcular'));
      await t.pumpAndSettle();
    }

    for (final tam in const [Size(360, 640), Size(1366, 768)]) {
      testWidgets('tras la calculadora, Guardar responde al primer toque '
          '(${tam.width.toInt()}x${tam.height.toInt()})', (t) async {
        await montarApp(t, DeudaForm(db: db), size: tam);
        await calcularCuota(t, '12');
        FocusManager.instance.primaryFocus?.unfocus();
        await t.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
        expect(find.byKey(const ValueKey('cuota-calculada')), findsOneWidget);
        await tocar(t, find.text('Guardar deuda'));
        final guardadas = (await t.runAsync(db.deudasDao.getAllDeudas))!;
        expect(guardadas, hasLength(1));
        await desmontar(t);
      });
    }

    testWidgets('la cuota de la calculadora se puede guardar', (t) async {
      await montarApp(t, DeudaForm(db: db));
      // Un solo pago: 1.000.000 más un mes al 5 %.
      await calcularCuota(t, '1');
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      await guardar(t, 'Guardar deuda');
      expect((await db.deudasDao.getAllDeudas()).single.cuotaMensual, 1050000);
      await desmontar(t);
    });

    testWidgets('el resultado de la calculadora se limpia al cambiar un dato', (
      t,
    ) async {
      await montarApp(t, DeudaForm(db: db), size: const Size(1366, 2600));
      await calcularCuota(t, '12');
      final resultado = find.byKey(const ValueKey('cuota-calculada'));
      expect(resultado, findsOneWidget);
      await t.enterText(campo('Monto original'), '5000000');
      await t.pumpAndSettle();
      expect(resultado, findsNothing);
      // Volver al dato anterior no revive el texto.
      await t.enterText(campo('Monto original'), '1000000');
      await t.pumpAndSettle();
      expect(resultado, findsNothing);
      await desmontar(t);
    });

    testWidgets('un pago mínimo de \$0 se guarda como sin pago mínimo', (
      t,
    ) async {
      final id = await insertarDeuda(db, monto: 500000, cuota: 100000);
      await editar(t, id);
      await escribir(t, 'Pago mínimo al mes (opcional)', '0');
      await guardar(t, 'Guardar cambios');
      expect((await leer(id)).cuotaMensual, isNull);
      await desmontar(t);
    });

    testWidgets('el pago mínimo no puede pasar de lo que se debe', (t) async {
      final id = await insertarDeuda(db);
      await insertarPago(db, id, 900000, mesesAtras(1));
      await editar(t, id);
      await escribir(t, 'Pago mínimo al mes (opcional)', '500000');
      await guardar(t, 'Guardar cambios');
      expect((await leer(id)).cuotaMensual, isNot(500000));
      await desmontar(t);
    });

    testWidgets('bajar el monto a lo ya pagado la pasa a Pagadas con la '
        'fecha del último pago', (t) async {
      final id = await insertarDeuda(db, monto: 500000, cuota: 100000);
      await insertarPago(db, id, 300000, mesesAtras(1));
      await editar(t, id);
      await escribir(t, 'Monto original', '300000');
      await escribir(t, 'Pago mínimo al mes (opcional)', '');
      await guardar(t, 'Guardar cambios');
      final pagada = await leer(id);
      expect(pagada.estado, 'pagada');
      expect(fechaCivilGuardada(pagada.fechaPagoReal!), mesesAtras(1));
      await desmontar(t);
    });

    testWidgets('subir el monto de una pagada la reabre', (t) async {
      final id = await insertarDeuda(db, monto: 300000);
      await insertarPago(db, id, 300000, mesesAtras(1));
      await db.deudasDao.marcarComoPagada(id, mesesAtras(1));
      await editar(t, id);
      await escribir(t, 'Monto original', '500000');
      await guardar(t, 'Guardar cambios');
      expect((await leer(id)).estado, 'activa');
      await desmontar(t);
    });

    testWidgets('una deuda pagada no muestra sugerencias de pago mínimo', (
      t,
    ) async {
      final id = await insertarDeuda(db, tasa: 3, tipoInteres: 'mensual');
      await db.deudasDao.marcarComoPagada(id, mesesAtras(1));
      await editar(t, id);
      expect(find.byKey(const ValueKey('cuota-sugerencias')), findsNothing);
      await desmontar(t);
    });

    testWidgets('abrir y guardar no cambia la tasa, y borrarla un momento no '
        'pierde el tipo de interés elegido', (t) async {
      final id = await insertarDeuda(
        db,
        tasa: 1.875,
        tipoInteres: 'mensual',
        modalidad: 'compuesto',
        amortizacion: 'saldo_insoluto',
      );
      await editar(t, id);
      await guardar(t, 'Guardar cambios');
      expect((await leer(id)).tasaInteres, 1.875);
      await desmontar(t);

      await editar(t, id);
      await escribir(t, 'Tasa de interés', '');
      await escribir(t, 'Tasa de interés', '2,5');
      await guardar(t, 'Guardar cambios');
      final d = await leer(id);
      expect(d.tasaInteres, 2.5);
      expect(d.tipoInteres, 'mensual');
      expect(d.modalidadCalculo, 'compuesto');
      expect(d.tipoAmortizacion, 'saldo_insoluto');
      await desmontar(t);
    });

    testWidgets('no guarda una fecha límite anterior al inicio', (t) async {
      final id = await insertarDeuda(
        db,
        inicio: mesesAtras(1),
        limite: mesesAtras(2),
        cuota: 100000,
      );
      await editar(t, id);
      await escribir(t, 'Nombre', 'Cambiada');
      await guardar(t, 'Guardar cambios');
      expect(find.textContaining('no puede ser anterior'), findsOneWidget);
      expect((await leer(id)).acreedorNombre, 'D');
      await desmontar(t);
    });

    testWidgets('una fecha de inicio anterior a 2000 no rompe el selector '
        'de fecha', (t) async {
      final id = await insertarDeuda(
        db,
        inicio: normalizarFechaCivil(DateTime(1999, 6, 1)),
      );
      await editar(t, id);
      final fecha = find.descendant(
        of: find
            .ancestor(
              of: find.text('Fecha en que empezó'),
              matching: find.byType(CampoEtiquetado),
            )
            .first,
        matching: find.byType(DatePickerField),
      );
      await tocar(t, fecha);
      expect(t.takeException(), isNull);
      await desmontar(t);
    });
  });

  group('"Interés sobre"', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<Deuda> leer(int id) async => (await db.deudasDao.getDeudaById(id))!;

    testWidgets('un banco preselecciona lo que falta por pagar', (t) async {
      await montarApp(t, DeudaForm(db: db));
      await escribir(t, 'Nombre', 'Crédito');
      await escribir(t, 'Monto original', '1000000');
      await elegirTipo(t, 'banco');
      await escribir(t, 'Tasa de interés', '2');
      await tocar(t, find.text('Mensual'));
      await guardar(t, 'Guardar deuda');
      final d = (await db.deudasDao.getAllDeudas()).single;
      expect(d.tipoAmortizacion, 'saldo_insoluto');
      await desmontar(t);
    });

    testWidgets('con una persona deja el monto original y pide revisarlo', (
      t,
    ) async {
      await montarApp(t, DeudaForm(db: db));
      await escribir(t, 'Tasa de interés', '2');
      await t.pumpAndSettle();
      expect(find.textContaining('Revisa esto'), findsOneWidget);
      await desmontar(t);
    });

    testWidgets('elegir banco y luego persona quita la propuesta', (t) async {
      await montarApp(t, DeudaForm(db: db));
      await escribir(t, 'Nombre', 'Juan');
      await escribir(t, 'Monto original', '100000');
      await escribir(t, 'Tasa de interés', '2');
      await tocar(t, find.text('Mensual'));
      await elegirTipo(t, 'banco');
      await elegirTipo(t, 'persona');
      await guardar(t, 'Guardar deuda');
      final d = (await db.deudasDao.getAllDeudas()).single;
      expect(d.tipoAmortizacion, 'saldo_original');
      await desmontar(t);
    });

    testWidgets('un banco guardado sin tasa avisa al ponerle una', (t) async {
      final id = await insertarDeuda(
        db,
        nombre: 'Banco',
        tipo: 'banco',
        monto: 5000000,
        inicio: mesesAtras(1),
      );
      await montarApp(t, DeudaForm(db: db, deuda: await leer(id)));
      await escribir(t, 'Tasa de interés', '2');
      await t.pumpAndSettle();
      expect(find.textContaining('Revisa esto'), findsOneWidget);
      await desmontar(t);
    });

    testWidgets('al editar, cambiar el tipo no cambia lo guardado', (t) async {
      final id = await insertarDeuda(
        db,
        nombre: 'Banco viejo',
        tipo: 'banco',
        tasa: 2,
        tipoInteres: 'mensual',
        inicio: mesesAtras(2),
      );
      await montarApp(t, DeudaForm(db: db, deuda: await leer(id)));
      await elegirTipo(t, 'tarjeta');
      await guardar(t, 'Guardar cambios');
      expect((await leer(id)).tipoAmortizacion, 'saldo_original');
      await desmontar(t);
    });
  });
}
