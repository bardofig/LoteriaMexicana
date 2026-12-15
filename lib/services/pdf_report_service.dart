import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/jornada_model.dart';
import '../models/partida_model.dart';
import '../models/premio_ganador_model.dart';
import '../models/jugador_model.dart';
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
  }) async {
    final pdfBytes = await generarPdfJornada(
      jornada: jornada,
      partidas: partidas,
      premios: premios,
      jugadores: jugadores,
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'Reporte_Jornada_${jornada.titulo.replaceAll(' ', '_')}.pdf',
    );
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

  /// Construye el documento PDF oficial de la Jornada.
  static Future<Uint8List> generarPdfJornada({
    required JornadaModel jornada,
    required List<PartidaModel> partidas,
    required List<PremioGanadorModel> premios,
    required List<JugadorModel> jugadores,
  }) async {
    final doc = pw.Document();

    // Estadísticas agrupadas por jugador
    final Map<String, Map<String, int>> conteoPremios = {};
    for (final premio in premios) {
      conteoPremios.putIfAbsent(premio.nombreJugador, () => {
        'loteria': 0,
        'siete': 0,
        'cuatro_esquinas': 0,
        'centro': 0,
        'total': 0,
      });
      final key = premio.tipoPremio;
      conteoPremios[premio.nombreJugador]![key] = (conteoPremios[premio.nombreJugador]![key] ?? 0) + 1;
      conteoPremios[premio.nombreJugador]!['total'] = (conteoPremios[premio.nombreJugador]!['total'] ?? 0) + 1;
    }

    // Ordenar por total de loterías ganadas y luego total
    final ranking = conteoPremios.entries.toList()
      ..sort((a, b) {
        final compLoteria = (b.value['loteria'] ?? 0).compareTo(a.value['loteria'] ?? 0);
        if (compLoteria != 0) return compLoteria;
        return (b.value['total'] ?? 0).compareTo(a.value['total'] ?? 0);
      });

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
                        'LOTERÍA MEXICANA TRADICIONAL',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'INFORME OFICIAL DE JORNADA',
                        style: pw.TextStyle(
                          color: PdfColor.fromHex('#FFB300'),
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'Jornada: ${jornada.titulo}',
                        style: pw.TextStyle(color: PdfColors.white, fontSize: 11),
                      ),
                      pw.Text(
                        'Inicio: ${_dateFormat.format(jornada.fechaInicio)}',
                        style: pw.TextStyle(color: PdfColors.white, fontSize: 10),
                      ),
                      if (jornada.fechaFin != null)
                        pw.Text(
                          'Fin: ${_dateFormat.format(jornada.fechaFin!)}',
                          style: pw.TextStyle(color: PdfColors.white, fontSize: 10),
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
                _buildMetricCard('Loterías Cantadas', '${premios.where((p) => p.tipoPremio == 'loteria').length}'),
                _buildMetricCard('Jugadores Activos', '${ranking.length}'),
              ],
            ),
            pw.SizedBox(height: 20),

            // Tabla de Posiciones y Ganadores
            pw.Text(
              'TABLA GENERAL DE GANADORES (RANKING)',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#006847'),
              ),
            ),
            pw.SizedBox(height: 8),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                // Header
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: PdfColor.fromHex('#F7F5F0')),
                  children: [
                    _cellHeader('Pos'),
                    _cellHeader('Jugador'),
                    _cellHeader('Loterías'),
                    _cellHeader('Siete'),
                    _cellHeader('4 Esquinas'),
                    _cellHeader('Centritos'),
                    _cellHeader('Total'),
                  ],
                ),
                // Filas
                ...ranking.asMap().entries.map((entry) {
                  final pos = entry.key + 1;
                  final nombre = entry.value.key;
                  final stats = entry.value.value;
                  return pw.TableRow(
                    children: [
                      _cellText('#$pos', align: pw.TextAlign.center),
                      _cellText(nombre, isBold: pos <= 3),
                      _cellText('${stats['loteria']}', align: pw.TextAlign.center),
                      _cellText('${stats['siete']}', align: pw.TextAlign.center),
                      _cellText('${stats['cuatro_esquinas']}', align: pw.TextAlign.center),
                      _cellText('${stats['centro']}', align: pw.TextAlign.center),
                      _cellText('${stats['total']}', align: pw.TextAlign.center, isBold: true),
                    ],
                  );
                }),
              ],
            ),

            pw.SizedBox(height: 24),

            // Desglose de Premios por Partida
            pw.Text(
              'HISTORIAL DE PREMIOS POR PARTIDA',
              style: pw.TextStyle(
                fontSize: 14,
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
                    _cellHeader('Ganador'),
                    _cellHeader('Carta de Corte'),
                    _cellHeader('Hora'),
                  ],
                ),
                ...premios.map((p) {
                  return pw.TableRow(
                    children: [
                      _cellText('Partida ${p.partidaId.substring(p.partidaId.lastIndexOf('_') + 1)}'),
                      _cellText(_nombrePremio(p.tipoPremio), isBold: p.tipoPremio == 'loteria'),
                      _cellText(p.nombreJugador),
                      _cellText('#${p.cartaCorteNumero} ${p.cartaCorteNombre}'),
                      _cellText(_dateFormat.format(p.fechaHora)),
                    ],
                  );
                }),
              ],
            ),

            pw.SizedBox(height: 30),

            // Firma de conformidad
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                pw.Column(
                  children: [
                    pw.Container(width: 150, height: 1, color: PdfColors.black),
                    pw.SizedBox(height: 4),
                    pw.Text('Firma del Cantador / Árbitro', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Container(width: 150, height: 1, color: PdfColors.black),
                    pw.SizedBox(height: 4),
                    pw.Text('Representante de Jugadores', style: const pw.TextStyle(fontSize: 10)),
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

  /// Genera y abre el visor/impresión de PDF para la Ficha y Registro de un Jugador.
  static Future<void> imprimirFichaJugador({
    required JugadorModel jugador,
    required List<PremioGanadorModel> premios,
    String? tituloJornada,
  }) async {
    final pdfBytes = await generarPdfFichaJugador(
      jugador: jugador,
      premios: premios,
      tituloJornada: tituloJornada,
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'Ficha_Jugador_${jugador.nombre.replaceAll(' ', '_')}.pdf',
    );
  }

  /// Construye el documento PDF de la ficha de un participante.
  static Future<Uint8List> generarPdfFichaJugador({
    required JugadorModel jugador,
    required List<PremioGanadorModel> premios,
    String? tituloJornada,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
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
                          'FICHA DE PARTICIPANTE',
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
                        pw.Text('Registrado: ${_dateFormat.format(jugador.fechaRegistro)}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                      ],
                    ),
                    _buildMetricCard('Total Premios', '${premios.length}'),
                  ],
                ),
              ),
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
                    child: pw.Text('No se han registrado premios para este jugador aún.', style: const pw.TextStyle(color: PdfColors.grey600)),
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
                          _cellText(_nombrePremio(p.tipoPremio), isBold: p.tipoPremio == 'loteria'),
                          _cellText('#${p.cartaCorteNumero} ${p.cartaCorteNombre}'),
                          _cellText(_dateFormat.format(p.fechaHora)),
                          _cellText(p.montoPremio != null ? '\$${p.montoPremio!.toStringAsFixed(2)}' : '-', align: pw.TextAlign.right),
                        ],
                      );
                    }),
                  ],
                ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }
}
