import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/company_profile.dart';
import '../models/store_models.dart';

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
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  Future<Directory> getBackupDirectory() async {
    final dbDir = await getDatabaseDirectory();
    final backupDir = Directory(p.join(dbDir.parent.path, 'backups'));
    if (!backupDir.existsSync()) backupDir.createSync(recursive: true);
    return backupDir;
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
        seedSampleData: true,
      );
      files = ['database1.db'];
    }
    return files;
  }

  Future<String> createDatabase(
    String rawName,
    CompanyProfile profile, {
    bool seedSampleData = true,
  }) async {
    final dbName = _normalizeDbName(rawName);
    final dir = await getDatabaseDirectory();
    final dbPath = p.join(dir.path, dbName);

    final db = await openDatabase(
      dbPath,
      version: 2,
      onCreate: (db, version) async => _createSchema(db),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createStoreTables(db);
        }
      },
    );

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
          'tax_rate': 10.0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      final existingUsers = await db.query('users');
      if (existingUsers.isEmpty) {
        await db.insert('users', {
          'id': 'u_admin',
          'username': 'admin',
          'full_name': 'Administrator',
          'password_hash': _hashPassword('admin'),
          'role': 'Admin',
          'permissions_json': jsonEncode(UserPermissions.adminAll.toJson()),
          'is_active': 1,
        });
      }

      if (seedSampleData) {
        await _seedInitialStoreData(db);
      }
    } finally {
      await db.close();
    }

    return dbName;
  }

  Future<Database> _openDb(String dbName) async {
    final dir = await getDatabaseDirectory();
    final dbPath = p.join(dir.path, _normalizeDbName(dbName));
    return openDatabase(
      dbPath,
      version: 2,
      onCreate: (db, version) async => _createSchema(db),
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createStoreTables(db);
        }
      },
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS company_profile (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        tagline TEXT NOT NULL,
        address TEXT NOT NULL,
        email TEXT NOT NULL,
        phone TEXT NOT NULL,
        logo_index INTEGER NOT NULL,
        brand_color INTEGER NOT NULL,
        tax_rate REAL NOT NULL DEFAULT 10.0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        username TEXT NOT NULL UNIQUE,
        full_name TEXT NOT NULL DEFAULT 'User',
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL,
        permissions_json TEXT NOT NULL DEFAULT '{}',
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await _createStoreTables(db);
  }

  Future<void> _createStoreTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS products (
        id TEXT PRIMARY KEY,
        sku TEXT NOT NULL,
        barcode TEXT NOT NULL,
        name TEXT NOT NULL,
        category_id TEXT NOT NULL,
        category_name TEXT NOT NULL,
        buy_price INTEGER NOT NULL,
        sell_price INTEGER NOT NULL,
        stock INTEGER NOT NULL,
        min_stock INTEGER NOT NULL,
        unit TEXT NOT NULL DEFAULT 'Pcs',
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        total_spent INTEGER NOT NULL DEFAULT 0,
        receivable_balance INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS suppliers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        contact_person TEXT NOT NULL DEFAULT '',
        total_purchased INTEGER NOT NULL DEFAULT 0,
        payable_balance INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sales (
        id TEXT PRIMARY KEY,
        invoice_number TEXT NOT NULL UNIQUE,
        created_at TEXT NOT NULL,
        customer_id TEXT,
        customer_name TEXT NOT NULL,
        cashier_username TEXT NOT NULL,
        shift_id TEXT,
        items_json TEXT NOT NULL,
        subtotal INTEGER NOT NULL,
        discount_amount INTEGER NOT NULL,
        tax_amount INTEGER NOT NULL,
        total_amount INTEGER NOT NULL,
        cash_paid INTEGER NOT NULL,
        non_cash_paid INTEGER NOT NULL,
        non_cash_method TEXT NOT NULL,
        change_amount INTEGER NOT NULL,
        payment_type TEXT NOT NULL,
        status TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS held_transactions (
        id TEXT PRIMARY KEY,
        label TEXT NOT NULL,
        customer_id TEXT,
        customer_name TEXT NOT NULL,
        items_json TEXT NOT NULL,
        discount_percent REAL NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchases (
        id TEXT PRIMARY KEY,
        purchase_number TEXT NOT NULL UNIQUE,
        supplier_id TEXT NOT NULL,
        supplier_name TEXT NOT NULL,
        created_at TEXT NOT NULL,
        items_json TEXT NOT NULL,
        total_amount INTEGER NOT NULL,
        paid_amount INTEGER NOT NULL,
        status TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS returns (
        id TEXT PRIMARY KEY,
        return_number TEXT NOT NULL UNIQUE,
        type TEXT NOT NULL,
        reference_number TEXT NOT NULL,
        party_name TEXT NOT NULL,
        created_at TEXT NOT NULL,
        items_json TEXT NOT NULL,
        total_amount INTEGER NOT NULL,
        reason TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS stock_movements (
        id TEXT PRIMARY KEY,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        type TEXT NOT NULL,
        quantity_change INTEGER NOT NULL,
        stock_after INTEGER NOT NULL,
        reference TEXT NOT NULL,
        note TEXT NOT NULL,
        created_at TEXT NOT NULL,
        username TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_entries (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        amount INTEGER NOT NULL,
        description TEXT NOT NULL,
        reference TEXT NOT NULL,
        created_at TEXT NOT NULL,
        username TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS debts (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        reference_number TEXT NOT NULL,
        party_id TEXT NOT NULL,
        party_name TEXT NOT NULL,
        total_amount INTEGER NOT NULL,
        paid_amount INTEGER NOT NULL,
        created_at TEXT NOT NULL,
        status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cashier_shifts (
        id TEXT PRIMARY KEY,
        cashier_username TEXT NOT NULL,
        opened_at TEXT NOT NULL,
        closed_at TEXT,
        opening_cash INTEGER NOT NULL,
        expected_cash INTEGER NOT NULL,
        actual_cash INTEGER NOT NULL,
        difference INTEGER NOT NULL,
        total_sales_cash INTEGER NOT NULL,
        total_sales_non_cash INTEGER NOT NULL,
        status TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS audit_logs (
        id TEXT PRIMARY KEY,
        username TEXT NOT NULL,
        action TEXT NOT NULL,
        details TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _seedInitialStoreData(Database db) async {
    final cats = await db.query('categories');
    if (cats.isNotEmpty) return;

    final categories = [
      ('cat_makanan', 'Makanan Utama', 'Menu hidangan utama & paket'),
      ('cat_minuman', 'Minuman & Kopi', 'Kopi, teh, dan minuman dingin'),
      ('cat_snack', 'Cemilan & Roti', 'Pembuka, kue, dan makanan ringan'),
      ('cat_retail', 'Produk Kemasan', 'Kopi bubuk, saus, dan merchandise'),
    ];
    for (final c in categories) {
      await db.insert('categories', {'id': c.$1, 'name': c.$2, 'description': c.$3});
    }

    final products = [
      ('p1', 'SKU-001', '8991001001', 'Wagyu Rendang Donburi', 'cat_makanan', 'Makanan Utama', 68000, 128000, 24, 5, 'Porsi'),
      ('p2', 'SKU-002', '8991001002', 'Crispy Duck Sambal Matah', 'cat_makanan', 'Makanan Utama', 62000, 115000, 18, 5, 'Porsi'),
      ('p3', 'SKU-003', '8991001003', 'Salmon Mentai Aburi', 'cat_makanan', 'Makanan Utama', 60000, 112000, 15, 5, 'Porsi'),
      ('p4', 'SKU-004', '8991001004', 'Nasi Goreng Kampung Iga', 'cat_makanan', 'Makanan Utama', 48000, 92000, 30, 8, 'Porsi'),
      ('p5', 'SKU-005', '8991002001', 'Es Kopi Susu Gula Aren', 'cat_minuman', 'Minuman & Kopi', 14000, 34000, 65, 15, 'Cup'),
      ('p6', 'SKU-006', '8991002002', 'Matcha Yuzu Sparkle', 'cat_minuman', 'Minuman & Kopi', 18000, 42000, 40, 10, 'Cup'),
      ('p7', 'SKU-007', '8991003001', 'Truffle Parmesan Fries', 'cat_snack', 'Cemilan & Roti', 20000, 48000, 35, 8, 'Porsi'),
      ('p8', 'SKU-008', '8991003002', 'Klepon Lava Cake', 'cat_snack', 'Cemilan & Roti', 22000, 52000, 20, 5, 'Porsi'),
      ('p9', 'SKU-009', '8991004001', 'Arabika Gayo 250gr', 'cat_retail', 'Produk Kemasan', 55000, 95000, 12, 4, 'Pack'),
      ('p10', 'SKU-010', '8991004002', 'Sambal Roa Botol 200ml', 'cat_retail', 'Produk Kemasan', 25000, 45000, 3, 5, 'Botol'),
    ];
    for (final pr in products) {
      await db.insert('products', {
        'id': pr.$1,
        'sku': pr.$2,
        'barcode': pr.$3,
        'name': pr.$4,
        'category_id': pr.$5,
        'category_name': pr.$6,
        'buy_price': pr.$7,
        'sell_price': pr.$8,
        'stock': pr.$9,
        'min_stock': pr.$10,
        'unit': pr.$11,
        'is_active': 1,
      });
    }

    await db.insert('customers', {
      'id': 'cust_umum',
      'name': 'Pelanggan Umum',
      'phone': '-',
      'address': '-',
      'notes': 'Walk-in customer',
      'total_spent': 0,
      'receivable_balance': 0,
    });
    await db.insert('customers', {
      'id': 'cust_1',
      'name': 'Budi Santoso',
      'phone': '0812-8899-1122',
      'address': 'Jl. Gatot Subroto No. 45',
      'notes': 'Member VIP',
      'total_spent': 450000,
      'receivable_balance': 0,
    });

    await db.insert('suppliers', {
      'id': 'sup_1',
      'name': 'PT Pangan Segar Nusantara',
      'phone': '021-555-0192',
      'address': 'Kawasan Industri Pulogadung, Jakarta',
      'contact_person': 'Andi Wijaya',
      'total_purchased': 2400000,
      'payable_balance': 0,
    });
    await db.insert('suppliers', {
      'id': 'sup_2',
      'name': 'Roastery Kopi Gayo Mandiri',
      'phone': '0813-4455-6677',
      'address': 'Takengon, Aceh Tengah',
      'contact_person': 'Rina Sari',
      'total_purchased': 1100000,
      'payable_balance': 0,
    });
  }

  Future<void> _writeAudit(
    DatabaseExecutor db,
    String username,
    String action,
    String details,
  ) async {
    await db.insert('audit_logs', {
      'id': 'aud_${DateTime.now().microsecondsSinceEpoch}',
      'username': username,
      'action': action,
      'details': details,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // --- Auth & Users ---
  Future<AppUser?> authenticate(
    String dbName,
    String username,
    String password,
  ) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query(
        'users',
        where: 'username = ? AND password_hash = ? AND is_active = 1',
        whereArgs: [username.trim(), _hashPassword(password)],
      );
      if (rows.isEmpty) return null;
      final r = rows.first;
      final permsRaw = r['permissions_json'] as String? ?? '{}';
      final permsMap = jsonDecode(permsRaw) as Map<String, dynamic>;
      final perms = permsMap.isEmpty
          ? (r['role'] == 'Admin'
              ? UserPermissions.adminAll
              : UserPermissions.cashierDefault)
          : UserPermissions.fromJson(permsMap);

      await _writeAudit(db, r['username'] as String, 'LOGIN', 'Login berhasil');
      return AppUser(
        id: r['id'].toString(),
        username: r['username'] as String,
        fullName: (r['full_name'] as String?) ?? r['username'] as String,
        role: r['role'] as String,
        permissions: perms,
        isActive: (r['is_active'] as int? ?? 1) == 1,
      );
    } finally {
      await db.close();
    }
  }

  Future<List<AppUser>> loadUsers(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('users', orderBy: 'username ASC');
      return rows.map((r) {
        final permsMap =
            jsonDecode((r['permissions_json'] as String?) ?? '{}')
                as Map<String, dynamic>;
        return AppUser(
          id: r['id'].toString(),
          username: r['username'] as String,
          fullName: (r['full_name'] as String?) ?? r['username'] as String,
          role: r['role'] as String,
          permissions: permsMap.isEmpty
              ? UserPermissions.adminAll
              : UserPermissions.fromJson(permsMap),
          isActive: (r['is_active'] as int? ?? 1) == 1,
        );
      }).toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveUser({
    required String dbName,
    required AppUser user,
    String? password,
    required String actorUsername,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        final existing = await txn.query(
          'users',
          where: 'id = ?',
          whereArgs: [user.id],
        );
        if (existing.isEmpty) {
          await txn.insert('users', {
            'id': user.id,
            'username': user.username.trim(),
            'full_name': user.fullName.trim(),
            'password_hash': _hashPassword(password ?? '123456'),
            'role': user.role,
            'permissions_json': jsonEncode(user.permissions.toJson()),
            'is_active': user.isActive ? 1 : 0,
          });
          await _writeAudit(
            txn,
            actorUsername,
            'CREATE_USER',
            'Tambah user ${user.username} (${user.role})',
          );
        } else {
          final data = <String, Object?>{
            'username': user.username.trim(),
            'full_name': user.fullName.trim(),
            'role': user.role,
            'permissions_json': jsonEncode(user.permissions.toJson()),
            'is_active': user.isActive ? 1 : 0,
          };
          if (password != null && password.isNotEmpty) {
            data['password_hash'] = _hashPassword(password);
          }
          await txn.update('users', data, where: 'id = ?', whereArgs: [user.id]);
          await _writeAudit(
            txn,
            actorUsername,
            'UPDATE_USER',
            'Update user ${user.username} (${user.role})',
          );
        }
      });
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
      await _writeAudit(
        db,
        newUsername.trim(),
        'UPDATE_CREDENTIALS',
        'Ubah username/password akun $currentUsername',
      );
    } finally {
      await db.close();
    }
  }

  // --- Company Profile ---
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
          'tax_rate': 10.0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  // --- Categories & Products ---
  Future<List<StoreCategory>> loadCategories(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('categories', orderBy: 'name ASC');
      return rows
          .map((r) => StoreCategory(
                id: r['id'] as String,
                name: r['name'] as String,
                description: (r['description'] as String?) ?? '',
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveCategory(String dbName, StoreCategory category) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'categories',
        {
          'id': category.id,
          'name': category.name,
          'description': category.description,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  Future<List<Product>> loadProducts(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('products', orderBy: 'name ASC');
      return rows
          .map((r) => Product(
                id: r['id'] as String,
                sku: r['sku'] as String,
                barcode: r['barcode'] as String,
                name: r['name'] as String,
                categoryId: r['category_id'] as String,
                categoryName: r['category_name'] as String,
                buyPrice: r['buy_price'] as int,
                sellPrice: r['sell_price'] as int,
                stock: r['stock'] as int,
                minStock: r['min_stock'] as int,
                unit: (r['unit'] as String?) ?? 'Pcs',
                isActive: (r['is_active'] as int? ?? 1) == 1,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveProduct(
    String dbName,
    Product product,
    String actorUsername,
  ) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        await txn.insert(
          'products',
          {
            'id': product.id,
            'sku': product.sku,
            'barcode': product.barcode,
            'name': product.name,
            'category_id': product.categoryId,
            'category_name': product.categoryName,
            'buy_price': product.buyPrice,
            'sell_price': product.sellPrice,
            'stock': product.stock,
            'min_stock': product.minStock,
            'unit': product.unit,
            'is_active': product.isActive ? 1 : 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _writeAudit(
          txn,
          actorUsername,
          'SAVE_PRODUCT',
          'Simpan produk ${product.name} (${product.barcode})',
        );
      });
    } finally {
      await db.close();
    }
  }

  // --- Customers & Suppliers ---
  Future<List<Customer>> loadCustomers(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('customers', orderBy: 'name ASC');
      return rows
          .map((r) => Customer(
                id: r['id'] as String,
                name: r['name'] as String,
                phone: (r['phone'] as String?) ?? '',
                address: (r['address'] as String?) ?? '',
                notes: (r['notes'] as String?) ?? '',
                totalSpent: r['total_spent'] as int? ?? 0,
                receivableBalance: r['receivable_balance'] as int? ?? 0,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveCustomer(String dbName, Customer c) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'customers',
        {
          'id': c.id,
          'name': c.name,
          'phone': c.phone,
          'address': c.address,
          'notes': c.notes,
          'total_spent': c.totalSpent,
          'receivable_balance': c.receivableBalance,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  Future<List<Supplier>> loadSuppliers(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('suppliers', orderBy: 'name ASC');
      return rows
          .map((r) => Supplier(
                id: r['id'] as String,
                name: r['name'] as String,
                phone: (r['phone'] as String?) ?? '',
                address: (r['address'] as String?) ?? '',
                contactPerson: (r['contact_person'] as String?) ?? '',
                totalPurchased: r['total_purchased'] as int? ?? 0,
                payableBalance: r['payable_balance'] as int? ?? 0,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveSupplier(String dbName, Supplier s) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'suppliers',
        {
          'id': s.id,
          'name': s.name,
          'phone': s.phone,
          'address': s.address,
          'contact_person': s.contactPerson,
          'total_purchased': s.totalPurchased,
          'payable_balance': s.payableBalance,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  // --- POS Checkout (Transactional!) ---
  Future<SaleTransaction> checkoutSale({
    required String dbName,
    required SaleTransaction sale,
    required bool allowNegativeStock,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        // 1. Validate and decrement stock for every item
        for (final item in sale.items) {
          final rows = await txn.query(
            'products',
            where: 'id = ?',
            whereArgs: [item.productId],
          );
          if (rows.isEmpty) {
            throw StateError('Produk ${item.productName} tidak ditemukan.');
          }
          final currentStock = rows.first['stock'] as int;
          final nextStock = currentStock - item.quantity;
          if (nextStock < 0 && !allowNegativeStock) {
            throw StateError(
              'Stok ${item.productName} tidak mencukupi (sisa: $currentStock, diminta: ${item.quantity}).',
            );
          }

          await txn.update(
            'products',
            {'stock': nextStock},
            where: 'id = ?',
            whereArgs: [item.productId],
          );

          await txn.insert('stock_movements', {
            'id': 'sm_${DateTime.now().microsecondsSinceEpoch}_${item.productId}',
            'product_id': item.productId,
            'product_name': item.productName,
            'type': 'Penjualan',
            'quantity_change': -item.quantity,
            'stock_after': nextStock,
            'reference': sale.invoiceNumber,
            'note': 'Penjualan POS',
            'created_at': sale.createdAt.toIso8601String(),
            'username': sale.cashierUsername,
          });
        }

        // 2. Insert sale record
        await txn.insert('sales', {
          'id': sale.id,
          'invoice_number': sale.invoiceNumber,
          'created_at': sale.createdAt.toIso8601String(),
          'customer_id': sale.customerId,
          'customer_name': sale.customerName,
          'cashier_username': sale.cashierUsername,
          'shift_id': sale.shiftId,
          'items_json': encodeSaleItems(sale.items),
          'subtotal': sale.subtotal,
          'discount_amount': sale.discountAmount,
          'tax_amount': sale.taxAmount,
          'total_amount': sale.totalAmount,
          'cash_paid': sale.cashPaid,
          'non_cash_paid': sale.nonCashPaid,
          'non_cash_method': sale.nonCashMethod,
          'change_amount': sale.changeAmount,
          'payment_type': sale.paymentType,
          'status': sale.status,
          'notes': sale.notes,
        });

        // 3. Record Cash Entry for net cash received
        final netCashIn =
            (sale.cashPaid - sale.changeAmount).clamp(0, sale.totalAmount);
        if (netCashIn > 0) {
          await txn.insert('cash_entries', {
            'id': 'ce_${DateTime.now().microsecondsSinceEpoch}',
            'type': 'Masuk',
            'category': 'Penjualan POS',
            'amount': netCashIn,
            'description': 'Pembayaran tunai ${sale.invoiceNumber}',
            'reference': sale.invoiceNumber,
            'created_at': sale.createdAt.toIso8601String(),
            'username': sale.cashierUsername,
          });
        }

        // 4. Record Piutang if paymentType == 'Piutang'
        final totalPaid = netCashIn + sale.nonCashPaid;
        final unpaid = (sale.totalAmount - totalPaid).clamp(0, sale.totalAmount);
        if (unpaid > 0 && sale.customerId != null) {
          await txn.insert('debts', {
            'id': 'dbt_${DateTime.now().microsecondsSinceEpoch}',
            'type': 'Piutang',
            'reference_number': sale.invoiceNumber,
            'party_id': sale.customerId!,
            'party_name': sale.customerName,
            'total_amount': sale.totalAmount,
            'paid_amount': totalPaid,
            'created_at': sale.createdAt.toIso8601String(),
            'status': 'Belum Lunas',
          });
          await txn.rawUpdate(
            'UPDATE customers SET total_spent = total_spent + ?, receivable_balance = receivable_balance + ? WHERE id = ?',
            [sale.totalAmount, unpaid, sale.customerId],
          );
        } else if (sale.customerId != null) {
          await txn.rawUpdate(
            'UPDATE customers SET total_spent = total_spent + ? WHERE id = ?',
            [sale.totalAmount, sale.customerId],
          );
        }

        // 5. Update active shift totals if open
        if (sale.shiftId != null) {
          await txn.rawUpdate(
            '''
            UPDATE cashier_shifts
            SET total_sales_cash = total_sales_cash + ?,
                total_sales_non_cash = total_sales_non_cash + ?,
                expected_cash = expected_cash + ?
            WHERE id = ? AND status = 'open'
            ''',
            [netCashIn, sale.nonCashPaid, netCashIn, sale.shiftId],
          );
        }

        await _writeAudit(
          txn,
          sale.cashierUsername,
          'POS_SALE',
          'Transaksi ${sale.invoiceNumber} senilai Rp ${sale.totalAmount} (${sale.paymentType})',
        );
      });
      return sale;
    } finally {
      await db.close();
    }
  }

  Future<void> voidSale({
    required String dbName,
    required SaleTransaction sale,
    required String actorUsername,
    required String reason,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        final current = await txn.query(
          'sales',
          where: 'id = ?',
          whereArgs: [sale.id],
        );
        if (current.isEmpty || current.first['status'] == 'voided') {
          throw StateError('Transaksi sudah dibatalkan.');
        }

        // Restore stock
        for (final item in sale.items) {
          final pRows = await txn.query(
            'products',
            where: 'id = ?',
            whereArgs: [item.productId],
          );
          if (pRows.isNotEmpty) {
            final nextStock = (pRows.first['stock'] as int) + item.quantity;
            await txn.update(
              'products',
              {'stock': nextStock},
              where: 'id = ?',
              whereArgs: [item.productId],
            );
            await txn.insert('stock_movements', {
              'id': 'sm_void_${DateTime.now().microsecondsSinceEpoch}_${item.productId}',
              'product_id': item.productId,
              'product_name': item.productName,
              'type': 'Void',
              'quantity_change': item.quantity,
              'stock_after': nextStock,
              'reference': sale.invoiceNumber,
              'note': 'Pembatalan transaksi: $reason',
              'created_at': DateTime.now().toIso8601String(),
              'username': actorUsername,
            });
          }
        }

        await txn.update(
          'sales',
          {'status': 'voided', 'notes': 'VOID: $reason'},
          where: 'id = ?',
          whereArgs: [sale.id],
        );

        final netCashIn =
            (sale.cashPaid - sale.changeAmount).clamp(0, sale.totalAmount);
        if (netCashIn > 0) {
          await txn.insert('cash_entries', {
            'id': 'ce_void_${DateTime.now().microsecondsSinceEpoch}',
            'type': 'Keluar',
            'category': 'Pembatalan Transaksi',
            'amount': netCashIn,
            'description': 'Void ${sale.invoiceNumber}: $reason',
            'reference': sale.invoiceNumber,
            'created_at': DateTime.now().toIso8601String(),
            'username': actorUsername,
          });
        }

        await _writeAudit(
          txn,
          actorUsername,
          'VOID_SALE',
          'Batalkan ${sale.invoiceNumber}. Alasan: $reason',
        );
      });
    } finally {
      await db.close();
    }
  }

  Future<List<SaleTransaction>> loadSales(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('sales', orderBy: 'created_at DESC');
      return rows
          .map((r) => SaleTransaction(
                id: r['id'] as String,
                invoiceNumber: r['invoice_number'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                customerId: r['customer_id'] as String?,
                customerName: r['customer_name'] as String,
                cashierUsername: r['cashier_username'] as String,
                shiftId: r['shift_id'] as String?,
                items: decodeSaleItems(r['items_json'] as String),
                subtotal: r['subtotal'] as int,
                discountAmount: r['discount_amount'] as int,
                taxAmount: r['tax_amount'] as int,
                totalAmount: r['total_amount'] as int,
                cashPaid: r['cash_paid'] as int,
                nonCashPaid: r['non_cash_paid'] as int,
                nonCashMethod: r['non_cash_method'] as String,
                changeAmount: r['change_amount'] as int,
                paymentType: r['payment_type'] as String,
                status: r['status'] as String,
                notes: (r['notes'] as String?) ?? '',
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  // --- Held Transactions ---
  Future<List<HeldTransaction>> loadHeldTransactions(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('held_transactions', orderBy: 'created_at DESC');
      return rows
          .map((r) => HeldTransaction(
                id: r['id'] as String,
                label: r['label'] as String,
                customerId: r['customer_id'] as String?,
                customerName: r['customer_name'] as String,
                items: decodeSaleItems(r['items_json'] as String),
                discountPercent: (r['discount_percent'] as num).toDouble(),
                createdAt: DateTime.parse(r['created_at'] as String),
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveHeldTransaction(String dbName, HeldTransaction held) async {
    final db = await _openDb(dbName);
    try {
      await db.insert('held_transactions', {
        'id': held.id,
        'label': held.label,
        'customer_id': held.customerId,
        'customer_name': held.customerName,
        'items_json': encodeSaleItems(held.items),
        'discount_percent': held.discountPercent,
        'created_at': held.createdAt.toIso8601String(),
      });
    } finally {
      await db.close();
    }
  }

  Future<void> deleteHeldTransaction(String dbName, String id) async {
    final db = await _openDb(dbName);
    try {
      await db.delete('held_transactions', where: 'id = ?', whereArgs: [id]);
    } finally {
      await db.close();
    }
  }

  // --- Purchases ---
  Future<void> recordPurchase({
    required String dbName,
    required PurchaseOrder purchase,
    required String actorUsername,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        for (final item in purchase.items) {
          final rows = await txn.query(
            'products',
            where: 'id = ?',
            whereArgs: [item.productId],
          );
          if (rows.isEmpty) continue;
          final nextStock = (rows.first['stock'] as int) + item.quantity;
          await txn.update(
            'products',
            {'stock': nextStock, 'buy_price': item.buyPrice},
            where: 'id = ?',
            whereArgs: [item.productId],
          );
          await txn.insert('stock_movements', {
            'id': 'sm_pur_${DateTime.now().microsecondsSinceEpoch}_${item.productId}',
            'product_id': item.productId,
            'product_name': item.productName,
            'type': 'Pembelian',
            'quantity_change': item.quantity,
            'stock_after': nextStock,
            'reference': purchase.purchaseNumber,
            'note': 'Pembelian dari ${purchase.supplierName}',
            'created_at': purchase.createdAt.toIso8601String(),
            'username': actorUsername,
          });
        }

        await txn.insert('purchases', {
          'id': purchase.id,
          'purchase_number': purchase.purchaseNumber,
          'supplier_id': purchase.supplierId,
          'supplier_name': purchase.supplierName,
          'created_at': purchase.createdAt.toIso8601String(),
          'items_json': encodeSaleItems(purchase.items),
          'total_amount': purchase.totalAmount,
          'paid_amount': purchase.paidAmount,
          'status': purchase.status,
          'notes': purchase.notes,
        });

        if (purchase.paidAmount > 0) {
          await txn.insert('cash_entries', {
            'id': 'ce_pur_${DateTime.now().microsecondsSinceEpoch}',
            'type': 'Keluar',
            'category': 'Pembelian Barang',
            'amount': purchase.paidAmount,
            'description': 'Pembelian ${purchase.purchaseNumber} (${purchase.supplierName})',
            'reference': purchase.purchaseNumber,
            'created_at': purchase.createdAt.toIso8601String(),
            'username': actorUsername,
          });
        }

        final remaining = purchase.remainingDebt;
        if (remaining > 0) {
          await txn.insert('debts', {
            'id': 'dbt_pur_${DateTime.now().microsecondsSinceEpoch}',
            'type': 'Hutang',
            'reference_number': purchase.purchaseNumber,
            'party_id': purchase.supplierId,
            'party_name': purchase.supplierName,
            'total_amount': purchase.totalAmount,
            'paid_amount': purchase.paidAmount,
            'created_at': purchase.createdAt.toIso8601String(),
            'status': 'Belum Lunas',
          });
        }

        await txn.rawUpdate(
          'UPDATE suppliers SET total_purchased = total_purchased + ?, payable_balance = payable_balance + ? WHERE id = ?',
          [purchase.totalAmount, remaining, purchase.supplierId],
        );

        await _writeAudit(
          txn,
          actorUsername,
          'PURCHASE',
          'Pembelian ${purchase.purchaseNumber} senilai Rp ${purchase.totalAmount}',
        );
      });
    } finally {
      await db.close();
    }
  }

  Future<List<PurchaseOrder>> loadPurchases(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('purchases', orderBy: 'created_at DESC');
      return rows
          .map((r) => PurchaseOrder(
                id: r['id'] as String,
                purchaseNumber: r['purchase_number'] as String,
                supplierId: r['supplier_id'] as String,
                supplierName: r['supplier_name'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                items: decodeSaleItems(r['items_json'] as String),
                totalAmount: r['total_amount'] as int,
                paidAmount: r['paid_amount'] as int,
                status: r['status'] as String,
                notes: (r['notes'] as String?) ?? '',
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  // --- Returns ---
  Future<void> recordReturn({
    required String dbName,
    required ReturnRecord ret,
    required String actorUsername,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        final isSalesReturn = ret.type == 'Penjualan';
        for (final item in ret.items) {
          final rows = await txn.query(
            'products',
            where: 'id = ?',
            whereArgs: [item.productId],
          );
          if (rows.isEmpty) continue;
          final currentStock = rows.first['stock'] as int;
          final delta = isSalesReturn ? item.quantity : -item.quantity;
          final nextStock = currentStock + delta;
          if (nextStock < 0) {
            throw StateError(
              'Stok ${item.productName} tidak cukup untuk retur pembelian.',
            );
          }

          await txn.update(
            'products',
            {'stock': nextStock},
            where: 'id = ?',
            whereArgs: [item.productId],
          );
          await txn.insert('stock_movements', {
            'id': 'sm_ret_${DateTime.now().microsecondsSinceEpoch}_${item.productId}',
            'product_id': item.productId,
            'product_name': item.productName,
            'type': 'Retur',
            'quantity_change': delta,
            'stock_after': nextStock,
            'reference': ret.returnNumber,
            'note': 'Retur ${ret.type} (${ret.referenceNumber})',
            'created_at': ret.createdAt.toIso8601String(),
            'username': actorUsername,
          });
        }

        await txn.insert('returns', {
          'id': ret.id,
          'return_number': ret.returnNumber,
          'type': ret.type,
          'reference_number': ret.referenceNumber,
          'party_name': ret.partyName,
          'created_at': ret.createdAt.toIso8601String(),
          'items_json': encodeSaleItems(ret.items),
          'total_amount': ret.totalAmount,
          'reason': ret.reason,
        });

        await txn.insert('cash_entries', {
          'id': 'ce_ret_${DateTime.now().microsecondsSinceEpoch}',
          'type': isSalesReturn ? 'Keluar' : 'Masuk',
          'category': 'Retur ${ret.type}',
          'amount': ret.totalAmount,
          'description': '${ret.returnNumber} (${ret.referenceNumber}): ${ret.reason}',
          'reference': ret.returnNumber,
          'created_at': ret.createdAt.toIso8601String(),
          'username': actorUsername,
        });

        await _writeAudit(
          txn,
          actorUsername,
          'RETURN_${ret.type.toUpperCase()}',
          '${ret.returnNumber} ref ${ret.referenceNumber} Rp ${ret.totalAmount}',
        );
      });
    } finally {
      await db.close();
    }
  }

  Future<List<ReturnRecord>> loadReturns(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('returns', orderBy: 'created_at DESC');
      return rows
          .map((r) => ReturnRecord(
                id: r['id'] as String,
                returnNumber: r['return_number'] as String,
                type: r['type'] as String,
                referenceNumber: r['reference_number'] as String,
                partyName: r['party_name'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                items: decodeSaleItems(r['items_json'] as String),
                totalAmount: r['total_amount'] as int,
                reason: r['reason'] as String,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  // --- Stock Adjustment ---
  Future<void> adjustStock({
    required String dbName,
    required Product product,
    required int quantityChange,
    required String type,
    required String note,
    required String actorUsername,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        final rows = await txn.query(
          'products',
          where: 'id = ?',
          whereArgs: [product.id],
        );
        if (rows.isEmpty) throw StateError('Produk tidak ditemukan.');
        final current = rows.first['stock'] as int;
        final next = current + quantityChange;
        if (next < 0) {
          throw StateError('Stok tidak boleh menjadi negatif.');
        }

        await txn.update(
          'products',
          {'stock': next},
          where: 'id = ?',
          whereArgs: [product.id],
        );

        await txn.insert('stock_movements', {
          'id': 'sm_adj_${DateTime.now().microsecondsSinceEpoch}',
          'product_id': product.id,
          'product_name': product.name,
          'type': type,
          'quantity_change': quantityChange,
          'stock_after': next,
          'reference': 'ADJ-${DateTime.now().millisecondsSinceEpoch % 10000}',
          'note': note,
          'created_at': DateTime.now().toIso8601String(),
          'username': actorUsername,
        });

        await _writeAudit(
          txn,
          actorUsername,
          'STOCK_ADJUST',
          '${product.name}: $quantityChange (akhir: $next) - $note',
        );
      });
    } finally {
      await db.close();
    }
  }

  Future<List<StockMovement>> loadStockMovements(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('stock_movements', orderBy: 'created_at DESC');
      return rows
          .map((r) => StockMovement(
                id: r['id'] as String,
                productId: r['product_id'] as String,
                productName: r['product_name'] as String,
                type: r['type'] as String,
                quantityChange: r['quantity_change'] as int,
                stockAfter: r['stock_after'] as int,
                reference: r['reference'] as String,
                note: r['note'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                username: r['username'] as String,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  // --- Cash Book ---
  Future<List<CashEntry>> loadCashEntries(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('cash_entries', orderBy: 'created_at DESC');
      return rows
          .map((r) => CashEntry(
                id: r['id'] as String,
                type: r['type'] as String,
                category: r['category'] as String,
                amount: r['amount'] as int,
                description: r['description'] as String,
                reference: r['reference'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                username: r['username'] as String,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> addManualCashEntry(String dbName, CashEntry entry) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        await txn.insert('cash_entries', {
          'id': entry.id,
          'type': entry.type,
          'category': entry.category,
          'amount': entry.amount,
          'description': entry.description,
          'reference': entry.reference,
          'created_at': entry.createdAt.toIso8601String(),
          'username': entry.username,
        });
        await _writeAudit(
          txn,
          entry.username,
          'CASH_${entry.type.toUpperCase()}',
          '${entry.category}: Rp ${entry.amount} (${entry.description})',
        );
      });
    } finally {
      await db.close();
    }
  }

  // --- Debts (Hutang & Piutang) ---
  Future<List<DebtRecord>> loadDebts(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('debts', orderBy: 'created_at DESC');
      return rows
          .map((r) => DebtRecord(
                id: r['id'] as String,
                type: r['type'] as String,
                referenceNumber: r['reference_number'] as String,
                partyId: r['party_id'] as String,
                partyName: r['party_name'] as String,
                totalAmount: r['total_amount'] as int,
                paidAmount: r['paid_amount'] as int,
                createdAt: DateTime.parse(r['created_at'] as String),
                status: r['status'] as String,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> payDebt({
    required String dbName,
    required DebtRecord debt,
    required int amount,
    required String actorUsername,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        final newPaid = (debt.paidAmount + amount).clamp(0, debt.totalAmount);
        final nextStatus = newPaid >= debt.totalAmount ? 'Lunas' : 'Belum Lunas';

        await txn.update(
          'debts',
          {'paid_amount': newPaid, 'status': nextStatus},
          where: 'id = ?',
          whereArgs: [debt.id],
        );

        final isHutang = debt.type == 'Hutang';
        if (isHutang) {
          await txn.rawUpdate(
            'UPDATE suppliers SET payable_balance = MAX(0, payable_balance - ?) WHERE id = ?',
            [amount, debt.partyId],
          );
        } else {
          await txn.rawUpdate(
            'UPDATE customers SET receivable_balance = MAX(0, receivable_balance - ?) WHERE id = ?',
            [amount, debt.partyId],
          );
        }

        await txn.insert('cash_entries', {
          'id': 'ce_dbt_${DateTime.now().microsecondsSinceEpoch}',
          'type': isHutang ? 'Keluar' : 'Masuk',
          'category': isHutang ? 'Pembayaran Hutang' : 'Penerimaan Piutang',
          'amount': amount,
          'description': '${debt.type} ${debt.referenceNumber} (${debt.partyName})',
          'reference': debt.referenceNumber,
          'created_at': DateTime.now().toIso8601String(),
          'username': actorUsername,
        });

        await _writeAudit(
          txn,
          actorUsername,
          'PAY_DEBT',
          'Bayar ${debt.type} ${debt.referenceNumber} Rp $amount ($nextStatus)',
        );
      });
    } finally {
      await db.close();
    }
  }

  // --- Cashier Shifts ---
  Future<List<CashierShift>> loadShifts(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('cashier_shifts', orderBy: 'opened_at DESC');
      return rows
          .map((r) => CashierShift(
                id: r['id'] as String,
                cashierUsername: r['cashier_username'] as String,
                openedAt: DateTime.parse(r['opened_at'] as String),
                closedAt: r['closed_at'] != null
                    ? DateTime.parse(r['closed_at'] as String)
                    : null,
                openingCash: r['opening_cash'] as int,
                expectedCash: r['expected_cash'] as int,
                actualCash: r['actual_cash'] as int,
                difference: r['difference'] as int,
                totalSalesCash: r['total_sales_cash'] as int,
                totalSalesNonCash: r['total_sales_non_cash'] as int,
                status: r['status'] as String,
                notes: (r['notes'] as String?) ?? '',
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<CashierShift> openShift({
    required String dbName,
    required String cashierUsername,
    required int openingCash,
  }) async {
    final db = await _openDb(dbName);
    try {
      final shift = CashierShift(
        id: 'sh_${DateTime.now().microsecondsSinceEpoch}',
        cashierUsername: cashierUsername,
        openedAt: DateTime.now(),
        openingCash: openingCash,
        expectedCash: openingCash,
        actualCash: 0,
        difference: 0,
        totalSalesCash: 0,
        totalSalesNonCash: 0,
        status: 'open',
      );
      await db.transaction((txn) async {
        await txn.insert('cashier_shifts', {
          'id': shift.id,
          'cashier_username': shift.cashierUsername,
          'opened_at': shift.openedAt.toIso8601String(),
          'closed_at': null,
          'opening_cash': shift.openingCash,
          'expected_cash': shift.expectedCash,
          'actual_cash': 0,
          'difference': 0,
          'total_sales_cash': 0,
          'total_sales_non_cash': 0,
          'status': 'open',
          'notes': '',
        });
        await _writeAudit(
          txn,
          cashierUsername,
          'OPEN_SHIFT',
          'Buka shift kasir modal awal Rp $openingCash',
        );
      });
      return shift;
    } finally {
      await db.close();
    }
  }

  Future<void> closeShift({
    required String dbName,
    required CashierShift shift,
    required int actualCash,
    required String notes,
  }) async {
    final db = await _openDb(dbName);
    try {
      final diff = actualCash - shift.expectedCash;
      await db.transaction((txn) async {
        await txn.update(
          'cashier_shifts',
          {
            'closed_at': DateTime.now().toIso8601String(),
            'actual_cash': actualCash,
            'difference': diff,
            'status': 'closed',
            'notes': notes,
          },
          where: 'id = ?',
          whereArgs: [shift.id],
        );
        await _writeAudit(
          txn,
          shift.cashierUsername,
          'CLOSE_SHIFT',
          'Tutup kasir: Sistem Rp ${shift.expectedCash}, Aktual Rp $actualCash, Selisih Rp $diff',
        );
      });
    } finally {
      await db.close();
    }
  }

  // --- Audit Logs ---
  Future<List<AuditLog>> loadAuditLogs(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('audit_logs', orderBy: 'created_at DESC', limit: 200);
      return rows
          .map((r) => AuditLog(
                id: r['id'] as String,
                username: r['username'] as String,
                action: r['action'] as String,
                details: r['details'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  // --- Backup & Restore ---
  Future<String> backupDatabase(String dbName) async {
    final dbDir = await getDatabaseDirectory();
    final backupDir = await getBackupDirectory();
    final normalized = _normalizeDbName(dbName);
    final src = File(p.join(dbDir.path, normalized));
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final backupName = '${p.basenameWithoutExtension(normalized)}_backup_$stamp.db';
    final dest = File(p.join(backupDir.path, backupName));
    await src.copy(dest.path);
    return dest.path;
  }

  Future<List<File>> listBackups() async {
    final backupDir = await getBackupDirectory();
    final files = backupDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.db'))
        .toList()
      ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return files;
  }

  Future<void> restoreDatabase(String dbName, String backupFilePath) async {
    final dbDir = await getDatabaseDirectory();
    final normalized = _normalizeDbName(dbName);
    final target = File(p.join(dbDir.path, normalized));
    await File(backupFilePath).copy(target.path);
  }
}
