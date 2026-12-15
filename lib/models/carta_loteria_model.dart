/// Modelo autorizado para las cartas tradicionales de la Lotería Mexicana.
class CartaLoteriaModel {
  final int numero;          // 1 a 54
  final String nombre;        // 'El Gallo', 'El Diablito'...
  final String copla;         // 'El que le cantó a San Pedro...'
  final String assetImagen;   // Ruta del recurso gráfico
  final String colorHex;      // Color temático representativo

  const CartaLoteriaModel({
    required this.numero,
    required this.nombre,
    required this.copla,
    required this.assetImagen,
    required this.colorHex,
  });

  Map<String, dynamic> toMap() {
    return {
      'numero': numero,
      'nombre': nombre,
      'copla': copla,
      'assetImagen': assetImagen,
      'colorHex': colorHex,
    };
  }

  factory CartaLoteriaModel.fromMap(Map<String, dynamic> map) {
    return CartaLoteriaModel(
      numero: map['numero'] as int,
      nombre: map['nombre'] as String,
      copla: map['copla'] as String,
      assetImagen: map['assetImagen'] as String,
      colorHex: map['colorHex'] as String,
    );
  }

  CartaLoteriaModel copyWith({
    int? numero,
    String? nombre,
    String? copla,
    String? assetImagen,
    String? colorHex,
  }) {
    return CartaLoteriaModel(
      numero: numero ?? this.numero,
      nombre: nombre ?? this.nombre,
      copla: copla ?? this.copla,
      assetImagen: assetImagen ?? this.assetImagen,
      colorHex: colorHex ?? this.colorHex,
    );
  }
}
