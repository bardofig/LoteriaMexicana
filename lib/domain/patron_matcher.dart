import '../models/regla_premio_model.dart';
import '../models/tabla_loteria_model.dart';

/// Utilidades de alto rendimiento con bitmasks de 16 bits para evaluar
/// patrones ganadores sobre matrices 4x4 de Lotería Mexicana.
class PatronMatcher {
  static const int mascaraDiagonalPrincipal = (1 << 0) | (1 << 5) | (1 << 10) | (1 << 15);
  static const int mascaraDiagonalSecundaria = (1 << 3) | (1 << 6) | (1 << 9) | (1 << 12);

  /// Convierte una lista de índices de celda (0..15) en un bitmask de 16 bits.
  static int celdasAMascara(Iterable<int> celdas) {
    int mask = 0;
    for (final c in celdas) {
      if (c >= 0 && c < 16) {
        mask |= (1 << c);
      }
    }
    return mask;
  }

  /// Convierte un bitmask de 16 bits a la lista ordenada de índices de celda (0..15).
  static List<int> mascaraACeldas(int mask) {
    final celdas = <int>[];
    for (int i = 0; i < 16; i++) {
      if ((mask & (1 << i)) != 0) {
        celdas.add(i);
      }
    }
    return celdas;
  }

  /// Rota 90 grados en sentido horario los índices de una matriz 4x4.
  static List<int> rotar90(List<int> celdas) {
    return celdas.map((idx) {
      final r = idx ~/ 4;
      final c = idx % 4;
      final nr = c;
      final nc = 3 - r;
      return nr * 4 + nc;
    }).toList();
  }

  /// Genera todas las traslaciones válidas dentro de la cuadrícula 4x4
  /// sin recortar ni deformar la forma original.
  static List<int> generarTraslaciones(List<int> celdas) {
    if (celdas.isEmpty) return const [];
    int minR = 3, maxR = 0, minC = 3, maxC = 0;
    for (final idx in celdas) {
      final r = idx ~/ 4;
      final c = idx % 4;
      if (r < minR) minR = r;
      if (r > maxR) maxR = r;
      if (c < minC) minC = c;
      if (c > maxC) maxC = c;
    }

    final mascaras = <int>[];
    for (int dr = -minR; dr <= 3 - maxR; dr++) {
      for (int dc = -minC; dc <= 3 - maxC; dc++) {
        final desplazadas = celdas.map((idx) {
          final r = (idx ~/ 4) + dr;
          final c = (idx % 4) + dc;
          return r * 4 + c;
        });
        mascaras.add(celdasAMascara(desplazadas));
      }
    }
    return mascaras;
  }

  /// Genera el conjunto único de bitmasks válidos para una [ReglaPremioModel].
  static List<int> generarMascarasValidas(ReglaPremioModel regla) {
    final base = regla.celdasBase.where((c) => c >= 0 && c < 16).toSet().toList();
    if (base.isEmpty) return const [];

    final Set<int> unicas = {};

    final orientaciones = <List<int>>[base];
    if (regla.permiteRotaciones) {
      var actual = base;
      for (int i = 0; i < 3; i++) {
        actual = rotar90(actual);
        orientaciones.add(actual);
      }
    }

    for (final orientacion in orientaciones) {
      if (regla.permiteTraslaciones) {
        unicas.addAll(generarTraslaciones(orientacion));
      } else {
        unicas.add(celdasAMascara(orientacion));
      }
    }

    if (regla.incluirDiagonales) {
      unicas.add(mascaraDiagonalPrincipal);
      unicas.add(mascaraDiagonalSecundaria);
    }

    return unicas.toList();
  }

  /// Calcula el bitmask de casillas marcadas en [tabla] según [cartasCantadas].
  static int calcularMascaraMarcada(
    TablaLoteriaModel tabla,
    Set<int> cartasCantadas,
  ) {
    int mask = 0;
    final limite = tabla.casillas.length < 16 ? tabla.casillas.length : 16;
    for (int i = 0; i < limite; i++) {
      if (cartasCantadas.contains(tabla.casillas[i])) {
        mask |= (1 << i);
      }
    }
    return mask;
  }

  /// Evalúa si [tabla] cumple alguna de las orientaciones válidas de [regla].
  /// Retorna la lista de índices de celdas (0..15) que completan el patrón, o `null` si aún no gana.
  static List<int>? evaluarTablaParaRegla({
    required TablaLoteriaModel tabla,
    required ReglaPremioModel regla,
    required Set<int> cartasCantadas,
  }) {
    if (tabla.casillas.length != 16) return null;
    final mascaras = generarMascarasValidas(regla);
    if (mascaras.isEmpty) return null;

    final marcada = calcularMascaraMarcada(tabla, cartasCantadas);
    for (final objetivo in mascaras) {
      if ((marcada & objetivo) == objetivo) {
        return mascaraACeldas(objetivo);
      }
    }
    return null;
  }

  /// Calcula cuántas casillas le faltan a [tabla] para completar la orientación más cercana de [regla].
  static int contarFaltantesParaRegla({
    required TablaLoteriaModel tabla,
    required ReglaPremioModel regla,
    required Set<int> cartasCantadas,
  }) {
    if (tabla.casillas.length != 16) return 16;
    final mascaras = generarMascarasValidas(regla);
    if (mascaras.isEmpty) return 16;

    final marcada = calcularMascaraMarcada(tabla, cartasCantadas);
    int mejorFaltantes = 16;

    for (final objetivo in mascaras) {
      final pendientes = objetivo & ~marcada;
      int count = 0;
      for (int i = 0; i < 16; i++) {
        if ((pendientes & (1 << i)) != 0) count++;
      }
      if (count < mejorFaltantes) {
        mejorFaltantes = count;
      }
      if (mejorFaltantes == 0) break;
    }
    return mejorFaltantes;
  }
}
