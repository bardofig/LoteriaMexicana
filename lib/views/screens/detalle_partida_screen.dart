import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../core/cartas_catalogo.dart';
import '../../models/partida_model.dart';
import '../../models/premio_ganador_model.dart';
import '../../services/database_helper.dart';
import '../../services/pdf_report_service.dart';
import '../widgets/carta_loteria_widget.dart';

/// Pantalla de Detalle de Partida con Edición y Generación de PDF.
class DetallePartidaScreen extends StatefulWidget {
  final PartidaModel partida;

  const DetallePartidaScreen({super.key, required this.partida});

  @override
  State<DetallePartidaScreen> createState() => _DetallePartidaScreenState();
}

class _DetallePartidaScreenState extends State<DetallePartidaScreen> {
  late PartidaModel _partida;
  List<PremioGanadorModel> _premios = [];
  bool _cargando = true;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    _partida = widget.partida;
    _cargarPremios();
  }

  Future<void> _cargarPremios() async {
    setState(() => _cargando = true);
    _premios = await DatabaseHelper.instance.getPremiosPorPartida(_partida.id);
    setState(() => _cargando = false);
  }

  Future<void> _editarPremio(PremioGanadorModel premio) async {
    final nombreCtrl = TextEditingController(text: premio.nombreJugador);

    final actualizado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Editar Ganador (${premio.tipoPremio.toUpperCase()})'),
        content: TextField(
          controller: nombreCtrl,
          decoration: const InputDecoration(labelText: 'Nombre del Ganador', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.verdeBandera),
            onPressed: () async {
              final nuevo = premio.copyWith(
                nombreJugador: nombreCtrl.text.trim(),
              );
              await DatabaseHelper.instance.updatePremioGanador(nuevo);
              if (mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Guardar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (actualizado == true) {
      _cargarPremios();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Premio actualizado.'), backgroundColor: AppTheme.verdeBandera),
        );
      }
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
          title: Text('Detalle de Partida #${_partida.numeroPartida}'),
          actions: [
            // Botón obligatorio para emitir PDF
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: 'Emitir Reporte PDF de Partida',
              onPressed: () {
                PdfReportService.imprimirReportePartida(
                  partida: _partida,
                  premios: _premios,
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Eliminar Partida',
              onPressed: () async {
                final confirmar = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text('¿Eliminar Partida #${_partida.numeroPartida}?'),
                    content: const Text(
                      'Se eliminará esta partida y sus premios asociados.\n\nEsta acción no se puede deshacer.',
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
                  await DatabaseHelper.instance.deletePartida(_partida.id);
                  if (mounted) {
                    Navigator.pop(context, true);
                  }
                }
              },
            ),
          ],
        ),
        body: _cargando
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Ficha de información general
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Partida #${_partida.numeroPartida}',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.verdeBandera),
                            ),
                            const SizedBox(height: 8),
                            Text('Fecha y Hora: ${_dateFormat.format(_partida.fechaInicio)}'),
                            Text('Velocidad de Cantado: ${_partida.velocidadSegundos} segundos'),
                            Text('Estado: ${_partida.estado.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text('Total Cartas Cantadas: ${_partida.cartasCantadas.length} de 54'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Carrusel de cartas cantadas en esta partida
                    const Text('Cartas que salieron en la partida:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 8),
                    Container(
                      height: 95,
                      color: Colors.grey.shade100,
                      child: _partida.cartasCantadas.isEmpty
                          ? const Center(child: Text('No salieron cartas'))
                          : ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.all(6),
                              itemCount: _partida.cartasCantadas.length,
                              itemBuilder: (context, index) {
                                final numCarta = _partida.cartasCantadas[index];
                                final c = CartasCatalogo.obtenerPorNumero(numCarta);
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: CartaLoteriaWidget(
                                    carta: c,
                                    width: 55,
                                    height: 80,
                                    esCartaPequena: true,
                                  ),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 20),

                    // Lista de premios y ganadores con opción de edición directa
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Ganadores Registrados:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const Text('(Toca para editar)', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_premios.isEmpty)
                      const Text('No se registraron premios en esta partida.')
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
                                child: const Icon(Icons.star, color: Colors.black87),
                              ),
                              title: Text('${p.nombreJugador} - ${p.tipoPremio.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Carta de Corte: #${p.cartaCorteNumero} ${p.cartaCorteNombre} | ${_dateFormat.format(p.fechaHora)}'),
                              trailing: IconButton(
                                icon: const Icon(Icons.edit, size: 20, color: AppTheme.rosaMexicano),
                                onPressed: () => _editarPremio(p),
                              ),
                              onTap: () => _editarPremio(p),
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
}
