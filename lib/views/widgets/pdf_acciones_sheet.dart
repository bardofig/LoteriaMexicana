import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../../core/app_theme.dart';
import '../../services/pdf_report_service.dart';

/// Hoja modal profesional para previsualizar, guardar en Descargas o compartir un PDF offline.
class PdfAccionesSheet extends StatefulWidget {
  final Uint8List pdfBytes;
  final String nombreArchivo;
  final String titulo;
  final String subtitulo;

  const PdfAccionesSheet({
    super.key,
    required this.pdfBytes,
    required this.nombreArchivo,
    required this.titulo,
    required this.subtitulo,
  });

  static Future<void> mostrar(
    BuildContext context, {
    required Uint8List pdfBytes,
    required String nombreArchivo,
    required String titulo,
    required String subtitulo,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PdfAccionesSheet(
        pdfBytes: pdfBytes,
        nombreArchivo: nombreArchivo,
        titulo: titulo,
        subtitulo: subtitulo,
      ),
    );
  }

  @override
  State<PdfAccionesSheet> createState() => _PdfAccionesSheetState();
}

class _PdfAccionesSheetState extends State<PdfAccionesSheet> {
  String? _rutaGuardada;
  bool _procesando = false;

  Future<void> _guardarEnDescargas() async {
    setState(() => _procesando = true);
    try {
      final ruta = await PdfReportService.guardarPdfEnDescargas(
        widget.pdfBytes,
        widget.nombreArchivo,
      );
      if (mounted) {
        setState(() {
          _rutaGuardada = ruta;
          _procesando = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF guardado en: $ruta'),
            backgroundColor: AppTheme.verdeBandera,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _procesando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo guardar el archivo: $e'),
            backgroundColor: AppTheme.rojoLindo,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 14),
          const Icon(Icons.picture_as_pdf, size: 48, color: AppTheme.rosaMexicano),
          const SizedBox(height: 8),
          Text(
            widget.titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            widget.subtitulo,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Colors.grey),
          ),
          if (_rutaGuardada != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.verdeBandera.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppTheme.verdeBandera, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Guardado en: $_rutaGuardada',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.rosaMexicano,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.visibility, color: Colors.white),
              label: const Text(
                'Previsualizar / Imprimir PDF',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              onPressed: () async {
                await Printing.layoutPdf(
                  onLayout: (_) async => widget.pdfBytes,
                  name: widget.nombreArchivo,
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.verdeBandera,
                    side: const BorderSide(color: AppTheme.verdeBandera),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  icon: const Icon(Icons.download),
                  label: Text(_procesando ? 'Guardando...' : 'Descargas'),
                  onPressed: _procesando ? null : _guardarEnDescargas,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.azulAnil,
                    side: const BorderSide(color: AppTheme.azulAnil),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  icon: const Icon(Icons.share),
                  label: const Text('Compartir'),
                  onPressed: () => PdfReportService.compartirPdf(
                    widget.pdfBytes,
                    widget.nombreArchivo,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
