import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/screens/config/respaldo_screen.dart';
import 'package:valtiq/services/backup_service.dart';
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
  const canalAndroid = MethodChannel('valtiq/respaldos');
  const canalSelector = MethodChannel('plugins.flutter.io/file_selector');

  late AppDatabase db;
  late Directory temporal;
  late List<MethodCall> llamadas;

  /// Una copia real: la exportación de una base con una deuda.
  Future<String> copiaConDatos() async {
    final origen = AppDatabase(NativeDatabase.memory());
    await origen.deudasDao.insertDeuda(
      DeudasCompanion.insert(
        acreedorNombre: 'Doña Lucía Peña',
        montoOriginal: 350000,
        fechaPrestamo: DateTime.utc(2026, 11, 3),
      ),
    );
    final respaldo = await BackupService(origen).exportarDatos();
    await origen.close();
    return jsonEncode(respaldo);
  }

  Future<List<String>> acreedores() async =>
      (await db.deudasDao.getAllDeudas()).map((d) => d.acreedorNombre).toList();

  /// Android: el selector del sistema devuelve [contenido] (null = cancela).
  void selectorAndroid(List<int>? contenido) {
    RespaldoAutomatico.almacenDePrueba = AlmacenAndroid();
    mensajero.setMockMethodCallHandler(canalAndroid, (call) async {
      llamadas.add(call);
      return call.method == 'elegirCopia' && contenido != null
          ? Uint8List.fromList(contenido)
          : null;
    });
  }

  Future<void> montar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: RespaldoScreen(db: db),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Toca [texto] y deja correr lo real (canal, base). Sin pumpAndSettle:
  /// mientras la confirmación está abierta, el indicador de la fila gira.
  Future<void> tocar(WidgetTester tester, String texto) async {
    await tester.tap(find.text(texto).last);
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    temporal = await Directory.systemTemp.createTemp('valtiq abrir copia ');
    llamadas = [];
  });

  tearDown(() async {
    RespaldoAutomatico.almacenDePrueba = null;
    mensajero.setMockMethodCallHandler(canalAndroid, null);
    mensajero.setMockMethodCallHandler(canalSelector, null);
    await db.close();
    await temporal.delete(recursive: true);
  });

  group('Importar datos', () {
    const nombre = 'Doña Lucía Peña, Tecnología 100 € 🏠';

    test(
      'conserva las tildes si el archivo llega en memoria (Android)',
      () async {
        final archivo = XFile.fromData(utf8.encode(jsonEncode({'n': nombre})));
        expect(await leerArchivoDeRespaldo(archivo), {'n': nombre});
      },
    );

    test('conserva las tildes si el archivo llega por su ruta (PC)', () async {
      final ruta = p.join(temporal.path, 'copia de María.json');
      await File(ruta).writeAsString(jsonEncode({'n': nombre}));
      expect(await leerArchivoDeRespaldo(XFile(ruta)), {'n': nombre});
    });

    test('un archivo que no es texto se rechaza como inválido', () {
      final foto = XFile.fromData(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0]));
      expect(leerArchivoDeRespaldo(foto), throwsFormatException);
    });
  });

  group('Abrir una copia (Android)', () {
    testWidgets('abre el selector en la carpeta de Valtiq, pide confirmar y '
        'trae los datos de la copia', (tester) async {
      final copia = await tester.runAsync(copiaConDatos);
      selectorAndroid(utf8.encode(copia!));
      await montar(tester);

      await tocar(tester, 'Abrir una copia');
      expect(llamadas.map((c) => c.method), ['elegirCopia']);
      expect(find.text('Importar datos'), findsWidgets);
      await tocar(tester, 'Importar');

      expect(await tester.runAsync(acreedores), ['Doña Lucía Peña']);
      expect(find.text('Datos importados'), findsOneWidget);
    });

    testWidgets('si se cierra el selector sin elegir, no pasa nada', (
      tester,
    ) async {
      selectorAndroid(null);
      await montar(tester);

      await tocar(tester, 'Abrir una copia');

      expect(llamadas.map((c) => c.method), ['elegirCopia']);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('"Cancelar" en la confirmación deja los datos de ahora', (
      tester,
    ) async {
      await db.deudasDao.insertDeuda(
        DeudasCompanion.insert(
          acreedorNombre: 'Banco de Bogotá',
          montoOriginal: 1200000,
          fechaPrestamo: DateTime.utc(2026, 12, 1),
        ),
      );
      final copia = await tester.runAsync(copiaConDatos);
      selectorAndroid(utf8.encode(copia!));
      await montar(tester);

      await tocar(tester, 'Abrir una copia');
      await tocar(tester, 'Cancelar');

      expect(await tester.runAsync(acreedores), ['Banco de Bogotá']);
      expect(find.text('Datos importados'), findsNothing);
    });

    testWidgets('un archivo que no es una copia avisa y no cambia nada', (
      tester,
    ) async {
      // Los primeros bytes de una foto JPG.
      selectorAndroid([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);
      await montar(tester);

      await tocar(tester, 'Abrir una copia');

      expect(
        find.text('El archivo no es un respaldo válido de Valtiq.'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(await tester.runAsync(acreedores), isEmpty);
    });
  });

  group('Abrir una copia (PC)', () {
    late Directory carpeta;
    String? carpetaPedida;

    /// El selector del PC devuelve [archivo] y anota en qué carpeta abrió.
    void selectorPC(String? archivo) {
      RespaldoAutomatico.almacenDePrueba = AlmacenCarpeta(carpeta);
      mensajero.setMockMethodCallHandler(canalSelector, (call) async {
        llamadas.add(call);
        carpetaPedida = (call.arguments as Map)['initialDirectory'] as String?;
        return archivo == null ? null : [archivo];
      });
    }

    setUp(() {
      carpeta = Directory(p.join(temporal.path, 'Documentos', 'Valtiq'));
      carpetaPedida = null;
    });

    testWidgets('el selector abre en la carpeta de las copias y trae la '
        'elegida', (tester) async {
      final copia = await tester.runAsync(copiaConDatos);
      final archivo = File(p.join(carpeta.path, 'valtiq_auto_2026-12-14.json'));
      await tester.runAsync(() async {
        await carpeta.create(recursive: true);
        await archivo.writeAsString(copia!);
      });
      selectorPC(archivo.path);
      await montar(tester);

      await tocar(tester, 'Abrir una copia');
      expect(carpetaPedida, carpeta.path);
      await tocar(tester, 'Importar');

      expect(await tester.runAsync(acreedores), ['Doña Lucía Peña']);
    });

    testWidgets('si la carpeta aún no existe, abre donde el sistema quiera', (
      tester,
    ) async {
      selectorPC(null);
      await montar(tester);

      await tocar(tester, 'Abrir una copia');

      expect(llamadas.map((c) => c.method), ['openFile']);
      expect(carpetaPedida, isNull);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });
}
