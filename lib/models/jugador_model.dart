/// Modelo autorizado para los jugadores registrados en las jornadas.
class JugadorModel {
  final String id;
  final String nombre;
  final String? alias;
  final String? telefono;
  final DateTime fechaRegistro;
  final bool activo;

  const JugadorModel({
    required this.id,
    required this.nombre,
    this.alias,
    this.telefono,
    required this.fechaRegistro,
    this.activo = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'alias': alias,
      'telefono': telefono,
      'fechaRegistro': fechaRegistro.toIso8601String(),
      'activo': activo ? 1 : 0,
    };
  }

  factory JugadorModel.fromMap(Map<String, dynamic> map) {
    return JugadorModel(
      id: map['id'] as String,
      nombre: map['nombre'] as String,
      alias: map['alias'] as String?,
      telefono: map['telefono'] as String?,
      fechaRegistro: DateTime.parse(map['fechaRegistro'] as String),
      activo: (map['activo'] as int? ?? 1) == 1,
    );
  }

  JugadorModel copyWith({
    String? id,
    String? nombre,
    String? alias,
    String? telefono,
    DateTime? fechaRegistro,
    bool? activo,
  }) {
    return JugadorModel(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      alias: alias ?? this.alias,
      telefono: telefono ?? this.telefono,
      fechaRegistro: fechaRegistro ?? this.fechaRegistro,
      activo: activo ?? this.activo,
    );
  }
}
