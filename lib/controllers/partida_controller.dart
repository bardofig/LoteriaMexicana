import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/cartas_catalogo.dart';
import '../domain/evaluador_ganadores_engine.dart';
import '../models/carta_loteria_model.dart';
import '../models/jugador_model.dart';
import '../models/partida_model.dart';
import '../models/premio_ganador_model.dart';
import '../models/regla_premio_model.dart';
import '../models/tabla_loteria_model.dart';
import '../services/alerta_sonora_service.dart';
import '../services/barajador_service.dart';
import '../services/cantador_tts_service.dart';
import '../services/database_helper.dart';

enum EstadoPartida {
  noIniciada,
  iniciando, // "¡Se va y se corre!"
  cantando,
  pausada,
  intermedio, // Pausa larga para comida/botana
  finalizada,
}

/// Controlador central del ciclo de vida y mecánicas de una Partida de Lotería.
class PartidaController extends ChangeNotifier {
  final String jornadaId;
  final int numeroPartida;

  String? _partidaId;
  EstadoPartida _estado = EstadoPartida.noIniciada;
  List<int> _cartasBarajadas = [];
  final List<int> _cartasCantadas = [];
  int _indiceActual = -1;
  double _velocidadSegundos = 3.5;
  Timer? _timerCantado;
  bool _incluirCopla = false;

  final List<PremioGanadorModel> _ganadoresRegistrados = [];

  // Configuración del motor automático en tiempo real
  List<ReglaPremioModel> _reglasActivas = [];
  List<TablaLoteriaModel> _tablasActivas = [];
  Map<String, JugadorModel> _sociosPorId = {};
  final Set<String> _reglasYaGanadasIds = {};
  int? _autoReanudarSegundos;
  ResultadoEvaluacionCarta? _ultimoResultadoAutomatico;
  void Function(ResultadoEvaluacionCarta resultado)? onGanadoresAutomaticosDetectados;

  PartidaController({
    required this.jornadaId,
    required this.numeroPartida,
    double velocidadInicial = 4.0,
  }) {
    _velocidadSegundos = _normalizarVelocidad(velocidadInicial);
  }

  static double _normalizarVelocidad(double valor) {
    final redondeado = (valor * 2).round() / 2.0;
    return redondeado.clamp(0.5, 15.0);
  }

  // Getters
  String? get partidaId => _partidaId;
  EstadoPartida get estado => _estado;
  double get velocidadSegundos => _velocidadSegundos;
  List<int> get cartasBarajadas => List.unmodifiable(_cartasBarajadas);
  List<int> get cartasCantadas => List.unmodifiable(_cartasCantadas);
  int get indiceActual => _indiceActual;
  int get cartasRestantes => 54 - _cartasCantadas.length;
  bool get incluirCopla => _incluirCopla;
  List<PremioGanadorModel> get ganadoresRegistrados => List.unmodifiable(_ganadoresRegistrados);
  List<ReglaPremioModel> get reglasActivas => List.unmodifiable(_reglasActivas);
  List<TablaLoteriaModel> get tablasActivas => List.unmodifiable(_tablasActivas);
  Set<String> get reglasYaGanadasIds => Set.unmodifiable(_reglasYaGanadasIds);
  int? get autoReanudarSegundos => _autoReanudarSegundos;
  ResultadoEvaluacionCarta? get ultimoResultadoAutomatico => _ultimoResultadoAutomatico;

  /// Mapa de cartas ya cantadas -> posición exacta de salida (1..54).
  Map<int, int> get posicionesCartasCantadas {
    final mapa = <int, int>{};
    for (int i = 0; i < _cartasCantadas.length; i++) {
      mapa[_cartasCantadas[i]] = i + 1;
    }
    return mapa;
  }

  /// Devuelve la posición (1-based) en que salió [numeroCarta], o `null` si aún no sale.
  int? posicionDeCarta(int numeroCarta) {
    final idx = _cartasCantadas.indexOf(numeroCarta);
    return idx == -1 ? null : idx + 1;
  }

  /// Conecta las reglas 4x4 configuradas del club, las tablas activas y los socios
  /// para habilitar la detección automática de ganadores en tiempo real.
  void configurarMotorAutomatico({
    required List<ReglaPremioModel> reglasActivas,
    required List<TablaLoteriaModel> tablasActivas,
    required Map<String, JugadorModel> sociosPorId,
    int? autoReanudarSegundos,
  }) {
    _reglasActivas = reglasActivas.where((r) => r.activa).toList()
      ..sort((a, b) => a.ordenPrioridad.compareTo(b.ordenPrioridad));
    _tablasActivas = tablasActivas.where((t) => t.activaEnSesion).toList();
    _sociosPorId = Map<String, JugadorModel>.from(sociosPorId);
    _autoReanudarSegundos = autoReanudarSegundos;
    _sincronizarReglasYaGanadas();
    notifyListeners();
  }

