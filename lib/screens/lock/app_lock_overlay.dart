import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../services/app_lock_service.dart';
import 'lock_screen.dart';

/// Con la app bloqueada, el botón Atrás no cierra la pantalla que quedó
/// abierta detrás: se perdería un formulario a medio llenar. En la pantalla
/// principal no hay nada que cerrar y Atrás sale de la app, como siempre.
///
/// Se registra antes de `runApp`: Flutter pregunta en orden de registro, y si
/// el [Navigator] va primero, cierra la pantalla.
class AtrasConBloqueo with WidgetsBindingObserver {
  AtrasConBloqueo(this.navegador);

  final GlobalKey<NavigatorState> navegador;

  @override
  Future<bool> didPopRoute() async =>
      !sesionAbiertaNotifier.value &&
      (navegador.currentState?.canPop() ?? false);
}

/// Envuelve TODO el contenido de la app (vía `MaterialApp.builder`, no
/// `home`) para poder mostrar `LockScreen` encima de cualquier pantalla sin
/// importar la profundidad de navegación — un `Navigator.push` normal no
/// alcanzaría a cubrir diálogos u otras rutas ya abiertas.
///
/// Se renderiza dentro de un `Overlay` propio (no un `Stack` suelto): sin
/// esto, el `TextField` del PIN en `LockScreen` queda como HERMANO del
/// `Navigator` de la app (no descendiente), y le falta el `Overlay`
/// ancestro que todo `EditableText` necesita para sus handles de
/// selección — tocar el campo tira "No Overlay widget found" en cadena.
/// Este `Overlay` propio le da ese ancestro sin depender del que ya trae el
/// `Navigator` interno (que queda más abajo, dentro de `widget.child`).
///
/// `initiallyLocked` se calcula en `main()` ANTES de `runApp` (misma
/// convención que `themeModeNotifier`) para que el primer
/// frame ya sepa si debe arrancar bloqueado — evita un parpadeo de
/// contenido real sin proteger mientras se resuelve un `Future` async.
class AppLockOverlay extends StatefulWidget {
  const AppLockOverlay({
    super.key,
    required this.child,
    required this.initiallyLocked,
  });

  final Widget child;
  final bool initiallyLocked;

  @override
  State<AppLockOverlay> createState() => _AppLockOverlayState();
}

class _AppLockOverlayState extends State<AppLockOverlay>
    with WidgetsBindingObserver {
  late bool _bloqueado = widget.initiallyLocked;
  int? _salida;

  // `OverlayEntry.builder` se re-ejecuta con `markNeedsBuild()`, leyendo
  // `_bloqueado`/`widget.child` en el momento — no hace falta recrear la
  // entry, alcanza con avisarle que se invalidó.
  late final OverlayEntry _entry = OverlayEntry(
    builder: (context) => Stack(
      children: [
        // Lo de atrás sigue montado: sin esto, con la app bloqueada un lector
        // de pantalla leería los saldos y un teclado físico llegaría con Tab
        // a los botones.
        ExcludeSemantics(
          excluding: _bloqueado,
          child: ExcludeFocus(excluding: _bloqueado, child: widget.child),
        ),
        if (_bloqueado) LockScreen(onUnlocked: _desbloquear),
      ],
    ),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant AppLockOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    // `widget.child` pudo cambiar de identidad (ej. MaterialApp se
    // reconstruye por un cambio de tema) — la entry vive fuera del ciclo
    // normal de rebuild, así que hay que invalidarla a mano.
    _entry.markNeedsBuild();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // `paused` solo existe en Android/iOS. En Linux/Windows, minimizar la
    // ventana llega como `hidden` — sin contarlo, en escritorio la app nunca
    // se volvía a bloquear. En el celular `hidden` llega justo antes de
    // `paused`, así que se conserva la primera marca (`??=`).
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _salida ??= AppLockService.marcarSalida();
      sesionAbiertaNotifier.value = false;
      return;
    }
    if (state != AppLifecycleState.resumed) return;

    final salida = _salida;
    _salida = null;
    if (_bloqueado || salida == null) return;

    unawaited(_evaluarReloqueo(salida));
  }

  Future<void> _evaluarReloqueo(int salida) async {
    final bloquear = await AppLockService.tocaBloquear(salida);
    if (!mounted) return;
    if (bloquear) {
      _bloqueado = true;
      _entry.markNeedsBuild();
    } else if (_salida == null) {
      // Si volvió a salir de la vista mientras se revisaba, decide la
      // próxima vuelta.
      sesionAbiertaNotifier.value = true;
    }
  }

  void _desbloquear() {
    _bloqueado = false;
    _entry.markNeedsBuild();
    appDesbloqueadaNotifier.value = true;
    sesionAbiertaNotifier.value = true;
  }

  @override
  Widget build(BuildContext context) {
    return Overlay(initialEntries: [_entry]);
  }
}
