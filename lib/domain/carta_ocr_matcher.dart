import '../core/cartas_catalogo.dart';

/// Resultado de emparejar texto OCR contra el catálogo oficial de 54 cartas.
class ResultadoMatchCarta {
  final int? numeroCarta;
  final double confianza;
  final String textoNormalizado;

  const ResultadoMatchCarta({
    required this.numeroCarta,
    required this.confianza,
    required this.textoNormalizado,
  });
}

/// Motor offline de reconocimiento difuso (fuzzy matching) de nombres y números
/// de las 54 cartas de Lotería Mexicana a partir de texto OCR con ruido.
class CartaOcrMatcher {
  static final Map<int, List<String>> _variantesPorCarta = _construirDiccionario();

  static Map<int, List<String>> _construirDiccionario() {
    final mapa = <int, List<String>>{};
    for (final carta in CartasCatalogo.cartas) {
      final norm = normalizar(carta.nombre);
      final sinArticulo = _quitarArticulo(norm);
      mapa[carta.numero] = [
        norm,
        if (sinArticulo.isNotEmpty && sinArticulo != norm) sinArticulo,
      ];
    }

    // Sinónimos y variantes frecuentes en tablas impresas comerciales (en MAYÚSCULAS)
    mapa[2]?.addAll(['DIABLO', 'EL DIABLO']);
    mapa[4]?.addAll(['CATRIN']);
    mapa[18]?.addAll(['VIOLONCHELO', 'EL VIOLONCHELO', 'CELLO', 'VIOLONCELO']);
    mapa[24]?.addAll(['LORO', 'PERICO']);
    mapa[29]?.addAll(['TAMBORA']);
    mapa[31]?.addAll(['JARAS', 'FLECHAS']);
    mapa[44]?.addAll(['CANTARO', 'EL CANTARO']);
    return mapa;
  }

  /// Normaliza texto en español: mayúsculas, sin acentos ni puntuación.
  static String normalizar(String input) {
    var s = input.toUpperCase().trim();
    const reemplazos = {
      'Á': 'A',
      'À': 'A',
      'Ä': 'A',
      'É': 'E',
      'È': 'E',
      'Ë': 'E',
      'Í': 'I',
      'Ì': 'I',
      'Ï': 'I',
      'Ó': 'O',
      'Ò': 'O',
      'Ö': 'O',
      'Ú': 'U',
      'Ù': 'U',
      'Ü': 'U',
      'Ñ': 'N',
    };
    reemplazos.forEach((k, v) => s = s.replaceAll(k, v));
    s = s.replaceAll(RegExp(r'[^A-Z0-9\s]'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  /// Corrige confusiones comunes de OCR dentro de palabras alfabéticas (0->O, 1->I, 5->S, 8->B).
  static String corregirErroresOcrEnTexto(String normalizado) {
    final tokens = normalizado.split(' ');
    final corregidos = tokens.map((token) {
      // Si es puramente numérico (1..54), no alterarlo
      if (RegExp(r'^\d+$').hasMatch(token)) return token;
      return token
          .replaceAll('0', 'O')
          .replaceAll('1', 'I')
          .replaceAll('5', 'S')
          .replaceAll('8', 'B')
          .replaceAll('4', 'A');
    });
    return corregidos.join(' ').trim();
  }

  static String _quitarArticulo(String texto) {
    return texto
        .replaceFirst(RegExp(r'^(EL|LA|LAS|LOS)\s+'), '')
        .trim();
  }

  /// Distancia de Levenshtein estándar entre dos cadenas.
  static int distanciaLevenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final prev = List<int>.generate(b.length + 1, (i) => i);
    final curr = List<int>.filled(b.length + 1, 0);

    for (int i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (int j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        final del = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        var minVal = del < ins ? del : ins;
        if (sub < minVal) minVal = sub;
        curr[j] = minVal;
      }
      for (int j = 0; j <= b.length; j++) {
        prev[j] = curr[j];
      }
    }
    return prev[b.length];
  }

  /// Busca la mejor coincidencia entre las 54 cartas para un texto OCR crudo.
  static ResultadoMatchCarta buscarMejorCoincidencia(String textoOcr) {
    final normInicial = normalizar(textoOcr);
    if (normInicial.isEmpty) {
      return const ResultadoMatchCarta(
        numeroCarta: null,
        confianza: 0.0,
        textoNormalizado: '',
      );
    }

    final normCorregido = corregirErroresOcrEnTexto(normInicial);
    final sinArt = _quitarArticulo(normCorregido);

    // 1. Revisar si viene un número claro (ej. "14 LA MUERTE" o solo "14")
    int? numeroDetectado;
    final matchNum = RegExp(r'\b([1-9]|[1-4][0-9]|5[0-4])\b').firstMatch(normInicial);
    if (matchNum != null) {
      numeroDetectado = int.tryParse(matchNum.group(1)!);
    }

    int? mejorCarta;
    double mejorScore = 0.0;

    final candidatosTexto = <String>{
      normInicial,
      normCorregido,
      if (sinArt.isNotEmpty) sinArt,
    };

    // También probar líneas o subfrases de 1 a 3 palabras si hay ruido alrededor
    final palabras = normCorregido.split(' ').where((w) => w.isNotEmpty).toList();
    for (int i = 0; i < palabras.length; i++) {
      if (!RegExp(r'^\d+$').hasMatch(palabras[i]) && palabras[i].length >= 3) {
        candidatosTexto.add(palabras[i]);
      }
      if (i + 1 < palabras.length) {
        candidatosTexto.add('${palabras[i]} ${palabras[i + 1]}');
      }
    }

    for (final entry in _variantesPorCarta.entries) {
      for (final variante in entry.value) {
        for (final cand in candidatosTexto) {
          if (cand.isEmpty) continue;
          double score = 0.0;
          if (cand == variante) {
            score = 1.0;
          } else if (cand.contains(variante) && variante.length >= 4) {
            score = 0.92;
          } else {
            final maxLen =
                cand.length > variante.length ? cand.length : variante.length;
            if (maxLen >= 3) {
              final dist = distanciaLevenshtein(cand, variante);
              final sim = 1.0 - (dist / maxLen);
              if (sim > score) score = sim;
            }
          }

          if (numeroDetectado == entry.key && score >= 0.55) {
            score = (score + 0.10).clamp(0.0, 1.0);
          }

          if (score > mejorScore) {
            mejorScore = score;
            mejorCarta = entry.key;
          }
        }
      }
    }

    // Si solo había un número válido (1..54) y no hubo texto suficiente
    if (mejorScore < 0.62 && numeroDetectado != null) {
      return ResultadoMatchCarta(
        numeroCarta: numeroDetectado,
        confianza: 0.72,
        textoNormalizado: normCorregido,
      );
    }

    if (mejorScore < 0.55) {
      return ResultadoMatchCarta(
        numeroCarta: null,
        confianza: mejorScore,
        textoNormalizado: normCorregido,
      );
    }

    return ResultadoMatchCarta(
      numeroCarta: mejorCarta,
      confianza: mejorScore,
      textoNormalizado: normCorregido,
    );
  }
}