  void _sincronizarReglasYaGanadas() {
    for (final p in _ganadoresRegistrados) {
      if (p.reglaPremioId != null && p.reglaPremioId!.isNotEmpty) {
        _reglasYaGanadasIds.add(p.reglaPremioId!);
      } else {
        for (final r in _reglasActivas) {
          if (r.codigo.toLowerCase() == p.tipoPremio.toLowerCase()) {
            _reglasYaGanadasIds.add(r.id);
          }
        }
      }
    }
  }

  CartaLoteriaModel? get cartaActual {
    if (_indiceActual >= 0 && _indiceActual < _cartasBarajadas.length) {
      final numero = _cartasBarajadas[_indiceActual];
      return CartasCatalogo.obtenerPorNumero(numero);
    }
    return null;
  }

  /// Lista de cartas que aún NO han sido cantadas en esta partida.
  List<CartaLoteriaModel> get cartasSinCantar {
    final cantadasSet = _cartasCantadas.toSet();
    return CartasCatalogo.cartas.where((c) => !cantadasSet.contains(c.numero)).toList();
  }

  /// Retorna un mapa consolidando los premios ganados agrupados por el nombre de cada jugador.
  /// Ejemplo: Bardo -> [Siete, Centro], Luis -> [Cuatro Esquinas], Cheli -> [Lotería]
  Map<String, List<PremioGanadorModel>> get premiosAgrupadosPorJugador {
    final Map<String, List<PremioGanadorModel>> mapa = {};
    for (final premio in _ganadoresRegistrados) {
      mapa.putIfAbsent(premio.nombreJugador, () => []);
      mapa[premio.nombreJugador]!.add(premio);
    }
    return mapa;
  }

  /// Retorna la lista de premios que aún no tienen ganador registrado.
  List<String> get premiosPendientes {
    if (_reglasActivas.isNotEmpty) {
      return _reglasActivas
          .where((r) => !_reglasYaGanadasIds.contains(r.id))
          .map((r) => r.codigo)
          .toList();
    }
    const todos = ['centro', 'cuatro_esquinas', 'siete', 'loteria'];
    final ganados = _ganadoresRegistrados.map((g) => g.tipoPremio).toSet();
    return todos.where((p) => !ganados.contains(p)).toList();
  }

  /// Lista completa de objetos [ReglaPremioModel] pendientes en esta partida.
  List<ReglaPremioModel> get reglasPendientes {
    return _reglasActivas
        .where((r) => !_reglasYaGanadasIds.contains(r.id))
        .toList();
  }

  /// Anuncia auditivamente los premios que continúan en disputa.
  Future<void> anunciarPremiosPendientes() async {
    if (_reglasActivas.isNotEmpty) {
      final nombres = reglasPendientes.map((r) => r.nombre).toList();
      await CantadorTtsService.instance.cantarPremiosPendientes(nombres);
      return;
    }
    final nombres = premiosPendientes.map((p) {
      switch (p) {
        case 'centro':
          return 'Centro o Centrito';
        case 'cuatro_esquinas':
          return 'Cuatro Esquinas';
        case 'siete':
          return 'Siete';
        case 'loteria':
          return 'Lotería';
        default:
          return p;
      }
    }).toList();
    await CantadorTtsService.instance.cantarPremiosPendientes(nombres);
  }

  /// Descarta una falsa alarma o cuando en la mesa responden que "aún no hay ganador".
  Future<void> descartarFalsaAlarma({String tipoPremio = "el premio"}) async {
    await CantadorTtsService.instance.cantarAunNoHayGanador(tipoPremio);
    reanudar();
  }

  DateTime _fechaInicio = DateTime.now();

  /// Inicializa la partida con barajeo aleatorio y persistencia en base de datos.
  Future<void> inicializarPartida() async {
    _partidaId = "partida_${DateTime.now().millisecondsSinceEpoch}";
    _fechaInicio = DateTime.now();
    _cartasBarajadas = BarajadorService.barajar54Cartas();
    _cartasCantadas.clear();
    _indiceActual = -1;
    _estado = EstadoPartida.noIniciada;

    final partidaModel = PartidaModel(
      id: _partidaId!,
      jornadaId: jornadaId,
      numeroPartida: numeroPartida,
      fechaInicio: _fechaInicio,
      velocidadSegundos: _velocidadSegundos,
      estado: 'en_progreso',
      cartasBarajadas: _cartasBarajadas,
      cartasCantadas: _cartasCantadas,
      cartaActualIndex: _indiceActual,
    );

    await DatabaseHelper.instance.insertPartida(partidaModel);
    notifyListeners();
  }

