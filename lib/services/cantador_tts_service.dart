import 'package:flutter_tts/flutter_tts.dart';
import '../domain/evaluador_ganadores_engine.dart';

/// Servicio de síntesis de voz (TTS) para el cantado de la Lotería Mexicana.
/// Maneja entonación mexicana festiva, volumen, velocidad y los pregones tradicionales.
class CantadorTtsService {
  static final CantadorTtsService instance = CantadorTtsService._init();
  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;
  bool _estaHablando = false;
  DateTime _ultimoFinDeHabla = DateTime.now().subtract(const Duration(seconds: 10));
  String _ultimoTextoHablado = "";
  void Function()? onHablaFinalizada;

  CantadorTtsService._init();

  bool get estaHablando => _estaHablando;

  /// Indica si el TTS está activo o terminó de hablar hace menos de 1.5 segundos.
  bool get estaHablandoOEnSilencioReciente {
    if (_estaHablando) return true;
    final ms = DateTime.now().difference(_ultimoFinDeHabla).inMilliseconds;
    return ms < 1500;
  }

  /// Evalúa si el texto escuchado es única y exclusivamente el eco de la carta que el teléfono canta.
  /// Las palabras clave de premios o comandos (lotería, buenas, pausa, gané, siete, centro, esquinas, etc.)
  /// NUNCA se descartan como eco, haciendo que el micrófono sea 100% independiente del cantado.
  bool esVozPropiaOEco(String textoReconocido) {
    final tReconocido = textoReconocido.toLowerCase().trim();
    if (tReconocido.isEmpty) return false;

    const palabrasClaveParticipantes = [
      'loteria',
      'lotería',
      'buenas',
      'buena',
      'ganador',
      'ganadora',
      'gane',
      'gané',
      'gano',
      'ganó',
      'premio',
      'pausa',
      'pausar',
      'alto',
      'espera',
      'paren',
      'deten',
      'siete',
      '7',
      'ciete',
      'siette',
      'centro',
      'centrito',
      'sentro',
      'esquina',
      'esquinas',
      'esquinitas',
      'cuatro esquinas',
      '4 esquinas',
      '4 esquina',
      'cuatro esquina',
      'cuatros esquinas',
      'pozo',
      'chorro',
      'continuar',
      'sigue',
      'se va y se corre',
      'tabla',
      'llena',
    ];

    for (final palabra in palabrasClaveParticipantes) {
      if (tReconocido.contains(palabra)) {
        return false; // Permitir inmediatamente
      }
    }

    // 2. Solo descartar si coincide exactamente con el nombre de la carta que el teléfono está cantando
    if (_ultimoTextoHablado.isNotEmpty) {
      final tHablado = _ultimoTextoHablado.toLowerCase().replaceAll(RegExp(r'[^\w\s]', unicode: true), '').trim();
      final ms = DateTime.now().difference(_ultimoFinDeHabla).inMilliseconds;
      if (_estaHablando || ms < 2000) {
        if (tHablado.isNotEmpty && (tReconocido == tHablado || tReconocido.contains(tHablado))) {
          return true; // Es eco del altavoz diciendo el nombre de la carta
        }
      }
    }
    return false;
  }

  Future<void> inicializar() async {
    if (_isInitialized) return;
    try {
      await _flutterTts.setLanguage("es-MX");
      await _flutterTts.setSpeechRate(0.48); // Ritmo natural de cantador
      await _flutterTts.setPitch(1.05); // Entonación alegre y clara
      await _flutterTts.setVolume(1.0);
      await _flutterTts.awaitSpeakCompletion(true);

      _flutterTts.setStartHandler(() {
        _estaHablando = true;
      });
      _flutterTts.setCompletionHandler(() {
        _estaHablando = false;
        _ultimoFinDeHabla = DateTime.now();
        onHablaFinalizada?.call();
      });
      _flutterTts.setCancelHandler(() {
        _estaHablando = false;
        _ultimoFinDeHabla = DateTime.now();
        onHablaFinalizada?.call();
      });
      _flutterTts.setErrorHandler((_) {
        _estaHablando = false;
        _ultimoFinDeHabla = DateTime.now();
        onHablaFinalizada?.call();
      });

      _isInitialized = true;
    } catch (_) {
      // Fallback a español genérico si es-MX no está disponible en el motor
      try {
        await _flutterTts.setLanguage("es-ES");
      } catch (_) {}
    }
  }

  Future<void> _hablar(String texto) async {
    await inicializar();
    _ultimoTextoHablado = texto;
    _estaHablando = true;
    try {
      await _flutterTts.stop();
      await _flutterTts.speak(texto);
    } catch (_) {
      _estaHablando = false;
      _ultimoFinDeHabla = DateTime.now();
      onHablaFinalizada?.call();
    }
  }

