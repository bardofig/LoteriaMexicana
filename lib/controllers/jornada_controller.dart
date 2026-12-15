import 'package:flutter/foundation.dart';
import '../models/jornada_model.dart';
import '../models/jugador_model.dart';
import '../models/partida_model.dart';
import '../models/premio_ganador_model.dart';
import '../services/cantador_tts_service.dart';
import '../services/database_helper.dart';

/// Controlador maestro de la Jornada (Sesión de juego multi-partida).
class JornadaController extends ChangeNotifier {
  JornadaModel? _jornadaActual;
  List<JugadorModel> _jugadores = [];
  List<PartidaModel> _partidas = [];
  List<PremioGanadorModel> _todosLosPremios = [];
  bool _cargando = false;

  JornadaModel? get jornadaActual => _jornadaActual;
  List<JugadorModel> get jugadores => List.unmodifiable(_jugadores);
  List<PartidaModel> get partidas => List.unmodifiable(_partidas);
  List<PremioGanadorModel> get todosLosPremios => List.unmodifiable(_todosLosPremios);
  bool get cargando => _cargando;
  bool get hayJornadaActiva => _jornadaActual != null && _jornadaActual!.estado != 'finalizada';

  /// Obtiene la última partida no finalizada de la jornada (para reanudar donde se quedó)
  PartidaModel? get partidaInconclusa {
    try {
      return _partidas.cast<PartidaModel?>().lastWhere(
        (p) => p != null && p.estado != 'finalizada' && p.cartasCantadas.length < 54,
        orElse: () => null,
      );
    } catch (_) {
      return null;
    }
  }

  /// Carga la jornada activa o inicializa el listado de jugadores globales.
  Future<void> inicializar() async {
    _cargando = true;
    notifyListeners();

    _jugadores = await DatabaseHelper.instance.getJugadores();
    _jornadaActual = await DatabaseHelper.instance.getJornadaActiva();

    if (_jornadaActual != null) {
      await recargarDatosJornada();
    }

    _cargando = false;
    notifyListeners();
  }

  Future<void> recargarDatosJornada() async {
    if (_jornadaActual == null) return;
    _partidas = await DatabaseHelper.instance.getPartidasPorJornada(_jornadaActual!.id);
    _todosLosPremios = await DatabaseHelper.instance.getPremiosPorJornada(_jornadaActual!.id);
    _jugadores = await DatabaseHelper.instance.getJugadores();
    notifyListeners();
  }

  /// Crea una nueva Jornada de Lotería.
  Future<JornadaModel> iniciarNuevaJornada({
    required String titulo,
    List<String>? jugadoresSeleccionadosIds,
    String? notas,
  }) async {
    final nuevaJornada = JornadaModel(
      id: "jornada_${DateTime.now().millisecondsSinceEpoch}",
      titulo: titulo.trim().isEmpty ? "Jornada Tradicional" : titulo.trim(),
      fechaInicio: DateTime.now(),
      estado: 'activa',
      jugadoresIds: jugadoresSeleccionadosIds ?? _jugadores.map((j) => j.id).toList(),
      notas: notas,
    );

    await DatabaseHelper.instance.insertJornada(nuevaJornada);
    _jornadaActual = nuevaJornada;
    _partidas = [];
    _todosLosPremios = [];
    notifyListeners();
    return nuevaJornada;
  }

  /// Registra un nuevo jugador (permitido en cualquier instante de la jornada).
  Future<JugadorModel> registrarJugador({
    required String nombre,
    String? alias,
    String? telefono,
  }) async {
    final nombreLimpio = nombre.trim();

    // Protección anti-duplicados por eco o doble toque en ráfaga
    final yaExiste = _jugadores.cast<JugadorModel?>().firstWhere(
      (j) => j?.nombre.toLowerCase().trim() == nombreLimpio.toLowerCase(),
      orElse: () => null,
    );
    if (yaExiste != null) {
      // Si ya está en la lista de jugadores, solo asegurarse de que esté vinculado a la jornada
      if (_jornadaActual != null && !_jornadaActual!.jugadoresIds.contains(yaExiste.id)) {
        final nuevaLista = List<String>.from(_jornadaActual!.jugadoresIds)..add(yaExiste.id);
        _jornadaActual = _jornadaActual!.copyWith(jugadoresIds: nuevaLista);
        await DatabaseHelper.instance.updateJornada(_jornadaActual!);
        notifyListeners();
      }
      return yaExiste;
    }

    final nuevo = JugadorModel(
      id: "jugador_${DateTime.now().millisecondsSinceEpoch}",
      nombre: nombreLimpio,
      alias: alias?.trim(),
      telefono: telefono?.trim(),
      fechaRegistro: DateTime.now(),
      activo: true,
    );

    await DatabaseHelper.instance.insertJugador(nuevo);
    _jugadores.add(nuevo);

    // Si hay una jornada activa, vincularlo de inmediato a la lista de participantes
    if (_jornadaActual != null && !_jornadaActual!.jugadoresIds.contains(nuevo.id)) {
      final nuevaLista = List<String>.from(_jornadaActual!.jugadoresIds)..add(nuevo.id);
      _jornadaActual = _jornadaActual!.copyWith(jugadoresIds: nuevaLista);
      await DatabaseHelper.instance.updateJornada(_jornadaActual!);
    }

    notifyListeners();
    return nuevo;
  }

