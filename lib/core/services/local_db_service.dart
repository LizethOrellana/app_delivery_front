import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class LocalDbService {
  static final LocalDbService instance = LocalDbService._init();
  static Database? _database;

  LocalDbService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('delivery.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE cart (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        product_price REAL NOT NULL,
        quantity INTEGER NOT NULL,
        restaurant_id INTEGER NOT NULL
      )
    ''');
    
    await db.execute('''
      CREATE TABLE cached_orders (
        id INTEGER PRIMARY KEY,
        data TEXT NOT NULL,
        synced INTEGER DEFAULT 0
      )
    ''');
  }

  // === CART OPERATIONS ===
  Future<void> addToCart(int productId, String name, double price, int restaurantId) async {
    final db = await database;
    final existing = await db.query('cart', where: 'product_id = ?', whereArgs: [productId]);
    
    if (existing.isNotEmpty) {
      await db.rawUpdate('UPDATE cart SET quantity = quantity + 1 WHERE product_id = ?', [productId]);
    } else {
      await db.insert('cart', {
        'product_id': productId, 'product_name': name, 
        'product_price': price, 'quantity': 1, 'restaurant_id': restaurantId
      });
    }
  }

  Future<List<Map<String, dynamic>>> getCart() async {
    final db = await database;
    return await db.query('cart');
  }

  Future<void> updateCartQuantity(int productId, int quantity) async {
    final db = await database;
    if (quantity <= 0) {
      await db.delete('cart', where: 'product_id = ?', whereArgs: [productId]);
    } else {
      await db.update('cart', {'quantity': quantity}, where: 'product_id = ?', whereArgs: [productId]);
    }
  }

  Future<void> clearCart() async {
    final db = await database;
    await db.delete('cart');
  }

  // === OFFLINE SYNC ===
  Future<void> cacheOrder(int orderId, String jsonData) async {
    final db = await database;
    await db.insert('cached_orders', {'id': orderId, 'data': jsonData, 'synced': 0},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> getUnsyncedOrders() async {
    final db = await database;
    return await db.query('cached_orders', where: 'synced = 0');
  }

  Future<void> markOrderSynced(int orderId) async {
    final db = await database;
    await db.update('cached_orders', {'synced': 1}, where: 'id = ?', whereArgs: [orderId]);
  }
}
