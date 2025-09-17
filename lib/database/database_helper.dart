// นำเข้า library สำหรับใช้งาน asynchronous programming
import 'dart:async';

// นำเข้า package sqflite สำหรับ SQLite database
import 'package:sqflite/sqflite.dart';

// นำเข้า package path สำหรับจัดการ path ของไฟล์ database
import 'package:path/path.dart';

// สร้าง class สำหรับจัดการ database
class DatabaseHelper {
  // สร้าง instance แบบ singleton เพื่อให้มี database instance แค่ตัวเดียว
  static final DatabaseHelper _instance = DatabaseHelper._internal();

  // factory constructor ให้เรียก DatabaseHelper() ได้ instance เดียวกันทุกครั้ง
  factory DatabaseHelper() => _instance;

  // constructor internal สำหรับ singleton pattern
  DatabaseHelper._internal();

  // ตัวแปรเก็บ Database instance ที่เปิดแล้ว
  static Database? _database;

  // getter สำหรับเข้าถึง Database
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  // ฟังก์ชันสร้างหรือเปิด database
  Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'books.db');

    // เปลี่ยน version เป็น 2 เพราะเราจะเพิ่มคอลัมน์ใหม่
    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // ฟังก์ชันสร้าง table เมื่อ database ถูกสร้างครั้งแรก
  FutureOr<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE books (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        author TEXT,
        category TEXT,
        publishedYear INTEGER,
        description TEXT,
        isBorrowed INTEGER,
        borrowDate TEXT,
        dueDate TEXT
      )
    ''');
  }

  // ฟังก์ชันอัปเกรด database version
  FutureOr<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // เพิ่มคอลัมน์ใหม่ ถ้า database เก่ามี version 1
      await db.execute('ALTER TABLE books ADD COLUMN category TEXT');
      await db.execute('ALTER TABLE books ADD COLUMN publishedYear INTEGER');
      await db.execute('ALTER TABLE books ADD COLUMN description TEXT');
      await db.execute('ALTER TABLE books ADD COLUMN borrowerName TEXT');
      await db.execute('ALTER TABLE books ADD COLUMN borrowDate TEXT');
      await db.execute('ALTER TABLE books ADD COLUMN dueDate TEXT');
    }
  }

  // ฟังก์ชันเพิ่มหนังสือ
  Future<int> insertBook(Map<String, dynamic> row) async {
    Database db = await database;
    return await db.insert('books', row);
  }

  // ฟังก์ชันดึงข้อมูลหนังสือทั้งหมด
  Future<List<Map<String, dynamic>>> getAllBooks() async {
    Database db = await database;
    return await db.query('books');
  }

  // ฟังก์ชันอัปเดตข้อมูลหนังสือ
  Future<int> updateBook(Map<String, dynamic> row) async {
    Database db = await database;
    int id = row['id'];
    return await db.update('books', row, where: 'id = ?', whereArgs: [id]);
  }

  // ฟังก์ชันลบหนังสือ
  Future<int> deleteBook(int id) async {
    Database db = await database;
    return await db.delete('books', where: 'id = ?', whereArgs: [id]);
  }
}
