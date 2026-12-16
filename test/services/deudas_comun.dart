import 'package:valtiq/db/database.dart';
import 'package:valtiq/services/deudas_calculos.dart';
import 'package:valtiq/services/interes_calculator.dart';

/// Deuda de prueba. Sin [tipoInteres], es mensual si hay tasa y si no, ninguno.
Deuda deudaPrueba({
  int id = 1,
  String? nombre,
  int monto = 1000000,
  double tasa = 0,
  String? tipoInteres,
  String modalidad = 'simple',
  String amortizacion = 'saldo_original',
  required DateTime inicio,
  DateTime? limite,
  int? cuota,
  int? diaPago,
  String estado = 'activa',
  DateTime? fechaPagoReal,
}) => Deuda(
  id: id,
  acreedorNombre: nombre ?? 'D$id',
  descripcion: '',
  tipo: 'otro',
  diaPago: diaPago,
  montoOriginal: monto,
  tasaInteres: tasa,
  tipoInteres: tipoInteres ?? (tasa > 0 ? 'mensual' : 'ninguno'),
  modalidadCalculo: modalidad,
  tipoAmortizacion: amortizacion,
  fechaPrestamo: inicio,
  fechaLimite: limite,
  cuotaMensual: cuota,
  notas: '',
  estado: estado,
  fechaPagoReal: fechaPagoReal,
  creadoEn: DateTime(2026),
  actualizadoEn: DateTime(2026),
);

AbonoInteres abonoPrueba(int anio, int mes, int dia, int monto) =>
    AbonoInteres(fecha: DateTime.utc(anio, mes, dia), monto: monto);

/// Una deuda vencida o con fecha muy cerca terminó antes en [p] que en [a]:
/// esa prioridad puede costar algo de interés o alargar el plan, a propósito.
bool urgenteAntes(PlanPago p, PlanPago a) {
  for (final x in p.orden) {
    final l = x.mesLimite;
    if (l == null || l > 3) continue;
    final y = a.orden.firstWhere(
      (o) => o.resumen.deuda.id == x.resumen.deuda.id,
    );
    if (x.meses != null && (y.meses == null || x.meses! < y.meses!)) {
      return true;
    }
  }
  return false;
}

/// Resúmenes sin abonos de [ds], calculados a [hoy].
List<ResumenDeuda> resumenes(DateTime hoy, List<Deuda> ds) => [
  for (final d in ds) ResumenDeuda.calcular(d, const [], hoy: hoy),
];
