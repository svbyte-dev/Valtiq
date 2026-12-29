import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/app_lock_service.dart';
import '../../theme/theme.dart';
import 'teclado_pin.dart';

/// Pantalla que bloquea el acceso a la app. Se muestra como overlay opaco
/// sobre todo el contenido (ver `AppLockOverlay`) — cubre cualquier
/// pantalla, sin importar qué tan profundo esté el usuario en la
/// navegación. Intenta biometría automáticamente al aparecer si está
/// habilitada y disponible; siempre deja el PIN como alternativa visible.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  bool _listo = false;
  bool _pinPerdido = false;
  int? _largo;
  bool _biometriaDisponible = false;

  @override
  void initState() {
    super.initState();
    _preparar();
  }

  Future<void> _preparar() async {
    if (await AppLockService.pinPerdido()) {
      if (mounted) setState(() => _pinPerdido = true);
      return;
    }
    final largo = await AppLockService.largoPin();
    final usaBio = await AppLockService.usaBiometria();
    final disponible = usaBio && await AppLockService.biometriaDisponible();
    if (!mounted) return;
    setState(() {
      _largo = largo;
      _biometriaDisponible = disponible;
      _listo = true;
    });
    if (disponible) {
      // Se dispara solo al entrar a la pantalla; si el usuario la cancela o
      // falla, sigue viendo el teclado sin ningún paso extra.
      unawaited(_intentarBiometria());
    }
  }

  Future<void> _intentarBiometria() async {
    final ok = await AppLockService.autenticarConBiometria();
    if (!ok) return;
    await AppLockService.olvidarFallos();
    if (mounted) widget.onUnlocked();
  }

  Future<void> _entrarSinPin() async {
    await AppLockService.desactivar();
    if (mounted) widget.onUnlocked();
  }

  Future<String?> _verificar(String pin) async {
    final error = await AppLockService.errorDePin(pin);
    if (error == null) widget.onUnlocked();
    return error;
  }

  @override
  Widget build(BuildContext context) {
    // Con el mensajero de la app, un aviso que estuviera a la vista saldría
    // también aquí, con su "Deshacer" al alcance de cualquiera.
    return ScaffoldMessenger(
      child: Scaffold(
        backgroundColor: context.colores.fondo,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: _pinPerdido
                  ? _AvisoPinPerdido(onEntrar: _entrarSinPin)
                  : !_listo
                  ? const SizedBox.shrink()
                  : EntradaPin(
                      encabezado: const IconoValtiq(),
                      titulo: 'Ingresa tu PIN',
                      subtitulo: 'Valtiq está bloqueado',
                      largo: _largo,
                      onBiometria: _biometriaDisponible
                          ? _intentarBiometria
                          : null,
                      onEnviar: _verificar,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Se muestra en vez del teclado cuando el celular perdió el PIN guardado.
class _AvisoPinPerdido extends StatelessWidget {
  const _AvisoPinPerdido({required this.onEntrar});

  final VoidCallback onEntrar;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const IconoValtiq(),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Tu celular perdió el PIN',
            textAlign: TextAlign.center,
            style: textos.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'El almacén seguro del sistema falló y ningún PIN serviría. '
            'Tus datos están intactos. Entra y crea un PIN nuevo en Ajustes → '
            'Seguridad: por ahora el bloqueo queda desactivado.',
            textAlign: TextAlign.center,
            style: textos.bodyMedium?.copyWith(
              color: context.colores.textoSecundario,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(onPressed: onEntrar, child: const Text('Entrar')),
        ],
      ),
    );
  }
}
