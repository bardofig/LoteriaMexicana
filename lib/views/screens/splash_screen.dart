import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/app_theme.dart';
import '../../controllers/club_controller.dart';
import '../../controllers/jornada_controller.dart';
import 'home_shell_screen.dart';

/// Pantalla de bienvenida animada (Splash Screen) con identidad visual folclórica mexicana moderna.
class SplashScreen extends StatefulWidget {
  final JornadaController jornadaController;
  final ClubController clubController;

  const SplashScreen({
    super.key,
    required this.jornadaController,
    required this.clubController,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
    _iniciarNavegacion();
  }

  void _iniciarNavegacion() {
    Timer(const Duration(milliseconds: 2600), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 650),
            pageBuilder: (context, animation, secondaryAnimation) =>
                HomeShellScreen(
                  jornadaController: widget.jornadaController,
                  clubController: widget.clubController,
                ),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF880E4F), // Borgoña profundo
              AppTheme.rosaMexicano, // Rosa mexicano oficial
              Color(0xFFD81B60),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              // Logo con marco resplandeciente e icono de El Gallo
              Center(
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.amarilloCempasuchil.withValues(alpha: 0.45),
                        blurRadius: 28,
                        spreadRadius: 6,
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: (widget.clubController.club.logoPath != null &&
                            File(widget.clubController.club.logoPath!).existsSync())
                        ? Image.file(
                            File(widget.clubController.club.logoPath!),
                            fit: BoxFit.cover,
                          )
                        : Image.asset(
                            'assets/images/app_logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) => Container(
                              color: AppTheme.amarilloCempasuchil,
                              child: const Icon(Icons.style, size: 80, color: Colors.white),
                            ),
                          ),
                  ),
                ),
              )
                  .animate()
                  .scale(duration: 800.ms, curve: Curves.easeOutBack)
                  .shimmer(delay: 900.ms, duration: 1200.ms, color: AppTheme.doradoPremio.withValues(alpha: 0.4)),

              const SizedBox(height: 28),

              // Título Principal
              Text(
                widget.clubController.club.nombre.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.0,
                  shadows: [
                    Shadow(
                      color: Colors.black45,
                      offset: Offset(0, 3),
                      blurRadius: 8,
                    ),
                  ],
                ),
              )
                  .animate()
                  .fadeIn(delay: 350.ms, duration: 600.ms)
                  .slideY(begin: 0.3, end: 0, curve: Curves.easeOut),

              const SizedBox(height: 8),

              // Subtítulo con pregón tradicional
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.amarilloCempasuchil.withValues(alpha: 0.6)),
                ),
                child: const Text(
                  '¡SE VA Y SE CORRE!',
                  style: TextStyle(
                    color: AppTheme.amarilloCempasuchil,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 3.0,
                  ),
                ),
              )
                  .animate()
                  .fadeIn(delay: 600.ms, duration: 600.ms)
                  .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1)),

              const Spacer(),

              // Barra de carga festiva y versión
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: const LinearProgressIndicator(
                    minHeight: 5,
                    backgroundColor: Colors.white24,
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.amarilloCempasuchil),
                  ),
                ),
              ).animate().fadeIn(delay: 800.ms, duration: 500.ms),

              const SizedBox(height: 14),

              const Text(
                'Edición Tradicional para Fiestas y Convivios',
                style: TextStyle(color: Colors.white70, fontSize: 12, letterSpacing: 0.5),
              ).animate().fadeIn(delay: 900.ms),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
