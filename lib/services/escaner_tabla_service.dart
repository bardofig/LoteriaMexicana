import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../domain/carta_ocr_matcher.dart';

enum MetodoReconocimiento { ocr, visual, sinDetectar }

/// Resultado individual de una de las 16 casillas escaneadas.
class CeldaEscaneada {
  final int indice;
  final int? cartaNumero;
  final double confianza;
  final MetodoReconocimiento metodo;
  final String textoOcr;
  final bool requiereRevision;

  const CeldaEscaneada({
    required this.indice,
    required this.cartaNumero,
    required this.confianza,
    required this.metodo,
    this.textoOcr = '',
    this.requiereRevision = false,
  });

  CeldaEscaneada copyWith({
    int? indice,
    int? cartaNumero,
    double? confianza,
    MetodoReconocimiento? metodo,
    String? textoOcr,
    bool? requiereRevision,
  }) {
    return CeldaEscaneada(
      indice: indice ?? this.indice,
      cartaNumero: cartaNumero ?? this.cartaNumero,
      confianza: confianza ?? this.confianza,
      metodo: metodo ?? this.metodo,
      textoOcr: textoOcr ?? this.textoOcr,
      requiereRevision: requiereRevision ?? this.requiereRevision,
    );
  }
}

/// Resultado completo del pipeline offline de escaneo de tabla 4x4.
class ResultadoEscaneoTabla {
  final List<CeldaEscaneada> celdas;
  final String fotoRecortadaPath;

  const ResultadoEscaneoTabla({
    required this.celdas,
    required this.fotoRecortadaPath,
  });
}

/// Pipeline híbrido 100% offline para reconocer las 16 figuras de una tabla física:
/// 1) Recorte geométrico de la tabla 4x4 y guardado local.
/// 2) OCR on-device con Google ML Kit (pase global + pase por celda con contraste).
/// 3) Respaldo visual por firma espacial RGB 4x4 contra el catálogo de 54 cartas.
class EscanerTablaService {
  static Map<int, List<double>>? _firmasCatalogoCache;

