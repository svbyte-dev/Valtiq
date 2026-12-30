import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/screens/barra_inferior.dart';
import 'package:valtiq/screens/prestamos/prestamo_widgets.dart';
import 'package:valtiq/screens/shell.dart';
import 'package:valtiq/services/perfil_service.dart';
import 'package:valtiq/theme/theme.dart';
import 'package:valtiq/utils/confirmar.dart';
import 'package:valtiq/utils/fecha_civil.dart';

/// Letra grande del sistema en celular: nada se desborda y los nombres se
/// siguen leyendo.
void main() {
  late AppDatabase db;

  // Con la fuente de las pruebas cada letra es un cuadrado y todo se ve más
  // ancho que en la app.
  setUpAll(() async {
    for (final (familia, archivo) in const [
      ('Manrope', 'manrope/Manrope'),
      ('JetBrains Mono', 'jetbrains_mono/JetBrainsMono'),
    ]) {
      final cargador = FontLoader(familia);
      for (final peso in const ['Regular', 'Medium', 'SemiBold', 'Bold']) {
        final bytes = File('assets/fonts/$archivo-$peso.ttf').readAsBytesSync();
        cargador.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await cargador.load();
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  Future<void> sembrar() async {
    final hoy = normalizarFechaCivil(DateTime.now());
    await db.deudasDao.insertDeuda(
      DeudasCompanion.insert(
        acreedorNombre: 'Fondo Nacional del Ahorro',
        descripcion: const Value('Hipoteca del apartamento'),
        montoOriginal: 148500000,
        cuotaMensual: const Value(1580000),
        diaPago: const Value(30),
        fechaPrestamo: hoy.subtract(const Duration(days: 400)),
        tasaInteres: const Value(12.4),
        tipoInteres: const Value('anual'),
      ),
    );
    // No alcanza a pagarse a tiempo: el plan muestra la nota más larga.
    await db.deudasDao.insertDeuda(
      DeudasCompanion.insert(
        acreedorNombre: 'Tía Ángela',
        montoOriginal: 90000000,
        cuotaMensual: const Value(100000),
        fechaPrestamo: hoy.subtract(const Duration(days: 40)),
        fechaLimite: Value(hoy.add(const Duration(days: 60))),
      ),
    );
    await db.prestamosDao.insertPrestamo(
      PrestamosCompanion.insert(
        deudorNombre: 'José Muñoz',
        montoPrestado: 12350000,
        fechaPrestamo: hoy.subtract(const Duration(days: 40)),
        fechaPactadaPago: Value(hoy.add(const Duration(days: 400))),
      ),
    );
    await db.ingresosDao.insertIngreso(
      IngresosCompanion.insert(
        concepto: 'Salario Compañía',
        monto: 14250000,
        frecuencia: const Value('quincenal'),
        fecha: hoy,
      ),
    );
  }

  for (final ancho in [320.0, 360.0, 412.0]) {
    for (final escala in [1.3, 2.0]) {
      testWidgets(
        'ancho ${ancho.round()}, letra al ${(escala * 100).round()} %',
        (tester) async {
          await sembrar();
          tester.view.physicalSize = Size(ancho, 780);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(escala)),
                child: child!,
              ),
              home: ShellScreen(db: db),
            ),
          );

          final errores = <Object>[];
          Future<void> esperar() async {
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            if (tester.takeException() case final Object e) errores.add(e);
          }

          Future<void> abrir(String seccion) async {
            await tester.tap(
              find.descendant(
                of: find.byType(BarraInferior),
                matching: find.text(seccion),
              ),
            );
            await esperar();
          }

          await esperar();
          await abrir('Deudas');
          await tester.tap(find.text('Plan de pago'));
          await esperar();
          await abrir('Finanzas');
          await abrir('Préstamos');
          final nombre = find.text('José Muñoz');
          await tester.ensureVisible(nombre);
          final anchoNombre = tester.getSize(nombre).width;

          await tester.pumpWidget(const SizedBox());
          await tester.pump(Duration.zero);

          expect(errores, isEmpty);
          expect(anchoNombre, greaterThan(40));
        },
      );
    }
  }

  testWidgets('PC con letra al 200 %: las tarjetas de Inicio y Deudas caben', (
    tester,
  ) async {
    await sembrar();
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: ShellScreen(db: db),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final enInicio = tester.takeException();
    await tester.tap(find.text('Deudas').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final enDeudas = tester.takeException();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);

    expect(enInicio, isNull);
    expect(enDeudas, isNull);
  });

  testWidgets('confirmar: con un nombre largo se llega a los botones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    bool? respuesta;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => respuesta = await confirmar(
              context,
              titulo: 'Eliminar deuda',
              mensaje: 'Se borra "${'Crédito de la compañía ' * 6}".',
              accion: 'Eliminar',
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(respuesta, isTrue);
  });

  test('las iniciales no parten un emoji', () {
    expect(inicialesDe('💸 Nequi'), '💸N');
    expect(inicialesDe('👨‍👩‍👧 familia'), '👨‍👩‍👧F');
    expect(inicialesDe('Ángela muñoz'), 'ÁM');
    expect(const Perfil(nombre: '💸').inicial, '💸');
  });
}
