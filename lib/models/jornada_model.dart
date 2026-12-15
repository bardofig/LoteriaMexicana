import 'dart:convert';

/// Modelo autorizado para la Jornada (Sesión de múltiples partidas).
class JornadaModel {
  final String id;
  final String titulo;
  final DateTime fechaInicio;
  final DateTime? fechaFin;
  final String estado; // 'activa', 'pausada', 'finalizada'
  final List<String> jugadoresIds;
  final String? notas;

  const JornadaModel({
    required this.id,
    required this.titulo,
    required this.fechaInicio,
    this.fechaFin,
    required this.estado,
    required this.jugadoresIds,
    this.notas,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'titulo': titulo,
      'fechaInicio': fechaInicio.toIso8601String(),
      'fechaFin': fechaFin?.toIso8601String(),
      'estado': estado,
      'jugadoresIds': jsonEncode(jugadoresIds),
      'notas': notas,
    };
  }

  factory JornadaModel.fromMap(Map<String, dynamic> map) {
    List<String> parseJugadores(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) return raw.map((e) => e.toString()).toList();
      try {
        final decoded = jsonDecode(raw as String);
        if (decoded is List) return decoded.map((e) => e.toString()).toList();
      } catch (_) {}
      return [];
    }

    return JornadaModel(
      id: map['id'] as String,
      titulo: map['titulo'] as String,
      fechaInicio: DateTime.parse(map['fechaInicio'] as String),
      fechaFin: map['fechaFin'] != null ? DateTime.parse(map['fechaFin'] as String) : null,
      estado: map['estado'] as String,
      jugadoresIds: parseJugadores(map['jugadoresIds']),
      notas: map['notas'] as String?,
    );
  }

  JornadaModel copyWith({
    String? id,
    String? titulo,
    DateTime? fechaInicio,
    DateTime? fechaFin,
    String? estado,
    List<String>? jugadoresIds,
    String? notas,
  }) {
    return JornadaModel(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaFin: fechaFin ?? this.fechaFin,
      estado: estado ?? this.estado,
      jugadoresIds: jugadoresIds ?? this.jugadoresIds,
      notas: notas ?? this.notas,
    );
  }
}
