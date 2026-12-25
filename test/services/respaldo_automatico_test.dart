import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/services/backup_service.dart';
import 'package:valtiq/services/respaldo_automatico.dart';

/// Almacén que se niega a guardar, como Android 6 a 9 sin el permiso.
class _SinPermiso implements AlmacenRespaldos {
  @override
  String get ubicacion => 'Documents/Valtiq';

  @override
  Future<bool> guardar(String nombre, Uint8List datos) async => false;

  @override
  Future<List<String>> listar() async => const [];

  @override
  Future<Uint8List?> leer(String nombre) async => null;

  @override
  Future<void> borrar(String nombre) async {}

  @override
  Future<bool> puedeHaberCopias() async => true;
}

/// Carpeta que deja escribir pero no borrar.
class _SinBorrar extends AlmacenCarpeta {
  _SinBorrar(super.carpeta);

  @override
  Future<void> borrar(String nombre) async =>
      throw const FileSystemException('no se puede borrar');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Un test importa en una segunda base en memoria, independiente de la
  // primera.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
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
  late DateTime hoy;

  RespaldoAutomatico servicio() =>
      RespaldoAutomatico(db, almacen, ahora: () => hoy);

  Future<List<String>> archivos() async =>
      (await almacen.listar()).toList()..sort();

  Future<int> agregarDeuda(String acreedor, int monto) =>
      db.deudasDao.insertDeuda(
        DeudasCompanion.insert(
          acreedorNombre: acreedor,
          montoOriginal: monto,
          fechaPrestamo: DateTime.utc(2026, 11, 3),
        ),
      );

