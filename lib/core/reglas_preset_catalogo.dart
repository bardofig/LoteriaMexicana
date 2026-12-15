import '../models/regla_premio_model.dart';

/// Catálogo oficial de figuras y presets configurables sobre la tabla 4x4 (índices 0..15).
class ReglasPresetCatalogo {
  static const List<int> celdasCentro = [5, 6, 9, 10];
  static const List<int> celdasEsquinas = [0, 3, 12, 15];
  static const List<int> celdasChorroHorizontal = [0, 1, 2, 3];
  static const List<int> celdasSieteClasico = [0, 1, 2, 3, 7, 11, 15];
  static const List<int> celdasSieteDiagonal = [0, 1, 2, 3, 6, 9, 12];
  static const List<int> celdasCruzX = [0, 3, 5, 6, 9, 10, 12, 15];
  static const List<int> celdasCruzMas = [1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 13, 14];
  static const List<int> celdasMarco = [0, 1, 2, 3, 4, 7, 8, 11, 12, 13, 14, 15];
  static final List<int> celdasLlena = List<int>.generate(16, (i) => i);

  static List<ReglaPremioModel> presetsIniciales() {
    return [
      const ReglaPremioModel(
        id: 'regla_centro',
        codigo: 'centro',
        nombre: 'Centro',
        fraseCanto: '¡Centro!',
        activa: true,
        ordenPrioridad: 1,
        celdasBase: celdasCentro,
        permiteRotaciones: false,
        permiteTraslaciones: false,
        incluirDiagonales: false,
        finalizaPartida: false,
        esPreset: true,
        colorHex: '#006847',
      ),
      const ReglaPremioModel(
        id: 'regla_cuatro_esquinas',
        codigo: 'cuatro_esquinas',
        nombre: 'Cuatro Esquinas',
        fraseCanto: '¡Cuatro Esquinas!',
        activa: true,
        ordenPrioridad: 2,
        celdasBase: celdasEsquinas,
        permiteRotaciones: false,
        permiteTraslaciones: false,
        incluirDiagonales: false,
        finalizaPartida: false,
        esPreset: true,
        colorHex: '#0D47A1',
      ),
      const ReglaPremioModel(
        id: 'regla_chorro',
        codigo: 'chorro',
        nombre: 'Chorro',
        fraseCanto: '¡Chorro!',
        activa: true,
        ordenPrioridad: 3,
        celdasBase: celdasChorroHorizontal,
        permiteRotaciones: true,
        permiteTraslaciones: true,
        incluirDiagonales: true,
        finalizaPartida: false,
        esPreset: true,
        colorHex: '#00838F',
      ),
      const ReglaPremioModel(
        id: 'regla_siete',
        codigo: 'siete',
        nombre: 'Siete',
        fraseCanto: '¡Siete!',
        activa: true,
        ordenPrioridad: 4,
        celdasBase: celdasSieteClasico,
        permiteRotaciones: false,
        permiteTraslaciones: false,
        incluirDiagonales: false,
        finalizaPartida: false,
        esPreset: true,
        colorHex: '#EF6C00',
      ),
      const ReglaPremioModel(
        id: 'regla_cruz',
        codigo: 'cruz',
        nombre: 'Cruz',
        fraseCanto: '¡Cruz!',
        activa: false,
        ordenPrioridad: 5,
        celdasBase: celdasCruzX,
        permiteRotaciones: false,
        permiteTraslaciones: false,
        incluirDiagonales: false,
        finalizaPartida: false,
        esPreset: true,
        colorHex: '#6A1B9A',
      ),
      const ReglaPremioModel(
        id: 'regla_marco',
        codigo: 'marco',
        nombre: 'Marco / Orilla',
        fraseCanto: '¡Marco!',
        activa: false,
        ordenPrioridad: 6,
        celdasBase: celdasMarco,
        permiteRotaciones: false,
        permiteTraslaciones: false,
        incluirDiagonales: false,
        finalizaPartida: false,
        esPreset: true,
        colorHex: '#AD1457',
      ),
      ReglaPremioModel(
        id: 'regla_loteria',
        codigo: 'loteria',
        nombre: 'Lotería / Llena',
        fraseCanto: '¡Lotería!',
        activa: true,
        ordenPrioridad: 7,
        celdasBase: celdasLlena,
        permiteRotaciones: false,
        permiteTraslaciones: false,
        incluirDiagonales: false,
        finalizaPartida: true,
        esPreset: true,
        colorHex: '#E4007C',
      ),
    ];
  }
}