  /// Analiza una imagen capturada o seleccionada y retorna las 16 celdas detectadas.
  static Future<ResultadoEscaneoTabla> escanearTablaDesdeArchivo({
    required String imagePath,
    Rect rectNormalizado = const Rect.fromLTWH(0.06, 0.12, 0.88, 0.72),
  }) async {
    final bytes = await File(imagePath).readAsBytes();
    final original = img.decodeImage(bytes);
    if (original == null) {
      throw Exception('No se pudo decodificar la imagen capturada.');
    }

    final orientada = img.bakeOrientation(original);

    final cropX = (rectNormalizado.left * orientada.width)
        .round()
        .clamp(0, orientada.width - 16);
    final cropY = (rectNormalizado.top * orientada.height)
        .round()
        .clamp(0, orientada.height - 16);
    final cropW = (rectNormalizado.width * orientada.width)
        .round()
        .clamp(16, orientada.width - cropX);
    final cropH = (rectNormalizado.height * orientada.height)
        .round()
        .clamp(16, orientada.height - cropY);

    final recortada = img.copyCrop(
      orientada,
      x: cropX,
      y: cropY,
      width: cropW,
      height: cropH,
    );

    final docsDir = await getApplicationDocumentsDirectory();
    final tablasDir = Directory(p.join(docsDir.path, 'tablas'));
    if (!await tablasDir.exists()) {
      await tablasDir.create(recursive: true);
    }
    final fotoGuardadaPath = p.join(
      tablasDir.path,
      'tabla_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await File(fotoGuardadaPath).writeAsBytes(img.encodeJpg(recortada, quality: 88));

    final tempDir = await getTemporaryDirectory();
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      // Paso A1: OCR global sobre toda la tabla recortada
      final textosPorCelda = List<List<String>>.generate(16, (_) => []);
      final inputGlobal = InputImage.fromFilePath(fotoGuardadaPath);
      final recognizedGlobal = await textRecognizer.processImage(inputGlobal);

      for (final block in recognizedGlobal.blocks) {
        for (final line in block.lines) {
          final box = line.boundingBox;
          final cx = (box.left + box.width / 2) / cropW;
          final cy = (box.top + box.height / 2) / cropH;
          final col = (cx * 4).floor().clamp(0, 3);
          final row = (cy * 4).floor().clamp(0, 3);
          final idx = row * 4 + col;
          final t = line.text.trim();
          if (t.isNotEmpty) {
            textosPorCelda[idx].add(t);
          }
        }
      }

      // Cargar firmas visuales de las 54 cartas (solo una vez en memoria)
      final firmasCatalogo = await _cargarFirmasCatalogo();

      final celdas = <CeldaEscaneada>[];
      final cellW = cropW / 4.0;
      final cellH = cropH / 4.0;

      for (int idx = 0; idx < 16; idx++) {
        final row = idx ~/ 4;
        final col = idx % 4;

        final textoGlobal = textosPorCelda[idx].join(' ');
        var matchOcr = CartaOcrMatcher.buscarMejorCoincidencia(textoGlobal);
        var textoFinal = textoGlobal;

        // Paso A2: Si OCR global no fue suficientemente seguro, recorte individual con contraste
        if (matchOcr.numeroCarta == null || matchOcr.confianza < 0.72) {
          final x0 = (col * cellW).round().clamp(0, cropW - 8);
          final y0 = (row * cellH).round().clamp(0, cropH - 8);
          final w0 = cellW.round().clamp(8, cropW - x0);
          final h0 = cellH.round().clamp(8, cropH - y0);

          final celdaImg = img.copyCrop(recortada, x: x0, y: y0, width: w0, height: h0);
          final celdaMejorada = img.adjustColor(
            img.copyResize(celdaImg, width: math.max(240, w0 * 2)),
            contrast: 1.35,
          );

          final tempCeldaPath = p.join(
            tempDir.path,
            'celda_${DateTime.now().microsecondsSinceEpoch}_$idx.jpg',
          );
          await File(tempCeldaPath).writeAsBytes(img.encodeJpg(celdaMejorada, quality: 90));

          try {
            final resCelda = await textRecognizer.processImage(
              InputImage.fromFilePath(tempCeldaPath),
            );
            final textoCelda = resCelda.text.trim();
            if (textoCelda.isNotEmpty) {
              final nuevoMatch = CartaOcrMatcher.buscarMejorCoincidencia(textoCelda);
              if (nuevoMatch.confianza > matchOcr.confianza &&
                  nuevoMatch.numeroCarta != null) {
                matchOcr = nuevoMatch;
                textoFinal = textoCelda;
              }
            }
          } finally {
            final f = File(tempCeldaPath);
            if (await f.exists()) {
              await f.delete();
            }
          }
        }

        if (matchOcr.numeroCarta != null && matchOcr.confianza >= 0.58) {
          celdas.add(
            CeldaEscaneada(
              indice: idx,
              cartaNumero: matchOcr.numeroCarta,
              confianza: matchOcr.confianza,
              metodo: MetodoReconocimiento.ocr,
              textoOcr: textoFinal,
              requiereRevision: matchOcr.confianza < 0.75,
            ),
          );
          continue;
        }

        // Paso B: Respaldo visual por firma espacial RGB 4x4
        final x0 = (col * cellW).round().clamp(0, cropW - 8);
        final y0 = (row * cellH).round().clamp(0, cropH - 8);
        final w0 = cellW.round().clamp(8, cropW - x0);
        final h0 = cellH.round().clamp(8, cropH - y0);
        final celdaImg = img.copyCrop(recortada, x: x0, y: y0, width: w0, height: h0);

        final visual = _buscarPorFirmaVisual(celdaImg, firmasCatalogo);
        celdas.add(
          CeldaEscaneada(
            indice: idx,
            cartaNumero: visual.key,
            confianza: visual.value,
            metodo: MetodoReconocimiento.visual,
            textoOcr: textoFinal,
            requiereRevision: true,
          ),
        );
      }

      // Paso C: Control de duplicados — conservar la predicción de mayor confianza
      final mejorPorCarta = <int, int>{};
      for (int i = 0; i < celdas.length; i++) {
        final c = celdas[i].cartaNumero;
        if (c == null) continue;
        final prevIdx = mejorPorCarta[c];
        if (prevIdx == null || celdas[i].confianza > celdas[prevIdx].confianza) {
          mejorPorCarta[c] = i;
        }
      }

      final celdasFinales = List<CeldaEscaneada>.from(celdas);
      for (int i = 0; i < celdasFinales.length; i++) {
        final c = celdasFinales[i].cartaNumero;
        if (c != null && mejorPorCarta[c] != i) {
          celdasFinales[i] = celdasFinales[i].copyWith(requiereRevision: true);
        }
      }

      return ResultadoEscaneoTabla(
        celdas: celdasFinales,
        fotoRecortadaPath: fotoGuardadaPath,
      );
    } finally {
      await textRecognizer.close();
    }
  }