  /// Carga y reanuda una partida existente exactamente donde se quedó.
  Future<void> cargarPartidaExistente(PartidaModel partida) async {
    _partidaId = partida.id;
    _fechaInicio = partida.fechaInicio;
    _cartasBarajadas = List<int>.from(partida.cartasBarajadas);
    _cartasCantadas.clear();
    _cartasCantadas.addAll(partida.cartasCantadas);
    _indiceActual = partida.cartaActualIndex;
    _velocidadSegundos = partida.velocidadSegundos;

    // Cargar los premios ya registrados para esta partida
    final premiosDb = await DatabaseHelper.instance.getPremiosPorPartida(partida.id);
    _ganadoresRegistrados.clear();
    _ganadoresRegistrados.addAll(premiosDb);
    _reglasYaGanadasIds.clear();
    _sincronizarReglasYaGanadas();

    if (partida.estado == 'finalizada' || _cartasCantadas.length >= 54) {
      _estado = EstadoPartida.finalizada;
    } else if (_cartasCantadas.isEmpty) {
      _estado = EstadoPartida.noIniciada;
    } else {
      // Reanuda en pausa para que el cantador decida cuándo continuar
      _estado = EstadoPartida.pausada;
    }

    notifyListeners();
  }

  int _tokenCiclo = 0;

  /// Inicia la partida formalmente con el pregón "¡Se va y se corre!".
  Future<void> comenzarPartida() async {
    if (_estado == EstadoPartida.finalizada) return;

    _estado = EstadoPartida.iniciando;
    notifyListeners();

    // 1. Pregón de apertura tradicional
    await CantadorTtsService.instance.cantarInicioPartida();

    // Pequeño retardo de suspenso festivo tras el pregón
    await Future.delayed(const Duration(milliseconds: 900));

    _estado = EstadoPartida.cantando;
    notifyListeners();

    _iniciarCicloSecuencial();
  }

  /// Ciclo de cantado secuencial en lockstep: garantiza que cada carta se pinte en pantalla,
  /// se cante exactamente su nombre y espere el intervalo antes de la siguiente.
  Future<void> _iniciarCicloSecuencial() async {
    _timerCantado?.cancel();
    final miToken = ++_tokenCiclo;

    while (_estado == EstadoPartida.cantando && miToken == _tokenCiclo) {
      final hayMas = await avanzarSiguienteCarta();
      if (!hayMas || _estado != EstadoPartida.cantando || miToken != _tokenCiclo) {
        break;
      }

      // Intervalo entre cartas: esperamos _velocidadSegundos después de que terminó de cantar la carta
      final esperaTotalMs = (_velocidadSegundos * 1000).toInt();
      const pasoMs = 50;
      int transcurrido = 0;
      while (transcurrido < esperaTotalMs &&
          _estado == EstadoPartida.cantando &&
          miToken == _tokenCiclo) {
        await Future.delayed(const Duration(milliseconds: pasoMs));
        transcurrido += pasoMs;
      }
    }
  }

