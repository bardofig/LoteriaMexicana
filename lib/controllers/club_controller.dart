import 'package:flutter/foundation.dart';
import '../models/club_config_model.dart';
import '../models/regla_premio_model.dart';
import '../models/tabla_loteria_model.dart';
import '../services/database_helper.dart';

/// Controlador maestro para la configuración del Club, el catálogo de reglas
/// de premiación 4x4 y las tablas registradas por cada socio.
class ClubController extends ChangeNotifier {
  ClubConfigModel _club = ClubConfigModel.porDefecto();
  List<ReglaPremioModel> _reglas = [];
  List<TablaLoteriaModel> _tablas = [];
  bool _cargando = false;

  ClubConfigModel get club => _club;
  List<ReglaPremioModel> get reglas => List.unmodifiable(_reglas);
  List<ReglaPremioModel> get reglasActivas =>
      List.unmodifiable(_reglas.where((r) => r.activa).toList());
  List<TablaLoteriaModel> get tablas => List.unmodifiable(_tablas);
  List<TablaLoteriaModel> get tablasActivas =>
      List.unmodifiable(_tablas.where((t) => t.activaEnSesion).toList());
  bool get cargando => _cargando;

  Future<void> inicializar() async {
    _cargando = true;
    notifyListeners();

    final db = DatabaseHelper.instance;
    _club = await db.getClubConfig();
    _reglas = await db.getReglasPremio();
    _tablas = await db.getTablasLoteria();

    _cargando = false;
    notifyListeners();
  }

  Future<void> recargarTodo() async {
    final db = DatabaseHelper.instance;
    _club = await db.getClubConfig();
    _reglas = await db.getReglasPremio();
    _tablas = await db.getTablasLoteria();
    notifyListeners();
  }

  Future<void> guardarClub(ClubConfigModel nuevaConfig) async {
    final actualizada = nuevaConfig.copyWith(ultimaActualizacion: DateTime.now());
    await DatabaseHelper.instance.upsertClubConfig(actualizada);
    _club = actualizada;
    notifyListeners();
  }

  Future<void> guardarRegla(ReglaPremioModel regla) async {
    await DatabaseHelper.instance.upsertReglaPremio(regla);
    _reglas = await DatabaseHelper.instance.getReglasPremio();
    notifyListeners();
  }

  Future<void> toggleReglaActiva(ReglaPremioModel regla, bool activa) async {
    final actualizada = regla.copyWith(activa: activa);
    await guardarRegla(actualizada);
  }

  Future<void> reordenarReglas(int oldIndex, int newIndex) async {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final lista = List<ReglaPremioModel>.from(_reglas);
    final movida = lista.removeAt(oldIndex);
    lista.insert(newIndex, movida);
    await DatabaseHelper.instance.reordenarReglasPremio(lista);
    _reglas = await DatabaseHelper.instance.getReglasPremio();
    notifyListeners();
  }

  Future<void> eliminarRegla(String id) async {
    await DatabaseHelper.instance.deleteReglaPremio(id);
    _reglas = await DatabaseHelper.instance.getReglasPremio();
    notifyListeners();
  }

  Future<void> restaurarPresets() async {
    await DatabaseHelper.instance.restaurarPresetsReglas();
    _reglas = await DatabaseHelper.instance.getReglasPremio();
    notifyListeners();
  }

  Future<int> siguienteNumeroTabla() {
    return DatabaseHelper.instance.getSiguienteNumeroTabla();
  }

  Future<void> guardarTabla(TablaLoteriaModel tabla) async {
    await DatabaseHelper.instance.upsertTablaLoteria(tabla);
    _tablas = await DatabaseHelper.instance.getTablasLoteria();
    notifyListeners();
  }

  Future<void> toggleTablaActiva(TablaLoteriaModel tabla, bool activa) async {
    final actualizada = tabla.copyWith(activaEnSesion: activa);
    await guardarTabla(actualizada);
  }

  Future<void> eliminarTabla(String id) async {
    await DatabaseHelper.instance.deleteTablaLoteria(id);
    _tablas.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  Future<void> eliminarTablasDeSocio(String socioId) async {
    _tablas.removeWhere((t) => t.socioId == socioId);
    notifyListeners();
  }

  List<TablaLoteriaModel> tablasPorSocio(String socioId) {
    return _tablas.where((t) => t.socioId == socioId).toList();
  }

  List<TablaLoteriaModel> tablasActivasParaSocios(Set<String> sociosIds) {
    return _tablas
        .where((t) => t.activaEnSesion && sociosIds.contains(t.socioId))
        .toList();
  }
}
