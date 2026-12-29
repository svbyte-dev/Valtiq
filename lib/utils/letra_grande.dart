import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Un texto que se estira y un dato al final (monto, etiqueta).
///
/// Con letra grande, el dato se encoge al pasar de la mitad del ancho: así
/// el texto nunca se queda sin lugar.
class FilaConDato extends StatelessWidget {
  const FilaConDato({
    super.key,
    required this.texto,
    required this.dato,
    this.separacion = 8,
    this.alineacion = CrossAxisAlignment.center,
  });

  final Widget texto;
  final Widget dato;
  final double separacion;
  final CrossAxisAlignment alineacion;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, espacio) => Row(
      crossAxisAlignment: alineacion,
      children: [
        Expanded(child: texto),
        SizedBox(width: separacion),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: espacio.maxWidth / 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: dato,
          ),
        ),
      ],
    ),
  );
}

/// [alto] de una tarjeta de alto fijo, más [extra] por cada 100 % que el
/// usuario agrande la letra del sistema.
double altoConLetra(
  BuildContext context,
  double alto, {
  required double extra,
}) {
  final escala = MediaQuery.textScalerOf(context).scale(16) / 16;
  return alto + extra * math.max(0, escala - 1);
}
