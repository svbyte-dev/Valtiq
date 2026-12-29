import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../db/database.dart';
import '../../services/backup_service.dart';
import '../../services/respaldo_automatico.dart';
import '../../theme/theme.dart';
import '../../utils/date_format.dart';
import '../../utils/notificaciones.dart';
import '../../utils/selector_hora.dart';
import 'dialogo_grande.dart';
import 'respaldo_screen.dart';

/// Con la app vacía (recién instalada, reinstalada o tras "Borrar datos") y
/// copias automáticas de antes, ofrece traerlas de vuelta hasta que la
/// persona responda. Si la app se cierra antes, vuelve a preguntar.
/// "Borrar datos" también borra la marca de que ya respondió, así que el
/// aviso vuelve justo cuando hace falta.
Future<void> ofrecerRecuperarRespaldo(
  BuildContext context,
  AppDatabase db,
) async {
  await RespaldoAutomatico.listo;
  final almacen = RespaldoAutomatico.almacenActivo;
  if (almacen == null || !context.mounted) return;
  await ofrecerRecuperarDesde(context, db, almacen);
}

/// [ofrecerRecuperarRespaldo] con las copias de [almacen].
Future<void> ofrecerRecuperarDesde(
  BuildContext context,
  AppDatabase db,
  AlmacenRespaldos almacen,
) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(RespaldoAutomatico.kRecuperarOfrecido) ?? false) return;
  if (await RespaldoAutomatico.baseTieneDatos(db)) {
    await prefs.setBool(RespaldoAutomatico.kRecuperarOfrecido, true);
    return;
  }
  if (!await almacen.puedeHaberCopias()) return;

  final android = almacen is AlmacenAndroid ? almacen : null;
  // Si el usuario cancela la pantalla de Android, vuelve al aviso: ahí
  // puede intentarlo otra vez o empezar de cero.
  var acceso = AccesoCarpeta.cancelado;
  while (true) {
    final pista = android == null ? null : await _pista(android, acceso);
    if (!context.mounted) return;
    final recuperar = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AvisoRecuperar(pista: pista),
    );
    // Null: cerró la pregunta con Atrás, sin responder.
    if (recuperar == null) return;
    if (!recuperar) {
      await prefs.setBool(RespaldoAutomatico.kRecuperarOfrecido, true);
      return;
    }
    if (android == null) break;
    acceso = await _darAcceso(android);
    if (acceso == AccesoCarpeta.concedido) break;
  }
  if (!context.mounted) return;
  if (await _recuperarAutomatico(context, db, almacen)) {
    await prefs.setBool(RespaldoAutomatico.kRecuperarOfrecido, true);
  }
}

/// Qué va a mostrar Android al tocar "Recuperar mis datos", para que la
/// persona sepa qué tocar. [anterior] es cómo terminó el último intento.
Future<String?> _pista(AlmacenAndroid android, AccesoCarpeta anterior) async {
  if (anterior == AccesoCarpeta.otraCarpeta) {
    return 'Elegiste otra carpeta. Android abrirá la de las copias '
        '(${android.ubicacion}): toca «Usar esta carpeta» sin cambiarla y '
        'después «Permitir».';
  }
  if (await android.necesitaCarpeta()) {
    return 'Android te mostrará la carpeta Valtiq. Toca «Usar esta carpeta» '
        'y después «Permitir».';
  }
  return switch (await android.permiso()) {
    PermisoAlmacen.concedido => null,
    PermisoAlmacen.pedir =>
      'Android te preguntará si Valtiq puede acceder a tus archivos. Toca '
          '«Permitir».',
    PermisoAlmacen.bloqueado =>
      'Se abrirán los ajustes de Valtiq. Entra a «Permisos», activa '
          '«Almacenamiento» y vuelve aquí.',
  };
}

Future<AccesoCarpeta> _darAcceso(AlmacenAndroid android) async {
  if (await android.necesitaCarpeta()) return android.pedirCarpeta();
  var permiso = await android.permiso();
  if (permiso == PermisoAlmacen.bloqueado) {
    await android.abrirAjustes();
  } else if (permiso == PermisoAlmacen.pedir) {
    permiso = await android.pedirPermiso();
  }
  return permiso == PermisoAlmacen.concedido
      ? AccesoCarpeta.concedido
      : AccesoCarpeta.cancelado;
}

/// Falso si falló: la próxima vez que se abra la app se vuelve a ofrecer.
Future<bool> _recuperarAutomatico(
  BuildContext context,
  AppDatabase db,
  AlmacenRespaldos almacen,
) async {
  final cerrar = _mostrarEspera(context);
  Map<String, dynamic>? respaldo;
  var fallo = false;
  try {
    respaldo = (await RespaldoAutomatico.copiaMasReciente(almacen))?.respaldo;
    if (respaldo != null) await BackupService(db).importarDatos(respaldo);
  } catch (_) {
    fallo = true;
  }
  cerrar();
  if (!context.mounted) return false;
  if (fallo) {
    mostrarAlerta(context, 'No se pudieron recuperar tus datos.');
    return false;
  }
  if (respaldo == null) return _ofrecerArchivo(context, db);
  await _mostrarRecuperados(context, respaldo);
  return true;
}

