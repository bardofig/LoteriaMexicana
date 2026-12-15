import 'dart:convert';

/// Modelo autorizado para registrar ganadores de premios en cada partida.
class PremioGanadorModel {
  final String id;
  final String partidaId;
  final String jornadaId;
  final String tipoPremio; // 'centro', 'cuatro_esquinas', 'siete', 'chorro', 'loteria' o código de regla
  final String jugadorId;
  final String nombreJugador;
  final int cartaCorteNumero; // Número de carta en la que cantó
  final String cartaCorteNombre;
  final DateTime fechaHora;
  final double? montoPremio;
  final String? reglaPremioId;
  final String? nombrePremioMostrado;
  final String? tablaId;
  final int? numeroTabla;
  final List<int>? casillasGanadoras;

  const PremioGanadorModel({
    required this.id,
    required this.partidaId,
    required this.jornadaId,
    required this.tipoPremio,
    required this.jugadorId,
    required this.nombreJugador,
    required this.cartaCorteNumero,
    required this.cartaCorteNombre,
    required this.fechaHora,
    this.montoPremio,
    this.reglaPremioId,
    this.nombrePremioMostrado,
    this.tablaId,
    this.numeroTabla,
    this.casillasGanadoras,
  });

  String get tituloPremio {
    if (nombrePremioMostrado != null && nombrePremioMostrado!.trim().isNotEmpty) {
      return nombrePremioMostrado!.trim();
    }
    switch (tipoPremio.toLowerCase()) {
      case 'centro':
        return 'Centro';
      case 'cuatro_esquinas':
        return 'Cuatro Esquinas';
      case 'siete':
        return 'Siete';
      case 'chorro':
        return 'Chorro';
      case 'cruz':
        return 'Cruz';
      case 'marco':
        return 'Marco / Orilla';
      case 'loteria':
        return 'Lotería';
      default:
        return tipoPremio;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'partidaId': partidaId,
      'jornadaId': jornadaId,
      'tipoPremio': tipoPremio,
      'jugadorId': jugadorId,
      'nombreJugador': nombreJugador,
      'cartaCorteNumero': cartaCorteNumero,
      'cartaCorteNombre': cartaCorteNombre,
      'fechaHora': fechaHora.toIso8601String(),
      'montoPremio': montoPremio,
      'reglaPremioId': reglaPremioId,
      'nombrePremioMostrado': nombrePremioMostrado,
      'tablaId': tablaId,
      'numeroTabla': numeroTabla,
      'casillasGanadoras':
          casillasGanadoras != null ? jsonEncode(casillasGanadoras) : null,
    };
  }

  factory PremioGanadorModel.fromMap(Map<String, dynamic> map) {
    List<int>? parseCasillas(dynamic raw) {
      if (raw == null) return null;
      if (raw is List) return raw.map((e) => (e as num).toInt()).toList();
      try {
        final decoded = jsonDecode(raw as String);
        if (decoded is List) {
          return decoded.map((e) => (e as num).toInt()).toList();
        }
      } catch (_) {}
      return null;
    }

    return PremioGanadorModel(
      id: map['id'] as String,
      partidaId: map['partidaId'] as String,
      jornadaId: map['jornadaId'] as String,
      tipoPremio: map['tipoPremio'] as String,
      jugadorId: map['jugadorId'] as String,
      nombreJugador: map['nombreJugador'] as String,
      cartaCorteNumero: map['cartaCorteNumero'] as int,
      cartaCorteNombre: map['cartaCorteNombre'] as String,
      fechaHora: DateTime.parse(map['fechaHora'] as String),
      montoPremio: map['montoPremio'] != null ? (map['montoPremio'] as num).toDouble() : null,
      reglaPremioId: map['reglaPremioId'] as String?,
      nombrePremioMostrado: map['nombrePremioMostrado'] as String?,
      tablaId: map['tablaId'] as String?,
      numeroTabla: map['numeroTabla'] as int?,
      casillasGanadoras: parseCasillas(map['casillasGanadoras']),
    );
  }

  PremioGanadorModel copyWith({
    String? id,
    String? partidaId,
    String? jornadaId,
    String? tipoPremio,
    String? jugadorId,
    String? nombreJugador,
    int? cartaCorteNumero,
    String? cartaCorteNombre,
    DateTime? fechaHora,
    double? montoPremio,
    String? reglaPremioId,
    String? nombrePremioMostrado,
    String? tablaId,
    int? numeroTabla,
    List<int>? casillasGanadoras,
  }) {
    return PremioGanadorModel(
      id: id ?? this.id,
      partidaId: partidaId ?? this.partidaId,
      jornadaId: jornadaId ?? this.jornadaId,
      tipoPremio: tipoPremio ?? this.tipoPremio,
      jugadorId: jugadorId ?? this.jugadorId,
      nombreJugador: nombreJugador ?? this.nombreJugador,
      cartaCorteNumero: cartaCorteNumero ?? this.cartaCorteNumero,
      cartaCorteNombre: cartaCorteNombre ?? this.cartaCorteNombre,
      fechaHora: fechaHora ?? this.fechaHora,
      montoPremio: montoPremio ?? this.montoPremio,
      reglaPremioId: reglaPremioId ?? this.reglaPremioId,
      nombrePremioMostrado: nombrePremioMostrado ?? this.nombrePremioMostrado,
      tablaId: tablaId ?? this.tablaId,
      numeroTabla: numeroTabla ?? this.numeroTabla,
      casillasGanadoras: casillasGanadoras ?? this.casillasGanadoras,
    );
  }
}
