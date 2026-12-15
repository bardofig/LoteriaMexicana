import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../controllers/club_controller.dart';
import '../../controllers/jornada_controller.dart';
import '../../core/app_theme.dart';
import '../../models/jugador_model.dart';
import '../../models/tabla_loteria_model.dart';
import '../../services/pdf_report_service.dart';
import 'escaner_tabla_screen.dart';
import 'verificacion_tabla_screen.dart';

/// Pantalla de detalle y edición de un Socio del Club, sus tablas 4x4 y su ficha PDF.
class SocioDetalleScreen extends StatefulWidget {
  final JugadorModel socio;
  final JornadaController jornadaController;
  final ClubController clubController;

  const SocioDetalleScreen({
    super.key,
    required this.socio,
    required this.jornadaController,
    required this.clubController,
  });

  @override
  State<SocioDetalleScreen> createState() => _SocioDetalleScreenState();
}

class _SocioDetalleScreenState extends State<SocioDetalleScreen> {
  late JugadorModel _socio;
  late TextEditingController _nombreCtrl;
  late TextEditingController _aliasCtrl;
  late TextEditingController _telefonoCtrl;
  late bool _activo;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _socio = widget.socio;
    _nombreCtrl = TextEditingController(text: _socio.nombre);
    _aliasCtrl = TextEditingController(text: _socio.alias ?? '');
    _telefonoCtrl = TextEditingController(text: _socio.telefono ?? '');
    _activo = _socio.activo;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _aliasCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardarSocio() async {
    final nombre = _nombreCtrl.text.trim();
    if (nombre.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El nombre del socio es obligatorio.'),
          backgroundColor: AppTheme.rojoLindo,
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    final actualizado = _socio.copyWith(
      nombre: nombre,
      alias: _aliasCtrl.text.trim().isNotEmpty ? _aliasCtrl.text.trim() : null,
      telefono:
          _telefonoCtrl.text.trim().isNotEmpty ? _telefonoCtrl.text.trim() : null,
      activo: _activo,
    );

    await widget.jornadaController.actualizarJugador(actualizado);
    if (mounted) {
      setState(() {
        _socio = actualizado;
        _guardando = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Datos del socio actualizados.'),
          backgroundColor: AppTheme.verdeBandera,
        ),
      );
    }
  }

  Future<void> _escanearTabla() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EscanerTablaScreen(
          clubController: widget.clubController,
          socio: _socio,
        ),
      ),
    );
  }

  Future<void> _agregarTablaManual() async {
    final sig = await widget.clubController.siguienteNumeroTabla();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VerificacionTablaScreen(
          clubController: widget.clubController,
          socio: _socio,
          numeroTablaSugerido: sig,
        ),
      ),
    );
  }

  Future<void> _editarTabla(TablaLoteriaModel tabla) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VerificacionTablaScreen(
          clubController: widget.clubController,
          socio: _socio,
          tablaExistente: tabla,
          numeroTablaSugerido: tabla.numeroTabla,
        ),
      ),
    );
  }

  Future<void> _eliminarTabla(TablaLoteriaModel tabla) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Eliminar ${tabla.etiqueta}?'),
        content: const Text('La tabla se eliminará de los registros de este socio.'),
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
      await widget.clubController.eliminarTabla(tabla.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.clubController,
      builder: (context, _) {
        final tablas = widget.clubController.tablasPorSocio(_socio.id);
        final premios = widget.jornadaController.todosLosPremios
            .where((p) => p.jugadorId == _socio.id)
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(_socio.nombre),
            actions: [
              IconButton(
                icon: const Icon(Icons.picture_as_pdf),
                tooltip: 'Generar Ficha PDF del Socio',
                onPressed: () {
                  PdfReportService.imprimirFichaJugador(
                    jugador: _socio,
                    premios: premios,
                    tituloJornada: widget.jornadaController.jornadaActual?.titulo,
                    tablas: tablas,
                  );
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Edición de datos del socio
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Datos del Socio',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _nombreCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nombre completo',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _aliasCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Alias / Apodo',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _telefonoCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Teléfono',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Socio activo en el club'),
                        value: _activo,
                        activeThumbColor: AppTheme.verdeBandera,
                        onChanged: (v) => setState(() => _activo = v),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.verdeBandera),
                          icon: _guardando
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                )
                              : const Icon(Icons.save, color: Colors.white),
                          label: const Text('Guardar Cambios del Socio',
                              style: TextStyle(color: Colors.white)),
                          onPressed: _guardando ? null : _guardarSocio,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Tablas registradas del socio
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tablas Registradas (${tablas.length})',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.grid_on, size: 16),
                        label: const Text('Manual'),
                        onPressed: _agregarTablaManual,
                      ),
                      const SizedBox(width: 6),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.rosaMexicano,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                        ),
                        icon: const Icon(Icons.qr_code_scanner,
                            size: 18, color: Colors.white),
                        label: const Text('Escanear',
                            style: TextStyle(color: Colors.white)),
                        onPressed: _escanearTabla,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (tablas.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(Icons.grid_off,
                            size: 46, color: Colors.grey),
                        const SizedBox(height: 8),
                        const Text(
                          'Este socio aún no tiene tablas registradas.',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Escanea una tabla física con la cámara o agrégala manualmente para que el motor detecte sus premios en automático.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.camera_alt,
                              color: Colors.white),
                          label: const Text('Escanear Primera Tabla',
                              style: TextStyle(color: Colors.white)),
                          onPressed: _escanearTabla,
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...tablas.map((t) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      onTap: () => _editarTabla(t),
                      leading: CircleAvatar(
                        backgroundColor: t.activaEnSesion
                            ? AppTheme.verdeBandera
                            : Colors.grey.shade400,
                        child: Text(
                          '#${t.numeroTabla}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12),
                        ),
                      ),
                      title: Text(
                        t.etiqueta,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        t.activaEnSesion
                            ? 'Jugando en esta sesión • Toca para ver/editar'
                            : 'En pausa (no juega esta ronda)',
                        style: TextStyle(
                          fontSize: 12,
                          color: t.activaEnSesion
                              ? AppTheme.verdeBandera
                              : Colors.grey,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Switch(
                            value: t.activaEnSesion,
                            activeThumbColor: AppTheme.verdeBandera,
                            onChanged: (v) {
                              HapticFeedback.selectionClick();
                              widget.clubController.toggleTablaActiva(t, v);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: AppTheme.rojoLindo),
                            onPressed: () => _eliminarTabla(t),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
