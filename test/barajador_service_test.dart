import 'package:flutter_test/flutter_test.dart';
import 'package:loteria_mexicana/services/barajador_service.dart';

void main() {
  group('BarajadorService (Fisher-Yates)', () {
    test('siempre genera exactamente 54 cartas únicas del 1 al 54', () {
      for (int iteracion = 0; iteracion < 200; iteracion++) {
        final baraja = BarajadorService.barajar54Cartas();
        expect(baraja.length, 54);
        final conjunto = baraja.toSet();
        expect(conjunto.length, 54);
        for (int n = 1; n <= 54; n++) {
          expect(conjunto.contains(n), isTrue);
        }
      }
    });

    test('produce órdenes aleatorios distintos entre barajados consecutivos', () {
      final muestras = List.generate(10, (_) => BarajadorService.barajar54Cartas().join(','));
      expect(muestras.toSet().length, greaterThan(1));
    });
  });
}
