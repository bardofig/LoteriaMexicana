import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/jugador_model.dart';
import '../models/jornada_model.dart';
import '../models/partida_model.dart';
import '../models/premio_ganador_model.dart';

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
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // 1. Tabla Jugadores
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

    // 2. Tabla Jornadas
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
        FOREIGN KEY (partidaId) REFERENCES partidas (id) ON DELETE CASCADE,
        FOREIGN KEY (jornadaId) REFERENCES jornadas (id) ON DELETE CASCADE
      )
    ''');

    // Índices para optimizar consultas de reportes
    await db.execute('CREATE INDEX idx_partidas_jornada ON partidas(jornadaId)');
    await db.execute('CREATE INDEX idx_premios_partida ON premios_ganadores(partidaId)');
    await db.execute('CREATE INDEX idx_premios_jornada ON premios_ganadores(jornadaId)');
    await db.execute('CREATE INDEX idx_premios_jugador ON premios_ganadores(jugadorId)');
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

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
    }
  }
}
