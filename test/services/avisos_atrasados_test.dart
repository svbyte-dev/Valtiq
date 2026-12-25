import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/services/notification_service.dart';
import 'package:valtiq/utils/fecha_civil.dart';

class _FakeNotificationsPlatform extends FlutterLocalNotificationsPlatform {}

/// Recuerda, como Android, lo que tiene programado y lo que ya mostró.
class _Android {
  final Map<int, Map<Object?, Object?>> programados = {};
  final List<int> mostrados = [];
  int planes = 0;

  Future<Object?> atender(MethodCall llamada) async {
    final datos = llamada.arguments;
    switch (llamada.method) {
      case 'pendingNotificationRequests':
        return [
          for (final id in programados.keys)
            {'id': id, 'title': '', 'body': '', 'payload': ''},
        ];
      case 'zonedSchedule':
        programados[(datos as Map)['id'] as int] = datos;
      case 'cancel':
        programados.remove((datos as Map)['id']);
      case 'show':
        mostrados.add((datos as Map)['id'] as int);
      case 'canScheduleExactNotifications':
        return false;
    }
    return null;
  }

  /// Los días (contando desde hoy) en que sonará el recordatorio [id].
  List<int> diasDe(int id) => [
    for (final p in programados.values)
      if ((p['payload']! as String).startsWith('$id|'))
        normalizarFechaCivil(
          DateTime.fromMillisecondsSinceEpoch(
            int.parse((p['payload']! as String).split('|').last),
          ),
        ).difference(normalizarFechaCivil(DateTime.now())).inDays,
  ]..sort();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const canal = MethodChannel('dexterous.com/flutter/local_notifications');
  final mensajero =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late AppDatabase db;
  late _Android android;
  final hoy = normalizarFechaCivil(DateTime.now());
  DateTime dia(int n) => hoy.add(Duration(days: n));

