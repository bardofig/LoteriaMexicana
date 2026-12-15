import 'dart:convert';

/// Modelo configurable de una figura o patrón ganador sobre la matriz 4x4 (índices 0..15).
class ReglaPremioModel {
  final String id;
  final String codigo;
  final String nombre;
  final String fraseCanto;
  final bool activa;
  final int ordenPrioridad;
  final double? montoSugerido;
  final List<int> celdasBase;
  final bool permiteRotaciones;
  final bool permiteTraslaciones;
  final bool incluirDiagonales;
  final bool finalizaPartida;
  final bool esPreset;
  final String colorHex;

  const ReglaPremioModel({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.fraseCanto,
    this.activa = true,
    required this.ordenPrioridad,
    this.montoSugerido,
    required this.celdasBase,
    this.permiteRotaciones = false,
    this.permiteTraslaciones = false,
    this.incluirDiagonales = false,
    this.finalizaPartida = false,
    this.esPreset = false,
    this.colorHex = '#E4007C',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'codigo': codigo,
      'nombre': nombre,
      'fraseCanto': fraseCanto,
      'activa': activa ? 1 : 0,
      'ordenPrioridad': ordenPrioridad,
      'montoSugerido': montoSugerido,
      'celdasBase': jsonEncode(celdasBase),
      'permiteRotaciones': permiteRotaciones ? 1 : 0,
      'permiteTraslaciones': permiteTraslaciones ? 1 : 0,
      'incluirDiagonales': incluirDiagonales ? 1 : 0,
      'finalizaPartida': finalizaPartida ? 1 : 0,
      'esPreset': esPreset ? 1 : 0,
      'colorHex': colorHex,
    };
  }

  factory ReglaPremioModel.fromMap(Map<String, dynamic> map) {
    List<int> parseCeldas(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) {
        return raw.map((e) => (e as num).toInt()).where((c) => c >= 0 && c < 16).toList();
      }
      try {
        final decoded = jsonDecode(raw as String);
        if (decoded is List) {
          return decoded
              .map((e) => (e as num).toInt())
              .where((c) => c >= 0 && c < 16)
              .toList();
        }
      } catch (_) {}
      return [];
    }

    return ReglaPremioModel(
      id: map['id'] as String,
      codigo: (map['codigo'] as String?) ?? map['id'] as String,
      nombre: map['nombre'] as String,
      fraseCanto: (map['fraseCanto'] as String?) ?? map['nombre'] as String,
      activa: (map['activa'] as int? ?? 1) == 1,
      ordenPrioridad: (map['ordenPrioridad'] as int?) ?? 1,
      montoSugerido: map['montoSugerido'] != null
          ? (map['montoSugerido'] as num).toDouble()
          : null,
      celdasBase: parseCeldas(map['celdasBase']),
      permiteRotaciones: (map['permiteRotaciones'] as int? ?? 0) == 1,
      permiteTraslaciones: (map['permiteTraslaciones'] as int? ?? 0) == 1,
      incluirDiagonales: (map['incluirDiagonales'] as int? ?? 0) == 1,
      finalizaPartida: (map['finalizaPartida'] as int? ?? 0) == 1,
      esPreset: (map['esPreset'] as int? ?? 0) == 1,
      colorHex: (map['colorHex'] as String?) ?? '#E4007C',
    );
  }

  ReglaPremioModel copyWith({
    String? id,
    String? codigo,
    String? nombre,
    String? fraseCanto,
    bool? activa,
    int? ordenPrioridad,
    double? montoSugerido,
    bool limpiarMonto = false,
    List<int>? celdasBase,
    bool? permiteRotaciones,
    bool? permiteTraslaciones,
    bool? incluirDiagonales,
    bool? finalizaPartida,
    bool? esPreset,
    String? colorHex,
  }) {
    return ReglaPremioModel(
      id: id ?? this.id,
      codigo: codigo ?? this.codigo,
      nombre: nombre ?? this.nombre,
      fraseCanto: fraseCanto ?? this.fraseCanto,
      activa: activa ?? this.activa,
      ordenPrioridad: ordenPrioridad ?? this.ordenPrioridad,
      montoSugerido: limpiarMonto ? null : (montoSugerido ?? this.montoSugerido),
      celdasBase: celdasBase ?? this.celdasBase,
      permiteRotaciones: permiteRotaciones ?? this.permiteRotaciones,
      permiteTraslaciones: permiteTraslaciones ?? this.permiteTraslaciones,
      incluirDiagonales: incluirDiagonales ?? this.incluirDiagonales,
      finalizaPartida: finalizaPartida ?? this.finalizaPartida,
      esPreset: esPreset ?? this.esPreset,
      colorHex: colorHex ?? this.colorHex,
    );
  }
}
