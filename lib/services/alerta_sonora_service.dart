import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Servicio local de alertas sonoras (100% offline) para celebrar premios en vivo.
class AlertaSonoraService {
  static final AlertaSonoraService instance = AlertaSonoraService._init();
  final AudioPlayer _player = AudioPlayer();

  AlertaSonoraService._init();

  /// Reproduce la fanfarria local junto con retroalimentación háptica fuerte.
  Future<void> reproducirFanfarria() async {
    try {
      await HapticFeedback.heavyImpact();
      await _player.stop();
      await _player.play(
        AssetSource('sounds/fanfarria_premio.wav'),
        volume: 1.0,
      );
    } catch (_) {
      // Ignorar si el dispositivo está en silencio o sin salida de audio disponible
    }
  }

  Future<void> detener() async {
    try {
      await _player.stop();
    } catch (_) {}
  }
}
