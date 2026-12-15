import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'core/app_theme.dart';
import 'controllers/jornada_controller.dart';
import 'services/cantador_tts_service.dart';
import 'services/escucha_voz_service.dart';
import 'views/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Permitir todas las orientaciones para uso en celular, tablet y TV
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  try {
    await WakelockPlus.enable();
  } catch (_) {}

  // Inicializar servicios de audio y voz
  await CantadorTtsService.instance.inicializar();
  await EscuchaVozService.instance.inicializar();

  final jornadaController = JornadaController();
  await jornadaController.inicializar();

  runApp(LoteriaMexicanaApp(jornadaController: jornadaController));
}

class LoteriaMexicanaApp extends StatelessWidget {
  final JornadaController jornadaController;

  const LoteriaMexicanaApp({super.key, required this.jornadaController});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lotería Mexicana',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      home: SplashScreen(jornadaController: jornadaController),
    );
  }
}
