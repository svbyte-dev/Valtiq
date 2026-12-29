import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valtiq/main.dart' show sesionAbiertaNotifier;
import 'package:valtiq/screens/lock/app_lock_overlay.dart';
import 'package:valtiq/services/app_lock_service.dart';
import 'package:valtiq/theme/theme.dart';
import 'package:valtiq/utils/notificaciones.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('escribir el PIN en LockScreen no lanza excepciones — bug real: '
      'LockScreen vivía como HERMANO del Navigator de la app dentro de un '
      'Stack suelto, sin Overlay ancestro (los tooltips del teclado y '
      'cualquier campo de texto lo necesitan). AppLockOverlay ahora se '
      'renderiza dentro de un Overlay propio.', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const Scaffold(body: Text('contenido real')),
        builder: (context, child) =>
            AppLockOverlay(initiallyLocked: true, child: child!),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Valtiq está bloqueado'), findsOneWidget);
    // El contenido real de la app sigue montado detrás (no se destruye
    // al bloquear), solo tapado visualmente por LockScreen.
    expect(find.text('contenido real'), findsOneWidget);

    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('sin bloqueo activo (initiallyLocked: false) se ve directo el '
      'contenido real, sin LockScreen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const Scaffold(body: Text('contenido real')),
        builder: (context, child) =>
            AppLockOverlay(initiallyLocked: false, child: child!),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('contenido real'), findsOneWidget);
    expect(find.text('Valtiq está bloqueado'), findsNothing);
  });

  testWidgets('con timeout "Inmediato" (0s), pasar a segundo plano y volver '
      're-bloquea la app — verifica el mecanismo real de paused→resumed, '
      'no solo la aritmética de Duration', (tester) async {
    SharedPreferences.setMockInitialValues({
      'valtiq_lock_enabled': true,
      'valtiq_lock_timeout_seconds': 0,
    });

    await tester.pumpWidget(
      MaterialApp(
        home: const Scaffold(body: Text('contenido real')),
        builder: (context, child) =>
            AppLockOverlay(initiallyLocked: false, child: child!),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Valtiq está bloqueado'), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Valtiq está bloqueado'), findsOneWidget);
  });

  testWidgets('con timeout largo (15 minutos), volver de segundo plano casi al '
      'instante NO re-bloquea — el timeout elegido sí se respeta', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'valtiq_lock_enabled': true,
      'valtiq_lock_timeout_seconds': 900, // 15 minutos
    });

    await tester.pumpWidget(
      MaterialApp(
        home: const Scaffold(body: Text('contenido real')),
        builder: (context, child) =>
            AppLockOverlay(initiallyLocked: false, child: child!),
      ),
    );
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    // Volvió casi al instante (mucho menos que 15 minutos reales) →
    // sigue desbloqueada.
    expect(find.text('Valtiq está bloqueado'), findsNothing);
    expect(find.text('contenido real'), findsOneWidget);
  });

  testWidgets(
    'en escritorio (Linux/Windows) minimizar la ventana llega como "hidden", '
    'nunca como "paused" — hidden→resumed también debe re-bloquear. Antes '
    'solo se miraba paused y en PC la app nunca se volvía a bloquear',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'valtiq_lock_enabled': true,
        'valtiq_lock_timeout_seconds': 0,
      });

      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(body: Text('contenido real')),
          builder: (context, child) =>
              AppLockOverlay(initiallyLocked: false, child: child!),
        ),
      );
      await tester.pumpAndSettle();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('Valtiq está bloqueado'), findsOneWidget);
    },
  );

  testWidgets(
    'perder el foco sin minimizar (solo "inactive") NO re-bloquea: abrir un '
    'selector de archivos o el diálogo de huella no debe bloquear la app',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'valtiq_lock_enabled': true,
        'valtiq_lock_timeout_seconds': 0,
      });

      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(body: Text('contenido real')),
          builder: (context, child) =>
              AppLockOverlay(initiallyLocked: false, child: child!),
        ),
      );
      await tester.pumpAndSettle();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('Valtiq está bloqueado'), findsNothing);
    },
  );

  testWidgets('bloqueada, un lector de pantalla no ve el contenido de atrás; '
      'sin bloqueo sí', (tester) async {
    final semantica = tester.ensureSemantics();
    Future<void> montar({required bool bloqueada}) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(body: Text('Debes \$2.549.520')),
          builder: (context, child) =>
              AppLockOverlay(initiallyLocked: bloqueada, child: child!),
        ),
      );
      await tester.pumpAndSettle();
    }

    await montar(bloqueada: true);
    expect(find.bySemanticsLabel(RegExp('2.549.520')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Ingresa tu PIN')), findsOneWidget);
    await montar(bloqueada: false);
    expect(find.bySemanticsLabel(RegExp('2.549.520')), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('bloqueada, Atrás no cierra el formulario de detrás ni se '
      'pierde lo escrito; desbloqueada sí lo cierra', (tester) async {
    final navegador = GlobalKey<NavigatorState>();
    final atras = AtrasConBloqueo(navegador);
    tester.binding.addObserver(atras);
    addTearDown(() {
      tester.binding.removeObserver(atras);
      sesionAbiertaNotifier.value = true;
    });
    SharedPreferences.setMockInitialValues({
      'valtiq_lock_enabled': true,
      'valtiq_lock_timeout_seconds': 0,
    });
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navegador,
        home: const Scaffold(body: Text('inicio')),
        builder: (context, child) =>
            AppLockOverlay(initiallyLocked: false, child: child!),
      ),
    );
    navegador.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: TextField()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Préstamo a Íñigo');

    for (final estado in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(estado);
    }
    await tester.pumpAndSettle();
    expect(find.text('Valtiq está bloqueado'), findsOneWidget);
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Préstamo a Íñigo'), findsOneWidget);

    sesionAbiertaNotifier.value = true;
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Préstamo a Íñigo'), findsNothing);

    // En la pantalla principal, con bloqueo o sin él, Atrás sale de la app.
    sesionAbiertaNotifier.value = false;
    expect(await tester.binding.handlePopRoute(), isFalse);
  });

  testWidgets('un aviso que estaba a la vista al bloquear no sale en la '
      'pantalla de bloqueo: "Deshacer" no se puede tocar', (tester) async {
    addTearDown(() => sesionAbiertaNotifier.value = true);
    SharedPreferences.setMockInitialValues({
      'valtiq_lock_enabled': true,
      'valtiq_lock_timeout_seconds': 0,
    });
    var deshecho = 0;
    late BuildContext contexto;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              contexto = context;
              return const Text('contenido real');
            },
          ),
        ),
        builder: (context, child) =>
            AppLockOverlay(initiallyLocked: false, child: child!),
      ),
    );
    mostrarExito(
      contexto,
      '"Internet" al día.',
      duracion: const Duration(seconds: 8),
      alDeshacer: () => deshecho++,
    );
    await tester.pumpAndSettle();
    expect(find.text('Deshacer').hitTestable(), findsOneWidget);

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Valtiq está bloqueado'), findsOneWidget);
    expect(find.text('Deshacer').hitTestable(), findsNothing);
    await tester.tap(find.text('Deshacer').first, warnIfMissed: false);
    expect(deshecho, 0);
    await tester.pumpAndSettle(const Duration(seconds: 9));
  });

  testWidgets('el tiempo fuera no depende de la fecha del dispositivo: se '
      'cuenta con el reloj de encendido', (tester) async {
    addTearDown(() => sesionAbiertaNotifier.value = true);
    final relojReal = AppLockService.relojOverride;
    var reloj = const Duration(hours: 5).inMilliseconds;
    AppLockService.relojOverride = () => reloj;
    addTearDown(() => AppLockService.relojOverride = relojReal);
    SharedPreferences.setMockInitialValues({
      'valtiq_lock_enabled': true,
      'valtiq_lock_timeout_seconds': 60,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: const Scaffold(body: Text('contenido real')),
        builder: (context, child) =>
            AppLockOverlay(initiallyLocked: false, child: child!),
      ),
    );
    Future<void> salirPor(Duration tiempo) async {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
      reloj += tiempo.inMilliseconds;
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    await salirPor(const Duration(seconds: 59));
    expect(find.text('Valtiq está bloqueado'), findsNothing);
    expect(sesionAbiertaNotifier.value, isTrue);
    await salirPor(const Duration(seconds: 60));
    expect(find.text('Valtiq está bloqueado'), findsOneWidget);
    expect(sesionAbiertaNotifier.value, isFalse);
  });

  testWidgets('bloqueada, Tab y Enter del teclado físico no llegan a los '
      'botones de atrás', (tester) async {
    var tocado = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TextButton(onPressed: () => tocado++, child: const Text('x')),
        ),
        builder: (context, child) =>
            AppLockOverlay(initiallyLocked: true, child: child!),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 25; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
    }
    expect(tocado, 0);
  });
}
