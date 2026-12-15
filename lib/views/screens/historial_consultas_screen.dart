import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../controllers/jornada_controller.dart';
import '../../models/jornada_model.dart';
import '../../models/partida_model.dart';
import '../../services/database_helper.dart';
import '../../services/pdf_report_service.dart';
import 'detalle_jornada_screen.dart';
import 'detalle_partida_screen.dart';

/// Pantalla de Consultas Generales de Jornadas y Partidas.
/// Cumple la regla de mostrar detalle al hacer click, permitir edición y emisión de PDF.
class HistorialConsultasScreen extends StatefulWidget {
  final JornadaController controller;

  const HistorialConsultasScreen({super.key, required this.controller});

  @override
  State<HistorialConsultasScreen> createState() => _HistorialConsultasScreenState();
}

class _HistorialConsultasScreenState extends State<HistorialConsultasScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  List<JornadaModel> _todasLasJornadas = [];
  List<PartidaModel> _todasLasPartidas = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    final db = DatabaseHelper.instance;
    _todasLasJornadas = await db.getJornadas();

    final List<PartidaModel> partidasAcumuladas = [];
    for (final j in _todasLasJornadas) {
      final p = await db.getPartidasPorJornada(j.id);
      partidasAcumuladas.addAll(p);
    }
    _todasLasPartidas = partidasAcumuladas;

    setState(() => _cargando = false);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Consultas e Historial'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Opciones de Limpieza',
            onSelected: (val) {
              if (val == 'reiniciar_todo') {
                _confirmarReiniciarTodo(conservarJugadores: false);
              } else if (val == 'limpiar_conservar_jugadores') {
                _confirmarReiniciarTodo(conservarJugadores: true);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'limpiar_conservar_jugadores',
                child: Row(
                  children: [
                    Icon(Icons.cleaning_services, color: Colors.orange, size: 20),
                    SizedBox(width: 8),
                    Text('Limpiar jornadas (mantener jugadores)'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'reiniciar_todo',
                child: Row(
                  children: [
                    Icon(Icons.delete_forever, color: AppTheme.rojoLindo, size: 20),
                    SizedBox(width: 8),
                    Text('Eliminar todo el historial', style: TextStyle(color: AppTheme.rojoLindo)),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.amarilloCempasuchil,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.event_note), text: 'Jornadas'),
            Tab(icon: Icon(Icons.style), text: 'Partidas'),
          ],
        ),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildListaJornadas(),
                _buildListaPartidas(),
              ],
            ),
    );
  }

  Widget _buildListaJornadas() {
    if (_todasLasJornadas.isEmpty) {
      return const Center(child: Text('No hay jornadas registradas.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _todasLasJornadas.length,
      itemBuilder: (context, index) {
        final j = _todasLasJornadas[index];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              backgroundColor: AppTheme.rosaMexicano,
              child: const Icon(Icons.event, color: Colors.white),
            ),
            title: Text(j.titulo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text('Inicio: ${_dateFormat.format(j.fechaInicio)}'),
                Text('Estado: ${j.estado.toUpperCase()}', style: TextStyle(color: Colors.grey.shade700)),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Botón rápido para emitir PDF
                IconButton(
                  icon: const Icon(Icons.picture_as_pdf, color: AppTheme.rojoLindo),
                  tooltip: 'Generar PDF',
                  onPressed: () async {
                    final db = DatabaseHelper.instance;
                    final partidas = await db.getPartidasPorJornada(j.id);
                    final premios = await db.getPremiosPorJornada(j.id);
                    final jugadores = await db.getJugadores();
                    PdfReportService.imprimirReporteJornada(
                      jornada: j,
                      partidas: partidas,
                      premios: premios,
                      jugadores: jugadores,
                    );
                  },
                ),
                // Botón para eliminar jornada
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.grey),
                  tooltip: 'Eliminar Jornada',
                  onPressed: () => _confirmarEliminarJornada(j),
                ),
                const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
              ],
            ),
            onTap: () async {
              // Navegar al detalle con capacidad de edición
              final modificado = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (ctx) => DetalleJornadaScreen(jornada: j),
                ),
              );
              if (modificado == true) {
                _cargarDatos();
                widget.controller.recargarDatosJornada();
              }
            },
          ),
        );
      },
    );
  }

  Widget _buildListaPartidas() {
    if (_todasLasPartidas.isEmpty) {
      return const Center(child: Text('No hay partidas registradas.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _todasLasPartidas.length,
      itemBuilder: (context, index) {
        final p = _todasLasPartidas[index];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              backgroundColor: AppTheme.verdeBandera,
              child: Text('#${p.numeroPartida}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            title: Text('Partida #${p.numeroPartida}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text('Fecha: ${_dateFormat.format(p.fechaInicio)}'),
                Text('Cartas Cantadas: ${p.cartasCantadas.length} / 54 | Estado: ${p.estado}'),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Botón rápido para emitir PDF
                IconButton(
                  icon: const Icon(Icons.picture_as_pdf, color: AppTheme.rojoLindo),
                  tooltip: 'Generar PDF',
                  onPressed: () async {
                    final db = DatabaseHelper.instance;
                    final premios = await db.getPremiosPorPartida(p.id);
                    PdfReportService.imprimirReportePartida(
                      partida: p,
                      premios: premios,
                    );
                  },
                ),
                // Botón para eliminar partida
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.grey),
                  tooltip: 'Eliminar Partida',
                  onPressed: () => _confirmarEliminarPartida(p),
                ),
                const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
              ],
            ),
            onTap: () async {
              // Navegar al detalle con capacidad de edición
              final modificado = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (ctx) => DetallePartidaScreen(partida: p),
                ),
              );
              if (modificado == true) {
                _cargarDatos();
                widget.controller.recargarDatosJornada();
              }
            },
          ),
        );
      },
    );
  }

  Future<void> _confirmarEliminarJornada(JornadaModel j) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Eliminar Jornada "${j.titulo}"?'),
        content: const Text(
          'Se eliminará esta jornada, junto con todas sus partidas y premios registrados.\n\n¿Deseas continuar?',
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
      await widget.controller.eliminarJornada(j.id);
      await _cargarDatos();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Jornada eliminada.'), backgroundColor: AppTheme.rojoLindo),
        );
      }
    }
  }

  Future<void> _confirmarEliminarPartida(PartidaModel p) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Eliminar Partida #${p.numeroPartida}?'),
        content: const Text(
          'Se eliminará esta partida y todos los premios asociados a ella.\n\n¿Deseas continuar?',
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
      await widget.controller.eliminarPartida(p.id);
      await _cargarDatos();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Partida eliminada.'), backgroundColor: AppTheme.rojoLindo),
        );
      }
    }
  }

  Future<void> _confirmarReiniciarTodo({required bool conservarJugadores}) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar Historial Completo?'),
        content: Text(
          conservarJugadores
              ? 'Se eliminarán todas las jornadas, partidas y premios, pero se mantendrá la lista de participantes registrados.'
              : 'Se eliminarán ABSOLUTAMENTE TODOS los datos del sistema: jornadas, partidas, premios y jugadores.\n\nEsta acción no se puede deshacer.',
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
      await widget.controller.reiniciarTodoCompleto(conservarJugadores: conservarJugadores);
      await _cargarDatos();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Historial eliminado exitosamente.'), backgroundColor: AppTheme.rojoLindo),
        );
      }
    }
  }
}