  /// Avanza a la siguiente carta, la registra y la canta en estricta sincronización visual-auditiva.
  Future<bool> avanzarSiguienteCarta() async {
    if (_indiceActual + 1 >= _cartasBarajadas.length) {
      _finalizarPorFinDeBaraja();
      return false;
    }

    _indiceActual++;
    final int numeroCarta = _cartasBarajadas[_indiceActual];
    _cartasCantadas.add(numeroCarta);

    final carta = CartasCatalogo.obtenerPorNumero(numeroCarta);

    // 1. Actualizar UI al instante para que la imagen se muestre de inmediato
    notifyListeners();
    _guardarEstadoPartida();

    // 2. Cantar la carta con TTS (espera a que termine de decir el nombre exacto de la carta)
    await CantadorTtsService.instance.cantarCarta(
      numero: carta.numero,
      nombre: carta.nombre,
      copla: carta.copla,
      incluirCopla: _incluirCopla,
    );

    // 3. Evaluar en tiempo real todas las tablas activas de los socios
    if (_reglasActivas.isNotEmpty && _tablasActivas.isNotEmpty) {
      final eval = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: numeroCarta,
        cartasCantadas: _cartasCantadas.toSet(),
        reglasActivas: _reglasActivas,
        tablasActivas: _tablasActivas,
        sociosPorId: _sociosPorId,
        reglasYaGanadasIds: _reglasYaGanadasIds,
      );

      if (eval.huboGanadores) {
        _tokenCiclo++;
        _timerCantado?.cancel();
        _ultimoResultadoAutomatico = eval;

        if (eval.finalizaPartida) {
          _estado = EstadoPartida.finalizada;
        } else {
          _estado = EstadoPartida.pausada;
        }

        for (final h in eval.hallazgos) {
          _reglasYaGanadasIds.add(h.regla.id);
          final premioModel = PremioGanadorModel(
            id: "premio_${DateTime.now().microsecondsSinceEpoch}_${_ganadoresRegistrados.length}",
            partidaId: _partidaId ?? "partida_sin_id",
            jornadaId: jornadaId,
            tipoPremio: h.regla.codigo,
            jugadorId: h.socio.id,
            nombreJugador: h.socio.nombre,
            cartaCorteNumero: numeroCarta,
            cartaCorteNombre: carta.nombre,
            fechaHora: DateTime.now(),
            montoPremio: h.regla.montoSugerido,
            reglaPremioId: h.regla.id,
            nombrePremioMostrado: h.regla.nombre,
            tablaId: h.tabla.id,
            numeroTabla: h.tabla.numeroTabla,
            casillasGanadoras: h.celdasGanadoras,
          );
          _ganadoresRegistrados.add(premioModel);
          await DatabaseHelper.instance.insertPremioGanador(premioModel);
        }

        if (eval.finalizaPartida) {
          await finalizarPartida();
        } else {
          notifyListeners();
          _guardarEstadoPartida();
        }

        await AlertaSonoraService.instance.reproducirFanfarria();
        await CantadorTtsService.instance.anunciarGanadoresAutomaticos(eval.hallazgos);
        onGanadoresAutomaticosDetectados?.call(eval);
        return false;
      }
    }

