import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/services/notification_planner.dart';
import 'package:valtiq/services/notification_service.dart';
import 'package:valtiq/utils/fecha_civil.dart';

class _FakeNotificationsPlatform extends FlutterLocalNotificationsPlatform {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  debugDefaultTargetPlatformOverride = TargetPlatform.linux;
  FlutterLocalNotificationsPlatform.instance = _FakeNotificationsPlatform();

  late AppDatabase db;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    NotificationService.programacionSoportadaOverride = null;
    await db.close();
  });

  Future<int> insertar(
    DateTime fecha, {
    bool repetir = true,
    int? diaOriginal,
    String frecuencia = 'diaria',
    DateTime? ultima,
  }) => db.recordatoriosDao.insertRecordatorio(
    RecordatoriosCompanion.insert(
      titulo: 'Cuota del crédito',
      fechaAlerta: fecha,
      repetir: Value(repetir),
      diaOriginal: Value(diaOriginal),
      frecuenciaAviso: Value(frecuencia),
      ultimaNotificacion: Value(ultima),
      ultimoEnvioCorreo: Value(ultima),
    ),
  );

  Future<Recordatorio> leer(int id) async =>
      (await db.recordatoriosDao.getRecordatorioById(id))!;

  final dic20 = DateTime.utc(2026, 12, 20);
  final ene20 = DateTime.utc(2027, 1, 20);

  test('mensual vencido: pasa al mes siguiente y borra las marcas de '
      'avisado', () async {
    final id = await insertar(dic20, ultima: DateTime(2026, 12, 24, 9));
    final pago = await NotificationService.marcarPagado(
      db,
      id,
      dic20,
      ahora: DateTime(2026, 12, 24, 10),
    );
    expect(pago!.yaEstaba, isFalse);
    expect(pago.proximaFecha, ene20);
    final r = await leer(id);
    expect(fechaCivilGuardada(r.fechaAlerta), ene20);
    expect(r.activo, isTrue);
    expect(r.ultimaNotificacion, isNull);
    expect(r.ultimoEnvioCorreo, isNull);
  });

  test('pagado antes de la fecha: también pasa al mes siguiente, no se queda '
      'en la fecha que se acaba de pagar', () async {
    final id = await insertar(dic20);
    final pago = await NotificationService.marcarPagado(
      db,
      id,
      dic20,
      ahora: DateTime(2026, 12, 18),
    );
    expect(pago!.proximaFecha, ene20);
  });

  test(
    'sin repetir: queda inactivo; deshacer lo deja igual que antes',
    () async {
      final id = await insertar(
        dic20,
        repetir: false,
        ultima: DateTime(2026, 12, 19, 9),
      );
      final original = await leer(id);
      final pago = await NotificationService.marcarPagado(
        db,
        id,
        dic20,
        ahora: DateTime(2026, 12, 20),
      );
      expect(pago!.proximaFecha, isNull);
      expect((await leer(id)).activo, isFalse);

      await db.recordatoriosDao.updateRecordatorio(pago.antes);
      expect(await leer(id), original);
    },
  );

  test('tocar dos veces el mismo aviso no salta otro mes', () async {
    final id = await insertar(dic20);
    final ahora = DateTime(2026, 12, 20, 9);
    await NotificationService.marcarPagado(db, id, dic20, ahora: ahora);
    final otra = await NotificationService.marcarPagado(
      db,
      id,
      dic20,
      ahora: ahora,
    );
    expect(otra!.yaEstaba, isTrue);
    expect(otra.proximaFecha, ene20);
    expect(fechaCivilGuardada((await leer(id)).fechaAlerta), ene20);
  });

  test('día 31: febrero usa el 28 y marzo vuelve al 31', () async {
    final ene31 = DateTime.utc(2027, 1, 31);
    final id = await insertar(ene31, diaOriginal: 31);
    final feb = await NotificationService.marcarPagado(
      db,
      id,
      ene31,
      ahora: DateTime(2027, 1, 31),
    );
    expect(feb!.proximaFecha, DateTime.utc(2027, 2, 28));
    final mar = await NotificationService.marcarPagado(
      db,
      id,
      feb.proximaFecha!,
      ahora: DateTime(2027, 2, 28),
    );
    expect(mar!.proximaFecha, DateTime.utc(2027, 3, 31));
  });

  test('el planificador y "Ya pagué" calculan la misma fecha después de '
      'febrero', () async {
    final id = await insertar(DateTime.utc(2027, 2, 28), diaOriginal: 31);
    final plan = NotificationPlanner.planear(
      recordatorios: [await leer(id)],
      ahora: DateTime(2027, 3, 10),
      cuerpo: (_, _) => '',
    );
    expect(plan.first.fecha, DateTime.utc(2027, 3, 31));
  });

  test('aviso del mes siguiente que sonó sin abrir la app: marca ese mes, no '
      'el guardado', () async {
    final id = await insertar(dic20);
    final pago = await NotificationService.marcarPagado(
      db,
      id,
      ene20,
      ahora: DateTime(2027, 1, 18),
    );
    expect(pago!.proximaFecha, DateTime.utc(2027, 2, 20));
  });

  test('recordatorio borrado: no falla', () async {
    expect(await NotificationService.marcarPagado(db, 99, dic20), isNull);
  });

  test('aviso único que ya sonó en Android: el mes siguiente vuelve a '
      'avisar', () async {
    NotificationService.programacionSoportadaOverride = true;
    final hoy = normalizarFechaCivil(DateTime.now());
    final id = await insertar(hoy, frecuencia: 'unica');
    final sono = DateTime.now().subtract(const Duration(minutes: 5));
    SharedPreferences.setMockInitialValues({
      'valtiq_avisos_programados': ['${sono.millisecondsSinceEpoch}|$id'],
    });

    // Al tocar el botón, la app también revisa los avisos por su cuenta.
    await Future.wait([
      NotificationService.conciliarProgramados(db),
      NotificationService.marcarPagado(db, id, hoy),
    ]);
    await NotificationService.conciliarProgramados(db);
    expect((await leer(id)).ultimaNotificacion, isNull);
  });

  test('una marca de avisado que llega tarde no toca la fecha nueva', () async {
    final id = await insertar(dic20);
    final antes = await leer(id);
    await NotificationService.marcarPagado(
      db,
      id,
      dic20,
      ahora: DateTime(2026, 12, 20),
    );
    final dao = db.recordatoriosDao;
    expect(
      await dao.marcarNotificado(id, antes.fechaAlerta, DateTime.now()),
      0,
    );
    expect(
      await dao.marcarEnvioCorreo(id, antes.fechaAlerta, DateTime.now()),
      0,
    );
  });

  test('lo que se le entrega a Android: cada aviso programado lleva su botón, '
      'que abre la app, y la fecha del pago', () async {
    final hoy = normalizarFechaCivil(DateTime.now());
    final manana = hoy.add(const Duration(days: 1));
    final propio = await insertar(manana, repetir: false);
    final cobro = await db.recordatoriosDao.insertRecordatorio(
      RecordatoriosCompanion.insert(
        titulo: 'Cobrar a Íñigo',
        fechaAlerta: manana,
        referenciaTabla: const Value('prestamo'),
        diasAnticipacion: const Value(1),
      ),
    );
    // La inicialización usa el sistema real donde corre la prueba (Linux);
    // desde aquí el plugin habla con Android.
    await NotificationService.init();
    NotificationService.programacionSoportadaOverride = true;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    const canal = MethodChannel('dexterous.com/flutter/local_notifications');
    final programados = <Map<Object?, Object?>>[];
    final mensajero =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    mensajero.setMockMethodCallHandler(canal, (llamada) async {
      if (llamada.method == 'zonedSchedule') {
        programados.add(llamada.arguments as Map<Object?, Object?>);
      }
      return llamada.method == 'pendingNotificationRequests' ? [] : null;
    });
    addTearDown(() {
      mensajero.setMockMethodCallHandler(canal, null);
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      FlutterLocalNotificationsPlatform.instance = _FakeNotificationsPlatform();
    });

    await NotificationService.replanificar(db);

    Map<Object?, Object?> avisoDe(int id) => programados.firstWhere(
      (p) => (p['payload']! as String).startsWith(
        '$id|${manana.millisecondsSinceEpoch}|',
      ),
    );
    Map<Object?, Object?> botonDe(int id) =>
        ((avisoDe(id)['platformSpecifics']! as Map)['actions'] as List).single
            as Map<Object?, Object?>;
    expect(botonDe(propio)['title'], 'Ya pagué');
    expect(botonDe(cobro)['title'], 'Ya me pagaron');
    expect(botonDe(propio)['showsUserInterface'], isTrue);
    expect(botonDe(propio)['cancelNotification'], isTrue);
  });

  test('aviso que ya pasó de hora: solo cuenta como avisado si Android lo '
      'entregó', () async {
    final hoy = normalizarFechaCivil(DateTime.now());
    final esperando = await insertar(hoy, frecuencia: 'unica');
    final entregado = await insertar(hoy, frecuencia: 'unica');
    final de191 = await insertar(hoy, frecuencia: 'unica');
    final hace5 = DateTime.now()
        .subtract(const Duration(minutes: 5))
        .millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'valtiq_avisos_programados': [
        '$hace5|$esperando|1000000',
        '$hace5|$entregado|1000001',
        '$hace5|$de191',
      ],
    });
    await NotificationService.init();
    NotificationService.programacionSoportadaOverride = true;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    const canal = MethodChannel('dexterous.com/flutter/local_notifications');
    final mensajero =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    mensajero.setMockMethodCallHandler(
      canal,
      (llamada) async => llamada.method == 'pendingNotificationRequests'
          ? [
              {'id': 1000000, 'title': '', 'body': '', 'payload': ''},
            ]
          : null,
    );
    addTearDown(() {
      mensajero.setMockMethodCallHandler(canal, null);
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      FlutterLocalNotificationsPlatform.instance = _FakeNotificationsPlatform();
    });

    await NotificationService.conciliarProgramados(db);

    expect((await leer(esperando)).ultimaNotificacion, isNull);
    expect((await leer(entregado)).ultimaNotificacion, isNotNull);
    expect((await leer(de191)).ultimaNotificacion, isNotNull);
  });
}
