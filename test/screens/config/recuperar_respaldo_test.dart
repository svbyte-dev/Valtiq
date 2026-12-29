import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/screens/config/permiso_almacen.dart';
import 'package:valtiq/screens/config/recuperar_respaldo.dart';
import 'package:valtiq/services/backup_service.dart';
import 'package:valtiq/services/borrado_service.dart';
import 'package:valtiq/services/respaldo_automatico.dart';
import 'package:valtiq/theme/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final mensajero =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  mensajero.setMockMethodCallHandler(
    const MethodChannel('dev.fluttercommunity.plus/package_info'),
    (call) async => {
      'appName': 'Valtiq',
      'packageName': 'com.valtiq.valtiq',
      'version': '1.9.2',
      'buildNumber': '12',
      'installerStore': null,
    },
  );

  late AppDatabase db;
  late Directory temporal;
  late AlmacenCarpeta almacen;
  late BuildContext contexto;

  /// Una copia real: la exportación de una base con datos.
  Future<String> copiaConDatos() async {
    final origen = AppDatabase(NativeDatabase.memory());
    await origen.deudasDao.insertDeuda(
      DeudasCompanion.insert(
        acreedorNombre: 'Doña Lucía Peña',
        montoOriginal: 350000,
        fechaPrestamo: DateTime.utc(2026, 11, 3),
      ),
    );
    for (final (descripcion, monto) in [
      ('Almuerzo en la plaza', 18000),
      ('Taxi al médico', 12500),
    ]) {
      await origen.gastosVariablesDao.insertGastoVariable(
        GastosVariablesCompanion.insert(
          descripcion: descripcion,
          monto: monto,
          categoria: 'Comida',
          fecha: DateTime.utc(2026, 12, 14),
        ),
      );
    }
    final respaldo = await BackupService(origen).exportarDatos();
    respaldo['exportadoEn'] = '2026-12-14T20:15:00.000';
    await origen.close();
    return jsonEncode(respaldo);
  }

  Future<void> escribir(String nombre, String contenido) async {
    await almacen.carpeta.create(recursive: true);
    await File(p.join(almacen.carpeta.path, nombre)).writeAsString(contenido);
  }

  Future<void> montar(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (ctx) {
            contexto = ctx;
            return const Scaffold();
          },
        ),
      ),
    );
  }

  /// Arranca [flujo] con el reloj real: la base y los archivos trabajan en
  /// otro isolate, que el reloj falso de los tests de pantalla no deja
  /// avanzar.
  Future<Future<T>> arrancar<T>(
    WidgetTester tester,
    Future<T> Function() flujo,
  ) async {
    late Future<T> enCurso;
    // Cuerpo con llaves: con "=>" se esperaría el flujo entero, que a su
    // vez espera que se toque el diálogo.
    await tester.runAsync(() async {
      enCurso = flujo();
    });
    return enCurso;
  }

  /// Deja correr lo real (isolates, archivos) hasta que aparezca [buscado].
  Future<void> esperarA(WidgetTester tester, Finder buscado) async {
    // Exactamente uno: mientras un diálogo se cierra y otro se abre, se
    // ven los dos.
    for (var i = 0; i < 200 && buscado.evaluate().length != 1; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(buscado, findsOneWidget);
  }

  /// Toca un botón del diálogo, desplazándolo primero a la vista: en la
  /// pantalla de prueba (800×600) los diálogos largos no caben enteros.
  Future<void> tocar(WidgetTester tester, String texto) async {
    await tester.ensureVisible(find.text(texto));
    await tester.pump();
    await tester.tap(find.text(texto));
  }

  /// Deja correr un rato y comprueba que no se abrió ningún diálogo.
  Future<void> sinDialogo(WidgetTester tester) async {
    final flujo = await arrancar(
      tester,
      () => ofrecerRecuperarDesde(contexto, db, almacen),
    );
    await tester.runAsync(() => flujo);
    await tester.pump();
    expect(find.byType(Dialog), findsNothing);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    temporal = await Directory.systemTemp.createTemp('valtiq recuperar ');
    almacen = AlmacenCarpeta(Directory(p.join(temporal.path, 'Valtiq')));
  });

  tearDown(() async {
    await db.close();
    await temporal.delete(recursive: true);
  });

  group('recuperar al abrir la app vacía', () {
    testWidgets('con una copia, "Recuperar mis datos" la carga sola y dice '
        'qué trajo', (tester) async {
      await tester.runAsync(
        () async =>
            escribir('valtiq_auto_2026-12-14.json', await copiaConDatos()),
      );
      await montar(tester);
      final flujo = await arrancar(
        tester,
        () => ofrecerRecuperarDesde(contexto, db, almacen),
      );

      await esperarA(tester, find.text('¿Ya usabas Valtiq?'));
      await tocar(tester, 'Recuperar mis datos');
      await esperarA(tester, find.text('¡Listo! Recuperamos tus datos'));

      expect(
        find.text(
          'Ya están otra vez en Valtiq, tal como estaban el 14 de diciembre '
          'de 2026 a las 8:15 p. m.',
        ),
        findsOneWidget,
      );
      expect(find.text('1 deuda'), findsOneWidget);
      expect(find.text('2 gastos'), findsOneWidget);
      expect(find.text('0 préstamos'), findsNothing);
      final deudas = await tester.runAsync(db.deudasDao.getAllDeudas);
      expect(deudas!.single.acreedorNombre, 'Doña Lucía Peña');

      await tocar(tester, 'Entendido');
      await tester.runAsync(() => flujo);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('"Empezar de cero" no trae nada y el aviso no vuelve', (
      tester,
    ) async {
      await tester.runAsync(
        () async =>
            escribir('valtiq_auto_2026-12-14.json', await copiaConDatos()),
      );
      await montar(tester);
      final flujo = await arrancar(
        tester,
        () => ofrecerRecuperarDesde(contexto, db, almacen),
      );
      await esperarA(tester, find.text('¿Ya usabas Valtiq?'));
      await tocar(tester, 'Empezar de cero');
      await tester.runAsync(() => flujo);
      await tester.pumpAndSettle();

      expect(await tester.runAsync(db.deudasDao.getAllDeudas), isEmpty);
      await sinDialogo(tester);
    });

    testWidgets('sin copias en la carpeta no pregunta nada', (tester) async {
      await montar(tester);
      await sinDialogo(tester);
    });

    testWidgets('después de "Borrar todo" no pregunta aunque queden copias', (
      tester,
    ) async {
      final copia = await tester.runAsync(copiaConDatos);
      await tester.runAsync(() async {
        await escribir('valtiq_auto_2026-12-14.json', copia!);
        await BorradoService.borrarTodo(db);
      });
      await montar(tester);
      await sinDialogo(tester);
    });

    testWidgets('con datos en la app no pregunta nada', (tester) async {
      await tester.runAsync(() async {
        await escribir('valtiq_auto_2026-12-14.json', await copiaConDatos());
        await db.deudasDao.insertDeuda(
          DeudasCompanion.insert(
            acreedorNombre: 'Banco',
            montoOriginal: 1200000,
            fechaPrestamo: DateTime.utc(2026, 11, 3),
          ),
        );
      });
      await montar(tester);
      await sinDialogo(tester);
    });

    testWidgets('si la copia está dañada, ofrece elegir un archivo', (
      tester,
    ) async {
      await tester.runAsync(
        () => escribir('valtiq_auto_2026-12-14.json', '{"datos": {"deu'),
      );
      await montar(tester);
      final flujo = await arrancar(
        tester,
        () => ofrecerRecuperarDesde(contexto, db, almacen),
      );
      await esperarA(tester, find.text('¿Ya usabas Valtiq?'));
      await tocar(tester, 'Recuperar mis datos');
      await esperarA(tester, find.text('No encontramos tu copia'));
      expect(find.text('Elegir archivo'), findsOneWidget);
      await tocar(tester, 'Empezar de cero');
      await tester.runAsync(() => flujo);
      await tester.pumpAndSettle();
      await sinDialogo(tester);
    });

    /// Cierra la app (se desmonta todo) y la vuelve a abrir.
    Future<void> cerrarYAbrir(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await montar(tester);
    }

    testWidgets('si la app se cierra con la pregunta abierta, al volver '
        'pregunta otra vez', (tester) async {
      await tester.runAsync(
        () async =>
            escribir('valtiq_auto_2026-12-14.json', await copiaConDatos()),
      );
      await montar(tester);
      await arrancar(
        tester,
        () => ofrecerRecuperarDesde(contexto, db, almacen),
      );
      await esperarA(tester, find.text('¿Ya usabas Valtiq?'));

      await cerrarYAbrir(tester);
      final flujo = await arrancar(
        tester,
        () => ofrecerRecuperarDesde(contexto, db, almacen),
      );
      await esperarA(tester, find.text('¿Ya usabas Valtiq?'));
      await tocar(tester, 'Recuperar mis datos');
      await esperarA(tester, find.text('¡Listo! Recuperamos tus datos'));
      await tocar(tester, 'Entendido');
      await tester.runAsync(() => flujo);
      await tester.pumpAndSettle();
      await sinDialogo(tester);
    });

    testWidgets('Atrás no es una respuesta: la próxima vez pregunta otra vez', (
      tester,
    ) async {
      await tester.runAsync(
        () async =>
            escribir('valtiq_auto_2026-12-14.json', await copiaConDatos()),
      );
      await montar(tester);
      final flujo = await arrancar(
        tester,
        () => ofrecerRecuperarDesde(contexto, db, almacen),
      );
      await esperarA(tester, find.text('¿Ya usabas Valtiq?'));
      await tester.binding.handlePopRoute();
      await tester.runAsync(() => flujo);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);

      await arrancar(
        tester,
        () => ofrecerRecuperarDesde(contexto, db, almacen),
      );
      await esperarA(tester, find.text('¿Ya usabas Valtiq?'));
    });

    testWidgets('si la copia no se puede importar, no la da por ofrecida', (
      tester,
    ) async {
      await tester.runAsync(
        () => escribir(
          'valtiq_auto_2026-12-14.json',
          '{"datos": {"deudas": [{"id": 1}]}}',
        ),
      );
      await montar(tester);
      final flujo = await arrancar(
        tester,
        () => ofrecerRecuperarDesde(contexto, db, almacen),
      );
      await esperarA(tester, find.text('¿Ya usabas Valtiq?'));
      await tocar(tester, 'Recuperar mis datos');
      await esperarA(tester, find.text('No se pudieron recuperar tus datos.'));
      await tester.runAsync(() => flujo);

      await cerrarYAbrir(tester);
      await arrancar(
        tester,
        () => ofrecerRecuperarDesde(contexto, db, almacen),
      );
      await esperarA(tester, find.text('¿Ya usabas Valtiq?'));
    });
  });

  group('Android', () {
    const canal = MethodChannel('valtiq/respaldos');
    late List<String> llamadas;

    tearDown(() => mensajero.setMockMethodCallHandler(canal, null));

    testWidgets('Android 10+: primero el aviso con qué tocar, después la '
        'carpeta; si se cancela o se elige otra, vuelve al aviso', (
      tester,
    ) async {
      final copia = await tester.runAsync(copiaConDatos);
      llamadas = [];
      final respuestas = ['cancelado', 'otraCarpeta', 'concedido'];
      var carpetaDada = false;
      mensajero.setMockMethodCallHandler(canal, (call) async {
        llamadas.add(call.method);
        switch (call.method) {
          case 'puedeHaberCopias':
            return true;
          case 'necesitaCarpeta':
            return !carpetaDada;
          case 'pedirCarpeta':
            final respuesta = respuestas.removeAt(0);
            carpetaDada = respuesta == 'concedido';
            return respuesta;
          case 'listar':
            return ['valtiq_auto_2026-12-14.json'];
          case 'leer':
            return Uint8List.fromList(utf8.encode(copia!));
        }
        return null;
      });
      await montar(tester);
      final flujo = await arrancar(
        tester,
        () => ofrecerRecuperarDesde(contexto, db, AlmacenAndroid()),
      );

      await esperarA(tester, find.text('¿Ya usabas Valtiq?'));
      expect(find.textContaining('«Usar esta carpeta»'), findsOneWidget);
      expect(llamadas, isNot(contains('pedirCarpeta')));

      await tocar(tester, 'Recuperar mis datos');
      await tester.pumpAndSettle();
      expect(find.text('¿Ya usabas Valtiq?'), findsNothing);
      await esperarA(tester, find.text('¿Ya usabas Valtiq?'));
      expect(llamadas.where((m) => m == 'pedirCarpeta'), hasLength(1));
      expect(find.textContaining('Elegiste otra carpeta'), findsNothing);

      await tocar(tester, 'Recuperar mis datos');
      await tester.pumpAndSettle();
      await esperarA(tester, find.textContaining('Elegiste otra carpeta'));
      expect(find.textContaining('Documents/Valtiq'), findsOneWidget);
      expect(llamadas, isNot(contains('listar')));

      await tocar(tester, 'Recuperar mis datos');
      await esperarA(tester, find.text('¡Listo! Recuperamos tus datos'));
      expect(llamadas.where((m) => m == 'pedirCarpeta'), hasLength(3));
      await tocar(tester, 'Entendido');
      await tester.runAsync(() => flujo);
      await tester.pumpAndSettle();
    });

    testWidgets('si Android cierra la app con la pantalla de la carpeta '
        'abierta, al volver pregunta otra vez', (tester) async {
      final sinRespuesta = Completer<Object?>();
      mensajero.setMockMethodCallHandler(
        canal,
        (call) async => switch (call.method) {
          'puedeHaberCopias' || 'necesitaCarpeta' => true,
          'pedirCarpeta' => await sinRespuesta.future,
          _ => null,
        },
      );
      for (var vez = 1; vez <= 2; vez++) {
        await tester.pumpWidget(const SizedBox());
        await montar(tester);
        await arrancar(
          tester,
          () => ofrecerRecuperarDesde(contexto, db, AlmacenAndroid()),
        );
        await esperarA(tester, find.text('¿Ya usabas Valtiq?'));
        await tocar(tester, 'Recuperar mis datos');
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
      }
    });

    void permisoAndroid(String estado) {
      llamadas = [];
      mensajero.setMockMethodCallHandler(canal, (call) async {
        llamadas.add(call.method);
        return switch (call.method) {
          'permiso' => estado,
          'pedirPermiso' => 'concedido',
          _ => null,
        };
      });
    }

    testWidgets('Android 6 a 9: Valtiq explica antes y el permiso del '
        'sistema sale solo después de "Continuar"', (tester) async {
      permisoAndroid('pedir');
      await montar(tester);
      final pedido = await arrancar(
        tester,
        () => explicarYPedirPermiso(contexto, AlmacenAndroid()),
      );

      await esperarA(tester, find.text('Permiso para guardar tu copia'));
      expect(llamadas, ['permiso']);
      await tocar(tester, 'Continuar');
      await tester.pumpAndSettle();
      expect(await tester.runAsync(() => pedido), isTrue);
      expect(llamadas, ['permiso', 'pedirPermiso']);
    });

    testWidgets('Android 6 a 9: "Ahora no" no muestra el del sistema', (
      tester,
    ) async {
      permisoAndroid('pedir');
      await montar(tester);
      final pedido = await arrancar(
        tester,
        () => explicarYPedirPermiso(contexto, AlmacenAndroid()),
      );
      await esperarA(tester, find.text('Permiso para guardar tu copia'));
      await tocar(tester, 'Ahora no');
      await tester.pumpAndSettle();
      expect(await tester.runAsync(() => pedido), isFalse);
      expect(llamadas, ['permiso']);
    });

    testWidgets('Android 6 a 9: negado para siempre lleva a los ajustes', (
      tester,
    ) async {
      permisoAndroid('bloqueado');
      await montar(tester);
      final pedido = await arrancar(
        tester,
        () => explicarYPedirPermiso(contexto, AlmacenAndroid()),
      );
      await esperarA(tester, find.text('Abrir ajustes'));
      expect(find.textContaining('«Almacenamiento»'), findsOneWidget);
      await tocar(tester, 'Abrir ajustes');
      await tester.pumpAndSettle();
      expect(await tester.runAsync(() => pedido), isFalse);
      expect(llamadas, ['permiso', 'abrirAjustes']);
    });
  });
}
