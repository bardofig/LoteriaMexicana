import 'dart:async';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../models/carta_loteria_model.dart';
import '../core/cartas_catalogo.dart';
import 'cantador_tts_service.dart';

enum TipoPremioVoz {
  centro,
  cuatroEsquinas,
  siete,
  loteria,
}

/// Servicio indestructible de escucha continua de voz para Lotería Mexicana.
/// Mantiene el micrófono permanentemente activo mediante un Watchdog y reconexión automática.
class EscuchaVozService {
  static final EscuchaVozService instance = EscuchaVozService._init();
  final SpeechToText _speech = SpeechToText();
  bool _isAvailable = false;
  bool _activoDeseado = false;
  bool _esperandoNombreJugador = false;
  Timer? _watchdogTimer;
  List<String> _nombresJugadoresConocidos = [];

  void Function(
    TipoPremioVoz premio,
    String textoOriginal,
    String? jugadorSugerido,
    CartaLoteriaModel? cartaSugerida,
  )? onPremioDetectado;
  void Function()? onFinalizarSesionDetectado;
  void Function()? onAunNoHayGanadorDetectado;
  void Function()? onConsultaPremiosPendientes;
  void Function()? onSolicitarAgregarJugadorPorVoz;
  void Function()? onPausarPartidaDetectado;
  void Function()? onContinuarPartidaDetectado;
  void Function()? onIniciarPartidaDetectado;
  void Function()? onSolicitarNuevaPartidaDetectado;
  void Function(String nombre)? onNombreJugadorDictado;
  void Function(String textoParcial)? onTextoEscuchado;

  EscuchaVozService._init();

  bool get isListening => _speech.isListening;
  bool get isAvailable => _isAvailable;
  bool get estaActivo => _activoDeseado;
  bool get esperandoNombreJugador => _esperandoNombreJugador;
  bool get esperandoConfirmacion => _esperandoConfirmacion;

  void actualizarJugadoresConocidos(List<String> nombres) {
    _nombresJugadoresConocidos = nombres.map((n) => n.toLowerCase().trim()).toList();
  }

  DateTime _ultimoRegistroJugador = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _tiempoInicioCapturaNombre = DateTime.fromMillisecondsSinceEpoch(0);

  bool _esperandoConfirmacion = false;
  void Function(bool)? _callbackConfirmacion;
  DateTime _tiempoInicioConfirmacion = DateTime.fromMillisecondsSinceEpoch(0);

  void activarModoConfirmacion({required void Function(bool confirmada) onRespuesta}) {
    _esperandoConfirmacion = true;
    _callbackConfirmacion = onRespuesta;
    _tiempoInicioConfirmacion = DateTime.now();

    // Timeout de 15 segundos si nadie responde por voz
    Timer(const Duration(seconds: 15), () {
      if (_esperandoConfirmacion &&
          DateTime.now().difference(_tiempoInicioConfirmacion).inSeconds >= 14) {
        cancelarModoConfirmacion();
      }
    });
  }

  void cancelarModoConfirmacion() {
    _esperandoConfirmacion = false;
    _callbackConfirmacion = null;
  }

  void activarModoCapturaNombre() {
    _esperandoNombreJugador = true;
    _tiempoInicioCapturaNombre = DateTime.now();

    // Timeout de seguridad: si después de 12 segundos nadie dice un nombre, cancelar modo
    Timer(const Duration(seconds: 12), () {
      if (_esperandoNombreJugador &&
          DateTime.now().difference(_tiempoInicioCapturaNombre).inSeconds >= 11) {
        _esperandoNombreJugador = false;
      }
    });
  }

  void cancelarModoCapturaNombre() {
    _esperandoNombreJugador = false;
  }

