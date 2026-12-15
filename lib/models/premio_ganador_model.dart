/// Modelo autorizado para registrar ganadores de premios en cada partida.
class PremioGanadorModel {
  final String id;
  final String partidaId;
  final String jornadaId;
  final String tipoPremio; // 'centro', 'cuatro_esquinas', 'chorro', 'loteria'
  final String jugadorId;
  final String nombreJugador;
  final int cartaCorteNumero; // Número de carta en la que cantó
  final String cartaCorteNombre;
  final DateTime fechaHora;
  final double? montoPremio;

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
  });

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
    };
  }

  factory PremioGanadorModel.fromMap(Map<String, dynamic> map) {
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
    );
  }
}
