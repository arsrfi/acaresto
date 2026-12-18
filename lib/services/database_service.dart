import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../data/sample_data.dart';
import '../models/company_profile.dart';
import '../models/restaurant_models.dart';

class DatabaseService {
  DatabaseService({this.customDirectoryPath});

  final String? customDirectoryPath;
  static bool _ffiInitialized = false;

  static void ensureInitialized() {
    if (!_ffiInitialized) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      _ffiInitialized = true;
    }
  }

  Future<Directory> getDatabaseDirectory() async {
    ensureInitialized();
    if (customDirectoryPath != null) {
      final dir = Directory(customDirectoryPath!);
      if (!dir.existsSync()) dir.createSync(recursive: true);
      return dir;
    }
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'AcaResto', 'databases'));
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return dir;
  }

  String _normalizeDbName(String raw) {
    var base = raw.trim().toLowerCase();
    if (base.endsWith('.db')) {
      base = base.substring(0, base.length - 3);
    }
    final cleaned = base.replaceAll(RegExp(r'[^a-z0-9_\-]'), '_');
    if (cleaned.isEmpty) return 'database1.db';
    return '$cleaned.db';
  }

  String _hashPassword(String password) {
    return sha256.convert(utf8.encode(password)).toString();
  }

  Future<List<String>> listDatabases() async {
    final dir = await getDatabaseDirectory();
    var files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.db'))
        .map((f) => p.basename(f.path))
        .toList()
      ..sort();

    if (files.isEmpty) {
      await createDatabase(
        'database1.db',
        CompanyProfile.defaultProfile,
        seedSampleOrders: true,
      );
      files = ['database1.db'];
    }
    return files;
  }

  Future<String> createDatabase(
    String rawName,
    CompanyProfile profile, {
    bool seedSampleOrders = false,
  }) async {
    final dbName = _normalizeDbName(rawName);
    final dir = await getDatabaseDirectory();
    final dbPath = p.join(dir.path, dbName);

    final db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await _createSchema(db);
      },
    );

    try {
      // Seed company profile
      await db.insert(
        'company_profile',
        {
          'id': 1,
          'name': profile.name,
          'tagline': profile.tagline,
          'address': profile.address,
          'email': profile.email,
          'phone': profile.phone,
          'logo_index': profile.logoIndex,
          'brand_color': profile.brandColorValue,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Seed default admin user (admin / admin)
      await db.insert(
        'users',
        {
          'username': 'admin',
          'password_hash': _hashPassword('admin'),
          'role': 'Administrator',
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );

      // Seed tables
      final existingTables = await db.query('restaurant_tables');
      if (existingTables.isEmpty) {
        final tables = SampleData.initialTables();
        for (final t in tables) {
          await db.insert('restaurant_tables', {
            'id': t.id,
            'name': t.name,
            'zone': t.zone,
            'capacity': t.capacity,
            'status': seedSampleOrders ? t.status.name : TableStatus.available.name,
            'guest_count': seedSampleOrders ? t.guestCount : 0,
            'active_order_number': seedSampleOrders ? t.activeOrderNumber : null,
          });
        }
      }

      // Optionally seed sample orders (only for default database1.db)
      if (seedSampleOrders) {
        final existingOrders = await db.query('orders');
        if (existingOrders.isEmpty) {
          for (final o in SampleData.initialOrders()) {
            await _insertOrderIntoDb(db, o);
          }
        }
      }
    } finally {
      await db.close();
    }

    return dbName;
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE company_profile (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        tagline TEXT NOT NULL,
        address TEXT NOT NULL,
        email TEXT NOT NULL,
        phone TEXT NOT NULL,
        logo_index INTEGER NOT NULL,
        brand_color INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE restaurant_tables (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        zone TEXT NOT NULL,
        capacity INTEGER NOT NULL,
        status TEXT NOT NULL,
        guest_count INTEGER NOT NULL,
        active_order_number TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE orders (
        id TEXT PRIMARY KEY,
        order_number TEXT NOT NULL,
        table_name TEXT NOT NULL,
        order_type TEXT NOT NULL,
        items_json TEXT NOT NULL,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL,
        subtotal INTEGER NOT NULL,
        discount INTEGER NOT NULL,
        tax INTEGER NOT NULL,
        service_charge INTEGER NOT NULL,
        total INTEGER NOT NULL,
        payment_method TEXT NOT NULL
      )
    ''');
  }

  Future<Database> _openDb(String dbName) async {
    final dir = await getDatabaseDirectory();
    final dbPath = p.join(dir.path, _normalizeDbName(dbName));
    return openDatabase(dbPath, version: 1);
  }

  Future<bool> authenticate(
    String dbName,
    String username,
    String password,
  ) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query(
        'users',
        where: 'username = ? AND password_hash = ?',
        whereArgs: [username.trim(), _hashPassword(password)],
      );
      return rows.isNotEmpty;
    } finally {
      await db.close();
    }
  }

  Future<void> updateCredentials({
    required String dbName,
    required String currentUsername,
    required String newUsername,
    required String newPassword,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.update(
        'users',
        {
          'username': newUsername.trim(),
          'password_hash': _hashPassword(newPassword),
        },
        where: 'username = ?',
        whereArgs: [currentUsername],
      );
    } finally {
      await db.close();
    }
  }

  Future<CompanyProfile> loadCompanyProfile(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('company_profile', where: 'id = 1');
      if (rows.isEmpty) return CompanyProfile.defaultProfile;
      final r = rows.first;
      return CompanyProfile(
        name: r['name'] as String,
        tagline: r['tagline'] as String,
        address: r['address'] as String,
        email: r['email'] as String,
        phone: r['phone'] as String,
        logoIndex: r['logo_index'] as int,
        brandColorValue: r['brand_color'] as int,
      );
    } finally {
      await db.close();
    }
  }

  Future<void> saveCompanyProfile(String dbName, CompanyProfile profile) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'company_profile',
        {
          'id': 1,
          'name': profile.name,
          'tagline': profile.tagline,
          'address': profile.address,
          'email': profile.email,
          'phone': profile.phone,
          'logo_index': profile.logoIndex,
          'brand_color': profile.brandColorValue,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  Future<List<RestaurantTable>> loadTables(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('restaurant_tables');
      return rows.map((r) {
        final statusName = r['status'] as String;
        final status = TableStatus.values.firstWhere(
          (s) => s.name == statusName,
          orElse: () => TableStatus.available,
        );
        return RestaurantTable(
          id: r['id'] as String,
          name: r['name'] as String,
          zone: r['zone'] as String,
          capacity: r['capacity'] as int,
          status: status,
          guestCount: r['guest_count'] as int,
          activeOrderNumber: r['active_order_number'] as String?,
        );
      }).toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveTable(String dbName, RestaurantTable table) async {
    final db = await _openDb(dbName);
    try {
      await db.update(
        'restaurant_tables',
        {
          'status': table.status.name,
          'guest_count': table.guestCount,
          'active_order_number': table.activeOrderNumber,
        },
        where: 'id = ?',
        whereArgs: [table.id],
      );
    } finally {
      await db.close();
    }
  }

  Future<List<KitchenOrder>> loadOrders(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('orders', orderBy: 'created_at DESC');
      return rows.map((r) {
        final itemsList = jsonDecode(r['items_json'] as String) as List<dynamic>;
        final items = itemsList.map((e) {
          final m = e as Map<String, dynamic>;
          return KitchenOrderItem(
            name: m['name'] as String,
            quantity: m['quantity'] as int,
            variantSummary: (m['variantSummary'] as String?) ?? '',
          );
        }).toList();

        return KitchenOrder(
          id: r['id'] as String,
          orderNumber: r['order_number'] as String,
          tableName: r['table_name'] as String,
          orderType: OrderType.values.firstWhere(
            (t) => t.name == r['order_type'],
            orElse: () => OrderType.dineIn,
          ),
          items: items,
          status: KitchenStatus.values.firstWhere(
            (s) => s.name == r['status'],
            orElse: () => KitchenStatus.pending,
          ),
          createdAt: DateTime.parse(r['created_at'] as String),
          subtotal: r['subtotal'] as int,
          discount: r['discount'] as int,
          tax: r['tax'] as int,
          serviceCharge: r['service_charge'] as int,
          total: r['total'] as int,
          paymentMethod: r['payment_method'] as String,
        );
      }).toList();
    } finally {
      await db.close();
    }
  }

  Future<void> insertOrder(String dbName, KitchenOrder order) async {
    final db = await _openDb(dbName);
    try {
      await _insertOrderIntoDb(db, order);
    } finally {
      await db.close();
    }
  }

  Future<void> _insertOrderIntoDb(Database db, KitchenOrder order) async {
    final itemsJson = jsonEncode(
      order.items
          .map((i) => {
                'name': i.name,
                'quantity': i.quantity,
                'variantSummary': i.variantSummary,
              })
          .toList(),
    );
    await db.insert('orders', {
      'id': order.id,
      'order_number': order.orderNumber,
      'table_name': order.tableName,
      'order_type': order.orderType.name,
      'items_json': itemsJson,
      'status': order.status.name,
      'created_at': order.createdAt.toIso8601String(),
      'subtotal': order.subtotal,
      'discount': order.discount,
      'tax': order.tax,
      'service_charge': order.serviceCharge,
      'total': order.total,
      'payment_method': order.paymentMethod,
    });
  }

  Future<void> updateOrderStatus(
    String dbName,
    String orderId,
    KitchenStatus status,
  ) async {
    final db = await _openDb(dbName);
    try {
      await db.update(
        'orders',
        {'status': status.name},
        where: 'id = ?',
        whereArgs: [orderId],
      );
    } finally {
      await db.close();
    }
  }
}
