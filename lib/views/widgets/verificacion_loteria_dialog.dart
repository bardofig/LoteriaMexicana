import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_theme.dart';
import '../../models/carta_loteria_model.dart';
import '../../models/jugador_model.dart';

/// Diálogo interactivo de Verificación de Lotería.
/// Muestra las cartas que quedaron SIN cantar para auditar la tabla del jugador antes de dar por buena la Lotería.
/// Si se rechaza (falsa alarma), el juego continúa exactamente donde iba y se descarta al jugador.
/// Si se acepta, se valida la lotería y da paso al reporte oficial de ganadores.
class VerificacionLoteriaDialog extends StatefulWidget {
  final List<JugadorModel> aspirantes;
  final CartaLoteriaModel cartaGanadora;
  final List<CartaLoteriaModel> cartasSinCantar;
  final List<CartaLoteriaModel> cartasCantadas;
  final int numeroPartida;

  const VerificacionLoteriaDialog({
    super.key,
    required this.aspirantes,
    required this.cartaGanadora,
    required this.cartasSinCantar,
    required this.cartasCantadas,
    required this.numeroPartida,
  });

  @override
  State<VerificacionLoteriaDialog> createState() => _VerificacionLoteriaDialogState();
}

class _VerificacionLoteriaDialogState extends State<VerificacionLoteriaDialog> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nombresAspirantes = widget.aspirantes.map((a) => a.nombre).join(', ');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 680),
        child: Column(
          children: [
            // 1. Cabecera mexicana de revisión
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: const BoxDecoration(
                color: AppTheme.rosaMexicano,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.fact_check, color: Colors.white, size: 26),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'AUDITORÍA DE LOTERÍA',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          'Partida #${widget.numeroPartida} • Corte con #${widget.cartaGanadora.numero} ${widget.cartaGanadora.nombre}',
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 2. Banner de aspirante
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: AppTheme.amarilloCempasuchil.withValues(alpha: 0.15),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppTheme.amarilloCempasuchil,
                    radius: 18,
                    child: const Icon(Icons.person, color: Colors.black87, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(color: Colors.black87, fontSize: 13),
                        children: [
                          const TextSpan(text: 'Participante que cantó Lotería: '),
                          TextSpan(
                            text: nombresAspirantes,
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.rosaMexicano),
                          ),
                          const TextSpan(text: '\nComprueba que su tabla no contenga cartas de la lista sin cantar.'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 3. Pestañas de Cartas Sin Cantar vs Cantadas
            TabBar(
              controller: _tabController,
              labelColor: AppTheme.rosaMexicano,
              unselectedLabelColor: Colors.grey,
              indicatorColor: AppTheme.rosaMexicano,
              indicatorWeight: 3,
              tabs: [
                Tab(
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  text: 'Sin Cantar (${widget.cartasSinCantar.length})',
                ),
                Tab(
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  text: 'Cantadas (${widget.cartasCantadas.length})',
                ),
              ],
            ),

            // 4. Contenido de las pestañas
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Cartas SIN cantar
                  _buildGridCartas(
                    cartas: widget.cartasSinCantar,
                    colorBorde: AppTheme.rojoLindo,
                    iconoIndicador: Icons.block,
                    textoAyuda: 'Cualquiera de estas cartas anula la tabla del jugador.',
                  ),
                  // Tab 2: Cartas que SÍ salieron
                  _buildGridCartas(
                    cartas: widget.cartasCantadas,
                    colorBorde: AppTheme.verdeBandera,
                    iconoIndicador: Icons.check,
                    textoAyuda: 'Estas cartas sí fueron cantadas durante la partida.',
                  ),
                ],
              ),
            ),

            // 5. Botones de Decisión (Aceptar Lotería o Rechazar / Continuar)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                border: Border(top: BorderSide(color: Colors.grey.shade300)),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  // Botón Rechazar / No Aceptar (Falsa Lotería) -> Continúa la partida
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.rojoLindo,
                        side: const BorderSide(color: AppTheme.rojoLindo, width: 1.5),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.close, size: 20),
                      label: const Text(
                        'No Aceptar (Continuar)',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                      onPressed: () {
                        HapticFeedback.heavyImpact();
                        Navigator.pop(context, false);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Botón Aceptar Lotería (Es válida) -> Termina partida y lanza reporte
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.verdeBandera,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: const Icon(Icons.check_circle, size: 20),
                      label: const Text(
                        'Aceptar Lotería',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      onPressed: () {
                        HapticFeedback.heavyImpact();
                        Navigator.pop(context, true);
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

  Widget _buildGridCartas({
    required List<CartaLoteriaModel> cartas,
    required Color colorBorde,
    required IconData iconoIndicador,
    required String textoAyuda,
  }) {
    if (cartas.isEmpty) {
      return Center(
        child: Text(
          'No hay cartas en este listado.',
          style: TextStyle(color: Colors.grey.shade600, fontStyle: FontStyle.italic),
        ),
      );
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
          color: colorBorde.withValues(alpha: 0.08),
          child: Row(
            children: [
              Icon(iconoIndicador, size: 14, color: colorBorde),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  textoAyuda,
                  style: TextStyle(fontSize: 11, color: colorBorde, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(10),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.72,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: cartas.length,
            itemBuilder: (context, index) {
              final c = cartas[index];
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colorBorde.withValues(alpha: 0.6), width: 1.5),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Column(
                    children: [
                      // Encabezado con número
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                        color: colorBorde.withValues(alpha: 0.15),
                        child: Text(
                          '#${c.numero}',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: colorBorde),
                        ),
                      ),
                      // Imagen de la carta
                      Expanded(
                        child: Image.asset(
                          c.assetImagen,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(Icons.image_not_supported, size: 24, color: Colors.grey.shade400),
                          ),
                        ),
                      ),
                      // Nombre de la carta
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
                        color: Colors.black87,
                        child: Text(
                          c.nombre,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
