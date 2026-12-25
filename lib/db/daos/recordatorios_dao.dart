import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'recordatorios_dao.g.dart';

@DriftAccessor(tables: [Recordatorios])
class RecordatoriosDao extends DatabaseAccessor<AppDatabase>
    with _$RecordatoriosDaoMixin {
  RecordatoriosDao(super.db);

  Future<List<Recordatorio>> getAllRecordatorios() {
    return (select(
      recordatorios,
    )..orderBy([(t) => OrderingTerm.asc(t.fechaAlerta)])).get();
  }

  Future<List<Recordatorio>> getRecordatoriosActivos() {
    return (select(recordatorios)..where((t) => t.activo.equals(true))).get();
  }

  Future<Recordatorio?> getRecordatorioById(int id) {
    return (select(
      recordatorios,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<Recordatorio>> getRecordatoriosPorReferencia(
    String tabla,
    int refId,
  ) {
    return (select(recordatorios)..where(
          (t) => t.referenciaTabla.equals(tabla) & t.referenciaId.equals(refId),
        ))
        .get();
  }

  Future<int> insertRecordatorio(RecordatoriosCompanion rec) {
    return into(recordatorios).insert(rec);
  }

  Future<bool> updateRecordatorio(Recordatorio rec) {
    return update(recordatorios).replace(rec);
  }

  Future<int> deleteRecordatorio(int id) {
    return (delete(recordatorios)..where((t) => t.id.equals(id))).go();
  }

  Future<bool> desactivarRecordatorio(int id) async {
    final count = await (update(recordatorios)..where((t) => t.id.equals(id)))
        .write(const RecordatoriosCompanion(activo: Value(false)));
    return count > 0;
  }

  Future<bool> activarRecordatorio(int id) async {
    final count = await (update(recordatorios)..where((t) => t.id.equals(id)))
        .write(const RecordatoriosCompanion(activo: Value(true)));
    return count > 0;
  }

  /// Solo marca si el recordatorio sigue en la fecha [fechaAlerta] que se
  /// avisó: si mientras tanto pasó al mes siguiente ("Ya pagué"), la marca
  /// callaría por error el aviso de ese mes.
  Future<int> marcarNotificado(int id, DateTime fechaAlerta, DateTime cuando) =>
      (update(recordatorios)
            ..where((t) => t.id.equals(id) & t.fechaAlerta.equals(fechaAlerta)))
          .write(RecordatoriosCompanion(ultimaNotificacion: Value(cuando)));

  /// Misma condición que [marcarNotificado].
  Future<int> marcarEnvioCorreo(
    int id,
    DateTime fechaAlerta,
    DateTime cuando,
  ) =>
      (update(recordatorios)
            ..where((t) => t.id.equals(id) & t.fechaAlerta.equals(fechaAlerta)))
          .write(RecordatoriosCompanion(ultimoEnvioCorreo: Value(cuando)));

  Future<int> resetearDeduplicacion(int id) =>
      (update(recordatorios)..where((t) => t.id.equals(id))).write(
        const RecordatoriosCompanion(
          ultimaNotificacion: Value(null),
          ultimoEnvioCorreo: Value(null),
        ),
      );

  /// [avisado]: cuándo se avisó de [nuevaFecha], si ya se avisó.
  Future<int> reprogramarMensual(
    int id,
    DateTime nuevaFecha, {
    DateTime? avisado,
  }) => (update(recordatorios)..where((t) => t.id.equals(id))).write(
    RecordatoriosCompanion(
      fechaAlerta: Value(nuevaFecha),
      ultimaNotificacion: Value(avisado),
      ultimoEnvioCorreo: const Value(null),
    ),
  );

  Future<int> desactivarRecordatoriosPorReferencia(String tabla, int refId) {
    return (update(recordatorios)..where(
          (r) =>
              r.referenciaTabla.equals(tabla) &
              r.referenciaId.equals(refId) &
              r.activo.equals(true),
        ))
        .write(const RecordatoriosCompanion(activo: Value(false)));
  }

  Future<int> reactivarRecordatoriosPorReferencia(String tabla, int refId) {
    return (update(recordatorios)..where(
          (r) =>
              r.referenciaTabla.equals(tabla) &
              r.referenciaId.equals(refId) &
              r.activo.equals(false),
        ))
        .write(
          const RecordatoriosCompanion(
            activo: Value(true),
            ultimaNotificacion: Value(null),
            ultimoEnvioCorreo: Value(null),
          ),
        );
  }

  Future<int> eliminarRecordatoriosInactivos() {
    return (delete(recordatorios)..where((r) => r.activo.equals(false))).go();
  }
}