  Future<Map<String, dynamic>> leer(String nombre) async =>
      jsonDecode(
            await File(p.join(almacen.carpeta.path, nombre)).readAsString(),
          )
          as Map<String, dynamic>;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    temporal = await Directory.systemTemp.createTemp('valtiq respaldo ');
    almacen = AlmacenCarpeta(Directory(p.join(temporal.path, 'Valtiq')));
    hoy = DateTime(2026, 12, 16, 15, 40);
  });

  tearDown(() async {
    await db.close();
    await temporal.delete(recursive: true);
  });

  test('con la base vacía no escribe nada', () async {
    expect(await servicio().respaldar(), ResultadoRespaldo.sinDatos);
    expect(await archivos(), isEmpty);
  });

  test('guarda el archivo del día y se puede importar en otra base', () async {
    await agregarDeuda('Doña Lucía Peña', 350000);

    expect(await servicio().respaldar(), ResultadoRespaldo.guardado);
    expect(await archivos(), ['valtiq_auto_2026-12-16.json']);

    final otra = AppDatabase(NativeDatabase.memory());
    addTearDown(otra.close);
    await BackupService(
      otra,
    ).importarDatos(await leer('valtiq_auto_2026-12-16.json'));
    final deudas = await otra.deudasDao.getAllDeudas();
    expect(deudas.single.acreedorNombre, 'Doña Lucía Peña');
    expect(deudas.single.montoOriginal, 350000);
  });

  test('sin cambios no vuelve a escribir; un cambio el mismo día '
      'reemplaza el archivo del día', () async {
    await agregarDeuda('Banco', 1200000);
    final s = servicio();
    expect(await s.respaldar(), ResultadoRespaldo.guardado);
    hoy = hoy.add(const Duration(minutes: 5));
    expect(await s.respaldar(), ResultadoRespaldo.sinCambios);

    await agregarDeuda('Tío Andrés', 80000);
    expect(await s.respaldar(), ResultadoRespaldo.guardado);
    expect(await archivos(), ['valtiq_auto_2026-12-16.json']);
    final deudas =
        (await leer('valtiq_auto_2026-12-16.json'))['datos']['deudas'] as List;
    expect(deudas, hasLength(2));
    expect(await almacen.carpeta.list().length, 1, reason: 'sin .tmp');
  });

  test('un cambio otro día crea otro archivo y deja el anterior', () async {
    await agregarDeuda('Banco', 1200000);
    final s = servicio();
    await s.respaldar();
    hoy = DateTime(2026, 12, 17, 9, 5);
    await agregarDeuda('Tío Andrés', 80000);
    expect(await s.respaldar(), ResultadoRespaldo.guardado);
    expect(await archivos(), [
      'valtiq_auto_2026-12-16.json',
      'valtiq_auto_2026-12-17.json',
    ]);
    final anterior =
        (await leer('valtiq_auto_2026-12-16.json'))['datos']['deudas'] as List;
    expect(anterior, hasLength(1));
  });

  test(
    'conserva las 10 copias más recientes y no toca otros archivos',
    () async {
      await almacen.carpeta.create(recursive: true);
      for (var dia = 1; dia <= 12; dia++) {
        final nombre = RespaldoAutomatico.nombreDelDia(DateTime(2026, 11, dia));
        await File(p.join(almacen.carpeta.path, nombre)).writeAsString('{}');
      }
      await File(
        p.join(almacen.carpeta.path, 'valtiq_backup_2026-10-01.json'),
      ).writeAsString('{}');

      await agregarDeuda('Banco', 1200000);
      expect(await servicio().respaldar(), ResultadoRespaldo.guardado);

      final quedan = await archivos();
      expect(quedan.where((n) => n.startsWith('valtiq_auto_')), [
        for (var dia = 4; dia <= 12; dia++)
          RespaldoAutomatico.nombreDelDia(DateTime(2026, 11, dia)),
        'valtiq_auto_2026-12-16.json',
      ]);
      expect(quedan, contains('valtiq_backup_2026-10-01.json'));
    },
  );

  test('nunca borra la recién guardada, aunque el reloj esté atrasado y las '
      'demás tengan fechas posteriores', () async {
    await almacen.carpeta.create(recursive: true);
    final posteriores = [
      for (var dia = 1; dia <= 10; dia++)
        RespaldoAutomatico.nombreDelDia(DateTime(2027, 5, dia)),
    ];
    for (final nombre in posteriores) {
      await File(p.join(almacen.carpeta.path, nombre)).writeAsString('{}');
    }
    await agregarDeuda('Banco', 1200000);

    expect(await servicio().respaldar(), ResultadoRespaldo.guardado);
    expect(await archivos(), [
      'valtiq_auto_2026-12-16.json',
      ...posteriores.skip(1),
    ]);
  });

  test('con la de hoy de otra instalación y la propia " (1)", borra la más '
      'vieja y ninguna de hoy', () async {
    await almacen.carpeta.create(recursive: true);
    for (final nombre in [
      for (var dia = 1; dia <= 9; dia++)
        RespaldoAutomatico.nombreDelDia(DateTime(2026, 12, dia)),
      'valtiq_auto_2026-12-16 (1).json',
    ]) {
      await File(p.join(almacen.carpeta.path, nombre)).writeAsString('{}');
    }
    await agregarDeuda('Banco', 1200000);

    expect(await servicio().respaldar(), ResultadoRespaldo.guardado);
    expect(await archivos(), [
      for (var dia = 2; dia <= 9; dia++)
        RespaldoAutomatico.nombreDelDia(DateTime(2026, 12, dia)),
      'valtiq_auto_2026-12-16 (1).json',
      'valtiq_auto_2026-12-16.json',
    ]);
  });

  test('si no puede borrar una copia vieja, la nueva cuenta igual', () async {
    await almacen.carpeta.create(recursive: true);
    for (var dia = 1; dia <= 10; dia++) {
      final nombre = RespaldoAutomatico.nombreDelDia(DateTime(2026, 11, dia));
      await File(p.join(almacen.carpeta.path, nombre)).writeAsString('{}');
    }
    await agregarDeuda('Banco', 1200000);
    final s = RespaldoAutomatico(
      db,
      _SinBorrar(almacen.carpeta),
      ahora: () => hoy,
    );
    expect(await s.respaldar(), ResultadoRespaldo.guardado);
    expect(await s.respaldar(), ResultadoRespaldo.sinCambios);
    expect(await archivos(), hasLength(11));
  });

  test(
    'sin permiso no da el respaldo por hecho: lo intenta de nuevo',
    () async {
      await agregarDeuda('Banco', 1200000);
      final negado = RespaldoAutomatico(db, _SinPermiso(), ahora: () => hoy);
      expect(await negado.respaldar(), ResultadoRespaldo.sinPermiso);

      expect(await servicio().respaldar(), ResultadoRespaldo.guardado);
      expect(await archivos(), ['valtiq_auto_2026-12-16.json']);
    },
  );

  test('si la base queda vacía no pisa la copia del día', () async {
    final id = await agregarDeuda('Banco', 1200000);
    final s = servicio();
    await s.respaldar();

    await db.deudasDao.deleteDeuda(id);
    expect(await s.respaldar(), ResultadoRespaldo.sinDatos);
    final deudas =
        (await leer('valtiq_auto_2026-12-16.json'))['datos']['deudas'] as List;
    expect(deudas, hasLength(1));
  });

  test(
    'borrarCopias quita todas las copias y deja los demás archivos',
    () async {
      await agregarDeuda('Banco', 1200000);
      for (final dia in [14, 15, 16]) {
        hoy = DateTime(2026, 12, dia, 9);
        await agregarDeuda('Tienda $dia', 1000 * dia);
        await servicio().respaldar();
      }
      await almacen.guardar(
        'valtiq_auto_2026-12-16 (1).json',
        utf8.encode('{}'),
      );
      await almacen.guardar('valtiq_backup_2026-12-01.json', utf8.encode('{}'));
      await almacen.guardar('notas de Ana.txt', utf8.encode('hola'));
      expect(await archivos(), hasLength(6));

      await servicio().borrarCopias();

      expect(await archivos(), [
        'notas de Ana.txt',
        'valtiq_backup_2026-12-01.json',
      ]);
    },
  );

  test(
    'después de borrar todo, los datos nuevos se vuelven a copiar',
    () async {
      final id = await agregarDeuda('Banco', 1200000);
      final s = servicio();
      await s.respaldar();

      // Lo mismo que hace "Borrar todo" con la base, las copias y los ajustes.
      await db.deudasDao.deleteDeuda(id);
      await s.borrarCopias();
      await (await SharedPreferences.getInstance()).clear();
      expect(await s.respaldar(), ResultadoRespaldo.sinDatos);
      expect(await archivos(), isEmpty);

      hoy = hoy.add(const Duration(days: 1));
      await agregarDeuda('Cooperativa La Ñapa', 480000);
      expect(await s.respaldar(), ResultadoRespaldo.guardado);
      expect(await archivos(), ['valtiq_auto_2026-12-17.json']);
      final deudas =
          (await leer('valtiq_auto_2026-12-17.json'))['datos']['deudas']
              as List;
      expect(deudas.single['acreedorNombre'], 'Cooperativa La Ñapa');
    },
  );

  group('copia más reciente', () {
    Future<void> escribir(String nombre, String contenido) async {
      await almacen.carpeta.create(recursive: true);
      await File(p.join(almacen.carpeta.path, nombre)).writeAsString(contenido);
    }

    String copia(String acreedor, String exportadoEn) => jsonEncode({
      'exportadoEn': exportadoEn,
      'datos': {
        'deudas': [
          {'acreedorNombre': acreedor},
        ],
      },
    });

    Future<String?> acreedorDeLaMasReciente() async {
      final c = await RespaldoAutomatico.copiaMasReciente(almacen);
      return (c?.respaldo['datos']['deudas'] as List?)?.single['acreedorNombre']
          as String?;
    }

    test('elige el último día y no confunde otros archivos', () async {
      await escribir(
        'valtiq_auto_2026-12-14.json',
        copia('Doña Lucía Peña', '2026-12-14T20:15:00'),
      );
      await escribir(
        'valtiq_auto_2026-12-15.json',
        copia('Tío Andrés', '2026-12-15T08:00:00'),
      );
      await escribir(
        'valtiq_backup_2026-12-20.json',
        copia('Exportado a mano', '2026-12-20T10:00:00'),
      );
      await escribir('valtiq_auto_2026-12-21.json.tmp', '{');

      expect(await acreedorDeLaMasReciente(), 'Tío Andrés');
    });

    test('si la del último día está dañada usa la anterior', () async {
      await escribir(
        'valtiq_auto_2026-12-14.json',
        copia('Doña Lucía Peña', '2026-12-14T20:15:00'),
      );
      await escribir('valtiq_auto_2026-12-15.json', '{"datos": {"deu');

      expect(await acreedorDeLaMasReciente(), 'Doña Lucía Peña');
    });

    test('entre dos del mismo día gana la exportada más tarde, aunque sea '
        'la de " (1)" que crea Android tras reinstalar', () async {
      await escribir(
        'valtiq_auto_2026-12-15.json',
        copia('Instalación anterior', '2026-12-15T08:00:00'),
      );
      await escribir(
        'valtiq_auto_2026-12-15 (1).json',
        copia('Instalación nueva', '2026-12-15T21:30:00'),
      );

      expect(await acreedorDeLaMasReciente(), 'Instalación nueva');
    });

    test('sin copias devuelve null', () async {
      expect(await RespaldoAutomatico.copiaMasReciente(almacen), isNull);
      await escribir('notas.json', copia('Otro', '2026-12-15T08:00:00'));
      expect(await RespaldoAutomatico.copiaMasReciente(almacen), isNull);
      expect(await almacen.puedeHaberCopias(), isFalse);
    });
  });
}
