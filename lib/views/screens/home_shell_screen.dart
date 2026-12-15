import 'dart:io';
import 'package:flutter/material.dart';
import '../../controllers/club_controller.dart';
import '../../controllers/jornada_controller.dart';
import '../../core/app_theme.dart';
import 'club_config_screen.dart';
import 'historial_consultas_screen.dart';
import 'jornada_screen.dart';
import 'reglas_premio_screen.dart';
import 'socios_screen.dart';

/// Contenedor principal responsive (NavigationBar en móvil / NavigationRail en tablet/horizontal)
/// que integra Sesión en Vivo, Socios y Tablas, Reglas de Premios 4x4 y Club/Historial.
class HomeShellScreen extends StatefulWidget {
  final JornadaController jornadaController;
  final ClubController clubController;

  const HomeShellScreen({
    super.key,
    required this.jornadaController,
    required this.clubController,
  });

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _indiceActual = 0;

  @override
  Widget build(BuildContext context) {
    final paginas = [
      JornadaScreen(
        controller: widget.jornadaController,
        clubController: widget.clubController,
      ),
      SociosScreen(
        jornadaController: widget.jornadaController,
        clubController: widget.clubController,
      ),
      ReglasPremioScreen(clubController: widget.clubController),
      _ClubYHistorialTab(
        clubController: widget.clubController,
        jornadaController: widget.jornadaController,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final esPantallaAncha = constraints.maxWidth >= 780;

        if (esPantallaAncha) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _indiceActual,
                  onDestinationSelected: (idx) => setState(() => _indiceActual = idx),
                  labelType: NavigationRailLabelType.all,
                  selectedIconTheme:
                      const IconThemeData(color: AppTheme.rosaMexicano),
                  selectedLabelTextStyle: const TextStyle(
                    color: AppTheme.rosaMexicano,
                    fontWeight: FontWeight.bold,
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.play_circle_outline),
                      selectedIcon: Icon(Icons.play_circle_fill),
                      label: Text('Sesión'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.groups_outlined),
                      selectedIcon: Icon(Icons.groups),
                      label: Text('Socios'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.grid_view_outlined),
                      selectedIcon: Icon(Icons.grid_view_rounded),
                      label: Text('Premios'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.storefront_outlined),
                      selectedIcon: Icon(Icons.storefront),
                      label: Text('Club'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: IndexedStack(index: _indiceActual, children: paginas)),
              ],
            ),
          );
        }

        return Scaffold(
          body: IndexedStack(index: _indiceActual, children: paginas),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _indiceActual,
            onDestinationSelected: (idx) => setState(() => _indiceActual = idx),
            indicatorColor: AppTheme.rosaMexicano.withValues(alpha: 0.16),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.play_circle_outline),
                selectedIcon: Icon(Icons.play_circle_fill, color: AppTheme.rosaMexicano),
                label: 'Sesión',
              ),
              NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon: Icon(Icons.groups, color: AppTheme.rosaMexicano),
                label: 'Socios',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded, color: AppTheme.rosaMexicano),
                label: 'Premios',
              ),
              NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon: Icon(Icons.storefront, color: AppTheme.rosaMexicano),
                label: 'Club',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ClubYHistorialTab extends StatelessWidget {
  final ClubController clubController;
  final JornadaController jornadaController;

  const _ClubYHistorialTab({
    required this.clubController,
    required this.jornadaController,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: clubController,
      builder: (context, _) {
        final club = clubController.club;
        final tieneLogo =
            club.logoPath != null && File(club.logoPath!).existsSync();

        return Scaffold(
          appBar: AppBar(title: const Text('Club e Historial')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: AppTheme.rosaMexicano.withValues(alpha: 0.12),
                        backgroundImage:
                            tieneLogo ? FileImage(File(club.logoPath!)) : null,
                        child: !tieneLogo
                            ? const Icon(Icons.storefront,
                                size: 32, color: AppTheme.rosaMexicano)
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              club.nombre,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              club.ubicacion,
                              style: const TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Ritmo base: ${club.velocidadDefaultSegundos.toStringAsFixed(1)}s • ${clubController.reglasActivas.length} premios activos',
                              style: const TextStyle(
                                  fontSize: 12, color: AppTheme.verdeBandera),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.edit, color: AppTheme.rosaMexicano),
                      title: const Text('Editar Perfil del Club'),
                      subtitle:
                          const Text('Nombre, ubicación, logotipo y ritmo de cantado'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ClubConfigScreen(clubController: clubController),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.grid_view, color: AppTheme.verdeBandera),
                      title: const Text('Configurar Premios y Patrones 4×4'),
                      subtitle: const Text(
                          'Activar figuras, dibujar patrones personalizados y cantos'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ReglasPremioScreen(clubController: clubController),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.history_edu, color: AppTheme.azulAnil),
                      title: const Text('Historial de Sesiones y Partidas'),
                      subtitle: const Text(
                          'Consultar detalle, editar ganadores y generar PDFs'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => HistorialConsultasScreen(
                                controller: jornadaController),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
