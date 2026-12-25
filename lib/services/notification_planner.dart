import '../db/database.dart';
import '../utils/fecha_civil.dart';

/// Un aviso que hay que dejarle programado al sistema operativo: sonará en
/// [cuando] aunque Valtiq esté cerrado.
class AvisoPlaneado {
  const AvisoPlaneado({
    required this.recordatorioId,
    required this.fecha,
    required this.cuando,
    required this.titulo,
    required this.cuerpo,
  });

  final int recordatorioId;

  /// Fecha (civil) del pago sobre el que avisa, no la del aviso.
  final DateTime fecha;

  /// Fecha y hora LOCAL del dispositivo (la hora que el usuario eligió).
  final DateTime cuando;
  final String titulo;
  final String cuerpo;
}

/// Decide QUÉ avisos programar y PARA CUÁNDO, sin tocar el sistema operativo
/// ni la base de datos — por eso se puede probar con tests normales.
/// `NotificationService.replanificar` toma esta lista y se la entrega a
/// Android.
///
/// Sigue las mismas reglas que la revisión al abrir la app
/// (`NotificationService.revisarRecordatorios`):
/// - Un recordatorio avisa desde `diasAnticipacion` días antes de su fecha
///   hasta [diasGracia] días después.
/// - `frecuenciaAviso == 'unica'`: un solo aviso por fecha. `'diaria'`: uno
///   cada día de esa ventana.
/// - `repetir`: la fecha se repite cada mes (mismo día, o el último del mes
///   si no existe).
/// - Siempre a la hora elegida (`horaAviso:minutoAviso`).
abstract class NotificationPlanner {
  /// Días después de la fecha en los que todavía se avisa ("vencido hace…").
  static const diasGracia = 7;

  /// Hasta cuántos días hacia adelante se deja programado. Cada vez que se
  /// abre la app se vuelve a planear, así que solo hace falta cubrir el
  /// tiempo que alguien podría pasar SIN abrirla.
  static const horizonteDias = 45;

  /// Tope de avisos programados a la vez (Android limita las alarmas por
  /// app; se conservan los más cercanos).
  static const maxAvisos = 60;

  /// Primer día en que se avisa de [fecha]. En los que se repiten, el aviso
  /// de un mes espera a que termine la gracia del [anterior]: así cada aviso
  /// es de una sola fecha, por muchos días de anticipación que tenga.
  static DateTime inicioVentana(
    DateTime fecha,
    int diasAnticipacion, {
    DateTime? anterior,
  }) {
    final inicio = fecha.subtract(Duration(days: diasAnticipacion));
    if (anterior == null) return inicio;
    final finGracia = anterior.add(const Duration(days: diasGracia));
    return inicio.isAfter(finGracia)
        ? inicio
        : finGracia.add(const Duration(days: 1));
  }

  /// Si el [ultimoAviso] ya fue de la fecha cuya ventana empieza en [inicio].
  static bool fueDeLaVentana(DateTime? ultimoAviso, DateTime inicio) =>
      ultimoAviso != null &&
      !normalizarFechaCivil(ultimoAviso.toLocal()).isBefore(inicio);

  static List<AvisoPlaneado> planear({
    required List<Recordatorio> recordatorios,
    required DateTime ahora,
    required String Function(Recordatorio r, int diasFaltantes) cuerpo,
  }) {
    final hoy = normalizarFechaCivil(ahora);
    final limite = hoy.add(const Duration(days: horizonteDias));
    final avisos = <AvisoPlaneado>[];

    for (final r in recordatorios) {
      if (!r.activo) continue;
      // Los de solo correo no generan aviso del sistema.
      if (r.tipoNotificacion != 'sistema' && r.tipoNotificacion != 'ambos') {
        continue;
      }
      final fechaBase = fechaCivilGuardada(r.fechaAlerta);
      final ultimaNotificacion = r.ultimaNotificacion;
      DateTime? anterior;

      // ciclo 0 = la fecha guardada; ciclo k = k meses después (solo si
      // el recordatorio se repite).
      for (var ciclo = 0; ciclo < 240; ciclo++) {
        if (ciclo > 0 && !r.repetir) break;
        final fecha = ciclo == 0
            ? fechaBase
            : sumarMesesConDia(
                fechaBase,
                ciclo,
                r.diaOriginal ?? fechaBase.day,
              );
        final inicio = inicioVentana(
          fecha,
          r.diasAnticipacion,
          anterior: anterior,
        );
        final finVentana = fecha.add(const Duration(days: diasGracia));
        anterior = fecha;
        if (inicio.isAfter(limite)) break;
        if (finVentana.isBefore(hoy)) continue;

        // Un recordatorio de aviso único ya avisado no vuelve a sonar para
        // ESA fecha; para las de los meses siguientes, sí.
        final avisado = ciclo == 0
            ? ultimaNotificacion != null
            : fueDeLaVentana(ultimaNotificacion, inicio);
        final unica = r.frecuenciaAviso == 'unica';
        if (unica && avisado) continue;

        var dia = inicio.isBefore(hoy) ? hoy : inicio;
        for (
          ;
          !dia.isAfter(finVentana) && !dia.isAfter(limite);
          dia = dia.add(const Duration(days: 1))
        ) {
          final cuando = DateTime(
            dia.year,
            dia.month,
            dia.day,
            r.horaAviso,
            r.minutoAviso,
          );
          // Solo momentos que todavía no han pasado: lo de hoy ya vencido
          // lo atiende la revisión inmediata al abrir la app.
          if (!cuando.isAfter(ahora)) continue;
          if (avisado && _mismoDiaLocal(ultimaNotificacion!, cuando)) {
            continue;
          }
          avisos.add(
            AvisoPlaneado(
              recordatorioId: r.id,
              fecha: fecha,
              cuando: cuando,
              titulo: r.titulo,
              cuerpo: cuerpo(r, fecha.difference(dia).inDays),
            ),
          );
          if (unica) break;
        }
      }
    }

    avisos.sort((a, b) => a.cuando.compareTo(b.cuando));
    return avisos.length > maxAvisos ? avisos.sublist(0, maxAvisos) : avisos;
  }

  static bool _mismoDiaLocal(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }
}
