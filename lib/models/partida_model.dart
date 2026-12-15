import 'dart:convert';

/// Modelo autorizado para una partida individual de Lotería.
class PartidaModel {
  final String id;
  final String jornadaId;
  final int numeroPartida; // Partida 1, 2, 3...
  final DateTime fechaInicio;
  final DateTime? fechaFin;
  final double velocidadSegundos;
  final String estado; // 'en_progreso', 'pausada', 'finalizada', 'cancelada'
  final List<int> cartasBarajadas; // Índices 1..54 en el orden sorteado
  final List<int> cartasCantadas;  // Índices 1..54 que ya salieron
  final int cartaActualIndex;

  const PartidaModel({
    required this.id,
    required this.jornadaId,
    required this.numeroPartida,
    required this.fechaInicio,
    this.fechaFin,
    required this.velocidadSegundos,
    required this.estado,
    required this.cartasBarajadas,
    required this.cartasCantadas,
    required this.cartaActualIndex,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'jornadaId': jornadaId,
      'numeroPartida': numeroPartida,
      'fechaInicio': fechaInicio.toIso8601String(),
      'fechaFin': fechaFin?.toIso8601String(),
      'velocidadSegundos': velocidadSegundos,
      'estado': estado,
      'cartasBarajadas': jsonEncode(cartasBarajadas),
      'cartasCantadas': jsonEncode(cartasCantadas),
      'cartaActualIndex': cartaActualIndex,
    };
  }

  factory PartidaModel.fromMap(Map<String, dynamic> map) {
    List<int> parseIntList(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) return raw.map((e) => (e as num).toInt()).toList();
      try {
        final decoded = jsonDecode(raw as String);
        if (decoded is List) return decoded.map((e) => (e as num).toInt()).toList();
      } catch (_) {}
      return [];
    }

    return PartidaModel(
      id: map['id'] as String,
      jornadaId: map['jornadaId'] as String,
      numeroPartida: map['numeroPartida'] as int,
      fechaInicio: DateTime.parse(map['fechaInicio'] as String),
      fechaFin: map['fechaFin'] != null ? DateTime.parse(map['fechaFin'] as String) : null,
      velocidadSegundos: (map['velocidadSegundos'] as num).toDouble(),
      estado: map['estado'] as String,
      cartasBarajadas: parseIntList(map['cartasBarajadas']),
      cartasCantadas: parseIntList(map['cartasCantadas']),
      cartaActualIndex: map['cartaActualIndex'] as int,
    );
  }

  PartidaModel copyWith({
    String? id,
    String? jornadaId,
    int? numeroPartida,
    DateTime? fechaInicio,
    DateTime? fechaFin,
    double? velocidadSegundos,
    String? estado,
    List<int>? cartasBarajadas,
    List<int>? cartasCantadas,
    int? cartaActualIndex,
  }) {
    return PartidaModel(
      id: id ?? this.id,
      jornadaId: jornadaId ?? this.jornadaId,
      numeroPartida: numeroPartida ?? this.numeroPartida,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaFin: fechaFin ?? this.fechaFin,
      velocidadSegundos: velocidadSegundos ?? this.velocidadSegundos,
      estado: estado ?? this.estado,
      cartasBarajadas: cartasBarajadas ?? this.cartasBarajadas,
      cartasCantadas: cartasCantadas ?? this.cartasCantadas,
      cartaActualIndex: cartaActualIndex ?? this.cartaActualIndex,
    );
  }
}