  static Future<Map<int, List<double>>> _cargarFirmasCatalogo() async {
    if (_firmasCatalogoCache != null) return _firmasCatalogoCache!;
    final firmas = <int, List<double>>{};
    for (int num = 1; num <= 54; num++) {
      try {
        final data = await rootBundle.load('assets/images/carta_$num.jpg');
        final decoded = img.decodeImage(data.buffer.asUint8List());
        if (decoded != null) {
          firmas[num] = _calcularFirmaEspacial4x4(decoded);
        }
      } catch (_) {}
    }
    _firmasCatalogoCache = firmas;
    return firmas;
  }

  /// Extrae un vector de 48 características (grid 4x4 x RGB normalizado) de la región central.
  static List<double> _calcularFirmaEspacial4x4(img.Image image) {
    final cx = (image.width * 0.12).round();
    final cy = (image.height * 0.14).round();
    final cw = math.max(8, (image.width * 0.76).round());
    final ch = math.max(8, (image.height * 0.66).round());
    final centro = img.copyCrop(
      image,
      x: cx.clamp(0, image.width - 4),
      y: cy.clamp(0, image.height - 4),
      width: cw.clamp(4, image.width - cx),
      height: ch.clamp(4, image.height - cy),
    );
    final reducido = img.copyResize(centro, width: 4, height: 4);
    final vec = <double>[];
    double sum = 0.0;
    for (int y = 0; y < 4; y++) {
      for (int x = 0; x < 4; x++) {
        final p = reducido.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();
        vec.add(r);
        vec.add(g);
        vec.add(b);
        sum += r + g + b;
      }
    }
    final norm = sum > 0 ? sum : 1.0;
    return vec.map((v) => v / norm).toList();
  }

  static MapEntry<int, double> _buscarPorFirmaVisual(
    img.Image celda,
    Map<int, List<double>> catalogo,
  ) {
    if (catalogo.isEmpty) return const MapEntry(1, 0.3);
    final firma = _calcularFirmaEspacial4x4(celda);
    int mejorCarta = 1;
    double menorDist = double.infinity;

    for (final entry in catalogo.entries) {
      double dist = 0.0;
      final ref = entry.value;
      for (int i = 0; i < firma.length && i < ref.length; i++) {
        dist += (firma[i] - ref[i]).abs();
      }
      if (dist < menorDist) {
        menorDist = dist;
        mejorCarta = entry.key;
      }
    }

    final similitud = (1.0 - menorDist).clamp(0.15, 0.70);
    return MapEntry(mejorCarta, similitud);
  }
}