  /// Pregón tradicional obligatorio de apertura de cada partida.
  Future<void> cantarInicioPartida() async {
    await _hablar("¡Se va y se corre!");
  }

  /// Canta el nombre folclórico de la carta (SIN decir el número para evitar confusión fonética).
  Future<void> cantarCarta({
    required int numero,
    required String nombre,
    String? copla,
    bool incluirCopla = false,
  }) async {
    // Solo cantamos el nombre tradicional de la carta ("¡El Pino!", "¡La Chalupa!")
    String texto = "¡$nombre!";
    if (incluirCopla && copla != null && copla.isNotEmpty) {
      texto += ". $copla";
    }
    await _hablar(texto);
  }

  /// Pregunta por voz el nombre del nuevo participante de forma limpia.
  Future<void> preguntarNombreNuevoJugador() async {
    await _hablar("¿Cuál es el nombre del nuevo jugador?");
    await Future.delayed(const Duration(milliseconds: 600));
  }

  /// Confirma que un jugador ha sido registrado.
  Future<void> confirmarJugadorAgregado(String nombre) async {
    await _hablar("Jugador $nombre agregado.");
  }

  /// Pregunta por voz quién fue el ganador del premio.
  Future<void> preguntarQuienGano(String tipoPremio) async {
    await _hablar("¡Atención! Cantaron $tipoPremio. ¿Quién fue el ganador?");
  }

  /// Propone al jugador sugerido identificado por voz o contexto sin darlo por hecho.
  Future<void> proponerGanadorPorVoz(String nombreSugerido, String tipoPremio) async {
    await _hablar("Cantaron $tipoPremio. ¿Fue $nombreSugerido quien ganó?");
  }

  /// Felicita al ganador por voz.
  Future<void> felicitarGanador(String nombreJugador, String tipoPremio) async {
    await _hablar("¡Felicidades a $nombreJugador por ganar $tipoPremio!");
  }

  /// Canta el aviso de pausa por detección de premio.
  Future<void> cantarAvisoPremio(String tipoPremio) async {
    await _hablar("¡Atención! Cantaron $tipoPremio.");
  }

  /// Canta cuando se cancela o se indica que aún no hay ganador.
  Future<void> cantarAunNoHayGanador(String tipoPremio) async {
    await _hablar("Enterado, continúa en juego $tipoPremio. ¡Seguimos!");
  }

  /// Canta la lista de premios que aún no han sido ganados.
  Future<void> cantarPremiosPendientes(List<String> premios) async {
    if (premios.isEmpty) {
      await _hablar("Ya no quedan premios pendientes.");
    } else {
      await _hablar("Quedan en juego: ${premios.join(', ')}.");
    }
  }

  /// Canta mensaje de advertencia si intentan cerrar sesión con partida activa.
  Future<void> cantarAdvertenciaPartidaActiva() async {
    await _hablar("No se puede finalizar la sesión mientras la partida siga en curso.");
  }

  /// Canta el aviso de pausa general solicitada por voz.
  Future<void> cantarPausaGeneral() async {
    await _hablar("Partida en pausa.");
  }

  /// Canta la reanudación de la partida por comando de voz.
  Future<void> cantarContinuarPartida() async {
    await _hablar("¡Continuamos con la partida!");
  }

  /// Canta mensaje de despedida o cierre de sesión.
  Future<void> cantarCierreSesion() async {
    await _hablar("Sesión de lotería finalizada. ¡Felicidades a todos los ganadores!");
  }

  /// Anuncia automáticamente uno o varios ganadores detectados por el motor en vivo.
  Future<void> anunciarGanadoresAutomaticos(List<HallazgoGanador> hallazgos) async {
    if (hallazgos.isEmpty) return;

    final porRegla = <String, List<HallazgoGanador>>{};
    for (final h in hallazgos) {
      porRegla.putIfAbsent(h.regla.id, () => []).add(h);
    }

    final partes = <String>[];
    for (final lista in porRegla.values) {
      final regla = lista.first.regla;
      if (lista.length == 1) {
        final h = lista.first;
        partes.add(
          '¡${regla.fraseCanto} ganado por ${h.socio.nombre} con la tabla número ${h.tabla.numeroTabla}!',
        );
      } else {
        final detalle = lista
            .map((h) => '${h.socio.nombre} tabla ${h.tabla.numeroTabla}')
            .join(' y ');
        partes.add(
          '¡Empate en ${regla.nombre}! Ganaron $detalle.',
        );
      }
    }

    await _hablar('¡Atención! ${partes.join(' ')}');
  }

  /// Detiene cualquier habla en progreso.
  Future<void> detener() async {
    try {
      await _flutterTts.stop();
      _estaHablando = false;
      _ultimoFinDeHabla = DateTime.now();
    } catch (_) {}
  }
}
