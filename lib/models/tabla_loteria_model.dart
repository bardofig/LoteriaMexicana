import 'dart:convert';

/// Modelo de una tabla física o digital de Lotería Mexicana (matriz 4x4 = 16 casillas).
/// Los índices van en orden de lectura (fila 0: 0..3, fila 1: 4..7, fila 2: 8..11, fila 3: 12..15)
/// y cada elemento almacena el número oficial de la carta (1 a 54).
class TablaLoteriaModel {
  final String id;
  final String socioId;
  final int numeroTabla;
  final String? alias;
  final List<int> casillas;
  final bool activaEnSesion;
  final String? fotoReferenciaPath;
  final DateTime fechaRegistro;

  const TablaLoteriaModel({
    required this.id,
    required this.socioId,
    required this.numeroTabla,
    this.alias,
    required this.casillas,
    this.activaEnSesion = true,
    this.fotoReferenciaPath,
    required this.fechaRegistro,
  });

  /// Verifica que la tabla tenga exactamente 16 cartas válidas (1..54) y sin repetidas.
  bool get esValida {
    if (casillas.length != 16) return false;
    final unicas = <int>{};
    for (final c in casillas) {
      if (c < 1 || c > 54) return false;
      if (!unicas.add(c)) return false;
    }
    return true;
  }

  /// Etiqueta legible para mostrar en pantalla, TTS y reportes PDF.
  String get etiqueta =>
      alias != null && alias!.trim().isNotEmpty
          ? 'Tabla #$numeroTabla (${alias!.trim()})'
          : 'Tabla #$numeroTabla';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'socioId': socioId,
      'numeroTabla': numeroTabla,
      'alias': alias,
      'casillas': jsonEncode(casillas),
      'activaEnSesion': activaEnSesion ? 1 : 0,
      'fotoReferenciaPath': fotoReferenciaPath,
      'fechaRegistro': fechaRegistro.toIso8601String(),
    };
  }

  factory TablaLoteriaModel.fromMap(Map<String, dynamic> map) {
    List<int> parseCasillas(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) return raw.map((e) => (e as num).toInt()).toList();
      try {
        final decoded = jsonDecode(raw as String);
        if (decoded is List) {
          return decoded.map((e) => (e as num).toInt()).toList();
        }
      } catch (_) {}
      return [];
    }

    return TablaLoteriaModel(
      id: map['id'] as String,
      socioId: map['socioId'] as String,
      numeroTabla: (map['numeroTabla'] as int?) ?? 1,
      alias: map['alias'] as String?,
      casillas: parseCasillas(map['casillas']),
      activaEnSesion: (map['activaEnSesion'] as int? ?? 1) == 1,
      fotoReferenciaPath: map['fotoReferenciaPath'] as String?,
      fechaRegistro: map['fechaRegistro'] != null
          ? DateTime.parse(map['fechaRegistro'] as String)
          : DateTime.now(),
    );
  }

  TablaLoteriaModel copyWith({
    String? id,
    String? socioId,
    int? numeroTabla,
    String? alias,
    bool limpiarAlias = false,
    List<int>? casillas,
    bool? activaEnSesion,
    String? fotoReferenciaPath,
    DateTime? fechaRegistro,
  }) {
    return TablaLoteriaModel(
      id: id ?? this.id,
      socioId: socioId ?? this.socioId,
      numeroTabla: numeroTabla ?? this.numeroTabla,
      alias: limpiarAlias ? null : (alias ?? this.alias),
      casillas: casillas ?? this.casillas,
      activaEnSesion: activaEnSesion ?? this.activaEnSesion,
      fotoReferenciaPath: fotoReferenciaPath ?? this.fotoReferenciaPath,
      fechaRegistro: fechaRegistro ?? this.fechaRegistro,
    );
  }
}
