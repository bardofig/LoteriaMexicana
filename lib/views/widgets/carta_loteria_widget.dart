import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../models/carta_loteria_model.dart';

/// Widget visual que representa la Carta Tradicional de la Lotería Mexicana
/// utilizando las ilustraciones gráficas reales auténticas.
class CartaLoteriaWidget extends StatelessWidget {
  final CartaLoteriaModel carta;
  final double? width;
  final double? height;
  final bool mostrarCopla;
  final bool esCartaPequena;
  final bool esPantallaCompleta;

  const CartaLoteriaWidget({
    super.key,
    required this.carta,
    this.width,
    this.height,
    this.mostrarCopla = true,
    this.esCartaPequena = false,
    this.esPantallaCompleta = false,
  });

  @override
  Widget build(BuildContext context) {
    Color cardColor;
    try {
      cardColor = Color(int.parse(carta.colorHex.replaceFirst('#', '0xFF')));
    } catch (_) {
      cardColor = AppTheme.rosaMexicano;
    }

    final radioBorde = esCartaPequena ? 10.0 : (esPantallaCompleta ? 22.0 : 18.0);
    final anchoBorde = esCartaPequena ? 2.0 : (esPantallaCompleta ? 5.0 : 3.5);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.blancoCremoso,
        borderRadius: BorderRadius.circular(radioBorde),
        border: Border.all(
          color: const Color(0xFFD4AF37), // Borde dorado tradicional
          width: anchoBorde,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: esPantallaCompleta ? 0.35 : 0.20),
            blurRadius: esCartaPequena ? 6 : (esPantallaCompleta ? 24 : 14),
            offset: Offset(0, esCartaPequena ? 3 : (esPantallaCompleta ? 10 : 6)),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radioBorde - 2),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 1. Imagen Real de la Lotería Mexicana
            Positioned.fill(
              child: Image.asset(
                carta.assetImagen,
                fit: BoxFit.fill,
                errorBuilder: (context, error, stackTrace) {
                  // Fallback estilizado si la imagen está cargando
                  return Container(
                    color: AppTheme.blancoCremoso,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '#${carta.numero}',
                          style: TextStyle(
                            fontSize: esCartaPequena ? 16 : 32,
                            fontWeight: FontWeight.bold,
                            color: cardColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          carta.nombre,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: esCartaPequena ? 10 : 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // 2. Número canónico superior para cartas pequeñas
            if (esCartaPequena)
              Positioned(
                top: 4,
                left: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '${carta.numero}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

            // 3. Copla opcional en pantalla grande
            if (mostrarCopla && !esCartaPequena && carta.copla.isNotEmpty && !esPantallaCompleta)
              Positioned(
                bottom: 6,
                left: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Text(
                    '"${carta.copla}"',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey.shade800,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