/// Sin copias en la carpeta: queda elegir un archivo guardado en otro lado.
/// Falso si el archivo elegido no sirvió.
Future<bool> _ofrecerArchivo(BuildContext context, AppDatabase db) async {
  final elegir = await showDialog<bool>(
    context: context,
    builder: (ctx) => DialogoGrande(
      icono: Icons.search_off_rounded,
      titulo: 'No encontramos tu copia',
      texto:
          'En esa carpeta no hay copias de Valtiq. Si guardaste un archivo '
          'de Valtiq en otro lugar, puedes elegirlo.',
      acciones: [
        BotonGrande(
          icono: Icons.folder_open_rounded,
          texto: 'Elegir archivo',
          onPressed: () => Navigator.pop(ctx, true),
        ),
        BotonGrandeSecundario(
          texto: 'Empezar de cero',
          onPressed: () => Navigator.pop(ctx, false),
        ),
      ],
    ),
  );
  if (elegir != true) return true;
  try {
    final json = await elegirArchivoDeRespaldo();
    if (json == null) return true;
    if (!context.mounted) return false;
    final cerrar = _mostrarEspera(context);
    try {
      await BackupService(db).importarDatos(json);
    } finally {
      cerrar();
    }
    if (context.mounted) await _mostrarRecuperados(context, json);
    return true;
  } on FormatException catch (_) {
    if (context.mounted) {
      mostrarAlerta(context, 'El archivo no es un respaldo válido de Valtiq.');
    }
  } catch (_) {
    if (context.mounted) {
      mostrarAlerta(context, 'No se pudieron recuperar tus datos.');
    }
  }
  return false;
}

/// Muestra "Recuperando tus datos…" y devuelve cómo cerrarlo.
VoidCallback _mostrarEspera(BuildContext context) {
  final navegador = Navigator.of(context, rootNavigator: true);
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(canPop: false, child: _Esperando()),
    ),
  );
  return () => navegador.pop();
}

Future<void> _mostrarRecuperados(
  BuildContext context,
  Map<String, dynamic> respaldo,
) => showDialog<void>(
  context: context,
  builder: (ctx) => DialogoGrande(
    icono: Icons.check_rounded,
    colorIcono: ctx.colores.positivo,
    titulo: '¡Listo! Recuperamos tus datos',
    texto: _descripcionCopia(respaldo),
    extra: _ResumenCopia(respaldo: respaldo),
    acciones: [
      BotonGrande(texto: 'Entendido', onPressed: () => Navigator.pop(ctx)),
    ],
  ),
);

String _descripcionCopia(Map<String, dynamic> respaldo) {
  final fecha = DateTime.tryParse('${respaldo['exportadoEn']}');
  if (fecha == null) return 'Ya están otra vez en Valtiq.';
  return 'Ya están otra vez en Valtiq, tal como estaban el '
      '${fecha.day} de ${formatMesAnio(fecha)} a las '
      // La hora ya termina en punto ("p. m.").
      '${formatHora12(fecha.hour, fecha.minute)}';
}

class _AvisoRecuperar extends StatelessWidget {
  const _AvisoRecuperar({this.pista});

  final String? pista;

  @override
  Widget build(BuildContext context) {
    final pista = this.pista;
    return DialogoGrande(
      icono: Icons.settings_backup_restore_rounded,
      titulo: '¿Ya usabas Valtiq?',
      texto:
          'Valtiq guarda sola una copia de tus datos en este dispositivo. '
          'Si ya la usabas aquí, podemos traer tus datos de vuelta.',
      extra: pista == null ? null : PistaDialogo(texto: pista),
      acciones: [
        BotonGrande(
          icono: Icons.restore_rounded,
          texto: 'Recuperar mis datos',
          onPressed: () => Navigator.pop(context, true),
        ),
        BotonGrandeSecundario(
          texto: 'Empezar de cero',
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    );
  }
}

/// Cuántas cosas trae la copia, solo las que tienen algo.
class _ResumenCopia extends StatelessWidget {
  const _ResumenCopia({required this.respaldo});

  final Map<String, dynamic> respaldo;

  int _cuantos(List<String> tablas) {
    final datos = respaldo['datos'] as Map;
    return tablas.fold(0, (n, t) => n + ((datos[t] as List?)?.length ?? 0));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final lineas = [
      for (final (tablas, uno, varios) in const [
        (['deudas'], 'deuda', 'deudas'),
        (['prestamos'], 'préstamo', 'préstamos'),
        (['pagosDeuda', 'pagosRecibidos'], 'pago', 'pagos'),
        (['ingresos'], 'ingreso', 'ingresos'),
        (['gastosFijos', 'gastosVariables'], 'gasto', 'gastos'),
        (['recordatorios'], 'recordatorio', 'recordatorios'),
        (['presupuestosCategorias'], 'presupuesto', 'presupuestos'),
      ])
        if (_cuantos(tablas) case final n when n > 0)
          '${_conPuntos(n)} ${n == 1 ? uno : varios}',
    ];
    if (lineas.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: c.positivo.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final linea in lineas)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, size: 20, color: c.positivo),
                  const SizedBox(width: 10),
                  Text(linea, style: TextStyle(fontSize: 16, color: c.texto)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String _conPuntos(int n) =>
    n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');

class _Esperando extends StatelessWidget {
  const _Esperando();

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(
              'Recuperando tus datos…',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, color: c.texto),
            ),
          ],
        ),
      ),
    );
  }
}
