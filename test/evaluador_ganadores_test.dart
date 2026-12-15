import 'package:flutter_test/flutter_test.dart';
import 'package:loteria_mexicana/core/reglas_preset_catalogo.dart';
import 'package:loteria_mexicana/domain/evaluador_ganadores_engine.dart';
import 'package:loteria_mexicana/domain/patron_matcher.dart';
import 'package:loteria_mexicana/models/jugador_model.dart';
import 'package:loteria_mexicana/models/regla_premio_model.dart';
import 'package:loteria_mexicana/models/tabla_loteria_model.dart';

void main() {
  final socio1 = JugadorModel(
    id: 's1',
    nombre: 'Juan Pérez',
    fechaRegistro: DateTime(2026, 1, 1),
    activo: true,
  );
  final socio2 = JugadorModel(
    id: 's2',
    nombre: 'María López',
    fechaRegistro: DateTime(2026, 1, 1),
    activo: true,
  );
  final sociosPorId = {'s1': socio1, 's2': socio2};

  // Tabla 1: cartas 1..16 en orden
  final tabla1 = TablaLoteriaModel(
    id: 't1',
    socioId: 's1',
    numeroTabla: 1,
    casillas: List.generate(16, (i) => i + 1),
    activaEnSesion: true,
    fechaRegistro: DateTime(2026, 1, 1),
  );

  // Tabla 2: cartas 21..36 en orden
  final tabla2 = TablaLoteriaModel(
    id: 't2',
    socioId: 's2',
    numeroTabla: 2,
    casillas: List.generate(16, (i) => i + 21),
    activaEnSesion: true,
    fechaRegistro: DateTime(2026, 1, 1),
  );

  ReglaPremioModel obtenerPreset(String codigo) =>
      ReglasPresetCatalogo.presetsIniciales().firstWhere((r) => r.codigo == codigo);

  group('PatronMatcher & EvaluadorGanadoresEngine', () {
    test('detecta Centro (casillas 5, 6, 9, 10 -> cartas 6, 7, 10, 11)', () {
      final reglaCentro = obtenerPreset('centro');
      final cantadas = {6, 7, 10, 11};

      final resultado = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 11,
        cartasCantadas: cantadas,
        reglasActivas: [reglaCentro],
        tablasActivas: [tabla1],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {},
      );

      expect(resultado.huboGanadores, isTrue);
      expect(resultado.hallazgos.length, 1);
      expect(resultado.hallazgos.first.socio.id, 's1');
      expect(resultado.hallazgos.first.celdasGanadoras, [5, 6, 9, 10]);
      expect(resultado.finalizaPartida, isFalse);
    });

    test('detecta Cuatro Esquinas (0, 3, 12, 15)', () {
      final reglaEsquinas = obtenerPreset('cuatro_esquinas');
      final resultado = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 16,
        cartasCantadas: {1, 4, 13, 16},
        reglasActivas: [reglaEsquinas],
        tablasActivas: [tabla1],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {},
      );

      expect(resultado.huboGanadores, isTrue);
      expect(resultado.hallazgos.first.celdasGanadoras, [0, 3, 12, 15]);
    });

    test('detecta Siete clásico (0,1,2,3,7,11,15) y variante Siete diagonal', () {
      final reglaSiete = obtenerPreset('siete');
      final resultadoClasico = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 16,
        cartasCantadas: {1, 2, 3, 4, 8, 12, 16},
        reglasActivas: [reglaSiete],
        tablasActivas: [tabla1],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {},
      );
      expect(resultadoClasico.huboGanadores, isTrue);

      final reglaSieteDiag = reglaSiete.copyWith(
        id: 'regla_siete_diag',
        celdasBase: ReglasPresetCatalogo.celdasSieteDiagonal,
      );
      final resultadoDiag = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 13,
        cartasCantadas: {1, 2, 3, 4, 7, 10, 13},
        reglasActivas: [reglaSieteDiag],
        tablasActivas: [tabla1],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {},
      );
      expect(resultadoDiag.huboGanadores, isTrue);
      expect(resultadoDiag.hallazgos.first.celdasGanadoras, [0, 1, 2, 3, 6, 9, 12]);
    });

    test('detecta Chorro en fila, columna y ambas diagonales', () {
      final reglaChorro = obtenerPreset('chorro');
      final mascaras = PatronMatcher.generarMascarasValidas(reglaChorro);
      // 4 filas + 4 columnas + 2 diagonales = 10 combinaciones
      expect(mascaras.length, 10);

      // Fila 3 (celdas 8,9,10,11 -> cartas 9,10,11,12)
      final resFila = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 12,
        cartasCantadas: {9, 10, 11, 12},
        reglasActivas: [reglaChorro],
        tablasActivas: [tabla1],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {},
      );
      expect(resFila.huboGanadores, isTrue);
      expect(resFila.hallazgos.first.celdasGanadoras, [8, 9, 10, 11]);

      // Columna 2 (celdas 1,5,9,13 -> cartas 2,6,10,14)
      final resCol = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 14,
        cartasCantadas: {2, 6, 10, 14},
        reglasActivas: [reglaChorro],
        tablasActivas: [tabla1],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {},
      );
      expect(resCol.huboGanadores, isTrue);
      expect(resCol.hallazgos.first.celdasGanadoras, [1, 5, 9, 13]);

      // Diagonal secundaria (celdas 3,6,9,12 -> cartas 4,7,10,13)
      final resDiag = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 13,
        cartasCantadas: {4, 7, 10, 13},
        reglasActivas: [reglaChorro],
        tablasActivas: [tabla1],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {},
      );
      expect(resDiag.huboGanadores, isTrue);
      expect(resDiag.hallazgos.first.celdasGanadoras, [3, 6, 9, 12]);
    });

    test('detecta Lotería / Llena solo con las 16 casillas completas y marca finalizaPartida', () {
      final reglaLlena = obtenerPreset('loteria');

      // 15 de 16 cartas -> no gana
      final sinCompletar = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 15,
        cartasCantadas: List.generate(15, (i) => i + 1).toSet(),
        reglasActivas: [reglaLlena],
        tablasActivas: [tabla1],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {},
      );
      expect(sinCompletar.huboGanadores, isFalse);

      // 16 de 16 cartas -> gana y finaliza partida
      final completa = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 16,
        cartasCantadas: List.generate(16, (i) => i + 1).toSet(),
        reglasActivas: [reglaLlena],
        tablasActivas: [tabla1],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {},
      );
      expect(completa.huboGanadores, isTrue);
      expect(completa.finalizaPartida, isTrue);
    });

    test('detecta empates simultáneos entre dos socios en la misma carta', () {
      final reglaCentro = obtenerPreset('centro');
      // Tabla 2 modificada para compartir carta 11 en su celda 10 (centro)
      final tabla2Empate = tabla2.copyWith(
        casillas: [21, 22, 23, 24, 25, 6, 7, 28, 29, 10, 11, 32, 33, 34, 35, 36],
      );

      final resultado = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 11,
        cartasCantadas: {6, 7, 10, 11},
        reglasActivas: [reglaCentro],
        tablasActivas: [tabla1, tabla2Empate],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {},
      );

      expect(resultado.huboGanadores, isTrue);
      expect(resultado.hallazgos.length, 2);
      expect(resultado.hallazgosPorRegla[reglaCentro.id]?.length, 2);
    });

    test('previene doble cobro si la regla ya está en reglasYaGanadasIds', () {
      final reglaCentro = obtenerPreset('centro');
      final resultado = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 12,
        cartasCantadas: {6, 7, 10, 11, 12},
        reglasActivas: [reglaCentro],
        tablasActivas: [tabla1],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {reglaCentro.id},
      );

      expect(resultado.huboGanadores, isFalse);
      expect(resultado.hallazgos, isEmpty);
    });

    test('ignora tablas desactivadas en la sesión', () {
      final reglaCentro = obtenerPreset('centro');
      final tablaInactiva = tabla1.copyWith(activaEnSesion: false);

      final resultado = EvaluadorGanadoresEngine.evaluarCarta(
        cartaCorteNumero: 11,
        cartasCantadas: {6, 7, 10, 11},
        reglasActivas: [reglaCentro],
        tablasActivas: [tablaInactiva],
        sociosPorId: sociosPorId,
        reglasYaGanadasIds: {},
      );

      expect(resultado.huboGanadores, isFalse);
    });
  });
}
