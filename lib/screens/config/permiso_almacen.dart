import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/respaldo_automatico.dart';
import 'dialogo_grande.dart';

/// Android 6 a 9: explica para qué es el permiso de almacenamiento y solo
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

/// Pide el permiso cuando una copia no se pudo guardar por falta de él, es
/// decir, cuando ya hay datos que guardar. Una vez por sesión como máximo;
/// después queda la fila de Copia de seguridad.
void vigilarPermisoAlmacen(BuildContext context) {
  final almacen = RespaldoAutomatico.almacenActivo;
  if (almacen is! AlmacenAndroid) return;
  final resultado = RespaldoAutomatico.ultimoResultado;
  void revisar() {
    if (resultado.value != ResultadoRespaldo.sinPermiso) return;
    resultado.removeListener(revisar);
    if (context.mounted) unawaited(explicarYPedirPermiso(context, almacen));
  }

  resultado.addListener(revisar);
  revisar();
}
