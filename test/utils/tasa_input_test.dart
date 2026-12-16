import 'package:flutter_test/flutter_test.dart';
import 'package:valtiq/utils/tasa_input.dart';

void main() {
  test('conserva todos los decimales, con coma', () {
    expect(tasaParaCampo(1.875), '1,875');
    expect(tasaParaCampo(0.001), '0,001');
    expect(tasaParaCampo(0.0000001), '0,0000001');
    for (final t in [1.875, 0.001, 26.8, 33.33, 0.0000001, 2.0]) {
      expect(parseTasa(tasaParaCampo(t)), t);
    }
  });

  test('no acepta notación científica', () {
    expect(parseTasa('1e2'), 0);
    expect(validarTasa('1e2'), isNotNull);
    expect(validarTasa('NaN'), isNotNull);
    expect(validarTasa('Infinity'), isNotNull);
    expect(validarTasa('1,5'), isNull);
  });

  test('tasas muy pequeñas no se pierden', () {
    for (final t in [1e-13, 1.5e-9, 2.5e-7]) {
      final texto = tasaParaCampo(t);
      expect(texto, isNot(contains('e')));
      expect(parseTasa(texto), t);
    }
  });
}