  /// Permite actualizar la información de un jugador existente.
  Future<bool> actualizarJugador(JugadorModel jugadorActualizado) async {
    try {
      await DatabaseHelper.instance.updateJugador(jugadorActualizado);
      final idx = _jugadores.indexWhere((j) => j.id == jugadorActualizado.id);
      if (idx != -1) {
        _jugadores[idx] = jugadorActualizado;
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Elimina un jugador de la base de datos y de la jornada actual.
  Future<bool> eliminarJugador(String jugadorId) async {
    try {
      await DatabaseHelper.instance.deleteJugador(jugadorId);
      _jugadores.removeWhere((j) => j.id == jugadorId);

      if (_jornadaActual != null && _jornadaActual!.jugadoresIds.contains(jugadorId)) {
        final nuevaLista = List<String>.from(_jornadaActual!.jugadoresIds)..remove(jugadorId);
        _jornadaActual = _jornadaActual!.copyWith(jugadoresIds: nuevaLista);
        await DatabaseHelper.instance.updateJornada(_jornadaActual!);
      }

      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Permite reordenar jugadores con gestos Drag & Drop.
  void reordenarJugadores(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = _jugadores.removeAt(oldIndex);
    _jugadores.insert(newIndex, item);
    notifyListeners();
  }

  /// Verifica si hay alguna partida en curso.
  bool get tienePartidaEnCurso {
    return _partidas.any((p) => p.estado == 'en_progreso' || p.estado == 'cantando' || p.estado == 'pausada');
  }

  /// Intenta finalizar la sesión por comando de voz o botón.
  /// Aplica la regla inviolable: NO se puede finalizar si la última partida no ha terminado.
  Future<bool> solicitarFinalizarSesion() async {
    if (_jornadaActual == null) return false;

    // 1. Validar si la última partida está inconclusa
    if (tienePartidaEnCurso) {
      await CantadorTtsService.instance.cantarAdvertenciaPartidaActiva();
      return false;
    }

    // 2. Finalizar la jornada
    _jornadaActual = _jornadaActual!.copyWith(
      estado: 'finalizada',
      fechaFin: DateTime.now(),
    );

    await DatabaseHelper.instance.updateJornada(_jornadaActual!);
    await CantadorTtsService.instance.cantarCierreSesion();
    notifyListeners();
    return true;
  }

  /// Elimina una partida individual y sus premios asociados.
  Future<bool> eliminarPartida(String partidaId) async {
    try {
      await DatabaseHelper.instance.deletePartida(partidaId);
      _partidas.removeWhere((p) => p.id == partidaId);
      _todosLosPremios.removeWhere((premio) => premio.partidaId == partidaId);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Elimina una jornada completa con todas sus partidas y premios.
  Future<bool> eliminarJornada(String jornadaId) async {
    try {
      await DatabaseHelper.instance.deleteJornada(jornadaId);
      if (_jornadaActual?.id == jornadaId) {
        _jornadaActual = null;
        _partidas.clear();
        _todosLosPremios.clear();
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Reinicia y elimina todo completo del sistema.
  Future<bool> reiniciarTodoCompleto({bool conservarJugadores = false}) async {
    try {
      await DatabaseHelper.instance.eliminarTodoCompleto(conservarJugadores: conservarJugadores);
      _jornadaActual = null;
      _partidas.clear();
      _todosLosPremios.clear();
      if (!conservarJugadores) {
        _jugadores.clear();
      } else {
        _jugadores = await DatabaseHelper.instance.getJugadores();
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}
