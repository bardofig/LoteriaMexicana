import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../controllers/club_controller.dart';
import '../../core/app_theme.dart';

/// Pantalla de configuración del perfil del Club (Nombre, Ubicación, Logo y Preferencias).
class ClubConfigScreen extends StatefulWidget {
  final ClubController clubController;

  const ClubConfigScreen({
    super.key,
    required this.clubController,
  });

  @override
  State<ClubConfigScreen> createState() => _ClubConfigScreenState();
}

class _ClubConfigScreenState extends State<ClubConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nombreCtrl;
  late TextEditingController _ubicacionCtrl;
  String? _logoPath;
  late double _velocidadDefault;
  late bool _incluirCoplaDefault;
  int? _autoReanudarSegundos;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final club = widget.clubController.club;
    _nombreCtrl = TextEditingController(text: club.nombre);
    _ubicacionCtrl = TextEditingController(text: club.ubicacion);
    _logoPath = club.logoPath;
    _velocidadDefault = club.velocidadDefaultSegundos.clamp(0.5, 15.0);
    _incluirCoplaDefault = club.incluirCoplaDefault;
    _autoReanudarSegundos = club.autoReanudarSegundos;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _ubicacionCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarLogo() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 90,
      );
      if (picked == null) return;

      final docsDir = await getApplicationDocumentsDirectory();
      final logosDir = Directory(p.join(docsDir.path, 'club_assets'));
      if (!await logosDir.exists()) {
        await logosDir.create(recursive: true);
      }
      final destino = p.join(
        logosDir.path,
        'club_logo_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await File(picked.path).copy(destino);

      if (mounted) {
        setState(() {
          _logoPath = destino;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo cargar el logotipo: $e'),
            backgroundColor: AppTheme.rojoLindo,
          ),
        );
      }
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);
    HapticFeedback.mediumImpact();

    final clubActual = widget.clubController.club;
    final actualizado = clubActual.copyWith(
      nombre: _nombreCtrl.text.trim(),
      ubicacion: _ubicacionCtrl.text.trim(),
      logoPath: _logoPath,
      limpiarLogo: _logoPath == null,
      velocidadDefaultSegundos: _velocidadDefault,
      incluirCoplaDefault: _incluirCoplaDefault,
      autoReanudarSegundos: _autoReanudarSegundos,
      limpiarAutoReanudar: _autoReanudarSegundos == null,
      ultimaActualizacion: DateTime.now(),
    );

    await widget.clubController.guardarClub(actualizado);
    if (mounted) {
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perfil del Club guardado correctamente.'),
          backgroundColor: AppTheme.verdeBandera,
        ),
      );
      if (Navigator.canPop(context)) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool tieneLogo = _logoPath != null && File(_logoPath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil del Club'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: 'Guardar Perfil',
            onPressed: _guardando ? null : _guardar,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Tarjeta de Logotipo e Identidad
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _seleccionarLogo,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 52,
                            backgroundColor: AppTheme.rosaMexicano.withValues(alpha: 0.12),
                            backgroundImage:
                                tieneLogo ? FileImage(File(_logoPath!)) : null,
                            child: !tieneLogo
                                ? ClipOval(
                                    child: Image.asset(
                                      'assets/images/app_logo.png',
                                      width: 96,
                                      height: 96,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.groups,
                                        size: 48,
                                        color: AppTheme.rosaMexicano,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: AppTheme.rosaMexicano,
                            child: const Icon(
                              Icons.photo_camera,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          icon: const Icon(Icons.image, size: 18),
                          label: Text(tieneLogo ? 'Cambiar Logo' : 'Elegir Logo'),
                          onPressed: _seleccionarLogo,
                        ),
                        if (tieneLogo) ...[
                          const SizedBox(width: 10),
                          TextButton.icon(
                            icon: const Icon(Icons.delete_outline,
                                size: 18, color: AppTheme.rojoLindo),
                            label: const Text('Quitar',
                                style: TextStyle(color: AppTheme.rojoLindo)),
                            onPressed: () => setState(() => _logoPath = null),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nombreCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del Club',
                        hintText: 'Ej. Club Lotería La Tradición',
                        prefixIcon: Icon(Icons.storefront),
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) =>
                          (val == null || val.trim().isEmpty)
                              ? 'Ingresa el nombre del club'
                              : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _ubicacionCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Ubicación (Dirección / Ciudad)',
                        hintText: 'Ej. Col. Centro, Guadalajara, Jal.',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) =>
                          (val == null || val.trim().isEmpty)
                              ? 'Ingresa la ubicación del club'
                              : null,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Preferencias de Mesa de Cantado
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Preferencias de Cantado en Vivo',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Ritmo por defecto entre cartas:'),
                        Chip(
                          label: Text(
                            '${_velocidadDefault.toStringAsFixed(1)} seg',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          backgroundColor:
                              AppTheme.amarilloCempasuchil.withValues(alpha: 0.25),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                          icon: const Icon(Icons.remove_circle_outline),
                          color: AppTheme.rosaMexicano,
                          tooltip: 'Reducir 0.5s',
                          onPressed: _velocidadDefault > 0.5
                              ? () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _velocidadDefault =
                                        (((_velocidadDefault - 0.5) * 2).round() / 2.0)
                                            .clamp(0.5, 15.0);
                                  });
                                }
                              : null,
                        ),
                        Expanded(
                          child: Slider(
                            value: _velocidadDefault.clamp(0.5, 15.0),
                            min: 0.5,
                            max: 15.0,
                            divisions: 29,
                            activeColor: AppTheme.rosaMexicano,
                            label: '${_velocidadDefault.toStringAsFixed(1)} s',
                            onChanged: (v) => setState(() {
                              _velocidadDefault =
                                  ((v * 2).round() / 2.0).clamp(0.5, 15.0);
                            }),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                          icon: const Icon(Icons.add_circle_outline),
                          color: AppTheme.rosaMexicano,
                          tooltip: 'Aumentar 0.5s',
                          onPressed: _velocidadDefault < 15.0
                              ? () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _velocidadDefault =
                                        (((_velocidadDefault + 0.5) * 2).round() / 2.0)
                                            .clamp(0.5, 15.0);
                                  });
                                }
                              : null,
                        ),
                      ],
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Cantar verso / copla tradicional'),
                      subtitle: const Text(
                        'Además del nombre de la carta, recitar su copla',
                      ),
                      value: _incluirCoplaDefault,
                      activeThumbColor: AppTheme.rosaMexicano,
                      onChanged: (v) => setState(() => _incluirCoplaDefault = v),
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Reanudación automática tras premio'),
                      subtitle: Text(
                        _autoReanudarSegundos == null
                            ? 'Manual: el operador presiona Continuar tras celebrar'
                            : 'Reanudar automáticamente en $_autoReanudarSegundos segundos (premios parciales)',
                      ),
                      value: _autoReanudarSegundos != null,
                      activeThumbColor: AppTheme.verdeBandera,
                      onChanged: (activar) {
                        setState(() {
                          _autoReanudarSegundos = activar ? 8 : null;
                        });
                      },
                    ),
                    if (_autoReanudarSegundos != null)
                      Slider(
                        value: _autoReanudarSegundos!.toDouble(),
                        min: 4,
                        max: 20,
                        divisions: 16,
                        activeColor: AppTheme.verdeBandera,
                        label: '$_autoReanudarSegundos s',
                        onChanged: (v) =>
                            setState(() => _autoReanudarSegundos = v.round()),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.verdeBandera,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              icon: _guardando
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.check_circle, color: Colors.white),
              label: const Text(
                'GUARDAR CONFIGURACIÓN DEL CLUB',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              onPressed: _guardando ? null : _guardar,
            ),
          ],
        ),
      ),
    );
  }
}
