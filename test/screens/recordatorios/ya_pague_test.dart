import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/db/database.dart';
import 'package:valtiq/main.dart' as app;
import 'package:valtiq/screens/lock/app_lock_overlay.dart';
import 'package:valtiq/screens/recordatorios/recordatorio_form.dart';
import 'package:valtiq/screens/recordatorios/recordatorios_screen.dart';
import 'package:valtiq/screens/shell.dart';
import 'package:valtiq/services/notification_service.dart';
import 'package:valtiq/theme/theme.dart';
import 'package:valtiq/utils/fecha_civil.dart';

class _FakeNotificationsPlatform extends FlutterLocalNotificationsPlatform {}

Future<void> _cerrar(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(Duration.zero);
}

void main() {
  late AppDatabase db;
  final hoy = normalizarFechaCivil(DateTime.now());

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory());
    NotificationService.pagosDesdeAviso.value = {};
    app.sesionAbiertaNotifier.value = true;
  });
  tearDown(() async {
    NotificationService.pagosDesdeAviso.value = {};
    app.sesionAbiertaNotifier.value = true;
    await db.close();
  });

  Future<int> insertar(
    String titulo,
    int dias, {
    String? tabla,
    bool repetir = true,
  }) => db.recordatoriosDao.insertRecordatorio(
    RecordatoriosCompanion.insert(
      titulo: titulo,
      fechaAlerta: hoy.add(Duration(days: dias)),
      repetir: Value(repetir),
      diaOriginal: Value(hoy.add(Duration(days: dias)).day),
      referenciaTabla: Value(tabla),
    ),
  );

  Future<DateTime> fechaDe(int id) async => fechaCivilGuardada(
    (await db.recordatoriosDao.getRecordatorioById(id))!.fechaAlerta,
  );

  void usarLinux() {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    FlutterLocalNotificationsPlatform.instance = _FakeNotificationsPlatform();
  }

  for (final (ancho, letra) in const [(360.0, 1.3), (1102.0, 1.0)]) {
    testWidgets('ancho $ancho, letra x$letra: el botón sale solo en los que '
        'toca pagar, marca, y "Deshacer" lo devuelve', (tester) async {
      usarLinux();
      tester.view.physicalSize = Size(ancho, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final deuda = await insertar(
        'Cuota de la nevera en Almacenes Éxito, Medellín',
        -4,
        tabla: 'deuda',
      );
      await insertar('Cobrar a Ñoño', 1, tabla: 'prestamo');
      await insertar('Arriendo', 25);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(letra)),
            child: child!,
          ),
          home: RecordatoriosScreen(db: db),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Ya pagué'), findsOneWidget);
      expect(find.text('Ya me pagaron'), findsOneWidget);
      expect(find.text('2 PENDIENTES'), findsOneWidget);

      await tester.tap(find.text('Ya pagué'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect((await fechaDe(deuda)).isAfter(hoy), isTrue);
      expect(find.textContaining('Registra el pago en Deudas'), findsOneWidget);

      await tester.tap(find.text('Deshacer'));
      await tester.pumpAndSettle();
      expect(await fechaDe(deuda), hoy.subtract(const Duration(days: 4)));
      expect(find.text('2 PENDIENTES'), findsOneWidget);
      await _cerrar(tester);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('desde la notificación con la app bloqueada: espera al '
      'desbloqueo y después marca', (tester) async {
    usarLinux();
    final id = await insertar('Internet', 0);
    final otro = await insertar('Agua', 0);
    app.sesionAbiertaNotifier.value = false;
    NotificationService.pagosDesdeAviso.value = {
      (id: id, fecha: hoy),
      (id: otro, fecha: hoy),
    };

    await tester.pumpWidget(MaterialApp(home: ShellScreen(db: db)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(await fechaDe(id), hoy);
    expect(find.textContaining('al día'), findsNothing);

    app.sesionAbiertaNotifier.value = true;
    tester.binding.scheduleFrame();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect((await fechaDe(id)).isAfter(hoy), isTrue);
    expect(find.byType(RecordatoriosScreen), findsOneWidget);
    expect(find.textContaining('"Internet" al día'), findsOneWidget);
    expect((await fechaDe(otro)).isAfter(hoy), isTrue);
    expect(NotificationService.pagosDesdeAviso.value, isEmpty);
    await _cerrar(tester);
    debugDefaultTargetPlatformOverride = null;
  });

  group('Android cierra la app y la persona vuelve por Recientes', () {
    /// Lo que entrega Android al arrancar desde el botón de un aviso, y otra
    /// vez cada vez que tiene que volver a crear la app.
    Future<void> arrancar(int id, {required int aviso}) =>
        NotificationService.alAbrirDesdeAviso(
          NotificationResponse(
            notificationResponseType:
                NotificationResponseType.selectedNotificationAction,
            actionId: 'ya_pague',
            payload: '$id|${hoy.millisecondsSinceEpoch}|$aviso',
          ),
        );

    Future<void> abrir(WidgetTester tester, {bool bloqueada = false}) async {
      app.sesionAbiertaNotifier.value = !bloqueada;
      await tester.pumpWidget(MaterialApp(home: ShellScreen(db: db)));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
    }

    testWidgets('un pago que se deshizo no se vuelve a marcar, y un aviso '
        'nuevo del mismo recordatorio sí funciona', (tester) async {
      usarLinux();
      final id = await insertar('Internet', 0);
      await arrancar(id, aviso: 1);
      await abrir(tester);
      expect((await fechaDe(id)).isAfter(hoy), isTrue);
      await tester.tap(find.text('Deshacer'));
      await tester.pump(const Duration(seconds: 1));
      expect(await fechaDe(id), hoy);
      await _cerrar(tester);

      await arrancar(id, aviso: 1);
      await abrir(tester);
      expect(await fechaDe(id), hoy);
      expect(find.textContaining('al día'), findsNothing);
      await _cerrar(tester);

      // El del día siguiente, de la misma fecha de pago.
      await arrancar(id, aviso: 2);
      await abrir(tester);
      expect((await fechaDe(id)).isAfter(hoy), isTrue);
      await _cerrar(tester);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('si la cerró antes de que se pusiera el PIN, el pago no se '
        'pierde', (tester) async {
      usarLinux();
      final id = await insertar('Internet', 0);
      await arrancar(id, aviso: 1);
      await abrir(tester, bloqueada: true);
      expect(await fechaDe(id), hoy);
      await _cerrar(tester);
      NotificationService.pagosDesdeAviso.value = {};

      await arrancar(id, aviso: 1);
      await abrir(tester);
      expect((await fechaDe(id)).isAfter(hoy), isTrue);
      await _cerrar(tester);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  testWidgets('al salir de la vista la sesión se cierra; sin PIN se reabre '
      'sola al volver', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AppLockOverlay(initiallyLocked: false, child: SizedBox()),
      ),
    );
    final b = tester.binding;
    b.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(app.sesionAbiertaNotifier.value, isTrue);
    b.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    b.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(app.sesionAbiertaNotifier.value, isFalse);
    b.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    b.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(app.sesionAbiertaNotifier.value, isFalse);
    b.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(app.sesionAbiertaNotifier.value, isTrue);
  });

  testWidgets('con PIN y el tiempo cumplido, al volver sigue cerrada hasta '
      'desbloquear', (tester) async {
    SharedPreferences.setMockInitialValues({
      'valtiq_lock_enabled': true,
      'valtiq_lock_pin_hash': 'x',
      'valtiq_lock_pin_salt': 'x',
      'valtiq_lock_timeout_seconds': 0,
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const AppLockOverlay(initiallyLocked: false, child: SizedBox()),
      ),
    );
    final b = tester.binding;
    b.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    b.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    b.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    b.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(app.sesionAbiertaNotifier.value, isFalse);
    await _cerrar(tester);
  });

  testWidgets('el formulario explica "Cada día" con el texto del botón', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: RecordatorioForm(db: db),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cada día'));
    await tester.tap(find.text('Cada día'));
    await tester.pumpAndSettle();
    expect(find.textContaining('hasta que toques "Ya pagué"'), findsOneWidget);
    await _cerrar(tester);
  });
}
