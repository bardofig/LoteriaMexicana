import 'dart:math';

/// Servicio de barajeo criptográfico para Lotería Mexicana.
/// Utiliza el algoritmo Fisher-Yates (Knuth shuffle) con Random.secure()
/// para garantizar equidad estocástica, uniformidad probabilística y evitar
/// secuencias predecibles o cíclicas.
class BarajadorService {
  /// Genera una baraja mezclada con los índices 1 a 54.
  static List<int> barajar54Cartas() {
    final List<int> baraja = List<int>.generate(54, (i) => i + 1);
    final Random rng = Random.secure();

    // Fisher-Yates Shuffle
    for (int i = baraja.length - 1; i > 0; i--) {
      final int j = rng.nextInt(i + 1);
      final int temp = baraja[i];
      baraja[i] = baraja[j];
      baraja[j] = temp;
    }

    return baraja;
  }
}
