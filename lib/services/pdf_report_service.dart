import 'dart:io';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/club_config_model.dart';
import '../models/jornada_model.dart';
import '../models/partida_model.dart';
import '../models/premio_ganador_model.dart';
import '../models/regla_premio_model.dart';
import '../models/jugador_model.dart';
import '../models/tabla_loteria_model.dart';
import '../core/cartas_catalogo.dart';

/// Servicio de generación y previsualización de reportes oficiales en formato PDF.
class PdfReportService {
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  /// Genera y abre el visor/impresión de PDF para el reporte de una Jornada completa.
  static Future<void> imprimirReporteJornada({
    required JornadaModel jornada,
    required List<PartidaModel> partidas,
    required List<PremioGanadorModel> premios,
    required List<JugadorModel> jugadores,
    ClubConfigModel? club,
    List<ReglaPremioModel>? reglas,
  }) async {
    final pdfBytes = await generarPdfJornada(
      jornada: jornada,
      partidas: partidas,
      premios: premios,
      jugadores: jugadores,
      club: club,
      reglas: reglas,
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'Reporte_Sesion_${jornada.titulo.replaceAll(' ', '_')}.pdf',
    );
  }

  /// Guarda un PDF localmente en la carpeta de Descargas (o Documentos si no está disponible)
  /// funcionando 100% offline y retorna la ruta final del archivo.
  static Future<String> guardarPdfEnDescargas(
    Uint8List pdfBytes,
    String nombreArchivo,
  ) async {
    final limpio = nombreArchivo.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final nombreFinal = limpio.endsWith('.pdf') ? limpio : '$limpio.pdf';

    final candidatos = <Directory>[];
    if (Platform.isAndroid) {
      candidatos.add(Directory('/storage/emulated/0/Download'));
      try {
        final extDirs = await getExternalStorageDirectories(
          type: StorageDirectory.downloads,
        );
        if (extDirs != null) candidatos.addAll(extDirs);
      } catch (_) {}
    }

    for (final dir in candidatos) {
      try {
        if (await dir.exists()) {
          final archivo = File(p.join(dir.path, nombreFinal));
          await archivo.writeAsBytes(pdfBytes, flush: true);
          return archivo.path;
        }
      } catch (_) {}
    }

    final docs = await getApplicationDocumentsDirectory();
    final archivoFallback = File(p.join(docs.path, nombreFinal));
    await archivoFallback.writeAsBytes(pdfBytes, flush: true);
    return archivoFallback.path;
  }

  /// Abre el ShareSheet nativo para compartir el PDF por WhatsApp, correo, etc.
  static Future<void> compartirPdf(
    Uint8List pdfBytes,
    String nombreArchivo,
  ) async {
    final limpio = nombreArchivo.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final nombreFinal = limpio.endsWith('.pdf') ? limpio : '$limpio.pdf';
    await Printing.sharePdf(bytes: pdfBytes, filename: nombreFinal);
  }

  /// Genera y abre el visor/impresión de PDF para una Partida individual.
  static Future<void> imprimirReportePartida({
    required PartidaModel partida,
    required List<PremioGanadorModel> premios,
  }) async {
    final pdfBytes = await generarPdfPartida(
      partida: partida,
      premios: premios,
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'Reporte_Partida_${partida.numeroPartida}.pdf',
    );
  }

