import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../controllers/club_controller.dart';
import '../../core/app_theme.dart';
import '../../models/jugador_model.dart';
import '../../services/escaner_tabla_service.dart';
import 'verificacion_tabla_screen.dart';

/// Escáner Inteligente Offline con CameraX + guía rectangular 4x4 superpuesta.
/// Permite capturar tabla física, importar desde galería o pasar a captura manual.
class EscanerTablaScreen extends StatefulWidget {
  final ClubController clubController;
  final JugadorModel socio;

  const EscanerTablaScreen({
    super.key,
    required this.clubController,
    required this.socio,
  });

  @override
  State<EscanerTablaScreen> createState() => _EscanerTablaScreenState();
}

class _EscanerTablaScreenState extends State<EscanerTablaScreen> {
  CameraController? _cameraController;
  bool _permisoDenegado = false;
  bool _permisoPermanente = false;
  bool _inicializando = true;
  bool _procesando = false;
  bool _linternaActiva = false;
  String? _errorCamara;

  static const Rect _rectGuiaNormalizado = Rect.fromLTWH(0.08, 0.12, 0.84, 0.68);

  @override
  void initState() {
    super.initState();
    _inicializarCamara();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _inicializarCamara() async {
    setState(() {
      _inicializando = true;
      _errorCamara = null;
      _permisoDenegado = false;
    });

    final status = await Permission.camera.request();
    if (!status.isGranted) {
      if (mounted) {
        setState(() {
          _inicializando = false;
          _permisoDenegado = true;
          _permisoPermanente = status.isPermanentlyDenied;
        });
      }
      return;
    }

    try {
      final camaras = await availableCameras();
      if (camaras.isEmpty) {
        if (mounted) {
          setState(() {
            _inicializando = false;
            _errorCamara = 'No se detectó cámara disponible en el dispositivo.';
          });
        }
        return;
      }

      final trasera = camaras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => camaras.first,
      );

      final ctrl = CameraController(
        trasera,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await ctrl.initialize();
      await ctrl.setFlashMode(FlashMode.off);

      if (mounted) {
        setState(() {
          _cameraController = ctrl;
          _inicializando = false;
        });
      } else {
        await ctrl.dispose();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _inicializando = false;
          _errorCamara = 'No se pudo iniciar la cámara: $e';
        });
      }
    }
  }

  Future<void> _toggleLinterna() async {
    final ctrl = _cameraController;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    try {
      final nuevo = !_linternaActiva;
      await ctrl.setFlashMode(nuevo ? FlashMode.torch : FlashMode.off);
      setState(() => _linternaActiva = nuevo);
    } catch (_) {}
  }

  Future<void> _capturarYAnalizar() async {
    final ctrl = _cameraController;
    if (ctrl == null || !ctrl.value.isInitialized || _procesando) return;

    setState(() => _procesando = true);
    HapticFeedback.mediumImpact();

    try {
      final xfile = await ctrl.takePicture();
      if (_linternaActiva) {
        await ctrl.setFlashMode(FlashMode.off);
        _linternaActiva = false;
      }
      await _procesarImagen(xfile.path, _rectGuiaNormalizado);
    } catch (e) {
      if (mounted) {
        setState(() => _procesando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al capturar foto: $e'),
            backgroundColor: AppTheme.rojoLindo,
          ),
        );
      }
    }
  }

  Future<void> _importarDeGaleria() async {
    if (_procesando) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 92,
      );
      if (picked == null) return;
      setState(() => _procesando = true);
      await _procesarImagen(
        picked.path,
        const Rect.fromLTWH(0.02, 0.02, 0.96, 0.96),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _procesando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al importar imagen: $e'),
            backgroundColor: AppTheme.rojoLindo,
          ),
        );
      }
    }
  }

  Future<void> _procesarImagen(String path, Rect rectNormalizado) async {
    try {
      final resultado = await EscanerTablaService.escanearTablaDesdeArchivo(
        imagePath: path,
        rectNormalizado: rectNormalizado,
      );
      final siguienteNum = await widget.clubController.siguienteNumeroTabla();

      if (!mounted) return;
      setState(() => _procesando = false);

      final guardada = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => VerificacionTablaScreen(
            clubController: widget.clubController,
            socio: widget.socio,
            resultadoEscaneo: resultado,
            numeroTablaSugerido: siguienteNum,
          ),
        ),
      );

      if (guardada == true && mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _procesando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo analizar la tabla: $e'),
            backgroundColor: AppTheme.rojoLindo,
          ),
        );
      }
    }
  }

  Future<void> _abrirCapturaManual() async {
    final siguienteNum = await widget.clubController.siguienteNumeroTabla();
    if (!mounted) return;
    final guardada = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => VerificacionTablaScreen(
          clubController: widget.clubController,
          socio: widget.socio,
          numeroTablaSugerido: siguienteNum,
        ),
      ),
    );
    if (guardada == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text('Escanear Tabla • ${widget.socio.nombre}'),
        backgroundColor: Colors.black,
        actions: [
          if (_cameraController != null && _cameraController!.value.isInitialized)
            IconButton(
              icon: Icon(
                _linternaActiva ? Icons.flash_on : Icons.flash_off,
                color: _linternaActiva ? AppTheme.amarilloCempasuchil : Colors.white,
              ),
              tooltip: 'Linterna',
              onPressed: _toggleLinterna,
            ),
        ],
      ),
      body: Stack(
        children: [
          if (_inicializando)
            const Center(
              child: CircularProgressIndicator(color: AppTheme.amarilloCempasuchil),
            )
          else if (_permisoDenegado || _errorCamara != null)
            _buildEstadoSinCamara()
          else if (_cameraController != null && _cameraController!.value.isInitialized)
            Positioned.fill(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CameraPreview(_cameraController!),
                  CustomPaint(
                    painter: _Guia4x4Painter(rectNorm: _rectGuiaNormalizado),
                  ),
                  Positioned(
                    top: 16,
                    left: 20,
                    right: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Encuadra la tabla física completa dentro de la cuadrícula 4×4',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 24,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _botonAccionSecundario(
                          icono: Icons.photo_library,
                          label: 'Galería',
                          onTap: _importarDeGaleria,
                        ),
                        GestureDetector(
                          onTap: _capturarYAnalizar,
                          child: Container(
                            width: 74,
                            height: 74,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppTheme.rosaMexicano,
                              border: Border.all(color: Colors.white, width: 4),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                        _botonAccionSecundario(
                          icono: Icons.grid_on,
                          label: 'Manual',
                          onTap: _abrirCapturaManual,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          if (_procesando)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.78),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: AppTheme.amarilloCempasuchil),
                    SizedBox(height: 16),
                    Text(
                      'Analizando las 16 figuras offline...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'ML Kit OCR + reconocimiento visual local',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _botonAccionSecundario({
    required IconData icono,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white30),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, color: Colors.white, size: 22),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(color: Colors.white, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildEstadoSinCamara() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.no_photography,
                  size: 58,
                  color: AppTheme.rosaMexicano,
                ),
                const SizedBox(height: 12),
                Text(
                  _permisoDenegado
                      ? 'Permiso de Cámara Requerido'
                      : 'Cámara No Disponible',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _errorCamara ??
                      'Para escanear tablas físicas necesitamos acceso a la cámara. También puedes importar una foto o capturarla manualmente.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 18),
                if (_permisoPermanente)
                  ElevatedButton.icon(
                    icon: const Icon(Icons.settings),
                    label: const Text('Abrir Ajustes de la App'),
                    onPressed: () => openAppSettings(),
                  )
                else
                  ElevatedButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar Cámara'),
                    onPressed: _inicializarCamara,
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Importar Foto de Galería'),
                  onPressed: _importarDeGaleria,
                ),
                const SizedBox(height: 6),
                TextButton.icon(
                  icon: const Icon(Icons.grid_on),
                  label: const Text('Capturar Tabla Manualmente'),
                  onPressed: _abrirCapturaManual,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Guia4x4Painter extends CustomPainter {
  final Rect rectNorm;

  const _Guia4x4Painter({required this.rectNorm});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      rectNorm.left * size.width,
      rectNorm.top * size.height,
      rectNorm.width * size.width,
      rectNorm.height * size.height,
    );

    final overlayPaint = Paint()..color = Colors.black.withValues(alpha: 0.48);
    final pathExterior = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(14)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(pathExterior, overlayPaint);

    final bordePaint = Paint()
      ..color = AppTheme.amarilloCempasuchil
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(14)),
      bordePaint,
    );

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (int i = 1; i < 4; i++) {
      final dx = rect.left + (rect.width / 4) * i;
      canvas.drawLine(Offset(dx, rect.top), Offset(dx, rect.bottom), gridPaint);
      final dy = rect.top + (rect.height / 4) * i;
      canvas.drawLine(Offset(rect.left, dy), Offset(rect.right, dy), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _Guia4x4Painter oldDelegate) =>
      oldDelegate.rectNorm != rectNorm;
}
