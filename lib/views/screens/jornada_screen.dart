import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_theme.dart';
import '../../controllers/club_controller.dart';
import '../../controllers/jornada_controller.dart';
import '../../controllers/partida_controller.dart';
import '../../models/jugador_model.dart';
import '../../services/cantador_tts_service.dart';
import '../../services/escucha_voz_service.dart';
import '../../services/pdf_report_service.dart';
import '../widgets/pdf_acciones_sheet.dart';
import 'club_config_screen.dart';
import 'partida_screen.dart';
import 'historial_consultas_screen.dart';
import 'socio_detalle_screen.dart';

/// Pantalla principal de gestión de la Sesión de Lotería y sus socios participantes.
/// Equipada con gestos: Drag & Drop, Dismissible (deslizar para acción), Pull-to-refresh y Long Press.
class JornadaScreen extends StatefulWidget {
  final JornadaController controller;
  final ClubController? clubController;

  const JornadaScreen({
    super.key,
    required this.controller,
    this.clubController,
  });

  @override
  State<JornadaScreen> createState() => _JornadaScreenState();
}

class _JornadaScreenState extends State<JornadaScreen> {
  final TextEditingController _nuevoJugadorCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_actualizar);
    if (EscuchaVozService.instance.estaActivo) {
      _iniciarEscuchaVozJornada();
    }
  }

  void _actualizar() {
    if (mounted) setState(() {});
  }

  void _iniciarEscuchaVozJornada() {
    final escucha = EscuchaVozService.instance;

    escucha.onSolicitarAgregarJugadorPorVoz = () async {
      HapticFeedback.mediumImpact();
      await CantadorTtsService.instance.preguntarNombreNuevoJugador();
      escucha.activarModoCapturaNombre();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Diga el nombre del nuevo participante...'),
            backgroundColor: AppTheme.azulAnil,
            duration: Duration(seconds: 4),
          ),
        );
      }
    };

    escucha.onNombreJugadorDictado = (nombre) async {
      HapticFeedback.heavyImpact();
      await widget.controller.registrarJugador(nombre: nombre);
      await CantadorTtsService.instance.confirmarJugadorAgregado(nombre);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Jugador "$nombre" agregado con éxito por voz.'),
            backgroundColor: AppTheme.verdeBandera,
          ),
        );
      }
    };

    escucha.onIniciarPartidaDetectado = () {
      _abrirPartida();
    };

    escucha.onSolicitarNuevaPartidaDetectado = () {
      _abrirPartida();
    };

    escucha.onFinalizarSesionDetectado = () {
      widget.controller.solicitarFinalizarSesion();
    };

    escucha.iniciarEscuchaContinua();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_actualizar);
    _nuevoJugadorCtrl.dispose();
    super.dispose();
  }

  Future<void> _dialogoAgregarJugador() async {
    HapticFeedback.lightImpact();
    _nuevoJugadorCtrl.clear();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Agregar Jugador a la Jornada'),
        content: TextField(
          controller: _nuevoJugadorCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nombre del participante',
            hintText: 'Ej. Don Pepe, Lupita...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rosaMexicano),
            onPressed: () async {
              final nombre = _nuevoJugadorCtrl.text.trim();
              if (nombre.isNotEmpty) {
                await widget.controller.registrarJugador(nombre: nombre);
                if (mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Guardar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarEliminarJugador(JugadorModel jugador) async {
    HapticFeedback.mediumImpact();
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppTheme.rojoLindo),
            SizedBox(width: 8),
            Text('Eliminar Jugador'),
          ],
        ),
        content: Text(
          '¿Estás seguro de que deseas eliminar a "${jugador.nombre}"?\n\nSe removerá de la lista de participantes de esta jornada.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rojoLindo),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      HapticFeedback.heavyImpact();
      final exito = await widget.controller.eliminarJugador(jugador.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              exito ? 'Jugador "${jugador.nombre}" eliminado correctamente.' : 'No se pudo eliminar el jugador.',
            ),
            backgroundColor: exito ? AppTheme.verdeBandera : AppTheme.rojoLindo,
          ),
        );
      }
    }
  }

  Future<void> _dialogoEditarJugador(JugadorModel jugador) async {
    final nombreCtrl = TextEditingController(text: jugador.nombre);
    final aliasCtrl = TextEditingController(text: jugador.alias ?? '');

    final guardado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar Participante'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nombreCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: aliasCtrl,
              decoration: const InputDecoration(
                labelText: 'Alias / Apodo (opcional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rosaMexicano),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Guardar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (guardado == true && nombreCtrl.text.trim().isNotEmpty && mounted) {
      final actualizado = jugador.copyWith(
        nombre: nombreCtrl.text.trim(),
        alias: aliasCtrl.text.trim().isNotEmpty ? aliasCtrl.text.trim() : null,
      );
      await widget.controller.actualizarJugador(actualizado);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Datos del participante actualizados.'),
            backgroundColor: AppTheme.verdeBandera,
          ),
        );
      }
    }
    nombreCtrl.dispose();
    aliasCtrl.dispose();
  }

  void _mostrarDetallesJugador(JugadorModel jugador) {
    HapticFeedback.mediumImpact();
    final premios = widget.controller.todosLosPremios.where((p) => p.jugadorId == jugador.id).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppTheme.rosaMexicano,
                    radius: 26,
                    child: Text(
                      jugador.nombre.isNotEmpty ? jugador.nombre[0].toUpperCase() : '?',
                      style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(jugador.nombre, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        if (jugador.alias != null && jugador.alias!.isNotEmpty)
                          Text('Alias: "${jugador.alias}"', style: const TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
                        Text('Total de Premios: ${premios.length}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Botones de acción rápida: Editar, Imprimir PDF y Eliminar
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.verdeBandera,
                        side: const BorderSide(color: AppTheme.verdeBandera),
                      ),
                      icon: const Icon(Icons.picture_as_pdf, size: 18),
                      label: const Text('Ficha PDF', style: TextStyle(fontSize: 12)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        PdfReportService.imprimirFichaJugador(
                          jugador: jugador,
                          premios: premios,
                          tituloJornada: widget.controller.jornadaActual?.titulo,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.azulAnil,
                        side: const BorderSide(color: AppTheme.azulAnil),
                      ),
                      icon: const Icon(Icons.edit, size: 18),
                      label: const Text('Editar', style: TextStyle(fontSize: 12)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _dialogoEditarJugador(jugador);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.rojoLindo,
                        side: const BorderSide(color: AppTheme.rojoLindo),
                      ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Eliminar', style: TextStyle(fontSize: 12)),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _confirmarEliminarJugador(jugador);
                      },
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              const Text('Premios ganados en esta sesión:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (premios.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Aún no ha ganado premios en esta jornada.', style: TextStyle(color: Colors.grey)),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView(
                    shrinkWrap: true,
                    children: premios.map((p) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.star, color: AppTheme.doradoPremio),
                      title: Text(p.tipoPremio.toUpperCase()),
                      subtitle: Text('Carta: #${p.cartaCorteNumero} ${p.cartaCorteNombre}'),
                      trailing: p.montoPremio != null ? Text('\$${p.montoPremio!.toStringAsFixed(2)}') : null,
                    )).toList(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _abrirPartida() async {
    final j = widget.controller.jornadaActual;
    if (j == null) return;

    final partidaInconclusa = widget.controller.partidaInconclusa;
    final PartidaController partidaCtrl;

    if (partidaInconclusa != null) {
      // Reanuda la partida exactamente donde se quedó
      partidaCtrl = PartidaController(
        jornadaId: j.id,
        numeroPartida: partidaInconclusa.numeroPartida,
      );
      await partidaCtrl.cargarPartidaExistente(partidaInconclusa);
    } else {
      // Inicia una nueva partida con preferencias del Club
      final numPartida = widget.controller.partidas.length + 1;
      partidaCtrl = PartidaController(
        jornadaId: j.id,
        numeroPartida: numPartida,
        velocidadInicial:
            widget.clubController?.club.velocidadDefaultSegundos ?? 4.0,
      );
      partidaCtrl.setIncluirCopla(
        widget.clubController?.club.incluirCoplaDefault ?? false,
      );
      await partidaCtrl.inicializarPartida();
    }

    await widget.controller.recargarDatosJornada();

    if (mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (ctx) => PartidaScreen(
            controller: partidaCtrl,
            jornadaController: widget.controller,
            clubController: widget.clubController,
            onFinalizarSesionSolicitada: _finalizarSesionYMostrarPdf,
          ),
        ),
      );
      await widget.controller.recargarDatosJornada();
      if (EscuchaVozService.instance.estaActivo) {
        _iniciarEscuchaVozJornada();
      }
    }
  }

  Future<void> _finalizarSesionYMostrarPdf() async {
    final c = widget.controller;
    final jornadaCerrando = c.jornadaActual;
    if (jornadaCerrando == null) return;

    final exito = await c.solicitarFinalizarSesion();
    if (!exito) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '¡Atención! Hay una partida activa. Termina la partida antes de finalizar la sesión.',
            ),
            backgroundColor: AppTheme.rojoLindo,
          ),
        );
      }
      return;
    }

    final jornadaFinal = c.jornadaActual ?? jornadaCerrando;
    final pdfBytes = await PdfReportService.generarPdfJornada(
      jornada: jornadaFinal,
      partidas: c.partidas,
      premios: c.todosLosPremios,
      jugadores: c.jugadores,
      club: widget.clubController?.club,
      reglas: widget.clubController?.reglas,
    );

    if (!mounted) return;
    await PdfAccionesSheet.mostrar(
      context,
      pdfBytes: pdfBytes,
      nombreArchivo: 'Resumen_Sesion_${jornadaFinal.titulo}.pdf',
      titulo: '¡Sesión de Lotería Finalizada!',
      subtitulo:
          '${c.partidas.length} partidas • ${c.todosLosPremios.length} premios otorgados',
    );
  }

  Future<void> _confirmarEliminarPartidaInconclusa() async {
    final partida = widget.controller.partidaInconclusa;
    if (partida == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Descartar Partida #${partida.numeroPartida}?'),
        content: const Text('Esta partida está incompleta. Si la descartas, se eliminará su progreso y podrás cantar una nueva desde cero.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rojoLindo),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, Descartar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      await widget.controller.eliminarPartida(partida.id);
      await widget.controller.recargarDatosJornada();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Partida descartada con éxito.'), backgroundColor: Colors.orange),
        );
      }
    }
  }

  Future<void> _confirmarReiniciarTodo() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar TODO el historial?'),
        content: const Text(
          'Se eliminarán todas las jornadas, partidas y premios registrados.\n\nEsta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rojoLindo),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, Eliminar Todo', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      await widget.controller.reiniciarTodoCompleto(conservarJugadores: false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Se ha eliminado todo el historial de la aplicación.'), backgroundColor: AppTheme.rojoLindo),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final jornada = c.jornadaActual;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.clubController?.club.nombre ?? 'Club de Lotería Mexicana'),
        actions: [
          if (widget.clubController != null)
            IconButton(
              icon: const Icon(Icons.storefront),
              tooltip: 'Perfil del Club',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClubConfigScreen(clubController: widget.clubController!),
                  ),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.history_edu),
            tooltip: 'Historial y Consultas',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (ctx) => HistorialConsultasScreen(controller: widget.controller),
                ),
              );
            },
          ),
          if (jornada != null)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              tooltip: 'Resumen PDF de Sesión',
              onPressed: () async {
                final bytes = await PdfReportService.generarPdfJornada(
                  jornada: jornada,
                  partidas: c.partidas,
                  premios: c.todosLosPremios,
                  jugadores: c.jugadores,
                  club: widget.clubController?.club,
                  reglas: widget.clubController?.reglas,
                );
                if (context.mounted) {
                  PdfAccionesSheet.mostrar(
                    context,
                    pdfBytes: bytes,
                    nombreArchivo: 'Resumen_Sesion_${jornada.titulo}.pdf',
                    titulo: 'Reporte PDF de Sesión',
                    subtitulo: '${c.partidas.length} partidas • ${c.todosLosPremios.length} premios',
                  );
                }
              },
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: 'Más opciones',
            onSelected: (val) {
              if (val == 'reiniciar_todo') {
                _confirmarReiniciarTodo();
              }
            },
            itemBuilder: (ctx) => [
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
      ),
      body: c.cargando
          ? const Center(child: CircularProgressIndicator())
          : jornada == null
              ? _buildSinJornadaActiva()
              : RefreshIndicator(
                  onRefresh: () => c.recargarDatosJornada(),
                  child: _buildJornadaActiva(jornada),
                ),
    );
  }

  Widget _buildSinJornadaActiva() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.celebration, size: 80, color: AppTheme.rosaMexicano),
            const SizedBox(height: 16),
            const Text('¡Bienvenido a la Lotería!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'Inicia una jornada para comenzar a cantar partidas y registrar a los ganadores.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.rosaMexicano,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
              ),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('INICIAR NUEVA JORNADA', style: TextStyle(color: Colors.white, fontSize: 16)),
              onPressed: () async {
                await widget.controller.iniciarNuevaJornada(
                  titulo: "Jornada Tradicional",
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJornadaActiva(dynamic jornada) {
    final c = widget.controller;
    final club = widget.clubController?.club;
    final logoPath = club?.logoPath;
    final logoExiste = logoPath != null && File(logoPath).existsSync();
    final tablasActivasCount = widget.clubController?.tablasActivas.length ?? 0;

    return Column(
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.rosaMexicano, Color(0xFFC2185B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: AppTheme.rosaMexicano.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (logoExiste) ...[
                    CircleAvatar(
                      radius: 20,
                      backgroundImage: FileImage(File(logoPath)),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(jornada.titulo, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        if (club != null && club.ubicacion.isNotEmpty)
                          Text(
                            club.ubicacion,
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
                    child: Text(jornada.estado.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _statItem('Partidas', '${c.partidas.length}'),
                  _statItem('Socios', '${c.jugadores.length}'),
                  _statItem('Tablas', '$tablasActivasCount'),
                  _statItem('Premios', '${c.todosLosPremios.length}'),
                ],
              ),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Participantes (Arrastra para reordenar):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              TextButton.icon(
                icon: const Icon(Icons.person_add, size: 18, color: AppTheme.verdeBandera),
                label: const Text('Añadir Jugador', style: TextStyle(color: AppTheme.verdeBandera)),
                onPressed: _dialogoAgregarJugador,
              ),
            ],
          ),
        ),

        Expanded(
          child: c.jugadores.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.group_outlined, size: 48, color: Colors.grey),
                      const SizedBox(height: 8),
                      const Text('No hay jugadores registrados aún.'),
                      TextButton(onPressed: _dialogoAgregarJugador, child: const Text('Registrar el primer jugador')),
                    ],
                  ),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: c.jugadores.length,
                  onReorder: (oldIndex, newIndex) {
                    HapticFeedback.lightImpact();
                    c.reordenarJugadores(oldIndex, newIndex);
                  },
                  itemBuilder: (context, index) {
                    final jugador = c.jugadores[index];
                    final premiosJugador = c.todosLosPremios.where((p) => p.jugadorId == jugador.id).length;

                    return Dismissible(
                      key: ValueKey(jugador.id),
                      direction: DismissDirection.horizontal,
                      background: Container(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.only(left: 20),
                        color: Colors.orange,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.info, color: Colors.white),
                            SizedBox(width: 8),
                            Text('Ver Ficha', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                            Text('Eliminar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            SizedBox(width: 8),
                            Icon(Icons.delete_forever, color: Colors.white),
                          ],
                        ),
                      ),
                      confirmDismiss: (dir) async {
                        if (dir == DismissDirection.startToEnd) {
                          _mostrarDetallesJugador(jugador);
                          return false;
                        } else {
                          await _confirmarEliminarJugador(jugador);
                          return false; // El controller actualiza la lista
                        }
                      },
                      child: Card(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        child: ListTile(
                          onTap: () {
                            if (widget.clubController != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SocioDetalleScreen(
                                    socio: jugador,
                                    jornadaController: widget.controller,
                                    clubController: widget.clubController!,
                                  ),
                                ),
                              );
                            } else {
                              _mostrarDetallesJugador(jugador);
                            }
                          },
                          onLongPress: () => _mostrarDetallesJugador(jugador),
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.amarilloCempasuchil,
                            child: Text(
                              jugador.nombre.isNotEmpty ? jugador.nombre[0].toUpperCase() : '?',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                            ),
                          ),
                          title: Text(jugador.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            jugador.alias != null && jugador.alias!.isNotEmpty
                                ? 'Alias: ${jugador.alias} | Premios: $premiosJugador'
                                : 'Premios en la jornada: $premiosJugador',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppTheme.rojoLindo),
                                tooltip: 'Eliminar participante',
                                onPressed: () => _confirmarEliminarJugador(jugador),
                              ),
                              const Icon(Icons.drag_handle, color: Colors.grey),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, -3)),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.rojoLindo,
                    side: const BorderSide(color: AppTheme.rojoLindo),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: const Text('Finalizar Sesión'),
                  onPressed: () async {
                    HapticFeedback.mediumImpact();
                    await _finalizarSesionYMostrarPdf();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.partidaInconclusa != null ? AppTheme.amarilloCempasuchil : AppTheme.verdeBandera,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: Icon(c.partidaInconclusa != null ? Icons.play_arrow : Icons.play_circle_fill, color: Colors.white),
                      label: Text(
                        c.partidaInconclusa != null
                            ? 'Continuar Partida #${c.partidaInconclusa!.numeroPartida}'
                            : 'Cantar Partida #${c.partidas.length + 1}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      onPressed: _abrirPartida,
                    ),
                    if (c.partidaInconclusa != null) ...[
                      const SizedBox(height: 4),
                      TextButton.icon(
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero),
                        icon: const Icon(Icons.delete_outline, size: 14, color: AppTheme.rojoLindo),
                        label: const Text('Descartar partida inconclusa', style: TextStyle(fontSize: 11, color: AppTheme.rojoLindo)),
                        onPressed: _confirmarEliminarPartidaInconclusa,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statItem(String label, String valor) {
    return Column(
      children: [
        Text(valor, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}
