import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../domain/models/card.dart';
import '../../domain/models/group.dart';


class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('zcard.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    final db = await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );

    // Initialize FTS table outside the onCreate transaction.
    // This prevents any "no such module: fts4" or similar module loading errors
    // from causing a rollback/abort of the main database creation transaction.
    await _initFts(db);

    return db;
  }

  Future<void> _createDB(Database db, int version) async {
    // 1. Cards Table (LoyaltyCardDbIds)
    await db.execute('''
      CREATE TABLE LoyaltyCardDbIds (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        store TEXT NOT NULL,
        note TEXT NOT NULL,
        valid_from INTEGER,
        expiry INTEGER,
        balance TEXT DEFAULT '0',
        balance_type TEXT,
        header_color INTEGER,
        card_id TEXT NOT NULL,
        barcode_id TEXT,
        barcode_type TEXT,
        star_status INTEGER DEFAULT 0,
        last_used INTEGER DEFAULT 0,
        zoom_level INTEGER DEFAULT 100,
        archive_status INTEGER DEFAULT 0,
        front_image_path TEXT,
        back_image_path TEXT
      )
    ''');

    // 2. Groups Table (LoyaltyCardDbGroups)
    await db.execute('''
      CREATE TABLE LoyaltyCardDbGroups (
        id TEXT PRIMARY KEY,
        `order` INTEGER DEFAULT 0
      )
    ''');

    // 3. Card-Group Relation Table (LoyaltyCardDbIdsGroups)
    await db.execute('''
      CREATE TABLE LoyaltyCardDbIdsGroups (
        cardID INTEGER,
        groupID TEXT,
        PRIMARY KEY (cardID, groupID),
        FOREIGN KEY (cardID) REFERENCES LoyaltyCardDbIds (id) ON DELETE CASCADE,
        FOREIGN KEY (groupID) REFERENCES LoyaltyCardDbGroups (id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _initFts(Database db) async {
    if (kIsWeb) {
      // FTS4 is not supported in the standard web sqlite3 WASM binary.
      // Bypass cleanly on web to avoid log clutter.
      return;
    }
    try {
      await db.execute('''
        CREATE VIRTUAL TABLE IF NOT EXISTS LoyaltyCardDbFTS USING fts4(
          content="LoyaltyCardDbIds",
          store,
          note
        )
      ''');

      // Trigger to keep FTS index updated when a card is inserted
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS loyalty_card_fts_before_insert BEFORE INSERT ON LoyaltyCardDbIds BEGIN
          DELETE FROM LoyaltyCardDbFTS WHERE docid = new.rowid;
        END
      ''');

      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS loyalty_card_fts_after_insert AFTER INSERT ON LoyaltyCardDbIds BEGIN
          INSERT INTO LoyaltyCardDbFTS(docid, store, note) VALUES(new.id, new.store, new.note);
        END
      ''');

      // Trigger to keep FTS index updated when a card is updated
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS loyalty_card_fts_before_update BEFORE UPDATE ON LoyaltyCardDbIds BEGIN
          DELETE FROM LoyaltyCardDbFTS WHERE docid = old.id;
        END
      ''');

      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS loyalty_card_fts_after_update AFTER UPDATE ON LoyaltyCardDbIds BEGIN
          INSERT INTO LoyaltyCardDbFTS(docid, store, note) VALUES(new.id, new.store, new.note);
        END
      ''');

      // Trigger to keep FTS index updated when a card is deleted
      await db.execute('''
        CREATE TRIGGER IF NOT EXISTS loyalty_card_fts_before_delete BEFORE DELETE ON LoyaltyCardDbIds BEGIN
          DELETE FROM LoyaltyCardDbFTS WHERE docid = old.id;
        END
      ''');
    } catch (e) {
      debugPrint('FTS4 is not supported on this platform. Fallback to LIKE search enabled. Error: $e');
    }
  }

  // --- LoyaltyCard CRUD Operations ---

  Future<int> insertCard(LoyaltyCard card) async {
    final db = await instance.database;
    return await db.insert('LoyaltyCardDbIds', card.toMap());
  }

  Future<LoyaltyCard?> getCard(int id) async {
    final db = await instance.database;
    final maps = await db.query(
      'LoyaltyCardDbIds',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return LoyaltyCard.fromMap(maps.first);
    }
    return null;
  }

  Future<List<LoyaltyCard>> getAllCards({bool includeArchived = false}) async {
    final db = await instance.database;
    final whereClause = includeArchived ? null : 'archive_status = 0';
    final maps = await db.query(
      'LoyaltyCardDbIds',
      columns: ['id', 'store', 'header_color', 'card_id', 'barcode_type', 'star_status', 'balance', 'balance_type', 'last_used', 'expiry', 'archive_status'],
      where: whereClause,
      orderBy: 'star_status DESC, last_used DESC, store ASC',
    );
    return maps.map((map) => LoyaltyCard.fromMap(map)).toList();
  }

  Future<int> updateCard(LoyaltyCard card) async {
    final db = await instance.database;
    return await db.update(
      'LoyaltyCardDbIds',
      card.toMap(),
      where: 'id = ?',
      whereArgs: [card.id],
    );
  }

  Future<int> deleteCard(int id) async {
    final db = await instance.database;
    return await db.delete(
      'LoyaltyCardDbIds',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateCardField(int id, Map<String, dynamic> fields) async {
    final db = await instance.database;
    await db.update('LoyaltyCardDbIds', fields, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteCards(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await instance.database;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.delete('LoyaltyCardDbIds', where: 'id IN ($placeholders)', whereArgs: ids);
  }

  Future<void> archiveCards(List<int> ids, bool archived) async {
    if (ids.isEmpty) return;
    final db = await instance.database;
    final placeholders = List.filled(ids.length, '?').join(',');
    await db.update(
      'LoyaltyCardDbIds',
      {'archive_status': archived ? 1 : 0},
      where: 'id IN ($placeholders)',
      whereArgs: ids,
    );
  }

  // --- LoyaltyGroup CRUD Operations ---

  Future<String> insertGroup(LoyaltyGroup group) async {
    final db = await instance.database;
    await db.insert('LoyaltyCardDbGroups', group.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    return group.id;
  }

  Future<List<LoyaltyGroup>> getAllGroups() async {
    final db = await instance.database;
    final maps = await db.query('LoyaltyCardDbGroups', orderBy: '`order` ASC');
    return maps.map((map) => LoyaltyGroup.fromMap(map)).toList();
  }

  Future<int> deleteGroup(String id) async {
    final db = await instance.database;
    // SQLite foreign keys will cascade delete relations if configured,
    // otherwise we also clean up relations manually:
    await db.delete(
      'LoyaltyCardDbIdsGroups',
      where: 'groupID = ?',
      whereArgs: [id],
    );
    return await db.delete(
      'LoyaltyCardDbGroups',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateGroupOrder(String id, int order) async {
    final db = await instance.database;
    return await db.update(
      'LoyaltyCardDbGroups',
      {'order': order},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> reorderGroups(List<LoyaltyGroup> groups) async {
    if (groups.isEmpty) return;
    final db = await instance.database;
    await db.transaction((txn) async {
      for (int i = 0; i < groups.length; i++) {
        await txn.update(
          'LoyaltyCardDbGroups',
          {'order': i},
          where: 'id = ?',
          whereArgs: [groups[i].id],
        );
      }
    });
  }

  // --- Card-Group Relationships ---

  Future<void> addCardToGroup(int cardId, String groupId) async {
    final db = await instance.database;
    await db.insert(
      'LoyaltyCardDbIdsGroups',
      {'cardID': cardId, 'groupID': groupId},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> removeCardFromGroup(int cardId, String groupId) async {
    final db = await instance.database;
    await db.delete(
      'LoyaltyCardDbIdsGroups',
      where: 'cardID = ? AND groupID = ?',
      whereArgs: [cardId, groupId],
    );
  }

  Future<void> setCardGroups(int cardId, List<String> groupIds) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.delete(
        'LoyaltyCardDbIdsGroups',
        where: 'cardID = ?',
        whereArgs: [cardId],
      );
      for (final groupId in groupIds) {
        await txn.insert(
          'LoyaltyCardDbIdsGroups',
          {'cardID': cardId, 'groupID': groupId},
        );
      }
    });
  }

  Future<List<String>> getCardGroupIds(int cardId) async {
    final db = await instance.database;
    final maps = await db.query(
      'LoyaltyCardDbIdsGroups',
      columns: ['groupID'],
      where: 'cardID = ?',
      whereArgs: [cardId],
    );
    return maps.map((map) => map['groupID'] as String).toList();
  }

  Future<List<LoyaltyCard>> getCardsInGroup(String groupId, {bool includeArchived = false}) async {
    final db = await instance.database;
    final maps = await db.rawQuery('''
      SELECT c.id, c.store, c.header_color, c.card_id, c.barcode_type, c.star_status, c.balance, c.balance_type, c.last_used, c.expiry, c.archive_status FROM LoyaltyCardDbIds c
      INNER JOIN LoyaltyCardDbIdsGroups cg ON c.id = cg.cardID
      WHERE cg.groupID = ? ${includeArchived ? '' : 'AND c.archive_status = 0'}
      ORDER BY c.star_status DESC, c.last_used DESC, c.store ASC
    ''', [groupId]);
    return maps.map((map) => LoyaltyCard.fromMap(map)).toList();
  }

  // --- Full Text Search (FTS) ---

  Future<List<LoyaltyCard>> searchCards(String query, {bool includeArchived = false}) async {
    final db = await instance.database;
    if (query.trim().isEmpty) {
      return getAllCards(includeArchived: includeArchived);
    }

    bool useFts = false;
    try {
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='LoyaltyCardDbFTS'"
      );
      useFts = tables.isNotEmpty;
    } catch (_) {}

    if (useFts) {
      try {
        final maps = await db.rawQuery('''
          SELECT c.id, c.store, c.header_color, c.card_id, c.barcode_type, c.star_status, c.balance, c.balance_type, c.last_used, c.expiry, c.archive_status FROM LoyaltyCardDbIds c
          INNER JOIN LoyaltyCardDbFTS fts ON c.id = fts.docid
          WHERE LoyaltyCardDbFTS MATCH ? ${includeArchived ? '' : 'AND c.archive_status = 0'}
          ORDER BY c.star_status DESC, c.last_used DESC, c.store ASC
        ''', ['$query*']);
        return maps.map((map) => LoyaltyCard.fromMap(map)).toList();
      } catch (e) {
        debugPrint('FTS search failed, falling back to LIKE. Error: $e');
      }
    }

    // Fallback simple search if FTS is not supported or query syntax fails
    return await db.rawQuery('''
      SELECT id, store, header_color, card_id, barcode_type, star_status, balance, balance_type, last_used, expiry, archive_status FROM LoyaltyCardDbIds 
      WHERE (store LIKE ? OR note LIKE ?) ${includeArchived ? '' : 'AND archive_status = 0'}
      ORDER BY star_status DESC, last_used DESC, store ASC
    ''', ['%$query%', '%$query%']).then((rows) => rows.map((r) => LoyaltyCard.fromMap(r)).toList());
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
    }
  }
}
