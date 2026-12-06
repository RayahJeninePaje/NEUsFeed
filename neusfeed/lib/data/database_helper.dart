import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/announcement.dart';
import '../models/cics_program_category.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  static const String tableAnnouncements = 'tbl_cics_announcements';

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('neusfeed_cics.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return await openDatabase(
        fileName,
        version: 1,
        onCreate: _createDB,
      );
    }

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableAnnouncements (
        id TEXT PRIMARY KEY,
        referenceCode TEXT NOT NULL,
        status TEXT NOT NULL,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        department TEXT NOT NULL,
        announcementCategory TEXT NOT NULL,
        author TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        publishedAt TEXT,
        updatedAt TEXT,
        isUrgent INTEGER NOT NULL DEFAULT 0,
        isBookmarked INTEGER NOT NULL DEFAULT 0,
        isAcknowledged INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Map<String, dynamic> _toDbMap(Announcement item) {
    return {
      'id': item.id,
      'referenceCode': item.referenceCode,
      'status': item.status.name.toUpperCase(),
      'title': item.title,
      'content': item.content,
      'department': item.department,
      'announcementCategory': item.programCategory.code,
      'author': item.author,
      'createdAt': item.createdAt.toIso8601String(),
      'publishedAt': item.publishedAt?.toIso8601String(),
      'updatedAt': item.updatedAt?.toIso8601String(),
      'isUrgent': item.isUrgent ? 1 : 0,
      'isBookmarked': item.isBookmarked ? 1 : 0,
      'isAcknowledged': item.isAcknowledged ? 1 : 0,
    };
  }

  Announcement _fromDbMap(Map<String, dynamic> map) {
    final rawStatus = (map['status'] as String? ?? 'PUBLISHED').toLowerCase();
    return Announcement(
      id: map['id'] as String,
      referenceCode: map['referenceCode'] as String,
      status:
          rawStatus == 'draft' ? NoticeStatus.draft : NoticeStatus.published,
      title: map['title'] as String,
      content: map['content'] as String,
      department: map['department'] as String? ?? kCollegeDepartment,
      programCategory: CICSProgramCategory.values.firstWhere(
        (p) => p.code == map['announcementCategory'],
        orElse: () => CICSProgramCategory.allCics,
      ),
      author: map['author'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
      publishedAt: map['publishedAt'] != null
          ? DateTime.parse(map['publishedAt'] as String)
          : null,
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'] as String)
          : null,
      isUrgent: (map['isUrgent'] as int? ?? 0) == 1,
      isBookmarked: (map['isBookmarked'] as int? ?? 0) == 1,
      isAcknowledged: (map['isAcknowledged'] as int? ?? 0) == 1,
    );
  }

  Future<List<Announcement>> getAllAnnouncements() async {
    try {
      final db = await database;
      final rows = await db.query(
        tableAnnouncements,
        orderBy: 'createdAt DESC',
      );
      return rows.map(_fromDbMap).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> insertAnnouncement(Announcement item) async {
    try {
      final db = await database;
      await db.insert(
        tableAnnouncements,
        _toDbMap(item),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (_) {}
  }

  Future<void> updateAnnouncement(Announcement item) async {
    try {
      final db = await database;
      await db.update(
        tableAnnouncements,
        _toDbMap(item),
        where: 'id = ?',
        whereArgs: [item.id],
      );
    } catch (_) {}
  }

  Future<void> deleteAnnouncement(String id) async {
    try {
      final db = await database;
      await db.delete(
        tableAnnouncements,
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (_) {}
  }

  Future<void> clearAllAnnouncements() async {
    try {
      final db = await database;
      await db.delete(tableAnnouncements);
    } catch (_) {}
  }
}