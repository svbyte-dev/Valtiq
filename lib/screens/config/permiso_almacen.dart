import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../main.dart';
import '../../services/respaldo_automatico.dart';
import '../../utils/notificaciones.dart';
import 'dialogo_grande.dart';

/// Android 7 a 9: explica para qué es el permiso de almacenamiento y solo
/// después muestra el del sistema (o los ajustes de Valtiq, si ya se negó
/// con "No volver a preguntar"). True si quedó concedido.
Future<bool> explicarYPedirPermiso(
  BuildContext context,
  AlmacenAndroid almacen,
) async {
  final estado = await almacen.permiso();
  if (estado == PermisoAlmacen.concedido) return true;
  if (!context.mounted) return false;
  final bloqueado = estado == PermisoAlmacen.bloqueado;
  final seguir = await showDialog<bool>(
    context: context,
    builder: (ctx) => DialogoGrande(
      icono: Icons.folder_rounded,
      titulo: 'Permiso para guardar tu copia',
      texto:
          'Valtiq guarda sola una copia de tus datos en la carpeta '
          '${almacen.ubicacion} de este celular, para que no los pierdas si '
          'borras la app o sus datos. Para escribir ahí, Android necesita '
          'tu permiso.',
      extra: PistaDialogo(
        texto: bloqueado
            ? 'Se abrirán los ajustes de Valtiq. Entra a «Permisos», activa '
                  '«Almacenamiento» y vuelve aquí.'
            : 'Android te preguntará si Valtiq puede acceder a tus '
                  'archivos. Toca «Permitir»: Valtiq solo lo usa para '
                  'guardar su copia.',
      ),
      acciones: [
        BotonGrande(
          texto: bloqueado ? 'Abrir ajustes' : 'Continuar',
          onPressed: () => Navigator.pop(ctx, true),
        ),
        BotonGrandeSecundario(
          texto: 'Ahora no',
          onPressed: () => Navigator.pop(ctx, false),
        ),
      ],
    ),
  );
  if (seguir != true) return false;
  if (bloqueado) {
    await almacen.abrirAjustes();
    return false;
  }
  final concedido = await almacen.pedirPermiso() == PermisoAlmacen.concedido;
  if (concedido) unawaited(RespaldoAutomatico.ahora());
  return concedido;
}

/// Avisa cuando una copia no se pudo guardar: si falta el permiso, lo pide;
/// si es otra cosa (sin espacio, por ejemplo), lo dice. Una vez por sesión
/// como máximo y solo con la app a la vista y desbloqueada; después queda la
/// fila de Copia de seguridad.
void vigilarCopiaAutomatica(BuildContext context) {
  final resultado = RespaldoAutomatico.ultimoResultado;
  final cambios = Listenable.merge([resultado, sesionAbiertaNotifier]);
  void revisar() {
    final sinPermiso = resultado.value == ResultadoRespaldo.sinPermiso;
    if (!sinPermiso && resultado.value != ResultadoRespaldo.error) return;
    if (!sesionAbiertaNotifier.value) return;
    cambios.removeListener(revisar);
    if (!context.mounted) return;
    final almacen = RespaldoAutomatico.almacenActivo;
    if (sinPermiso && almacen is AlmacenAndroid) {
      unawaited(explicarYPedirPermiso(context, almacen));
    } else {
      mostrarAlerta(
        context,
        'No se pudo guardar la copia automática. Tus datos siguen en Valtiq, '
        'pero revisa que haya espacio libre.',
        duracion: const Duration(seconds: 8),
      );
    }
  }

  cambios.addListener(revisar);
  revisar();
}