  /// Construye el documento PDF oficial de la Jornada / Sesión del Club.
  static Future<Uint8List> generarPdfJornada({
    required JornadaModel jornada,
    required List<PartidaModel> partidas,
    required List<PremioGanadorModel> premios,
    required List<JugadorModel> jugadores,
    ClubConfigModel? club,
    List<ReglaPremioModel>? reglas,
  }) async {
    final doc = pw.Document();

    pw.MemoryImage? logoImg;
    if (club?.logoPath != null && File(club!.logoPath!).existsSync()) {
      logoImg = pw.MemoryImage(await File(club.logoPath!).readAsBytes());
    }

    final mapaPartidaNum = <String, int>{
      for (final part in partidas) part.id: part.numeroPartida,
    };

    // Agrupar premios por jugador y contar dinámicamente por nombre de premio
    final Map<String, List<PremioGanadorModel>> premiosPorJugador = {};
    for (final p in premios) {
      premiosPorJugador.putIfAbsent(p.nombreJugador, () => []).add(p);
    }

    final ranking = premiosPorJugador.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    final tituloClub = club?.nombre ?? 'CLUB DE LOTERÍA MEXICANA';
    final ubicacionClub = club?.ubicacion ?? '';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Cabecera del Club y Sesión
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#E4007C'),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Row(
                      children: [
                        if (logoImg != null) ...[
                          pw.Container(
                            width: 46,
                            height: 46,
                            decoration: pw.BoxDecoration(
                              shape: pw.BoxShape.circle,
                              image: pw.DecorationImage(
                                image: logoImg,
                                fit: pw.BoxFit.cover,
                              ),
                            ),
                          ),
                          pw.SizedBox(width: 12),
                        ],
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                tituloClub.toUpperCase(),
                                style: pw.TextStyle(
                                  color: PdfColors.white,
                                  fontSize: 17,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              if (ubicacionClub.isNotEmpty)
                                pw.Text(
                                  ubicacionClub,
                                  style: const pw.TextStyle(
                                    color: PdfColors.white,
                                    fontSize: 10,
                                  ),
                                ),
                              pw.SizedBox(height: 3),
                              pw.Text(
                                'RESUMEN OFICIAL DE SESIÓN DE LOTERÍA',
                                style: pw.TextStyle(
                                  color: PdfColor.fromHex('#FFB300'),
                                  fontSize: 11,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Sesión: ${jornada.titulo}',
                        style: pw.TextStyle(color: PdfColors.white, fontSize: 10, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(
                        'Inicio: ${_dateFormat.format(jornada.fechaInicio)}',
                        style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
                      ),
                      if (jornada.fechaFin != null)
                        pw.Text(
                          'Fin: ${_dateFormat.format(jornada.fechaFin!)}',
                          style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Resumen de Métricas
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildMetricCard('Partidas Jugadas', '${partidas.length}'),
                _buildMetricCard('Total Premios', '${premios.length}'),
                _buildMetricCard('Socios Registrados', '${jugadores.length}'),
                _buildMetricCard('Ganadores Distintos', '${ranking.length}'),
              ],
            ),
            pw.SizedBox(height: 20),

            // Resumen de Premios por Socio / Jugador
            pw.Text(
              'RESUMEN DE PREMIOS POR JUGADOR / SOCIO',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#006847'),
              ),
            ),
            pw.SizedBox(height: 8),

            if (ranking.isEmpty)
              pw.Text(
                'No se registraron premios en esta sesión.',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
              )
            else
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                columnWidths: {
                  0: const pw.FixedColumnWidth(34),
                  1: const pw.FlexColumnWidth(2.2),
                  2: const pw.FlexColumnWidth(3.6),
                  3: const pw.FixedColumnWidth(48),
                },
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F7F5F0')),
                    children: [
                      _cellHeader('Pos'),
                      _cellHeader('Socio / Jugador'),
                      _cellHeader('Detalle de Premios y Partidas'),
                      _cellHeader('Total'),
                    ],
                  ),
                  ...ranking.asMap().entries.map((entry) {
                    final pos = entry.key + 1;
                    final nombre = entry.value.key;
                    final lista = entry.value.value;

                    final conteoPorTipo = <String, int>{};
                    final detallePartidas = <String>[];
                    for (final p in lista) {
                      final tit = p.tituloPremio;
                      conteoPorTipo[tit] = (conteoPorTipo[tit] ?? 0) + 1;
                      final numPart = mapaPartidaNum[p.partidaId];
                      final tablaInfo = p.numeroTabla != null ? ' (T#${p.numeroTabla})' : '';
                      detallePartidas.add(
                        '${numPart != null ? "P$numPart" : "Partida"}: $tit$tablaInfo',
                      );
                    }

                    final resumenConteo = conteoPorTipo.entries
                        .map((e) => '${e.value} ${e.key}')
                        .join(', ');

                    return pw.TableRow(
                      children: [
                        _cellText('#$pos', align: pw.TextAlign.center),
                        _cellText(nombre, isBold: pos <= 3),
                        _cellText('$resumenConteo\n${detallePartidas.join(' • ')}'),
                        _cellText('${lista.length}', align: pw.TextAlign.center, isBold: true),
                      ],
                    );
                  }),
                ],
              ),

            pw.SizedBox(height: 22),

            // Desglose Cronológico por Partida
            pw.Text(
              'DESGLOSE CRONOLÓGICO POR PARTIDA',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#006847'),
              ),
            ),
            pw.SizedBox(height: 8),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F7F5F0')),
                  children: [
                    _cellHeader('Partida'),
                    _cellHeader('Premio'),
                    _cellHeader('Socio Ganador'),
                    _cellHeader('Tabla'),
                    _cellHeader('Carta de Corte'),
                    _cellHeader('Hora'),
                  ],
                ),
                ...premios.map((p) {
                  final numPart = mapaPartidaNum[p.partidaId];
                  return pw.TableRow(
                    children: [
                      _cellText(numPart != null ? '#$numPart' : '-', align: pw.TextAlign.center),
                      _cellText(p.tituloPremio, isBold: p.tipoPremio == 'loteria'),
                      _cellText(p.nombreJugador),
                      _cellText(p.numeroTabla != null ? '#${p.numeroTabla}' : '-', align: pw.TextAlign.center),
                      _cellText('#${p.cartaCorteNumero} ${p.cartaCorteNombre}'),
                      _cellText(DateFormat('HH:mm').format(p.fechaHora), align: pw.TextAlign.center),
                    ],
                  );
                }),
              ],
            ),

            pw.SizedBox(height: 28),

            // Firma de conformidad
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                pw.Column(
                  children: [
                    pw.Container(width: 150, height: 1, color: PdfColors.black),
                    pw.SizedBox(height: 4),
                    pw.Text('Cantador / Operador del Club', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Container(width: 150, height: 1, color: PdfColors.black),
                    pw.SizedBox(height: 4),
                    pw.Text('Representante de Socios', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    return doc.save();
  }

  /// Construye el documento PDF de una partida individual.
  static Future<Uint8List> generarPdfPartida({
    required PartidaModel partida,
    required List<PremioGanadorModel> premios,
  }) async {
    final doc = pw.Document();

    // Agrupar premios por nombre de jugador
    final Map<String, List<PremioGanadorModel>> agrupado = {};
    for (final p in premios) {
      agrupado.putIfAbsent(p.nombreJugador, () => []);
      agrupado[p.nombreJugador]!.add(p);
    }

    final todas = List.generate(54, (i) => i + 1);
    final sinCantarNumeros = todas.where((n) => !partida.cartasCantadas.contains(n)).toList();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Cabecera Folclórica
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#E4007C'),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'ACTA DE PARTIDA #${partida.numeroPartida}',
                        style: pw.TextStyle(color: PdfColors.white, fontSize: 18, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'LOTERÍA MEXICANA TRADICIONAL',
                        style: pw.TextStyle(color: PdfColor.fromHex('#FFB300'), fontSize: 12, fontWeight: pw.FontWeight.bold),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        _dateFormat.format(partida.fechaInicio),
                        style: pw.TextStyle(color: PdfColors.white, fontSize: 11),
                      ),
                      pw.Text(
                        'Estado: ${partida.estado.toUpperCase()}',
                        style: pw.TextStyle(color: PdfColor.fromHex('#E0E0E0'), fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),

            // Resumen de Métricas
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildMetricCard('Cartas Cantadas', '${partida.cartasCantadas.length} / 54'),
                _buildMetricCard('Sin Cantar', '${sinCantarNumeros.length}'),
                _buildMetricCard('Premios Otorgados', '${premios.length}'),
                _buildMetricCard('Ganadores Distintos', '${agrupado.length}'),
              ],
            ),
            pw.SizedBox(height: 18),

            // GANADORES CONSOLIDADOS POR NOMBRE
            pw.Text(
              'REPORTE DE GANADORES POR PARTICIPANTE',
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#006847')),
            ),
            pw.SizedBox(height: 6),
            if (agrupado.isEmpty)
              pw.Text('No se registraron ganadores en esta partida.', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600))
            else
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F7F5F0')),
                    children: [
                      _cellHeader('Participante'),
                      _cellHeader('Premios Obtenidos'),
                      _cellHeader('Detalle de Cartas'),
                    ],
                  ),
                  ...agrupado.entries.map((entry) {
                    final nombreJugador = entry.key;
                    final lista = entry.value;
                    final premiosStr = lista.map((p) => _nombrePremio(p.tipoPremio)).join(', ');
                    final cartasStr = lista.map((p) => '${_nombrePremio(p.tipoPremio)}: #${p.cartaCorteNumero} ${p.cartaCorteNombre}').join('\n');
                    final tieneLoteria = lista.any((p) => p.tipoPremio == 'loteria');

                    return pw.TableRow(
                      decoration: tieneLoteria ? pw.BoxDecoration(color: PdfColor.fromHex('#FFF3E0')) : null,
                      children: [
                        _cellText(nombreJugador, isBold: tieneLoteria),
                        _cellText(premiosStr, isBold: tieneLoteria),
                        _cellText(cartasStr),
                      ],
                    );
                  }),
                ],
              ),
            pw.SizedBox(height: 18),

            // CARTAS QUE QUEDARON SIN CANTAR
            pw.Text(
              'CARTAS QUE QUEDARON SIN CANTAR (${sinCantarNumeros.length})',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#C2185B')),
            ),
            pw.SizedBox(height: 4),
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                color: PdfColor.fromHex('#FAFAFA'),
              ),
              child: pw.Text(
                sinCantarNumeros.isEmpty
                    ? 'Se cantaron las 54 cartas de la baraja completa.'
                    : sinCantarNumeros.map((n) {
                        final c = CartasCatalogo.obtenerPorNumero(n);
                        return '#${c.numero} ${c.nombre}';
                      }).join('  •  '),
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.black),
              ),
            ),
            pw.SizedBox(height: 14),

            // HISTORIAL CRONOLÓGICO DE CARTAS CANTADAS
            pw.Text(
              'HISTORIAL DE CARTAS CANTADAS (${partida.cartasCantadas.length})',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
            ),
            pw.SizedBox(height: 4),
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Text(
                partida.cartasCantadas.isEmpty
                    ? 'Aún no se han cantado cartas.'
                    : partida.cartasCantadas.map((n) {
                        final c = CartasCatalogo.obtenerPorNumero(n);
                        return '#${c.numero} ${c.nombre}';
                      }).join('  •  '),
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
              ),
            ),
          ];
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildMetricCard(String titulo, String valor) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        children: [
          pw.Text(valor, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#E4007C'))),
          pw.SizedBox(height: 2),
          pw.Text(titulo, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        ],
      ),
    );
  }

  static pw.Widget _cellHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.black),
      ),
    );
  }

  static pw.Widget _cellText(String text, {pw.TextAlign align = pw.TextAlign.left, bool isBold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(fontSize: 9, fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal),
      ),
    );
  }

  static String _nombrePremio(String tipo) {
    switch (tipo) {
      case 'centro':
        return 'Centro / Centrito';
      case 'cuatro_esquinas':
        return '4 Esquinas';
      case 'siete':
        return 'Siete (Fila 1 + Col 4)';
      case 'loteria':
        return '¡LOTERÍA!';
      default:
        return tipo.toUpperCase();
    }
  }

  /// Genera y muestra el Reglamento de Premios del Club en PDF.
  static Future<void> imprimirReglamentoClub({
    required ClubConfigModel club,
    required List<ReglaPremioModel> reglas,
  }) async {
    final bytes = await generarPdfReglamentoClub(club: club, reglas: reglas);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => bytes,
      name: 'Reglamento_${club.nombre.replaceAll(' ', '_')}.pdf',
    );
  }

  /// Construye el PDF del catálogo de reglas 4x4 configuradas del Club.
  static Future<Uint8List> generarPdfReglamentoClub({
    required ClubConfigModel club,
    required List<ReglaPremioModel> reglas,
  }) async {
    final doc = pw.Document();
    pw.MemoryImage? logoImg;
    if (club.logoPath != null && File(club.logoPath!).existsSync()) {
      logoImg = pw.MemoryImage(await File(club.logoPath!).readAsBytes());
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#E4007C'),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
            ),
            child: pw.Row(
              children: [
                if (logoImg != null) ...[
                  pw.Container(
                    width: 48,
                    height: 48,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      image: pw.DecorationImage(image: logoImg, fit: pw.BoxFit.cover),
                    ),
                  ),
                  pw.SizedBox(width: 12),
                ],
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        club.nombre.toUpperCase(),
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        '${club.ubicacion}  •  REGLAMENTO OFICIAL DE PREMIOS',
                        style: pw.TextStyle(
                          color: PdfColor.fromHex('#FFB300'),
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F7F5F0')),
                children: [
                  _cellHeader('Orden'),
                  _cellHeader('Patrón 4x4'),
                  _cellHeader('Premio'),
                  _cellHeader('Canto'),
                  _cellHeader('Estado'),
                ],
              ),
              ...reglas.map((r) {
                final color = PdfColor.fromHex(r.colorHex);
                return pw.TableRow(
                  children: [
                    _cellText('#${r.ordenPrioridad}', align: pw.TextAlign.center),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Center(
                        child: pw.SizedBox(
                          width: 36,
                          height: 36,
                          child: pw.GridView(
                            crossAxisCount: 4,
                            crossAxisSpacing: 1,
                            mainAxisSpacing: 1,
                            children: List.generate(16, (idx) {
                              final on = r.celdasBase.contains(idx);
                              return pw.Container(
                                color: on ? color : PdfColors.grey300,
                              );
                            }),
                          ),
                        ),
                      ),
                    ),
                    _cellText(
                      r.montoSugerido != null
                          ? '${r.nombre} (\$${r.montoSugerido!.toStringAsFixed(0)})'
                          : r.nombre,
                      isBold: true,
                    ),
                    _cellText(r.fraseCanto),
                    _cellText(r.activa ? 'ACTIVO' : 'Inactivo', align: pw.TextAlign.center),
                  ],
                );
              }),
            ],
          ),
        ],
      ),
    );
    return doc.save();
  }

  /// Genera y abre el visor/impresión de PDF para la Ficha y Registro de un Jugador.
  static Future<void> imprimirFichaJugador({
    required JugadorModel jugador,
    required List<PremioGanadorModel> premios,
    String? tituloJornada,
    List<TablaLoteriaModel>? tablas,
  }) async {
    final pdfBytes = await generarPdfFichaJugador(
      jugador: jugador,
      premios: premios,
      tituloJornada: tituloJornada,
      tablas: tablas,
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'Ficha_Socio_${jugador.nombre.replaceAll(' ', '_')}.pdf',
    );
  }

  /// Construye el documento PDF de la ficha de un participante.
  static Future<Uint8List> generarPdfFichaJugador({
    required JugadorModel jugador,
    required List<PremioGanadorModel> premios,
    String? tituloJornada,
    List<TablaLoteriaModel>? tablas,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#E4007C'),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'FICHA DE SOCIO / PARTICIPANTE',
                          style: pw.TextStyle(color: PdfColors.white, fontSize: 18, fontWeight: pw.FontWeight.bold),
                        ),
                        if (tituloJornada != null)
                          pw.Text(
                            tituloJornada,
                            style: const pw.TextStyle(color: PdfColors.white, fontSize: 11),
                          ),
                      ],
                    ),
                    pw.Text(
                      _dateFormat.format(DateTime.now()),
                      style: const pw.TextStyle(color: PdfColors.white, fontSize: 11),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F7F5F0'),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Nombre: ${jugador.nombre}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                        if (jugador.alias != null && jugador.alias!.isNotEmpty)
                          pw.Text('Alias: ${jugador.alias}', style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
                        if (jugador.telefono != null && jugador.telefono!.isNotEmpty)
                          pw.Text('Teléfono: ${jugador.telefono}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                        pw.Text('Registrado: ${_dateFormat.format(jugador.fechaRegistro)}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                      ],
                    ),
                    _buildMetricCard('Tablas', '${tablas?.length ?? 0}'),
                    _buildMetricCard('Total Premios', '${premios.length}'),
                  ],
                ),
              ),
              if (tablas != null && tablas.isNotEmpty) ...[
                pw.SizedBox(height: 18),
                pw.Text(
                  'TABLAS REGISTRADAS (${tablas.length})',
                  style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#006847')),
                ),
                pw.SizedBox(height: 6),
                ...tablas.map((t) {
                  final cartasTxt = t.casillas
                      .map((n) => '#$n ${CartasCatalogo.obtenerPorNumero(n).nombre}')
                      .join(', ');
                  return pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 6),
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey300),
                      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          '${t.etiqueta} • ${t.activaEnSesion ? "ACTIVA EN SESIÓN" : "Inactiva"}',
                          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(cartasTxt, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey800)),
                      ],
                    ),
                  );
                }),
              ],
              pw.SizedBox(height: 20),
              pw.Text(
                'HISTORIAL DE PREMIOS GANADOS',
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('#006847')),
              ),
              pw.SizedBox(height: 8),
              if (premios.isEmpty)
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 20),
                  child: pw.Center(
                    child: pw.Text('No se han registrado premios para este socio aún.', style: const pw.TextStyle(color: PdfColors.grey600)),
                  ),
                )
              else
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  children: [
                    pw.TableRow(
                      decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F7F5F0')),
                      children: [
                        _cellHeader('Premio'),
                        _cellHeader('Carta de Corte'),
                        _cellHeader('Fecha y Hora'),
                        _cellHeader('Monto'),
                      ],
                    ),
                    ...premios.map((p) {
                      return pw.TableRow(
                        children: [
                          _cellText(p.tituloPremio, isBold: p.tipoPremio == 'loteria'),
                          _cellText('#${p.cartaCorteNumero} ${p.cartaCorteNombre}'),
                          _cellText(_dateFormat.format(p.fechaHora)),
                          _cellText(p.montoPremio != null ? '\$${p.montoPremio!.toStringAsFixed(2)}' : '-', align: pw.TextAlign.right),
                        ],
                      );
                    }),
                  ],
                ),
          ];
        },
      ),
    );

    return doc.save();
  }
}
