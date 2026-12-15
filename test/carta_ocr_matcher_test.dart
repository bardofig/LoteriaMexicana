import 'package:flutter_test/flutter_test.dart';
import 'package:loteria_mexicana/domain/carta_ocr_matcher.dart';

void main() {
  group('CartaOcrMatcher (OCR difuso offline)', () {
    test('reconoce nombres exactos con o sin acentos', () {
      expect(CartaOcrMatcher.buscarMejorCoincidencia('EL GALLO').numeroCarta, 1);
      expect(CartaOcrMatcher.buscarMejorCoincidencia('El Arbol').numeroCarta, 10);
      expect(CartaOcrMatcher.buscarMejorCoincidencia('LA SANDÍA').numeroCarta, 28);
      expect(CartaOcrMatcher.buscarMejorCoincidencia('El Corazon').numeroCarta, 27);
    });

    test('tolera errores tipográficos y sustituciones OCR comunes', () {
      expect(CartaOcrMatcher.buscarMejorCoincidencia('EL GAL10').numeroCarta, 1);
      expect(CartaOcrMatcher.buscarMejorCoincidencia('LA 5IRENA').numeroCarta, 6);
      expect(CartaOcrMatcher.buscarMejorCoincidencia('EL B0RRACH0').numeroCarta, 25);
      expect(CartaOcrMatcher.buscarMejorCoincidencia('14 LA MUERTE').numeroCarta, 14);
    });

    test('reconoce número solo cuando está en rango válido 1..54', () {
      final res = CartaOcrMatcher.buscarMejorCoincidencia('54');
      expect(res.numeroCarta, 54);
      expect(res.confianza, greaterThanOrEqualTo(0.7));
    });

    test('retorna null cuando el texto no corresponde a ninguna carta', () {
      final res = CartaOcrMatcher.buscarMejorCoincidencia('XYZQWERTY');
      expect(res.numeroCarta, isNull);
    });
  });
}
