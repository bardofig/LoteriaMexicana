import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_theme.dart';
import '../../models/carta_loteria_model.dart';
import '../../models/partida_model.dart';
import '../../models/premio_ganador_model.dart';

/// Modal oficial de Reporte de Fin de Partida.
/// Muestra a cada participante ganador con el detalle de todos los premios que ganó en la partida
/// (ej. Bardo: Siete, Centro | Luis: Cuatro Esquinas | Cheli: Lotería),
/// además de las estadísticas de cartas cantadas vs sin cantar, y botón directo para generar PDF.
class ReporteGanadoresDialog extends StatelessWidget {
  final PartidaModel partida;
  final List<PremioGanadorModel> premios;
  final List<CartaLoteriaModel> cartasSinCantar;
  final VoidCallback onGenerarPdf;
  final VoidCallback onCerrar;

  const ReporteGanadoresDialog({
    super.key,
    required this.partida,
    required this.premios,
    required this.cartasSinCantar,
    required this.onGenerarPdf,
    required this.onCerrar,
  });

  String _nombrePremioLegible(String tipo) {
    switch (tipo.toLowerCase()) {
      case 'centro':
        return 'Centro';
      case 'cuatro_esquinas':
        return 'Cuatro Esquinas';
      case 'siete':
        return '7 (Siete)';
      case 'loteria':
        return 'Lotería (Premio Mayor)';
      default:
        return tipo.toUpperCase();
    }
  }

  Color _colorPremio(String tipo) {
    switch (tipo.toLowerCase()) {
      case 'loteria':
        return AppTheme.rosaMexicano;
      case 'siete':
        return Colors.orange.shade800;
      case 'cuatro_esquinas':
        return AppTheme.azulAnil;
      case 'centro':
        return AppTheme.verdeBandera;
      default:
        return Colors.deepPurple;
    }
  }

  IconData _iconoPremio(String tipo) {
    switch (tipo.toLowerCase()) {
      case 'loteria':
        return Icons.emoji_events;
      case 'siete':
        return Icons.filter_7;
      case 'cuatro_esquinas':
        return Icons.crop_square;
      case 'centro':
        return Icons.adjust;
      default:
        return Icons.star;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Agrupar premios por nombre de jugador
    final Map<String, List<PremioGanadorModel>> agrupado = {};
    for (final p in premios) {
      agrupado.putIfAbsent(p.nombreJugador, () => []);
      agrupado[p.nombreJugador]!.add(p);
    }

    final int totalCantadas = partida.cartasCantadas.length;
    final int totalSinCantar = cartasSinCantar.length;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 660),
        child: Column(
          children: [
            // 1. Encabezado de Celebración
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.rosaMexicano, Color(0xFFC2185B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.celebration, color: AppTheme.amarilloCempasuchil, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '¡FIN DE LA PARTIDA!',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        Text(
                          'Acta Oficial de Ganadores • Partida #${partida.numeroPartida}',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 2. Resumen rápido de métricas de baraja
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Colors.amber.shade50,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statItem('Cartas Cantadas', '$totalCantadas / 54', AppTheme.verdeBandera),
                  Container(height: 24, width: 1, color: Colors.grey.shade300),
                  _statItem('Sin Cantar', '$totalSinCantar', AppTheme.rojoLindo),
                  Container(height: 24, width: 1, color: Colors.grey.shade300),
                  _statItem('Premios Otorgados', '${premios.length}', AppTheme.rosaMexicano),
                ],
              ),
            ),

            // 3. Lista de Ganadores Agrupados por Nombre
            Expanded(
              child: agrupado.isEmpty
                  ? const Center(
                      child: Text(
                        'No se registraron ganadores en esta partida.',
                        style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: agrupado.length,
                      itemBuilder: (context, index) {
                        final nombreJugador = agrupado.keys.elementAt(index);
                        final listaPremios = agrupado[nombreJugador]!;

                        final tieneLoteria = listaPremios.any((p) => p.tipoPremio == 'loteria');

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: tieneLoteria ? 3 : 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: tieneLoteria ? AppTheme.rosaMexicano : Colors.grey.shade200,
                              width: tieneLoteria ? 1.5 : 1,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: tieneLoteria
                                          ? AppTheme.rosaMexicano.withValues(alpha: 0.15)
                                          : AppTheme.amarilloCempasuchil.withValues(alpha: 0.25),
                                      child: Icon(
                                        tieneLoteria ? Icons.military_tech : Icons.person,
                                        color: tieneLoteria ? AppTheme.rosaMexicano : Colors.brown,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            nombreJugador,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black87,
                                            ),
                                          ),
                                          Text(
                                            'Premios obtenidos: ${listaPremios.length}',
                                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (tieneLoteria)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppTheme.rosaMexicano,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.star, color: Colors.amber, size: 14),
                                            SizedBox(width: 4),
                                            Text(
                                              '¡GRAN GANADOR!',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                const Divider(height: 1),
                                const SizedBox(height: 8),

                                // Lista de premios ganados por este participante
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: listaPremios.map((premio) {
                                    final color = _colorPremio(premio.tipoPremio);
                                    final icono = _iconoPremio(premio.tipoPremio);

                                    return Chip(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      backgroundColor: color.withValues(alpha: 0.10),
                                      avatar: Icon(icono, color: color, size: 16),
                                      label: Text(
                                        'Ganó: ${_nombrePremioLegible(premio.tipoPremio)} (Carta #${premio.cartaCorteNumero} ${premio.cartaCorteNombre})',
                                        style: TextStyle(
                                          color: color,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // 4. Barra de Acciones (Generar PDF y Finalizar)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, -2),
                  ),
                ],
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  // Botón PDF
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.rosaMexicano,
                        side: const BorderSide(color: AppTheme.rosaMexicano, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.picture_as_pdf, size: 20),
                      label: const Text(
                        'Generar PDF',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        onGenerarPdf();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Botón Terminar y Volver
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.verdeBandera,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.check, size: 20),
                      label: const Text(
                        'Terminar Partida',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        onCerrar();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String label, String valor, Color color) {
    return Column(
      children: [
        Text(valor, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color)),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.black54)),
      ],
    );
  }
}
