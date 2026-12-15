import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../models/jornada_model.dart';
import '../../models/partida_model.dart';
import '../../models/premio_ganador_model.dart';
import '../../models/jugador_model.dart';
import '../../services/database_helper.dart';
import '../../services/pdf_report_service.dart';

/// Pantalla de Detalle de Jornada con Edición y Generación de PDF.
class DetalleJornadaScreen extends StatefulWidget {
  final JornadaModel jornada;

  const DetalleJornadaScreen({super.key, required this.jornada});

  @override
  State<DetalleJornadaScreen> createState() => _DetalleJornadaScreenState();
}

class _DetalleJornadaScreenState extends State<DetalleJornadaScreen> {
  late JornadaModel _jornada;
  late TextEditingController _tituloCtrl;
  late TextEditingController _notasCtrl;
  bool _editando = false;
  bool _cargando = true;

  List<PartidaModel> _partidas = [];
  List<PremioGanadorModel> _premios = [];
  List<JugadorModel> _jugadores = [];
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    _jornada = widget.jornada;
    _tituloCtrl = TextEditingController(text: _jornada.titulo);
    _notasCtrl = TextEditingController(text: _jornada.notas ?? '');
    _cargarDetalles();
  }

  Future<void> _cargarDetalles() async {
    setState(() => _cargando = true);
    final db = DatabaseHelper.instance;
    _partidas = await db.getPartidasPorJornada(_jornada.id);
    _premios = await db.getPremiosPorJornada(_jornada.id);
    _jugadores = await db.getJugadores();
    setState(() => _cargando = false);
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardarEdicion() async {
    final nuevaJornada = _jornada.copyWith(
      titulo: _tituloCtrl.text.trim(),
      notas: _notasCtrl.text.trim(),
    );

    await DatabaseHelper.instance.updateJornada(nuevaJornada);
    setState(() {
      _jornada = nuevaJornada;
      _editando = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jornada actualizada con éxito.'),
          backgroundColor: AppTheme.verdeBandera,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pop(context, true);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editando ? 'Editar Jornada' : 'Detalle de Jornada'),
          actions: [
            // Botón para emitir PDF
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: 'Emitir Reporte PDF',
              onPressed: () {
                PdfReportService.imprimirReporteJornada(
                  jornada: _jornada,
                  partidas: _partidas,
                  premios: _premios,
                  jugadores: _jugadores,
                );
              },
            ),
            // Botón editar / guardar
            if (_editando)
              IconButton(
                icon: const Icon(Icons.save),
                tooltip: 'Guardar Cambios',
                onPressed: _guardarEdicion,
              )
            else ...[
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Editar Información',
                onPressed: () => setState(() => _editando = true),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Eliminar Jornada',
                onPressed: () async {
                  final confirmar = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text('¿Eliminar Jornada "${_jornada.titulo}"?'),
                      content: const Text(
                        'Se eliminará esta jornada con todas sus partidas y premios registrados.\n\nEsta acción no se puede deshacer.',
                      ),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rojoLindo),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Sí, Eliminar', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );

                  if (confirmar == true && mounted) {
                    await DatabaseHelper.instance.deleteJornada(_jornada.id);
                    if (mounted) {
                      Navigator.pop(context, true);
                    }
                  }
                },
              ),
            ],
          ],
        ),
        body: _cargando
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tarjeta Principal
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_editando) ...[
                              TextField(
                                controller: _tituloCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Título de la Jornada',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _notasCtrl,
                                maxLines: 3,
                                decoration: const InputDecoration(
                                  labelText: 'Notas / Observaciones',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ] else ...[
                              Text(
                                _jornada.titulo,
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.rosaMexicano),
                              ),
                              const SizedBox(height: 8),
                              Text('Inicio: ${_dateFormat.format(_jornada.fechaInicio)}'),
                              if (_jornada.fechaFin != null)
                                Text('Fin: ${_dateFormat.format(_jornada.fechaFin!)}'),
                              Text('Estado: ${_jornada.estado.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.w600)),
                              if (_jornada.notas != null && _jornada.notas!.isNotEmpty) ...[
                                const Divider(height: 20),
                                Text('Notas: ${_jornada.notas}'),
                              ],
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Resumen de Métricas
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _metricBox('Partidas', '${_partidas.length}', AppTheme.azulAnil),
                        _metricBox('Premios', '${_premios.length}', AppTheme.amarilloCempasuchil),
                        _metricBox('Loterías', '${_premios.where((p) => p.tipoPremio == 'loteria').length}', AppTheme.verdeBandera),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Desglose de Premios
                    const Text(
                      'Premios Asignados en la Jornada:',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    if (_premios.isEmpty)
                      const Text('No hay premios registrados aún en esta jornada.')
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _premios.length,
                        itemBuilder: (context, index) {
                          final p = _premios[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: p.tipoPremio == 'loteria' ? AppTheme.doradoPremio : AppTheme.amarilloCempasuchil,
                                child: Icon(Icons.military_tech, color: Colors.black87),
                              ),
                              title: Text('${p.nombreJugador} - ${_formatoPremio(p.tipoPremio)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Carta de Corte: #${p.cartaCorteNumero} ${p.cartaCorteNombre} | ${_dateFormat.format(p.fechaHora)}'),
                              trailing: p.montoPremio != null
                                  ? Text('\$${p.montoPremio!.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.verdeBandera))
                                  : null,
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _metricBox(String label, String valor, Color color) {
    return Container(
      width: 100,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(valor, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  String _formatoPremio(String tipo) {
    switch (tipo) {
      case 'centro':
        return 'Centro';
      case 'cuatro_esquinas':
        return '4 Esquinas';
      case 'siete':
        return 'Siete (Fila 1 + Col 4)';
      case 'loteria':
        return '¡LOTERÍA!';
      default:
        return tipo;
    }
  }
}
