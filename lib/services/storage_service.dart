import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/collection.dart';
import '../models/bookmark.dart';
import '../models/reminder.dart';

class StorageService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'bookmark_notes.db');
    return openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE collections (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon TEXT NOT NULL DEFAULT 'bookmark',
        coverImage TEXT,
        createdAt TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE bookmarks (
        id TEXT PRIMARY KEY,
        collectionId TEXT NOT NULL,
        type TEXT NOT NULL,
        title TEXT NOT NULL,
        url TEXT,
        notes TEXT,
        imageUrl TEXT,
        faviconUrl TEXT,
        localImagePath TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (collectionId) REFERENCES collections(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE reminders (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        notes TEXT,
        scheduledAt TEXT NOT NULL,
        isCompleted INTEGER NOT NULL DEFAULT 0,
        isActive INTEGER NOT NULL DEFAULT 1,
        repeatType TEXT NOT NULL DEFAULT 'none',
        repeatDays TEXT
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE collections ADD COLUMN coverImage TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE bookmarks ADD COLUMN localImagePath TEXT');
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE reminders (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          notes TEXT,
          scheduledAt TEXT NOT NULL,
          isCompleted INTEGER NOT NULL DEFAULT 0
        )
      ''');
    }
    if (oldVersion < 5) {
      await db.execute('ALTER TABLE reminders ADD COLUMN isActive INTEGER NOT NULL DEFAULT 1');
      await db.execute("ALTER TABLE reminders ADD COLUMN repeatType TEXT NOT NULL DEFAULT 'none'");
      await db.execute('ALTER TABLE reminders ADD COLUMN repeatDays TEXT');
    }
  }

  Future<void> saveCollections(List<Collection> collections) async {
    final db = await database;
    final batch = db.batch();
    batch.delete('collections');
    for (final c in collections) {
      batch.insert('collections', c.toJson());
    }
    await batch.commit(noResult: true);
  }

  Future<List<Collection>> loadCollections() async {
    final db = await database;
    final rows = await db.query('collections', orderBy: 'createdAt DESC');
    return rows.map((e) => Collection.fromJson(e)).toList();
  }

  Future<void> saveBookmarks(List<Bookmark> bookmarks) async {
    final db = await database;
    final batch = db.batch();
    batch.delete('bookmarks');
    for (final b in bookmarks) {
      batch.insert('bookmarks', b.toJson());
    }
    await batch.commit(noResult: true);
  }

  Future<List<Bookmark>> loadBookmarks() async {
    final db = await database;
    final rows = await db.query('bookmarks', orderBy: 'createdAt DESC');
    return rows.map((e) => Bookmark.fromJson(e)).toList();
  }

  Future<void> updateBookmark(Bookmark bookmark) async {
    final db = await database;
    await db.update('bookmarks', bookmark.toJson(), where: 'id = ?', whereArgs: [bookmark.id]);
  }

  Future<void> deleteBookmarkById(String id) async {
    final db = await database;
    await db.delete('bookmarks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> saveReminder(Reminder reminder) async {
    final db = await database;
    await db.insert('reminders', reminder.toJson(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Reminder>> loadReminders() async {
    final db = await database;
    final rows = await db.query('reminders', orderBy: 'scheduledAt DESC');
    return rows.map((e) => Reminder.fromJson(e)).toList();
  }

  Future<void> updateReminder(Reminder reminder) async {
    final db = await database;
    await db.update('reminders', reminder.toJson(), where: 'id = ?', whereArgs: [reminder.id]);
  }

  Future<void> deleteReminder(String id) async {
    final db = await database;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }
}
