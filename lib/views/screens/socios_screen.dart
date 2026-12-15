import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../controllers/club_controller.dart';
import '../../controllers/jornada_controller.dart';
import '../../core/app_theme.dart';
import '../../models/jugador_model.dart';
import 'escaner_tabla_screen.dart';
import 'socio_detalle_screen.dart';

/// Módulo de Socios del Club: búsqueda, alta, edición, baja y administración de tablas 4x4.
class SociosScreen extends StatefulWidget {
  final JornadaController jornadaController;
  final ClubController clubController;

  const SociosScreen({
    super.key,
    required this.jornadaController,
    required this.clubController,
  });

  @override
  State<SociosScreen> createState() => _SociosScreenState();
}

class _SociosScreenState extends State<SociosScreen> {
  String _busqueda = '';
  bool _soloConTablasActivas = false;

  Future<void> _dialogoNuevoSocio() async {
    final nombreCtrl = TextEditingController();
    final aliasCtrl = TextEditingController();
    final telCtrl = TextEditingController();

    final creado = await showDialog<JugadorModel?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Registrar Nuevo Socio'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nombreCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nombre completo *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: aliasCtrl,
              decoration: const InputDecoration(
                labelText: 'Alias / Apodo (opcional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: telCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Teléfono (opcional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rosaMexicano),
            onPressed: () async {
              final n = nombreCtrl.text.trim();
              if (n.isEmpty) return;
              final socio = await widget.jornadaController.registrarJugador(
                nombre: n,
                alias: aliasCtrl.text.trim().isNotEmpty
                    ? aliasCtrl.text.trim()
                    : null,
                telefono: telCtrl.text.trim().isNotEmpty
                    ? telCtrl.text.trim()
                    : null,
              );
              if (ctx.mounted) Navigator.pop(ctx, socio);
            },
            child: const Text('Registrar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    nombreCtrl.dispose();
    aliasCtrl.dispose();
    telCtrl.dispose();

    if (creado != null && mounted) {
      await _abrirDetalleSocio(creado);
    }
  }

  Future<void> _abrirDetalleSocio(JugadorModel socio) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SocioDetalleScreen(
          socio: socio,
          jornadaController: widget.jornadaController,
          clubController: widget.clubController,
        ),
      ),
    );
  }

  Future<void> _confirmarEliminarSocio(JugadorModel socio) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Socio'),
        content: Text(
          '¿Deseas eliminar a "${socio.nombre}" y todas sus tablas registradas?',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rojoLindo),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (ok == true) {
      await widget.jornadaController.eliminarJugador(socio.id);
      await widget.clubController.eliminarTablasDeSocio(socio.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.jornadaController, widget.clubController]),
      builder: (context, _) {
        final q = _busqueda.toLowerCase().trim();
        final socios = widget.jornadaController.jugadores.where((s) {
          final tablas = widget.clubController.tablasPorSocio(s.id);
          if (_soloConTablasActivas && !tablas.any((t) => t.activaEnSesion)) {
            return false;
          }
          if (q.isEmpty) return true;
          return s.nombre.toLowerCase().contains(q) ||
              (s.alias?.toLowerCase().contains(q) ?? false) ||
              (s.telefono?.toLowerCase().contains(q) ?? false);
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Socios y Tablas'),
            actions: [
              IconButton(
                icon: Icon(
                  _soloConTablasActivas
                      ? Icons.filter_alt
                      : Icons.filter_alt_outlined,
                ),
                tooltip: 'Filtrar socios con tablas activas',
                onPressed: () => setState(
                    () => _soloConTablasActivas = !_soloConTablasActivas),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppTheme.rosaMexicano,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.person_add),
            label: const Text('Nuevo Socio'),
            onPressed: _dialogoNuevoSocio,
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Buscar socio por nombre, alias o teléfono...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _busqueda = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${socios.length} socios • ${widget.clubController.tablasActivas.length} tablas activas en juego',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: socios.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.group_outlined,
                                size: 56, color: Colors.grey),
                            const SizedBox(height: 10),
                            const Text('No hay socios que coincidan'),
                            const SizedBox(height: 8),
                            ElevatedButton.icon(
                              icon: const Icon(Icons.person_add,
                                  color: Colors.white),
                              label: const Text('Registrar Socio',
                                  style: TextStyle(color: Colors.white)),
                              onPressed: _dialogoNuevoSocio,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 88),
                        itemCount: socios.length,
                        itemBuilder: (context, idx) {
                          final socio = socios[idx];
                          final tablas =
                              widget.clubController.tablasPorSocio(socio.id);
                          final activas =
                              tablas.where((t) => t.activaEnSesion).length;

                          return Dismissible(
                            key: ValueKey('socio_${socio.id}'),
                            background: Container(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.only(left: 20),
                              color: AppTheme.azulAnil,
                              child: const Row(
                                children: [
                                  Icon(Icons.qr_code_scanner,
                                      color: Colors.white),
                                  SizedBox(width: 8),
                                  Text('Escanear Tabla',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                            secondaryBackground: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              color: AppTheme.rojoLindo,
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('Eliminar',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold)),
                                  SizedBox(width: 8),
                                  Icon(Icons.delete_forever,
                                      color: Colors.white),
                                ],
                              ),
                            ),
                            confirmDismiss: (dir) async {
                              if (dir == DismissDirection.startToEnd) {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EscanerTablaScreen(
                                      clubController: widget.clubController,
                                      socio: socio,
                                    ),
                                  ),
                                );
                                return false;
                              }
                              await _confirmarEliminarSocio(socio);
                              return false;
                            },
                            child: Card(
                              margin: const EdgeInsets.symmetric(vertical: 5),
                              child: ListTile(
                                onTap: () => _abrirDetalleSocio(socio),
                                leading: CircleAvatar(
                                  backgroundColor: socio.activo
                                      ? AppTheme.rosaMexicano
                                      : Colors.grey,
                                  child: Text(
                                    socio.nombre.isNotEmpty
                                        ? socio.nombre[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  socio.nombre,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  '${tablas.length} ${tablas.length == 1 ? "tabla" : "tablas"} ($activas activas)${socio.alias != null && socio.alias!.isNotEmpty ? " • ${socio.alias}" : ""}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.qr_code_scanner,
                                        color: AppTheme.rosaMexicano,
                                      ),
                                      tooltip: 'Escanear Tabla',
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => EscanerTablaScreen(
                                              clubController:
                                                  widget.clubController,
                                              socio: socio,
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const Icon(Icons.chevron_right),
                                  ],
                                ),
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