  /// Las 00:00 de un día: hoy, una hora que ya pasó.
  DateTime medianoche(int n) {
    final d = dia(n);
    return DateTime(d.year, d.month, d.day);
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    android = _Android();
    SharedPreferences.setMockInitialValues({});
    // La inicialización usa el sistema donde corre la prueba (Linux); desde
    // ahí el plugin habla con Android.
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    FlutterLocalNotificationsPlatform.instance = _FakeNotificationsPlatform();
    await NotificationService.init();
    NotificationService.programacionSoportadaOverride = true;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    FlutterLocalNotificationsPlatform.instance =
        AndroidFlutterLocalNotificationsPlugin();
    mensajero.setMockMethodCallHandler(canal, android.atender);
  });
  tearDown(() async {
    await NotificationService.dejarDeObservarCambios();
    mensajero.setMockMethodCallHandler(canal, null);
    NotificationService.programacionSoportadaOverride = null;
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    FlutterLocalNotificationsPlatform.instance = _FakeNotificationsPlatform();
    await db.close();
  });

  Future<int> insertar(
    String titulo,
    DateTime fecha, {
    String frecuencia = 'unica',
    String tipo = 'sistema',
    int anticipacion = 3,
    bool repetir = false,
    int? diaOriginal,
    DateTime? ultima,
    int hora = 0,
  }) => db.recordatoriosDao.insertRecordatorio(
    RecordatoriosCompanion.insert(
      titulo: titulo,
      fechaAlerta: fecha,
      frecuenciaAviso: Value(frecuencia),
      tipoNotificacion: Value(tipo),
      diasAnticipacion: Value(anticipacion),
      repetir: Value(repetir),
      diaOriginal: Value(diaOriginal),
      ultimaNotificacion: Value(ultima),
      horaAviso: Value(hora),
      minutoAviso: const Value(0),
    ),
  );

  Future<Recordatorio> leer(int id) async =>
      (await db.recordatoriosDao.getRecordatorioById(id))!;

  /// Deja anotado que se programó un aviso de [id] para el día [n] a las
  /// 00:00. Si Android no lo ha [entregado], sigue en su lista.
  Future<void> yaProgramado(
    int id, {
    int n = 0,
    required bool entregado,
    int avisoId = 1000000,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('valtiq_avisos_programados', [
      ...?prefs.getStringList('valtiq_avisos_programados'),
      '${medianoche(n).millisecondsSinceEpoch}|$id|$avisoId',
    ]);
    if (!entregado) {
      android.programados[avisoId] = {'id': avisoId, 'payload': ''};
    }
  }

  group('cambiar un recordatorio a la hora en que suena otro', () {
    for (final frecuencia in ['unica', 'diaria']) {
      test('$frecuencia que ya sonó: se anota y no se repite', () async {
        final arriendo = await insertar(
          'Arriendo',
          dia(1),
          frecuencia: frecuencia,
        );
        await yaProgramado(arriendo, entregado: true);
        await insertar('Matrícula de Íñigo', dia(20), hora: 9);

        await NotificationService.replanificar(db);
        expect((await leer(arriendo)).ultimaNotificacion, medianoche(0));
        await NotificationService.sincronizar(db);

        expect(android.mostrados, isEmpty);
        expect(
          android.diasDe(arriendo),
          frecuencia == 'unica' ? isEmpty : [for (var n = 1; n <= 8; n++) n],
        );
      });

      test('$frecuencia que Android todavía no entrega: se muestra ahora, una '
          'sola vez', () async {
        final arriendo = await insertar(
          'Arriendo',
          dia(1),
          frecuencia: frecuencia,
        );
        await yaProgramado(arriendo, entregado: false);
        await insertar('Matrícula de Íñigo', dia(20), hora: 9);

        await NotificationService.replanificar(db);
        expect(android.mostrados, [arriendo]);
        await NotificationService.sincronizar(db);

        expect(android.mostrados, [arriendo]);
        expect(
          android.diasDe(arriendo),
          frecuencia == 'unica' ? isEmpty : [for (var n = 1; n <= 8; n++) n],
        );
      });
    }

    test('uno nuevo con la hora de hoy ya pasada no avisa en el acto: queda '
        'para mañana', () async {
      final arriendo = await insertar('Arriendo', dia(2));

      await NotificationService.replanificar(db);

      expect(android.mostrados, isEmpty);
      expect((await leer(arriendo)).ultimaNotificacion, isNull);
      expect(android.diasDe(arriendo), [1]);
    });

    test('si al que está por entregar le cambian la hora para más tarde, no '
        'suena ahora: suena a la hora nueva', () async {
      final arriendo = await insertar('Arriendo', dia(1), hora: 23);
      await yaProgramado(arriendo, entregado: false);

      await NotificationService.replanificar(db);

      expect(android.mostrados, isEmpty);
      expect(android.diasDe(arriendo), [0]);
    }, skip: DateTime.now().hour == 23);

    test('marcar uno como pagado no aplaza el de otro que Android todavía no '
        'entrega, y el pagado no suena', () async {
      final agua = await insertar('Agua', hoy, repetir: true);
      final arriendo = await insertar('Arriendo', dia(1));
      await yaProgramado(agua, entregado: false);
      await yaProgramado(arriendo, entregado: false, avisoId: 1000001);

      await NotificationService.marcarPagado(db, agua, hoy);
      await NotificationService.replanificar(db);

      expect(android.mostrados, [arriendo]);
      expect((await leer(agua)).ultimaNotificacion, isNull);
    });

    test('guardar un recordatorio con la app abierta basta: atiende lo '
        'atrasado y se queda quieto', () async {
      final arriendo = await insertar('Arriendo', dia(1), frecuencia: 'diaria');
      await yaProgramado(arriendo, entregado: false);
      NotificationService.observarCambios(db);
      var revisiones = 0;
      mensajero.setMockMethodCallHandler(canal, (llamada) {
        if (llamada.method == 'pendingNotificationRequests') revisiones++;
        return android.atender(llamada);
      });

      await insertar('Matrícula de Íñigo', dia(20), hora: 9);
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      final alTerminar = revisiones;
      await Future<void>.delayed(const Duration(milliseconds: 900));

      expect(android.mostrados, [arriendo]);
      expect(alTerminar, greaterThan(0));
      expect(revisiones, alTerminar);
    });
  });

  group('mensual cuyo aviso del mes nuevo ya sonó con la app cerrada', () {
    /// La fecha guardada es la del mes pasado; la nueva cae en [n] días.
    Future<int> delMesPasado(
      int n, {
      String frecuencia = 'unica',
      int anticipacion = 3,
      DateTime? ultima,
    }) => insertar(
      'Cuota del crédito',
      sumarMesesConDia(dia(n), -1, dia(n).day),
      frecuencia: frecuencia,
      anticipacion: anticipacion,
      repetir: true,
      diaOriginal: dia(n).day,
      ultima: ultima,
    );

    test('una sola vez: pasa al mes nuevo y no se repite', () async {
      final id = await delMesPasado(2);
      await yaProgramado(id, n: -1, entregado: true);

      for (var vez = 0; vez < 3; vez++) {
        await NotificationService.sincronizar(db);
      }

      final r = await leer(id);
      expect(fechaCivilGuardada(r.fechaAlerta), dia(2));
      expect(r.ultimaNotificacion, medianoche(-1));
      expect(android.mostrados, isEmpty);
      // Lo que queda programado ya es del mes siguiente.
      expect(android.diasDe(id).every((d) => d > 20), isTrue);
    });

    test('cada día: hoy no se repite y mañana sigue', () async {
      final id = await delMesPasado(2, frecuencia: 'diaria');
      await yaProgramado(id, entregado: true);

      for (var vez = 0; vez < 3; vez++) {
        await NotificationService.sincronizar(db);
      }

      expect(android.mostrados, isEmpty);
      expect(android.diasDe(id).take(3), [1, 2, 3]);
    });

    test(
      'si el último aviso fue del mes pasado, el del mes nuevo sale',
      () async {
        final id = await delMesPasado(2, ultima: medianoche(-28));

        await NotificationService.sincronizar(db);
        expect((await leer(id)).ultimaNotificacion, isNull);
        await NotificationService.sincronizar(db);

        expect(android.mostrados, [id]);
      },
    );

    test('con 30 días de anticipación, un aviso de cuando todavía corría la '
        'gracia del mes pasado no calla el del mes nuevo', () async {
      // La fecha del mes pasado fue hace 8 días: se avisó en su último día
      // de gracia.
      final pasada = dia(-8);
      final nueva = sumarMesesConDia(pasada, 1, pasada.day);
      final id = await insertar(
        'Cuota del crédito',
        pasada,
        anticipacion: 30,
        repetir: true,
        diaOriginal: pasada.day,
        ultima: medianoche(-1),
      );

      await NotificationService.sincronizar(db);
      final r = await leer(id);
      expect(fechaCivilGuardada(r.fechaAlerta), nueva);
      expect(r.ultimaNotificacion, isNull);
      expect(android.diasDe(id).first, 1);
    });
  });
}