    return true;
  }

  /// Permite sacar manualmente la siguiente carta cuando la partida está en pausa o sin iniciar.
  Future<void> avanzarManual() async {
    if (_estado == EstadoPartida.finalizada) return;
    if (_estado == EstadoPartida.noIniciada) {
      _estado = EstadoPartida.pausada;
    }
    await avanzarSiguienteCarta();
  }

  /// Modifica la velocidad en caliente (de 0.5s a 15.0s en pasos de 0.5s).
  void setVelocidad(double nuevaVelocidad) {
    _velocidadSegundos = _normalizarVelocidad(nuevaVelocidad);
    notifyListeners();
    _guardarEstadoPartida();
  }

  void setIncluirCopla(bool valor) {
    _incluirCopla = valor;
    notifyListeners();
  }

  /// Pausa el cantado (por toque, salida de pantalla o automáticamente al detectar palabra clave).
  Future<void> pausar({bool esIntermedio = false}) async {
    _tokenCiclo++;
    _timerCantado?.cancel();
    await CantadorTtsService.instance.detener();
    _estado = esIntermedio ? EstadoPartida.intermedio : EstadoPartida.pausada;
    notifyListeners();
    _guardarEstadoPartida();
  }

  /// Reanuda el juego tras una pausa o regreso a la pantalla de la partida.
  void reanudar() {
    if (_estado == EstadoPartida.finalizada) return;
    _estado = EstadoPartida.cantando;
    notifyListeners();
    _guardarEstadoPartida();
    _iniciarCicloSecuencial();
  }

  /// Repite las últimas N cartas cantadas (visual y auditivamente).
  Future<void> repetirUltimasCartas({int cantidad = 1}) async {
    final estabaCantando = _estado == EstadoPartida.cantando;
    await pausar();

    if (_cartasCantadas.isEmpty) return;

    final int inicio = (_cartasCantadas.length - cantidad).clamp(0, _cartasCantadas.length);
    final sublista = _cartasCantadas.sublist(inicio);

    for (final numero in sublista) {
      final carta = CartasCatalogo.obtenerPorNumero(numero);
      await CantadorTtsService.instance.cantarCarta(
        numero: carta.numero,
        nombre: carta.nombre,
      );
      await Future.delayed(const Duration(milliseconds: 400));
    }

    if (estabaCantando) {
      reanudar();
    }
  }

  /// Registra uno o más ganadores de un premio específico.
  Future<void> registrarGanador({
    required String tipoPremio,
    required String jugadorId,
    required String nombreJugador,
    CartaLoteriaModel? cartaGanadora,
    double? montoPremio,
    String? reglaPremioId,
    String? nombrePremioMostrado,
    String? tablaId,
    int? numeroTabla,
    List<int>? casillasGanadoras,
  }) async {
    final cartaCorte = cartaGanadora ?? cartaActual;
    final premioModel = PremioGanadorModel(
      id: "premio_${DateTime.now().millisecondsSinceEpoch}_${_ganadoresRegistrados.length}",
      partidaId: _partidaId ?? "partida_sin_id",
      jornadaId: jornadaId,
      tipoPremio: tipoPremio,
      jugadorId: jugadorId,
      nombreJugador: nombreJugador,
      cartaCorteNumero: cartaCorte?.numero ?? 0,
      cartaCorteNombre: cartaCorte?.nombre ?? "Desconocida",
      fechaHora: DateTime.now(),
      montoPremio: montoPremio,
      reglaPremioId: reglaPremioId,
      nombrePremioMostrado: nombrePremioMostrado,
      tablaId: tablaId,
      numeroTabla: numeroTabla,
      casillasGanadoras: casillasGanadoras,
    );

    _ganadoresRegistrados.add(premioModel);
    if (reglaPremioId != null) {
      _reglasYaGanadasIds.add(reglaPremioId);
    } else {
      for (final r in _reglasActivas) {
        if (r.codigo.toLowerCase() == tipoPremio.toLowerCase()) {
          _reglasYaGanadasIds.add(r.id);
        }
      }
    }
    await DatabaseHelper.instance.insertPremioGanador(premioModel);
    notifyListeners();

    // Regla: Si el premio es 'loteria' o finaliza partida, la partida ha culminado formalmente.
    if (tipoPremio == 'loteria') {
      await finalizarPartida();
    }
  }

  /// Finaliza formalmente la partida tras el premio mayor de Lotería.
  Future<void> finalizarPartida() async {
    _tokenCiclo++;
    _timerCantado?.cancel();
    await CantadorTtsService.instance.detener();
    _estado = EstadoPartida.finalizada;
    notifyListeners();

    if (_partidaId != null) {
      final partidaFinal = PartidaModel(
        id: _partidaId!,
        jornadaId: jornadaId,
        numeroPartida: numeroPartida,
        fechaInicio: _fechaInicio,
        fechaFin: DateTime.now(),
        velocidadSegundos: _velocidadSegundos,
        estado: 'finalizada',
        cartasBarajadas: _cartasBarajadas,
        cartasCantadas: _cartasCantadas,
        cartaActualIndex: _indiceActual,
      );
      await DatabaseHelper.instance.updatePartida(partidaFinal);
    }
  }

  void _finalizarPorFinDeBaraja() {
    _timerCantado?.cancel();
    _estado = EstadoPartida.finalizada;
    notifyListeners();
    _guardarEstadoPartida();
  }

  void _guardarEstadoPartida() {
    if (_partidaId == null) return;
    final partida = PartidaModel(
      id: _partidaId!,
      jornadaId: jornadaId,
      numeroPartida: numeroPartida,
      fechaInicio: _fechaInicio,
      velocidadSegundos: _velocidadSegundos,
      estado: _estado.name,
      cartasBarajadas: _cartasBarajadas,
      cartasCantadas: _cartasCantadas,
      cartaActualIndex: _indiceActual,
    );
    DatabaseHelper.instance.updatePartida(partida);
  }

  /// Cancela la partida actual sin marcarla como victoria para ningún jugador.
  Future<void> cancelarPartida() async {
    _tokenCiclo++;
    _timerCantado?.cancel();
    await CantadorTtsService.instance.detener();
    _estado = EstadoPartida.finalizada;

    if (_partidaId != null) {
      final partidaCancelada = PartidaModel(
        id: _partidaId!,
        jornadaId: jornadaId,
        numeroPartida: numeroPartida,
        fechaInicio: _fechaInicio,
        fechaFin: DateTime.now(),
        velocidadSegundos: _velocidadSegundos,
        estado: 'cancelada',
        cartasBarajadas: _cartasBarajadas,
        cartasCantadas: _cartasCantadas,
        cartaActualIndex: _indiceActual,
      );
      await DatabaseHelper.instance.updatePartida(partidaCancelada);
    }
    notifyListeners();
  }

  /// Reinicia cancelando la partida en curso y comenzando una limpia de inmediato.
  Future<void> reiniciarConNuevaPartida() async {
    await cancelarPartida();
    await inicializarPartida();
  }

  @override
  void dispose() {
    _tokenCiclo++;
    _timerCantado?.cancel();
    super.dispose();
  }
}
