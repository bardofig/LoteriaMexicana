import '../models/jugador_model.dart';
import '../models/regla_premio_model.dart';
import '../models/tabla_loteria_model.dart';
import 'patron_matcher.dart';

/// Resultado individual cuando una tabla completa una regla de premio en la carta actual.
class HallazgoGanador {
  final ReglaPremioModel regla;
  final TablaLoteriaModel tabla;
  final JugadorModel socio;
  final List<int> celdasGanadoras;
  final int cartaCorteNumero;

  const HallazgoGanador({
    required this.regla,
    required this.tabla,
    required this.socio,
    required this.celdasGanadoras,
    required this.cartaCorteNumero,
  });
}

/// Resultado consolidado de evaluar una carta recién cantada contra todas las tablas activas.
class ResultadoEvaluacionCarta {
  final int cartaCorteNumero;
  final List<HallazgoGanador> hallazgos;

  const ResultadoEvaluacionCarta({
    required this.cartaCorteNumero,
    required this.hallazgos,
  });

  bool get huboGanadores => hallazgos.isNotEmpty;

  bool get finalizaPartida => hallazgos.any((h) => h.regla.finalizaPartida);

  /// Agrupa los hallazgos por ID de regla para detectar empates simultáneos con claridad.
  Map<String, List<HallazgoGanador>> get hallazgosPorRegla {
    final map = <String, List<HallazgoGanador>>{};
    for (final h in hallazgos) {
      map.putIfAbsent(h.regla.id, () => []).add(h);
    }
    return map;
  }
}

/// Motor puro y determinista de detección de ganadores en tiempo real.
/// Garantiza detección de empates simultáneos y prevención de doble cobro
/// para reglas ya ganadas previamente en la misma partida.
class EvaluadorGanadoresEngine {
  /// Evalúa todas las [tablasActivas] contra las [reglasActivas] que aún no
  /// estén incluidas en [reglasYaGanadasIds].
  static ResultadoEvaluacionCarta evaluarCarta({
    required int cartaCorteNumero,
    required Set<int> cartasCantadas,
    required List<ReglaPremioModel> reglasActivas,
    required List<TablaLoteriaModel> tablasActivas,
    required Map<String, JugadorModel> sociosPorId,
    required Set<String> reglasYaGanadasIds,
  }) {
    final reglasPendientes = reglasActivas
        .where((r) => r.activa && !reglasYaGanadasIds.contains(r.id))
        .toList()
      ..sort((a, b) => a.ordenPrioridad.compareTo(b.ordenPrioridad));

    if (reglasPendientes.isEmpty || tablasActivas.isEmpty) {
      return ResultadoEvaluacionCarta(
        cartaCorteNumero: cartaCorteNumero,
        hallazgos: const [],
      );
    }

    final tablasEvaluables =
        tablasActivas.where((t) => t.activaEnSesion && t.casillas.length == 16).toList();

    final hallazgos = <HallazgoGanador>[];

    for (final regla in reglasPendientes) {
      for (final tabla in tablasEvaluables) {
        final socio = sociosPorId[tabla.socioId];
        if (socio == null || !socio.activo) continue;

        final celdas = PatronMatcher.evaluarTablaParaRegla(
          tabla: tabla,
          regla: regla,
          cartasCantadas: cartasCantadas,
        );

        if (celdas != null) {
          hallazgos.add(
            HallazgoGanador(
              regla: regla,
              tabla: tabla,
              socio: socio,
              celdasGanadoras: celdas,
              cartaCorteNumero: cartaCorteNumero,
            ),
          );
        }
      }
    }

    return ResultadoEvaluacionCarta(
      cartaCorteNumero: cartaCorteNumero,
      hallazgos: hallazgos,
    );
  }
}
