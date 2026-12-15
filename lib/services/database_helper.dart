import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../core/reglas_preset_catalogo.dart';
import '../models/club_config_model.dart';
import '../models/jugador_model.dart';
import '../models/jornada_model.dart';
import '../models/partida_model.dart';
import '../models/premio_ganador_model.dart';
import '../models/regla_premio_model.dart';
import '../models/tabla_loteria_model.dart';

/// Gestor de base de datos SQLite local para Lotería Mexicana.
/// Toda lectura y escritura se fundamenta estrictamente en los modelos de datos autorizados.
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('loteria_mexicana.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // 1. Tabla Jugadores / Socios
    await db.execute('''
      CREATE TABLE jugadores (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL,
        alias TEXT,
        telefono TEXT,
        fechaRegistro TEXT NOT NULL,
        activo INTEGER NOT NULL
      )
    ''');

    // 2. Tabla Jornadas / Sesiones
    await db.execute('''
      CREATE TABLE jornadas (
        id TEXT PRIMARY KEY,
        titulo TEXT NOT NULL,
        fechaInicio TEXT NOT NULL,
        fechaFin TEXT,
        estado TEXT NOT NULL,
        jugadoresIds TEXT NOT NULL,
        notas TEXT
      )
    ''');

    // 3. Tabla Partidas
    await db.execute('''
      CREATE TABLE partidas (
        id TEXT PRIMARY KEY,
        jornadaId TEXT NOT NULL,
        numeroPartida INTEGER NOT NULL,
        fechaInicio TEXT NOT NULL,
        fechaFin TEXT,
        velocidadSegundos REAL NOT NULL,
        estado TEXT NOT NULL,
        cartasBarajadas TEXT NOT NULL,
        cartasCantadas TEXT NOT NULL,
        cartaActualIndex INTEGER NOT NULL,
        FOREIGN KEY (jornadaId) REFERENCES jornadas (id) ON DELETE CASCADE
      )
    ''');

    // 4. Tabla Premios Ganadores
    await db.execute('''
      CREATE TABLE premios_ganadores (
        id TEXT PRIMARY KEY,
        partidaId TEXT NOT NULL,
        jornadaId TEXT NOT NULL,
        tipoPremio TEXT NOT NULL,
        jugadorId TEXT NOT NULL,
        nombreJugador TEXT NOT NULL,
        cartaCorteNumero INTEGER NOT NULL,
        cartaCorteNombre TEXT NOT NULL,
        fechaHora TEXT NOT NULL,
        montoPremio REAL,
        reglaPremioId TEXT,
        nombrePremioMostrado TEXT,
        tablaId TEXT,
        numeroTabla INTEGER,
        casillasGanadoras TEXT,
        FOREIGN KEY (partidaId) REFERENCES partidas (id) ON DELETE CASCADE,
        FOREIGN KEY (jornadaId) REFERENCES jornadas (id) ON DELETE CASCADE
      )
    ''');

    await _crearTablasClubYReglas(db);

    // Índices para optimizar consultas de reportes
    await db.execute('CREATE INDEX idx_partidas_jornada ON partidas(jornadaId)');
    await db.execute('CREATE INDEX idx_premios_partida ON premios_ganadores(partidaId)');
    await db.execute('CREATE INDEX idx_premios_jornada ON premios_ganadores(jornadaId)');
    await db.execute('CREATE INDEX idx_premios_jugador ON premios_ganadores(jugadorId)');

    await _sembrarDatosInicialesClub(db);
  }

  Future<void> _crearTablasClubYReglas(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS club_config (
        id TEXT PRIMARY KEY,
        nombre TEXT NOT NULL,
        ubicacion TEXT NOT NULL,
        logoPath TEXT,
        velocidadDefaultSegundos REAL NOT NULL,
        incluirCoplaDefault INTEGER NOT NULL,
        autoReanudarSegundos INTEGER,
        ultimaActualizacion TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS reglas_premio (
        id TEXT PRIMARY KEY,
        codigo TEXT NOT NULL,
        nombre TEXT NOT NULL,
        fraseCanto TEXT NOT NULL,
        activa INTEGER NOT NULL,
        ordenPrioridad INTEGER NOT NULL,
        montoSugerido REAL,
        celdasBase TEXT NOT NULL,
        permiteRotaciones INTEGER NOT NULL,
        permiteTraslaciones INTEGER NOT NULL,
        incluirDiagonales INTEGER NOT NULL,
        finalizaPartida INTEGER NOT NULL,
        esPreset INTEGER NOT NULL,
        colorHex TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS tablas_loteria (
        id TEXT PRIMARY KEY,
        socioId TEXT NOT NULL,
        numeroTabla INTEGER NOT NULL,
        alias TEXT,
        casillas TEXT NOT NULL,
        activaEnSesion INTEGER NOT NULL,
        fotoReferenciaPath TEXT,
        fechaRegistro TEXT NOT NULL,
        FOREIGN KEY (socioId) REFERENCES jugadores (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('CREATE INDEX IF NOT EXISTS idx_tablas_socio ON tablas_loteria(socioId)');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _crearTablasClubYReglas(db);

      final cols = await db.rawQuery('PRAGMA table_info(premios_ganadores)');
      final existentes = cols.map((c) => c['name'] as String).toSet();
      const nuevasCols = {
        'reglaPremioId': 'TEXT',
        'nombrePremioMostrado': 'TEXT',
        'tablaId': 'TEXT',
        'numeroTabla': 'INTEGER',
        'casillasGanadoras': 'TEXT',
      };
      for (final entry in nuevasCols.entries) {
        if (!existentes.contains(entry.key)) {
          await db.execute('ALTER TABLE premios_ganadores ADD COLUMN ${entry.key} ${entry.value}');
        }
      }

      await _sembrarDatosInicialesClub(db);
    }
  }

  Future<void> _sembrarDatosInicialesClub(Database db) async {
    final clubes = await db.query('club_config', limit: 1);
    if (clubes.isEmpty) {
      await db.insert(
        'club_config',
        ClubConfigModel.porDefecto().toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    final reglas = await db.query('reglas_premio', limit: 1);
    if (reglas.isEmpty) {
      for (final regla in ReglasPresetCatalogo.presetsIniciales()) {
        await db.insert(
          'reglas_premio',
          regla.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }
  }

  // ==========================================
  // OPERACIONES PARA JUGADORES
  // ==========================================
  Future<int> insertJugador(JugadorModel jugador) async {
    final db = await database;
    return await db.insert(
      'jugadores',
      jugador.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<JugadorModel>> getJugadores({bool soloActivos = false}) async {
    final db = await database;
    final where = soloActivos ? 'activo = 1' : null;
    final result = await db.query('jugadores', where: where, orderBy: 'nombre ASC');
    return result.map((e) => JugadorModel.fromMap(e)).toList();
  }

  Future<JugadorModel?> getJugadorPorId(String id) async {
    final db = await database;
    final result = await db.query('jugadores', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return JugadorModel.fromMap(result.first);
    }
    return null;
  }

  Future<int> updateJugador(JugadorModel jugador) async {
    final db = await database;
    return await db.update(
      'jugadores',
      jugador.toMap(),
      where: 'id = ?',
      whereArgs: [jugador.id],
    );
  }

  Future<int> deleteJugador(String id) async {
    final db = await database;
    await db.delete(
      'tablas_loteria',
      where: 'socioId = ?',
      whereArgs: [id],
    );
    return await db.delete(
      'jugadores',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // OPERACIONES PARA JORNADAS
  // ==========================================
  Future<int> insertJornada(JornadaModel jornada) async {
    final db = await database;
    return await db.insert(
      'jornadas',
      jornada.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<JornadaModel>> getJornadas() async {
    final db = await database;
    final result = await db.query('jornadas', orderBy: 'fechaInicio DESC');
    return result.map((e) => JornadaModel.fromMap(e)).toList();
  }

  Future<JornadaModel?> getJornadaPorId(String id) async {
    final db = await database;
    final result = await db.query('jornadas', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return JornadaModel.fromMap(result.first);
    }
    return null;
  }

  Future<JornadaModel?> getJornadaActiva() async {
    final db = await database;
    final result = await db.query(
      'jornadas',
      where: 'estado = ? OR estado = ?',
      whereArgs: ['activa', 'pausada'],
      orderBy: 'fechaInicio DESC',
      limit: 1,
    );
    if (result.isNotEmpty) {
      return JornadaModel.fromMap(result.first);
    }
    return null;
  }

  Future<int> updateJornada(JornadaModel jornada) async {
    final db = await database;
    return await db.update(
      'jornadas',
      jornada.toMap(),
      where: 'id = ?',
      whereArgs: [jornada.id],
    );
  }

  Future<int> deleteJornada(String jornadaId) async {
    final db = await database;
    // Eliminación en cascada: premios asociados a la jornada
    await db.delete('premios_ganadores', where: 'jornadaId = ?', whereArgs: [jornadaId]);
    // Eliminación en cascada: partidas asociadas a la jornada
    await db.delete('partidas', where: 'jornadaId = ?', whereArgs: [jornadaId]);
    // Eliminar la jornada
    return await db.delete('jornadas', where: 'id = ?', whereArgs: [jornadaId]);
  }

  // ==========================================
  // OPERACIONES PARA PARTIDAS
  // ==========================================
  Future<int> insertPartida(PartidaModel partida) async {
    final db = await database;
    return await db.insert(
      'partidas',
      partida.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<PartidaModel>> getPartidasPorJornada(String jornadaId) async {
    final db = await database;
    final result = await db.query(
      'partidas',
      where: 'jornadaId = ?',
      whereArgs: [jornadaId],
      orderBy: 'numeroPartida ASC',
    );
    return result.map((e) => PartidaModel.fromMap(e)).toList();
  }

  Future<PartidaModel?> getPartidaPorId(String id) async {
    final db = await database;
    final result = await db.query('partidas', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return PartidaModel.fromMap(result.first);
    }
    return null;
  }

  Future<int> updatePartida(PartidaModel partida) async {
    final db = await database;
    return await db.update(
      'partidas',
      partida.toMap(),
      where: 'id = ?',
      whereArgs: [partida.id],
    );
  }

  Future<int> deletePartida(String partidaId) async {
    final db = await database;
    // Eliminación en cascada: premios asociados a la partida
    await db.delete('premios_ganadores', where: 'partidaId = ?', whereArgs: [partidaId]);
    // Eliminar la partida
    return await db.delete('partidas', where: 'id = ?', whereArgs: [partidaId]);
  }

  /// Limpia y elimina todo el historial de la base de datos
  Future<void> eliminarTodoCompleto({bool conservarJugadores = false}) async {
    final db = await database;
    await db.delete('premios_ganadores');
    await db.delete('partidas');
    await db.delete('jornadas');
    if (!conservarJugadores) {
      await db.delete('jugadores');
    }
  }

  // ==========================================
  // OPERACIONES PARA PREMIOS GANADORES
  // ==========================================
  Future<int> insertPremioGanador(PremioGanadorModel premio) async {
    final db = await database;
    return await db.insert(
      'premios_ganadores',
      premio.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<PremioGanadorModel>> getPremiosPorPartida(String partidaId) async {
    final db = await database;
    final result = await db.query(
      'premios_ganadores',
      where: 'partidaId = ?',
      whereArgs: [partidaId],
      orderBy: 'fechaHora ASC',
    );
    return result.map((e) => PremioGanadorModel.fromMap(e)).toList();
  }

  Future<List<PremioGanadorModel>> getPremiosPorJornada(String jornadaId) async {
    final db = await database;
    final result = await db.query(
      'premios_ganadores',
      where: 'jornadaId = ?',
      whereArgs: [jornadaId],
      orderBy: 'fechaHora ASC',
    );
    return result.map((e) => PremioGanadorModel.fromMap(e)).toList();
  }

  Future<int> updatePremioGanador(PremioGanadorModel premio) async {
    final db = await database;
    return await db.update(
      'premios_ganadores',
      premio.toMap(),
      where: 'id = ?',
      whereArgs: [premio.id],
    );
  }

  Future<int> deletePremioGanador(String id) async {
    final db = await database;
    return await db.delete('premios_ganadores', where: 'id = ?', whereArgs: [id]);
  }

  // ==========================================
  // OPERACIONES PARA CLUB CONFIG
  // ==========================================
  Future<ClubConfigModel> getClubConfig() async {
    final db = await database;
    final result = await db.query('club_config', limit: 1);
    if (result.isNotEmpty) {
      return ClubConfigModel.fromMap(result.first);
    }
    final defecto = ClubConfigModel.porDefecto();
    await upsertClubConfig(defecto);
    return defecto;
  }

  Future<int> upsertClubConfig(ClubConfigModel config) async {
    final db = await database;
    return await db.insert(
      'club_config',
      config.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ==========================================
  // OPERACIONES PARA REGLAS DE PREMIO (PATRONES 4x4)
  // ==========================================
  Future<List<ReglaPremioModel>> getReglasPremio({bool soloActivas = false}) async {
    final db = await database;
    final where = soloActivas ? 'activa = 1' : null;
    final result = await db.query(
      'reglas_premio',
      where: where,
      orderBy: 'ordenPrioridad ASC',
    );
    return result.map((e) => ReglaPremioModel.fromMap(e)).toList();
  }

  Future<int> upsertReglaPremio(ReglaPremioModel regla) async {
    final db = await database;
    return await db.insert(
      'reglas_premio',
      regla.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> reordenarReglasPremio(List<ReglaPremioModel> reglasOrdenadas) async {
    final db = await database;
    final batch = db.batch();
    for (int i = 0; i < reglasOrdenadas.length; i++) {
      final actualizada = reglasOrdenadas[i].copyWith(ordenPrioridad: i + 1);
      batch.insert(
        'reglas_premio',
        actualizada.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<int> deleteReglaPremio(String id) async {
    final db = await database;
    return await db.delete('reglas_premio', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> restaurarPresetsReglas() async {
    final db = await database;
    await db.delete('reglas_premio');
    for (final regla in ReglasPresetCatalogo.presetsIniciales()) {
      await db.insert(
        'reglas_premio',
        regla.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  // ==========================================
  // OPERACIONES PARA TABLAS DE LOTERÍA 4x4
  // ==========================================
  Future<List<TablaLoteriaModel>> getTablasLoteria({
    String? socioId,
    bool soloActivas = false,
  }) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <Object?>[];

    if (socioId != null) {
      whereParts.add('socioId = ?');
      args.add(socioId);
    }
    if (soloActivas) {
      whereParts.add('activaEnSesion = 1');
    }

    final result = await db.query(
      'tablas_loteria',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'numeroTabla ASC, fechaRegistro ASC',
    );
    return result.map((e) => TablaLoteriaModel.fromMap(e)).toList();
  }

  Future<int> getSiguienteNumeroTabla() async {
    final db = await database;
    final result = await db.rawQuery('SELECT MAX(numeroTabla) AS maxNum FROM tablas_loteria');
    final maxNum = result.isNotEmpty ? (result.first['maxNum'] as int? ?? 0) : 0;
    return maxNum + 1;
  }

  Future<int> upsertTablaLoteria(TablaLoteriaModel tabla) async {
    final db = await database;
    return await db.insert(
      'tablas_loteria',
      tabla.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> deleteTablaLoteria(String id) async {
    final db = await database;
    return await db.delete('tablas_loteria', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
    }
  }
}
