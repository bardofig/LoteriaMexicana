/// Modelo de configuración general del Club de Lotería Mexicana.
/// Toda lectura y escritura en base de datos se realiza mediante este modelo.
class ClubConfigModel {
  static const String defaultId = 'club_principal';

  final String id;
  final String nombre;
  final String ubicacion;
  final String? logoPath;
  final double velocidadDefaultSegundos;
  final bool incluirCoplaDefault;
  final int? autoReanudarSegundos;
  final DateTime ultimaActualizacion;

  const ClubConfigModel({
    this.id = defaultId,
    required this.nombre,
    required this.ubicacion,
    this.logoPath,
    this.velocidadDefaultSegundos = 4.0,
    this.incluirCoplaDefault = false,
    this.autoReanudarSegundos,
    required this.ultimaActualizacion,
  });

  factory ClubConfigModel.porDefecto() {
    return ClubConfigModel(
      id: defaultId,
      nombre: 'Club de Lotería Mexicana',
      ubicacion: 'Sede Principal',
      logoPath: null,
      velocidadDefaultSegundos: 4.0,
      incluirCoplaDefault: false,
      autoReanudarSegundos: null,
      ultimaActualizacion: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'ubicacion': ubicacion,
      'logoPath': logoPath,
      'velocidadDefaultSegundos': velocidadDefaultSegundos,
      'incluirCoplaDefault': incluirCoplaDefault ? 1 : 0,
      'autoReanudarSegundos': autoReanudarSegundos,
      'ultimaActualizacion': ultimaActualizacion.toIso8601String(),
    };
  }

  factory ClubConfigModel.fromMap(Map<String, dynamic> map) {
    return ClubConfigModel(
      id: (map['id'] as String?) ?? defaultId,
      nombre: (map['nombre'] as String?) ?? 'Club de Lotería Mexicana',
      ubicacion: (map['ubicacion'] as String?) ?? '',
      logoPath: map['logoPath'] as String?,
      velocidadDefaultSegundos:
          ((map['velocidadDefaultSegundos'] as num?)?.toDouble() ?? 4.0)
              .clamp(0.5, 15.0),
      incluirCoplaDefault: (map['incluirCoplaDefault'] as int? ?? 0) == 1,
      autoReanudarSegundos: map['autoReanudarSegundos'] as int?,
      ultimaActualizacion: map['ultimaActualizacion'] != null
          ? DateTime.parse(map['ultimaActualizacion'] as String)
          : DateTime.now(),
    );
  }

  ClubConfigModel copyWith({
    String? id,
    String? nombre,
    String? ubicacion,
    String? logoPath,
    bool limpiarLogo = false,
    double? velocidadDefaultSegundos,
    bool? incluirCoplaDefault,
    int? autoReanudarSegundos,
    bool limpiarAutoReanudar = false,
    DateTime? ultimaActualizacion,
  }) {
    return ClubConfigModel(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      ubicacion: ubicacion ?? this.ubicacion,
      logoPath: limpiarLogo ? null : (logoPath ?? this.logoPath),
      velocidadDefaultSegundos:
          velocidadDefaultSegundos ?? this.velocidadDefaultSegundos,
      incluirCoplaDefault: incluirCoplaDefault ?? this.incluirCoplaDefault,
      autoReanudarSegundos: limpiarAutoReanudar
          ? null
          : (autoReanudarSegundos ?? this.autoReanudarSegundos),
      ultimaActualizacion: ultimaActualizacion ?? this.ultimaActualizacion,
    );
  }
}