  Future<bool> inicializar() async {
    if (_isAvailable) return true;
    try {
      _isAvailable = await _speech.initialize(
        onError: (val) {
          _reintentarEscucha();
        },
        onStatus: (val) {
          if (val == 'notListening' || val == 'done') {
            _reintentarEscucha();
          }
        },
      );
    } catch (_) {
      _isAvailable = false;
    }
    return _isAvailable;
  }

  bool _reiniciando = false;

  /// Inicia el bucle de escucha continua independiente con Watchdog ultra-rápido
  Future<void> iniciarEscuchaContinua() async {
    _activoDeseado = true;
    await inicializar();
    if (!_isAvailable) return;

    _comenzarListen();
    _iniciarWatchdog();

    // Reencendido inmediato tras cualquier finalización de TTS
    CantadorTtsService.instance.onHablaFinalizada = () {
      if (_activoDeseado && !_speech.isListening) {
        _comenzarListen();
      }
    };
  }

  void _iniciarWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (_activoDeseado && !_speech.isListening && !_reiniciando) {
        _comenzarListen();
      }
    });
  }

  void _comenzarListen() {
    if (!_activoDeseado || _speech.isListening || _reiniciando) return;

    try {
      _speech.listen(
        onResult: _procesarResultadoVoz,
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.deviceDefault, // Ultra-reactivo para comandos de juego breves
          pauseFor: const Duration(seconds: 4),
          listenFor: const Duration(minutes: 60),
          cancelOnError: false,
          partialResults: true, // Recibe la palabra en cuanto se pronuncia
          localeId: "es_MX",
        ),
      );
    } catch (_) {}
  }

  void _reintentarEscucha() {
    if (!_activoDeseado || _reiniciando) return;
    _reiniciando = true;

    Timer(const Duration(milliseconds: 100), () async {
      try {
        if (_speech.isListening) {
          await _speech.stop();
        }
        await _speech.cancel(); // Libera el reconocedor nativo en Android
      } catch (_) {}

      await Future.delayed(const Duration(milliseconds: 120));
      _reiniciando = false;
      if (_activoDeseado) {
        _comenzarListen();
      }
    });
  }

  /// Fuerza el reinicio inmediato del micrófono
  Future<void> forzarReinicioEscucha() async {
    _activoDeseado = true;
    _reiniciando = false;
    try {
      await _speech.cancel();
    } catch (_) {}
    await Future.delayed(const Duration(milliseconds: 180));
    _comenzarListen();
  }

  Future<void> detenerEscucha() async {
    _activoDeseado = false;
    _esperandoNombreJugador = false;
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
    try {
      await _speech.stop();
    } catch (_) {}
  }

  /// Procesa los fonemas y frases reconocidas en tiempo real.
  void _procesarResultadoVoz(SpeechRecognitionResult result) {
    final String reconocido = result.recognizedWords.toLowerCase().trim();
    if (reconocido.isEmpty) return;

    // Notificar SIEMPRE para visualización en tiempo real en la pantalla
    onTextoEscuchado?.call(reconocido);

    // FILTRADO ESTRICTO DE VOZ PROPIA / ECO DEL ALTAVOZ
    if (CantadorTtsService.instance.esVozPropiaOEco(reconocido)) {
      return;
    }

    // MODO: Captura de nombre de un nuevo jugador
    if (_esperandoNombreJugador) {
      // 1. Evitar capturar el audio del altavoz durante la pregunta inicial
      final tiempoTranscurrido = DateTime.now().difference(_tiempoInicioCapturaNombre).inMilliseconds;
      if (tiempoTranscurrido < 1100) {
        return;
      }

      // 2. Filtrar eco de preguntas o comandos
      final palabrasProhibidas = [
        "cual es el nombre",
        "cuál es el nombre",
        "nombre del nuevo",
        "del nuevo jugador",
        "nuevo jugador",
        "del nuevo",
        "agregar jugador",
        "añadir jugador",
        "anadir jugador",
        "jugador",
        "participante",
        "nuevo",
        "nombre",
        "cuál",
        "cual",
      ];

      for (final prohibida in palabrasProhibidas) {
        if (reconocido.contains(prohibida)) {
          return;
        }
      }

      // 3. Debounce para evitar registros múltiples en ráfaga
      final ahora = DateTime.now();
      if (ahora.difference(_ultimoRegistroJugador).inMilliseconds < 2500) {
        return;
      }

      // 4. Validar que tengamos una palabra válida dictada por el usuario
      if (result.finalResult || reconocido.length >= 3) {
        String limpio = reconocido
            .replaceFirst(RegExp(r'^(se llama|es|el|la|don|doña)\s+', caseSensitive: false), '')
            .replaceAll(RegExp(r'[^\w\s]', unicode: true), '')
            .trim();

        if (limpio.length < 3 || limpio.toLowerCase() == "jugador" || limpio.toLowerCase() == "nuevo") {
          return;
        }

        _esperandoNombreJugador = false;
        _ultimoRegistroJugador = ahora;

        final nombreFormateado = limpio[0].toUpperCase() + limpio.substring(1);
        onNombreJugadorDictado?.call(nombreFormateado);
        return;
      }
    }

    // MODO: Espera de confirmación por voz (ej. "¿Deseas cancelar la partida actual?")
    if (_esperandoConfirmacion) {
      final tiempoTranscurrido = DateTime.now().difference(_tiempoInicioConfirmacion).inMilliseconds;
      if (tiempoTranscurrido >= 800) {
        if (_coincideAfirmativo(reconocido)) {
          final cb = _callbackConfirmacion;
          cancelarModoConfirmacion();
          cb?.call(true);
          return;
        }
        if (_coincideNegativo(reconocido)) {
          final cb = _callbackConfirmacion;
          cancelarModoConfirmacion();
          cb?.call(false);
          return;
        }
      }
    }

    // 1. Comando "Nueva Partida" / "Reiniciar"
    if (_coincideNuevaPartida(reconocido)) {
      onSolicitarNuevaPartidaDetectado?.call();
      return;
    }

    // 2. Comando "Pausa"
    if (_coincidePausa(reconocido)) {
      onPausarPartidaDetectado?.call();
      return;
    }

    // 2. Comando "Continuar Partida"
    if (_coincideContinuarPartida(reconocido)) {
      onContinuarPartidaDetectado?.call();
      return;
    }

    // 3. Comando de Inicio tradicional "¡Se va y se corre!"
    if (_coincideIniciarPartida(reconocido)) {
      onIniciarPartidaDetectado?.call();
      return;
    }

    // 4. Comando de Agregar Jugador por Voz
    if (_coincideAgregarJugador(reconocido)) {
      onSolicitarAgregarJugadorPorVoz?.call();
      return;
    }

    // 5. Detección de Falsa Alarma / Aún no hay ganador
    if (_coincideAunNoHayGanador(reconocido)) {
      onAunNoHayGanadorDetectado?.call();
      return;
    }

    // 6. Consulta de Premios Pendientes
    if (_coincideQueQueda(reconocido)) {
      onConsultaPremiosPendientes?.call();
      return;
    }

    // 7. Comando de Finalizar Sesión
    if (_coincideFinalizarSesion(reconocido)) {
      onFinalizarSesionDetectado?.call();
      return;
    }

    // 8. Detección de Categorías de Premios con extracción de participante y carta de corte
    final jugadorSugerido = _extraerJugadorSugerido(reconocido);
    final cartaSugerida = _extraerCartaSugerida(reconocido);

    if (_coincideLoteria(reconocido)) {
      onPremioDetectado?.call(TipoPremioVoz.loteria, reconocido, jugadorSugerido, cartaSugerida);
      return;
    }

    if (_coincideSiete(reconocido)) {
      onPremioDetectado?.call(TipoPremioVoz.siete, reconocido, jugadorSugerido, cartaSugerida);
      return;
    }

    if (_coincideCuatroEsquinas(reconocido)) {
      onPremioDetectado?.call(TipoPremioVoz.cuatroEsquinas, reconocido, jugadorSugerido, cartaSugerida);
      return;
    }

    if (_coincideCentro(reconocido)) {
      onPremioDetectado?.call(TipoPremioVoz.centro, reconocido, jugadorSugerido, cartaSugerida);
      return;
    }
  }

  String? _extraerJugadorSugerido(String frase) {
    for (final nombre in _nombresJugadoresConocidos) {
      if (nombre.isNotEmpty && frase.contains(nombre)) {
        return nombre;
      }
    }
    return null;
  }

  CartaLoteriaModel? _extraerCartaSugerida(String frase) {
    final normalizada = _normalizarTexto(frase);

    for (final carta in CartasCatalogo.cartas) {
      final nombreNorm = _normalizarTexto(carta.nombre);
      final sinArticulo = nombreNorm
          .replaceFirst(RegExp(r'^(el|la|los|las)\s+'), '')
          .trim();

      if (normalizada.contains("con $nombreNorm") ||
          normalizada.contains("con la $sinArticulo") ||
          normalizada.contains("con el $sinArticulo") ||
          normalizada.contains("con $sinArticulo")) {
        return carta;
      }
    }

    for (final carta in CartasCatalogo.cartas) {
      final nombreNorm = _normalizarTexto(carta.nombre);
      final sinArticulo = nombreNorm
          .replaceFirst(RegExp(r'^(el|la|los|las)\s+'), '')
          .trim();

      if (normalizada.contains(nombreNorm) || (sinArticulo.length > 3 && normalizada.contains(sinArticulo))) {
        return carta;
      }
    }
    return null;
  }

  String _normalizarTexto(String s) {
    return s
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .trim();
  }

  bool _coincideAgregarJugador(String text) {
    return text.contains("agregar jugador") ||
        text.contains("añadir jugador") ||
        text.contains("anadir jugador") ||
        text.contains("nuevo jugador") ||
        text.contains("registrar jugador") ||
        text.contains("meter jugador");
  }

  bool _coincidePausa(String text) {
    return text.contains("pausa") ||
        text.contains("pausar") ||
        text.contains("pause") ||
        text.contains("pausear") ||
        text.contains("parar") ||
        text.contains("detener") ||
        text.contains("espera") ||
        text.contains("aguanta");
  }

  bool _coincideNuevaPartida(String text) {
    final t = _normalizarTexto(text);
    return t.contains("nueva partida") ||
        t.contains("otra partida") ||
        t.contains("reiniciar partida") ||
        t.contains("reinicia la partida") ||
        t.contains("empezar de nuevo") ||
        t.contains("comenzar de nuevo") ||
        t.contains("comenzar otra partida") ||
        t.contains("jugar otra") ||
        t.contains("otra vez");
  }

  bool _coincideAfirmativo(String text) {
    final t = _normalizarTexto(text);
    return t.contains("si") ||
        t.contains("sí") ||
        t.contains("afirmativo") ||
        t.contains("cancela") ||
        t.contains("cancelar") ||
        t.contains("adelante") ||
        t.contains("hazlo") ||
        t.contains("claro") ||
        t.contains("simon") ||
        t.contains("dale") ||
        t.contains("por supuesto") ||
        t.contains("de acuerdo") ||
        t.contains("acepto");
  }

  bool _coincideNegativo(String text) {
    final t = _normalizarTexto(text);
    return t.contains("no") ||
        t.contains("negativo") ||
        t.contains("cancelar no") ||
        t.contains("no cancelar") ||
        t.contains("continua") ||
        t.contains("continúa") ||
        t.contains("sigue") ||
        t.contains("espera") ||
        t.contains("aguanta") ||
        t.contains("dejalo") ||
        t.contains("déjalo");
  }

  bool _coincideContinuarPartida(String text) {
    return text.contains("continuar partida") ||
        text.contains("continua partida") ||
        text.contains("continúa partida") ||
        text.contains("continuar") ||
        text.contains("reanudar") ||
        text.contains("reanuda") ||
        text.contains("siguele") ||
        text.contains("síguele") ||
        text.contains("seguir") ||
        text.contains("dale");
  }

  bool _coincideIniciarPartida(String text) {
    return text.contains("se va y se corre") ||
        text.contains("se va") ||
        text.contains("corre") ||
        text.contains("iniciar partida") ||
        text.contains("inicia") ||
        text.contains("iniciar") ||
        text.contains("arrancar") ||
        text.contains("arranca") ||
        text.contains("empieza") ||
        text.contains("empezar") ||
        text.contains("jugar");
  }

  bool _coincideAunNoHayGanador(String text) {
    return text.contains("no hay ganador") ||
        text.contains("aun no hay ganador") ||
        text.contains("aún no hay ganador") ||
        text.contains("nadie") ||
        text.contains("falsa alarma") ||
        text.contains("desierto") ||
        text.contains("cancelar premio") ||
        text.contains("no fue nadie");
  }

  bool _coincideQueQueda(String text) {
    return text.contains("que queda") ||
        text.contains("qué queda") ||
        text.contains("que falta") ||
        text.contains("qué falta") ||
        text.contains("premios pendientes") ||
        text.contains("quién falta");
  }

  bool _coincideFinalizarSesion(String text) {
    return text.contains("finalizar sesion") ||
        text.contains("finalizar sesión") ||
        text.contains("terminar sesion") ||
        text.contains("terminar sesión") ||
        text.contains("cerrar sesion") ||
        text.contains("cerrar sesión");
  }

  bool _coincideLoteria(String text) {
    final t = _normalizarTexto(text);
    return t.contains("loteria") ||
        t.contains("buenas") ||
        t.contains("buena") ||
        t.contains("ya gane") ||
        t.contains("gane") ||
        t.contains("gano") ||
        t.contains("tabla llena") ||
        t.contains("llena");
  }

  bool _coincideSiete(String text) {
    final t = _normalizarTexto(text);
    // Evitar falsos positivos con 17, 27, 37, 47, 57 o números compuestos
    if (t.contains("diecisiete") ||
        t.contains("veintisiete") ||
        t.contains("treinta y siete") ||
        t.contains("cuarenta y siete") ||
        t.contains("cincuenta y siete") ||
        t.contains("17") ||
        t.contains("27") ||
        t.contains("37") ||
        t.contains("47") ||
        t.contains("57")) {
      return false;
    }
    // Palabras y dígitos asociados con el premio "Siete"
    return t.contains("siete") ||
        t.contains("ciete") ||
        t.contains("siette") ||
        t.contains("sietes") ||
        RegExp(r'(^|\s)7(\s|$)').hasMatch(t) ||
        t == "7";
  }

  bool _coincideCuatroEsquinas(String text) {
    final t = _normalizarTexto(text);
    return t.contains("cuatro esquinas") ||
        t.contains("4 esquinas") ||
        t.contains("cuatro esquina") ||
        t.contains("4 esquina") ||
        t.contains("cuatros esquinas") ||
        t.contains("4esquinas") ||
        t.contains("cuatroesquinas") ||
        t.contains("esquinas") ||
        t.contains("esquina") ||
        t.contains("esquinitas") ||
        t.contains("las esquinas") ||
        t.contains("las cuatro");
  }

  bool _coincideCentro(String text) {
    final t = _normalizarTexto(text);
    return t.contains("centrito") ||
        t.contains("centro") ||
        t.contains("sentro") ||
        t.contains("el centro") ||
        t.contains("al centro") ||
        t.contains("en el centro") ||
        t.contains("en medio") ||
        t.contains("medio");
  }
}
