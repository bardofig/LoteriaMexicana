import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'core/app_theme.dart';
import 'controllers/club_controller.dart';
import 'controllers/jornada_controller.dart';
import 'services/cantador_tts_service.dart';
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

  // Inicializar servicio TTS offline
  await CantadorTtsService.instance.inicializar();

  final clubController = ClubController();
  await clubController.inicializar();

  final jornadaController = JornadaController();
  await jornadaController.inicializar();

  runApp(
    LoteriaMexicanaApp(
      jornadaController: jornadaController,
      clubController: clubController,
    ),
  );
}

class LoteriaMexicanaApp extends StatelessWidget {
  final JornadaController jornadaController;
  final ClubController clubController;

  const LoteriaMexicanaApp({
    super.key,
    required this.jornadaController,
    required this.clubController,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Club de Lotería Mexicana',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      home: SplashScreen(
        jornadaController: jornadaController,
        clubController: clubController,
      ),
    );
  }
}
