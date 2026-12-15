import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() async {
  final doc = pw.Document();

  final colorRosa = PdfColor.fromHex('#E4007C');
  final colorDorado = PdfColor.fromHex('#FFB300');
  final colorVerde = PdfColor.fromHex('#006847');
  final colorGrisFondo = PdfColor.fromHex('#F7F5F0');

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.all(36),
      build: (pw.Context context) {
        return [
          // Banner de Cabecera
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: colorRosa,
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
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'MANUAL Y GUÍA DE OPERACIÓN DEL SISTEMA',
                      style: pw.TextStyle(
                        color: colorDorado,
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                pw.Text(
                  'Android • Voz & Gestos',
                  style: const pw.TextStyle(color: PdfColors.white, fontSize: 11),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),

          // 1. Introducción
          _seccionTitulo('1. VISIÓN GENERAL DEL PRODUCTO', colorVerde),
          pw.Text(
            'La aplicación Lotería Mexicana combina el folclore clásico con tecnología avanzada para '
            'operar sesiones y jornadas de juego de forma 100% interactiva mediante comandos de voz bidireccionales, '
            'gestos táctiles de alta precisión, barajeo criptográfico con equidad estocástica y emisión instantánea de actas en PDF.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 16),

          // 2. Comandos de Voz
          _seccionTitulo('2. OPERACIÓN POR VOZ BIDIRECCIONAL (MANOS LIBRES)', colorVerde),
          pw.Text(
            'El sistema cuenta con reconocimiento continuo de voz y síntesis de voz (TTS) para contestar '
            'vocalmente a cada orden de la mesa:',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 8),

          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            children: [
              pw.TableRow(
                decoration: pw.BoxDecoration(color: colorGrisFondo),
                children: [
                  _th('Comando por Voz'),
                  _th('Respuesta Cantada (TTS)'),
                  _th('Efecto en el Juego'),
                ],
              ),
              _filaComando(
                '"¡Se va y se corre!"',
                '"¡Se va y se corre!"',
                'Arranca el cantado de la partida y extrae la primera carta.',
              ),
              _filaComando(
                '"Agregar jugador" o "Añadir jugador"',
                '"¿Cuál es el nombre del nuevo jugador?"',
                'Pausa, pregunta el nombre y al dictarlo lo registra confirmando vocalmente.',
              ),
              _filaComando(
                '"Siete" / "Cuatro esquinas" / "Centro" / "Lotería"',
                '"¡Atención! Cantaron [Premio]" (o propone: "¿Fue [Nombre] quien ganó?")',
                'Pausa de inmediato, emite campana y abre el registro de ganadores con propuesta.',
              ),
              _filaComando(
                '"Aún no hay ganador" / "Falsa alarma"',
                '"Enterado, continúa en juego [Premio]. ¡Seguimos!"',
                'Descarta la pausa, mantiene el premio pendiente y reanuda el cantado.',
              ),
              _filaComando(
                '"¿Qué queda?" / "Premios pendientes"',
                '"Quedan en juego: [Lista de premios pendientes]"',
                'Anuncia vocalmente las categorías que aún no han sido ganadas.',
              ),
              _filaComando(
                '"Pausa" / "Pausar"',
                '"Partida en pausa."',
                'Pausa inmediatamente el cantado de cartas por cualquier motivo.',
              ),
              _filaComando(
                '"Continuar Partida" / "Continuar"',
                '"¡Continuamos con la partida!"',
                'Reanuda de inmediato el cantado de cartas desde donde se quedó.',
              ),
              _filaComando(
                '"Finalizar Sesión"',
                '"Sesión de lotería finalizada. ¡Felicidades!"',
                'Solo procede si la última partida concluyó. Si no, notifica que sigue activa.',
              ),
            ],
          ),
          pw.SizedBox(height: 18),

          // 3. Suite de Gestos
          _seccionTitulo('3. SUITE INTEGRAL DE GESTOS TÁCTILES Y HÁPTICOS', colorVerde),
          pw.Bullet(
            text: 'Toque simple (Tap) en la carta: Pausa o reanuda el cantado con vibración háptica.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Bullet(
            text: 'Deslizar izquierda (Swipe <-): Adelantar a la siguiente carta de inmediato.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Bullet(
            text: 'Deslizar derecha (Swipe ->): Repetir la carta anterior visual y vocalmente.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Bullet(
            text: 'Deslizar arriba (Swipe ^): Desplegar hoja modal de premios en juego ("¿Qué queda?").',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Bullet(
            text: 'Deslizar abajo (Swipe v): Activar o reanudar el Intermedio de Convivencia (comida/botana).',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Bullet(
            text: 'Mantener presionado (Long Press): Abrir el registro de ganadores directo de la carta actual.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Bullet(
            text: 'Arrastrar y soltar (Drag & Drop): Arrastrar cartas del historial al centro para re-cantarlas.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Bullet(
            text: 'Reordenar jugadores (Drag & Drop): Arrastrar participantes en la lista para reflejar la mesa.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.Bullet(
            text: 'Gestos de Jugador (Swipe): Deslizar a la derecha para ver ficha; deslizar a la izquierda o tocar el ícono de papelera para eliminar con confirmación.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 18),

          // 4. Reglas del Juego y Simplificación
          _seccionTitulo('4. REGLAS DE NEGOCIO Y DINÁMICA DE JUEGO', colorVerde),
          pw.Paragraph(
            text: '• Enfoque de Arbitraje: Los jugadores manejan su dinero, apuestas y tablas físicas libremente. '
                'La app no registra importes monetarios ni posiciones fijas, únicamente arbitra y registra quién ganó cada categoría.\n'
                '• Jerarquía Canónica: Centro -> Cuatro Esquinas -> Siete (Fila 1 + Col 4) -> Lotería.\n'
                '• Coincidencia de Carta para Múltiples Ganadores: Si 2 o más personas cantan el mismo premio al mismo tiempo, '
                'todos deben coincidir y quedan guardados con la misma carta ganadora (ej. "Centro con la Dama" asocia a ambos con #30 La Dama).\n'
                '• Detección Vocal de Carta de Corte: Si al cantar el premio se menciona la carta ("¡Siete con el Borracho!"), '
                'el sistema la identifica automáticamente y la pre-selecciona como la carta ganadora coincidente.\n'
                '• Cierre de Partida: "Lotería" da por terminada la partida y debe ser el último premio.\n'
                '• Propuesta Contextual Inteligente: Al gritar premio ("¡Siete Don Pepe!"), el sistema propone '
                'el nombre de Don Pepe en pantalla y por voz sin darlo por hecho, permitiendo confirmar con un toque o cambiarlo.\n'
                '• Protección Acústica Anti-Eco: El sistema silencia el micrófono mientras el cantador pregunta "¿Cuál es el nombre del nuevo jugador?", '
                'filtrando fonemas del altavoz y evitando registros dobles o accidentales por eco.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 16),

          // 5. Consultas y Emisión de PDF
          _seccionTitulo('5. CONSULTAS, EDICIÓN Y GENERACIÓN DE REPORTES PDF', colorVerde),
          pw.Paragraph(
            text: '• Consultas con Detalle y Edición: Al tocar cualquier Jornada, Partida o Jugador en el Historial, '
                'se visualiza su ficha completa y se pueden editar títulos, notas y nombres de ganadores.\n'
                '• Ficha Individual de Jugador: Al abrir la ficha de un participante se puede editar su nombre/alias, '
                'eliminarlo de forma segura o generar su acta individual en PDF con todos sus premios obtenidos.\n'
                '• Emisión de PDF Oficial: En cualquier momento se puede pulsar el botón PDF para generar '
                'e imprimir el acta oficial de la partida o el consolidado de la jornada con podio y firmas.',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 24),

          // Pie de página oficial
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: colorRosa),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Lotería Mexicana App - Guía de Operación', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                pw.Text('Edición Oficial 2026', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
              ],
            ),
          ),
        ];
      },
    ),
  );

  final bytes = await doc.save();
  final outputFileOficial = File('docs/Guia_Operacion_Loteria_Mexicana_Oficial.pdf');
  await outputFileOficial.writeAsBytes(bytes);
  print('PDF oficial generado exitosamente en: ${outputFileOficial.absolute.path}');

  try {
    final outputFilePrincipal = File('docs/Guia_Operacion_Loteria_Mexicana_Siete.pdf');
    await outputFilePrincipal.writeAsBytes(bytes);
  } catch (_) {}

  try {
    final outputFile = File('docs/Guia_Operacion_Loteria_Mexicana.pdf');
    await outputFile.writeAsBytes(bytes);
  } catch (_) {}
}

pw.Widget _seccionTitulo(String titulo, PdfColor color) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Text(
      titulo,
      style: pw.TextStyle(
        fontSize: 12,
        fontWeight: pw.FontWeight.bold,
        color: color,
      ),
    ),
  );
}

pw.Widget _th(String texto) {
  return pw.Padding(
    padding: const pw.EdgeInsets.all(6),
    child: pw.Text(
      texto,
      style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
    ),
  );
}

pw.TableRow _filaComando(String comando, String respuesta, String efecto) {
  return pw.TableRow(
    children: [
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(comando, style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold)),
      ),
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(respuesta, style: pw.TextStyle(fontSize: 8.5, fontStyle: pw.FontStyle.italic)),
      ),
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(efecto, style: const pw.TextStyle(fontSize: 8.5)),
      ),
    ],
  );
}
