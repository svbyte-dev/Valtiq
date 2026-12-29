import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';

/// Diálogo grande y claro: ícono en un círculo, título, texto y botones a
/// todo el ancho.
class DialogoGrande extends StatelessWidget {
  const DialogoGrande({
    super.key,
    required this.icono,
    required this.titulo,
    required this.texto,
    required this.acciones,
    this.colorIcono,
    this.extra,
  });

  final IconData icono;
  final Color? colorIcono;
  final String titulo;
  final String texto;
  final Widget? extra;
  final List<Widget> acciones;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = context.colores;
    final color = colorIcono ?? c.acento;
    final extra = this.extra;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(26, 30, 26, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icono, size: 38, color: color),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                texto,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.45,
                  color: c.textoSecundario,
                ),
              ),
              if (extra != null) ...[const SizedBox(height: 18), extra],
              const SizedBox(height: 26),
              for (final (i, accion) in acciones.indexed) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                accion,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class BotonGrande extends StatelessWidget {
  const BotonGrande({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
  });

  final String texto;
  final IconData? icono;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final estilo = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(54),
      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
    );
    final icono = this.icono;
    if (icono == null) {
      return FilledButton(
        onPressed: onPressed,
        style: estilo,
        child: Text(texto),
      );
    }
    return FilledButton.icon(
      onPressed: onPressed,
      style: estilo,
      icon: Icon(icono),
      label: Text(texto),
    );
  }
}

class BotonGrandeSecundario extends StatelessWidget {
  const BotonGrandeSecundario({
    super.key,
    required this.texto,
    required this.onPressed,
  });

  final String texto;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    ),
    child: Text(texto),
  );
}

/// Recuadro con lo que la persona debe tocar en la pantalla que sigue.
class PistaDialogo extends StatelessWidget {
  const PistaDialogo({super.key, required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.acento.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.touch_app_outlined, color: c.acento),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(fontSize: 15, height: 1.4, color: c.texto),
            ),
          ),
        ],
      ),
    );
  }
}
