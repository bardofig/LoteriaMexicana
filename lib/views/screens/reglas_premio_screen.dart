import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../controllers/club_controller.dart';
import '../../core/app_theme.dart';
import '../../domain/patron_matcher.dart';
import '../../models/regla_premio_model.dart';
import '../../services/pdf_report_service.dart';
import '../widgets/patron_4x4_preview.dart';
import 'editor_patron_4x4_screen.dart';

/// Catálogo visual y reordenable de figuras/patrones ganadores del Club.
class ReglasPremioScreen extends StatelessWidget {
  final ClubController clubController;

  const ReglasPremioScreen({
    super.key,
    required this.clubController,
  });

  Color _parseColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppTheme.rosaMexicano;
    }
  }

  Future<void> _abrirEditor(BuildContext context, [ReglaPremioModel? regla]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditorPatron4x4Screen(
          clubController: clubController,
          reglaExistente: regla,
        ),
      ),
    );
  }

  Future<void> _confirmarRestaurar(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restaurar Presets Oficiales'),
        content: const Text(
          'Se restaurarán los 7 patrones predeterminados (Centro, 4 Esquinas, Chorro, Siete, Cruz, Marco y Lotería).',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rosaMexicano),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restaurar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await clubController.restaurarPresets();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Patrones predeterminados restaurados.'),
            backgroundColor: AppTheme.verdeBandera,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: clubController,
      builder: (context, _) {
        final reglas = clubController.reglas;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Reglas y Patrones 4×4'),
            actions: [
              IconButton(
                icon: const Icon(Icons.picture_as_pdf),
                tooltip: 'Reglamento PDF del Club',
                onPressed: () {
                  PdfReportService.imprimirReglamentoClub(
                    club: clubController.club,
                    reglas: reglas,
                  );
                },
              ),
              PopupMenuButton<String>(
                onSelected: (val) {
                  if (val == 'restaurar') {
                    _confirmarRestaurar(context);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'restaurar',
                    child: Row(
                      children: [
                        Icon(Icons.restore, size: 20),
                        SizedBox(width: 8),
                        Text('Restaurar presets oficiales'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppTheme.rosaMexicano,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Nuevo Patrón'),
            onPressed: () => _abrirEditor(context),
          ),
          body: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: AppTheme.amarilloCempasuchil.withValues(alpha: 0.16),
                child: Row(
                  children: [
                    const Icon(Icons.drag_indicator, size: 18, color: Colors.black87),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Arrastra para cambiar prioridad, toca un patrón para editarlo en el grid 4×4. (${clubController.reglasActivas.length} activos)',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
                  itemCount: reglas.length,
                  onReorder: (oldIndex, newIndex) {
                    HapticFeedback.lightImpact();
                    clubController.reordenarReglas(oldIndex, newIndex);
                  },
                  itemBuilder: (context, index) {
                    final r = reglas[index];
                    final color = _parseColor(r.colorHex);
                    final combinaciones = PatronMatcher.generarMascarasValidas(r).length;

                    return Card(
                      key: ValueKey(r.id),
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      child: ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        onTap: () => _abrirEditor(context, r),
                        leading: Patron4x4Preview(
                          celdasActivas: r.celdasBase.toSet(),
                          colorActivo: r.activa ? color : Colors.grey,
                          size: 50,
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                r.nombre,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: r.activa ? null : Colors.grey,
                                ),
                              ),
                            ),
                            if (r.finalizaPartida)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.rosaMexicano.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'CIERRA RONDA',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.rosaMexicano,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 2),
                            Text(
                              'Canto: "${r.fraseCanto}" • $combinaciones ${combinaciones == 1 ? "forma" : "formas"}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            if (r.montoSugerido != null)
                              Text(
                                'Premio sugerido: \$${r.montoSugerido!.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppTheme.verdeBandera,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: r.activa,
                              activeThumbColor: color,
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                clubController.toggleReglaActiva(r, v);
                              },
                            ),
                            const Icon(Icons.drag_handle, color: Colors.grey),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
