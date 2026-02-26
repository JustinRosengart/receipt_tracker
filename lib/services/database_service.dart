import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/person.dart';
import '../models/receipt.dart';
import '../models/receipt_item.dart';
import '../models/assignment.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('receipt_tracker.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 6,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE receipts ADD COLUMN imagePath TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE assignments ADD COLUMN isPaid INTEGER DEFAULT 0');
    }
    if (oldVersion < 4) {
      // Cleanup orphan data from previous versions where CASCADE wasn't working
      await db.execute('DELETE FROM receipt_items WHERE receiptId NOT IN (SELECT id FROM receipts)');
      await db.execute('DELETE FROM assignments WHERE itemId NOT IN (SELECT id FROM receipt_items)');
    }
    if (oldVersion < 5) {
      await db.execute('ALTER TABLE persons ADD COLUMN groupName TEXT');
    }
    if (oldVersion < 6) {
      await db.execute('ALTER TABLE persons ADD COLUMN balance REAL DEFAULT 0.0');
    }
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const intType = 'INTEGER NOT NULL';
    const floatType = 'REAL NOT NULL';

    await db.execute('''
      CREATE TABLE persons (
        id $idType,
        name $textType,
        groupName TEXT,
        balance REAL DEFAULT 0.0
      )
    ''');

    await db.execute('''
      CREATE TABLE receipts (
        id $idType,
        date $textType,
        shopName $textType,
        totalAmount $floatType,
        imagePath TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE receipt_items (
        id $idType,
        receiptId $intType,
        name $textType,
        price $floatType,
        quantity $intType,
        FOREIGN KEY (receiptId) REFERENCES receipts (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE assignments (
        id $idType,
        itemId $intType,
        personId $intType,
        assignedQuantity $intType,
        isPaid INTEGER DEFAULT 0,
        FOREIGN KEY (itemId) REFERENCES receipt_items (id) ON DELETE CASCADE,
        FOREIGN KEY (personId) REFERENCES persons (id) ON DELETE CASCADE
      )
    ''');
  }

  // --- CRUD Operations ---

  // Persons
  Future<int> createPerson(Person person) async {
    final db = await instance.database;
    return await db.insert('persons', person.toMap());
  }

  Future<List<Person>> getAllPersons() async {
    final db = await instance.database;
    final result = await db.query('persons');
    return result.map((json) => Person.fromMap(json)).toList();
  }

  Future<void> updatePerson(Person person) async {
    final db = await instance.database;
    await db.update(
      'persons', 
      person.toMap(), 
      where: 'id = ?', 
      whereArgs: [person.id]
    );
  }

  Future<void> deletePerson(int id) async {
    final db = await instance.database;
    await db.delete('persons', where: 'id = ?', whereArgs: [id]);
  }

  // Receipts
  Future<int> createReceipt(Receipt receipt) async {
    final db = await instance.database;
    return await db.insert('receipts', receipt.toMap());
  }

  Future<List<Receipt>> getAllReceipts() async {
    final db = await instance.database;
    final result = await db.query('receipts', orderBy: 'date DESC');
    return result.map((json) => Receipt.fromMap(json)).toList();
  }

  Future<void> deleteReceipt(int id) async {
    final db = await instance.database;
    await db.delete('receipts', where: 'id = ?', whereArgs: [id]);
  }

  // ReceiptItems
  Future<int> createReceiptItem(ReceiptItem item) async {
    final db = await instance.database;
    return await db.insert('receipt_items', item.toMap());
  }

  // Assignments
  Future<int> createAssignment(Assignment assignment) async {
    final db = await instance.database;
    return await db.insert('assignments', assignment.toMap());
  }

  Future<void> markReceiptAsPaidForPerson(int receiptId, int personId, bool paid) async {
    final db = await instance.database;
    await db.rawUpdate('''
      UPDATE assignments 
      SET isPaid = ? 
      WHERE personId = ? AND itemId IN (
        SELECT id FROM receipt_items WHERE receiptId = ?
      )
    ''', [paid ? 1 : 0, personId, receiptId]);
  }

  Future<double> getDebtForPerson(int personId) async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT SUM(ri.price * a.assignedQuantity / total_item_assignments.total_assigned) as totalDebt
      FROM assignments a
      JOIN receipt_items ri ON a.itemId = ri.id
      JOIN (
        SELECT itemId, CAST(SUM(assignedQuantity) AS REAL) as total_assigned
        FROM assignments
        GROUP BY itemId
      ) total_item_assignments ON a.itemId = total_item_assignments.itemId
      WHERE a.personId = ? AND a.isPaid = 0
    ''', [personId]);
    
    if (result.isNotEmpty && result.first['totalDebt'] != null) {
      return result.first['totalDebt'] as double;
    }
    return 0.0;
  }

  Future<List<Map<String, dynamic>>> getDetailedDebtForPerson(int personId) async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT 
        r.id as receiptId, 
        r.shopName, 
        r.date, 
        r.imagePath,
        ri.name as itemName, 
        ri.price as totalItemPrice,
        ri.quantity as totalItemQuantity,
        a.assignedQuantity,
        a.isPaid,
        (ri.price * a.assignedQuantity / total_item_assignments.total_assigned) as sharePrice
      FROM assignments a
      JOIN receipt_items ri ON a.itemId = ri.id
      JOIN receipts r ON ri.receiptId = r.id
      JOIN (
        SELECT itemId, CAST(SUM(assignedQuantity) AS REAL) as total_assigned
        FROM assignments
        GROUP BY itemId
      ) total_item_assignments ON a.itemId = total_item_assignments.itemId
      WHERE a.personId = ?
      ORDER BY r.date DESC
    ''', [personId]);
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
