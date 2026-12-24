import 'package:flutter/widgets.dart';

import '../../db/database.dart';
import '../../services/notification_service.dart';
import '../../utils/date_format.dart';
import '../../utils/notificaciones.dart';

/// Marca como pagada la [fecha] de un recordatorio y cuenta qué pasó, con
/// opción de deshacer. La usan la tarjeta y el botón de la notificación.
Future<void> marcarYaPague(
  BuildContext context,
  AppDatabase db,
  int id,
  DateTime fecha,
) async {
  final PagoMarcado? pago;
  try {
    pago = await NotificationService.marcarPagado(db, id, fecha);
  } catch (e) {
    debugPrint('marcarYaPague: $e');
    if (context.mounted) {
      mostrarAlerta(context, 'No se pudo marcar el recordatorio.');
    }
    return;
  }
  if (!context.mounted) return;
  if (pago == null) {
    mostrarInfo(context, 'Ese recordatorio ya no existe.');
    return;
  }

  final antes = pago.antes;
  final proxima = pago.proximaFecha;
  final sigue = proxima == null
      ? 'No te avisará más.'
      : 'Próxima fecha: ${formatFechaLegible(proxima)}.';
  if (pago.yaEstaba) {
    mostrarInfo(context, '"${antes.titulo}" ya estaba al día. $sigue');
    return;
  }

  // El recordatorio no mueve plata: sin esta nota, alguien podría creer que
  // la deuda ya bajó.
  final nota = switch (antes.referenciaTabla) {
    'deuda' => ' Registra el pago en Deudas.',
    'prestamo' => ' Registra el abono en Préstamos.',
    _ => '',
  };
  mostrarExito(
    context,
    '"${antes.titulo}" al día. $sigue$nota',
    duracion: const Duration(seconds: 8),
    alDeshacer: () => db.recordatoriosDao.updateRecordatorio(antes),
  );
}
