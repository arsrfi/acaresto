import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/company_profile.dart';
import '../models/printer_models.dart';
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

  Future<String> getDatabaseFilePath(String dbName) async {
    final dir = await getDatabaseDirectory();
    return p.join(dir.path, _normalizeDbName(dbName));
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
      version: 5,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async => _createSchema(db),
      onUpgrade: (db, oldVersion, newVersion) async => _upgradeSchema(db),
      onOpen: (db) async => _ensureMigrated(db),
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

      await _seedCoaAndDefaults(db);
      await _seedRestaurantTables(db);
      if (seedSampleData) {
        await _seedInitialStoreData(db);
      }
    } finally {
      await db.close();
    }

    return dbName;
  }

  Future<Database> _openDb(String dbName) async {
    final dbPath = await getDatabaseFilePath(dbName);
    return openDatabase(
      dbPath,
      version: 5,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async => _createSchema(db),
      onUpgrade: (db, oldVersion, newVersion) async => _upgradeSchema(db),
      onOpen: (db) async => _ensureMigrated(db),
    );
  }

  Future<void> _ensureMigrated(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(users)');
    final colNames = cols.map((c) => c['name'] as String).toSet();
    if (!colNames.contains('is_active') ||
        !colNames.contains('permissions_json')) {
      await _upgradeSchema(db);
      return;
    }
    final tblCheck = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='kitchen_orders'",
    );
    if (tblCheck.isEmpty) {
      await _upgradeSchema(db);
    }
  }

  Future<void> _ensureColumn(
    Database db,
    String table,
    String column,
    String definition,
  ) async {
    final cols = await db.rawQuery('PRAGMA table_info($table)');
    final colNames = cols.map((c) => c['name'] as String).toSet();
    if (!colNames.contains(column)) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
  }

  Future<void> _upgradeSchema(Database db) async {
    await _createSchema(db);
    await _ensureColumn(db, 'company_profile', 'tax_rate', 'REAL NOT NULL DEFAULT 10.0');
    await _ensureColumn(db, 'users', 'full_name', "TEXT NOT NULL DEFAULT 'User'");
    await _ensureColumn(db, 'users', 'permissions_json', "TEXT NOT NULL DEFAULT '{}'");
    await _ensureColumn(db, 'users', 'is_active', 'INTEGER NOT NULL DEFAULT 1');
    await _ensureColumn(db, 'categories', 'code', "TEXT NOT NULL DEFAULT ''");
    await _ensureColumn(db, 'categories', 'subcategory', "TEXT NOT NULL DEFAULT ''");
    await _ensureColumn(db, 'products', 'brand', "TEXT NOT NULL DEFAULT 'Umum'");
    await _ensureColumn(db, 'products', 'wholesale_price', 'INTEGER NOT NULL DEFAULT 0');
    await _ensureColumn(db, 'products', 'reseller_price', 'INTEGER NOT NULL DEFAULT 0');
    await _ensureColumn(db, 'products', 'max_stock', 'INTEGER NOT NULL DEFAULT 500');
    await _ensureColumn(db, 'products', 'description', "TEXT NOT NULL DEFAULT ''");
    await _ensureColumn(db, 'customers', 'code', "TEXT NOT NULL DEFAULT ''");
    await _ensureColumn(db, 'customers', 'email', "TEXT NOT NULL DEFAULT ''");
    await _ensureColumn(db, 'customers', 'customer_type', "TEXT NOT NULL DEFAULT 'Reguler'");
    await _ensureColumn(db, 'customers', 'special_discount_pct', 'REAL NOT NULL DEFAULT 0');
    await _ensureColumn(db, 'customers', 'credit_limit', 'INTEGER NOT NULL DEFAULT 0');
    await _ensureColumn(db, 'suppliers', 'code', "TEXT NOT NULL DEFAULT ''");
    await _ensureColumn(db, 'suppliers', 'email', "TEXT NOT NULL DEFAULT ''");
    await _ensureColumn(db, 'purchases', 'supplier_invoice_number', "TEXT NOT NULL DEFAULT ''");
    await _ensureColumn(db, 'purchases', 'discount_amount', 'INTEGER NOT NULL DEFAULT 0');
    await _ensureColumn(db, 'purchases', 'tax_amount', 'INTEGER NOT NULL DEFAULT 0');
    await _ensureColumn(db, 'purchases', 'extra_cost', 'INTEGER NOT NULL DEFAULT 0');
    await _ensureColumn(db, 'stock_movements', 'warehouse_name', "TEXT NOT NULL DEFAULT 'Gudang Utama'");
    await _ensureColumn(db, 'cash_entries', 'account_name', "TEXT NOT NULL DEFAULT 'Kas Utama'");
    await _ensureColumn(db, 'debts', 'due_date', 'TEXT');
    await _seedRestaurantTables(db);
    await _seedCoaAndDefaults(db);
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
      CREATE TABLE IF NOT EXISTS store_settings (
        id INTEGER PRIMARY KEY,
        settings_json TEXT NOT NULL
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

    await db.execute('''
      CREATE TABLE IF NOT EXISTS categories (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL DEFAULT '',
        name TEXT NOT NULL,
        subcategory TEXT NOT NULL DEFAULT '',
        description TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS units (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        base_unit TEXT NOT NULL,
        conversion_ratio INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS warehouses (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        address TEXT NOT NULL DEFAULT '',
        pic TEXT NOT NULL DEFAULT '',
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS master_entries (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        extra TEXT NOT NULL DEFAULT ''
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
        brand TEXT NOT NULL DEFAULT 'Umum',
        buy_price INTEGER NOT NULL,
        sell_price INTEGER NOT NULL,
        wholesale_price INTEGER NOT NULL DEFAULT 0,
        reseller_price INTEGER NOT NULL DEFAULT 0,
        stock INTEGER NOT NULL,
        min_stock INTEGER NOT NULL,
        max_stock INTEGER NOT NULL DEFAULT 500,
        unit TEXT NOT NULL DEFAULT 'PCS',
        description TEXT NOT NULL DEFAULT '',
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS warehouse_stocks (
        warehouse_id TEXT NOT NULL,
        product_id TEXT NOT NULL,
        stock INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (warehouse_id, product_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS customers (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL DEFAULT '',
        name TEXT NOT NULL,
        phone TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        customer_type TEXT NOT NULL DEFAULT 'Reguler',
        special_discount_pct REAL NOT NULL DEFAULT 0,
        credit_limit INTEGER NOT NULL DEFAULT 0,
        notes TEXT NOT NULL DEFAULT '',
        total_spent INTEGER NOT NULL DEFAULT 0,
        receivable_balance INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS suppliers (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL DEFAULT '',
        name TEXT NOT NULL,
        phone TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        address TEXT NOT NULL DEFAULT '',
        contact_person TEXT NOT NULL DEFAULT '',
        total_purchased INTEGER NOT NULL DEFAULT 0,
        payable_balance INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchase_orders_doc (
        id TEXT PRIMARY KEY,
        po_number TEXT NOT NULL UNIQUE,
        supplier_id TEXT NOT NULL,
        supplier_name TEXT NOT NULL,
        created_at TEXT NOT NULL,
        items_json TEXT NOT NULL,
        discount_amount INTEGER NOT NULL DEFAULT 0,
        tax_amount INTEGER NOT NULL DEFAULT 0,
        total_amount INTEGER NOT NULL,
        status TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS goods_receipts (
        id TEXT PRIMARY KEY,
        receipt_number TEXT NOT NULL UNIQUE,
        po_number TEXT NOT NULL DEFAULT '',
        supplier_name TEXT NOT NULL,
        warehouse_id TEXT NOT NULL,
        warehouse_name TEXT NOT NULL,
        created_at TEXT NOT NULL,
        items_json TEXT NOT NULL,
        status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS purchases (
        id TEXT PRIMARY KEY,
        purchase_number TEXT NOT NULL UNIQUE,
        supplier_invoice_number TEXT NOT NULL DEFAULT '',
        supplier_id TEXT NOT NULL,
        supplier_name TEXT NOT NULL,
        created_at TEXT NOT NULL,
        items_json TEXT NOT NULL,
        discount_amount INTEGER NOT NULL DEFAULT 0,
        tax_amount INTEGER NOT NULL DEFAULT 0,
        extra_cost INTEGER NOT NULL DEFAULT 0,
        total_amount INTEGER NOT NULL,
        paid_amount INTEGER NOT NULL,
        status TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sales_orders (
        id TEXT PRIMARY KEY,
        order_number TEXT NOT NULL UNIQUE,
        customer_id TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        created_at TEXT NOT NULL,
        items_json TEXT NOT NULL,
        total_amount INTEGER NOT NULL,
        status TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS deliveries (
        id TEXT PRIMARY KEY,
        delivery_number TEXT NOT NULL UNIQUE,
        sales_order_number TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        expedition TEXT NOT NULL,
        created_at TEXT NOT NULL,
        items_json TEXT NOT NULL,
        status TEXT NOT NULL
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
        warehouse_name TEXT NOT NULL DEFAULT 'Gudang Utama',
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
      CREATE TABLE IF NOT EXISTS stock_transfers (
        id TEXT PRIMARY KEY,
        transfer_number TEXT NOT NULL UNIQUE,
        from_warehouse_id TEXT NOT NULL,
        from_warehouse_name TEXT NOT NULL,
        to_warehouse_id TEXT NOT NULL,
        to_warehouse_name TEXT NOT NULL,
        product_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        quantity INTEGER NOT NULL,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS stock_opnames (
        id TEXT PRIMARY KEY,
        opname_number TEXT NOT NULL UNIQUE,
        created_at TEXT NOT NULL,
        items_json TEXT NOT NULL,
        status TEXT NOT NULL,
        username TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS cash_entries (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        account_name TEXT NOT NULL DEFAULT 'Kas Utama',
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
        due_date TEXT,
        status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS accounts (
        id TEXT PRIMARY KEY,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        opening_balance INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS journal_entries (
        id TEXT PRIMARY KEY,
        journal_number TEXT NOT NULL UNIQUE,
        date TEXT NOT NULL,
        description TEXT NOT NULL,
        reference TEXT NOT NULL,
        lines_json TEXT NOT NULL,
        username TEXT NOT NULL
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

    await db.execute('''
      CREATE TABLE IF NOT EXISTS printer_configs (
        doc_type TEXT PRIMARY KEY,
        config_json TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS print_queue (
        id TEXT PRIMARY KEY,
        doc_type TEXT NOT NULL,
        reference_number TEXT NOT NULL,
        content_text TEXT NOT NULL,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL,
        error_message TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS restaurant_tables (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        zone TEXT NOT NULL,
        capacity INTEGER NOT NULL,
        status TEXT NOT NULL,
        guest_count INTEGER NOT NULL DEFAULT 0,
        active_order_number TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS kitchen_orders (
        id TEXT PRIMARY KEY,
        order_number TEXT NOT NULL,
        table_name TEXT NOT NULL,
        order_type TEXT NOT NULL,
        items_json TEXT NOT NULL,
        status TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _seedCoaAndDefaults(Database db) async {
    final coaCount = (await db.rawQuery('SELECT COUNT(*) AS c FROM accounts')).first['c'] as int? ?? 0;
    if (coaCount == 0) {
      final defaultCoa = [
        ('acc_101', '101', 'Kas Utama', 'Aset', 5000000),
        ('acc_102', '102', 'Bank BCA', 'Aset', 15000000),
        ('acc_103', '103', 'Piutang Usaha', 'Aset', 0),
        ('acc_104', '104', 'Persediaan Barang', 'Aset', 10000000),
        ('acc_201', '201', 'Hutang Usaha', 'Kewajiban', 0),
        ('acc_202', '202', 'Hutang Pajak PPN', 'Kewajiban', 0),
        ('acc_301', '301', 'Modal Pemilik', 'Modal', 30000000),
        ('acc_401', '401', 'Pendapatan Penjualan', 'Pendapatan', 0),
        ('acc_501', '501', 'Harga Pokok Penjualan', 'HPP', 0),
        ('acc_601', '601', 'Beban Listrik & Air', 'Beban', 0),
        ('acc_602', '602', 'Beban Gaji Karyawan', 'Beban', 0),
        ('acc_603', '603', 'Beban Operasional Lainnya', 'Beban', 0),
      ];
      for (final a in defaultCoa) {
        await db.insert('accounts', {
          'id': a.$1,
          'code': a.$2,
          'name': a.$3,
          'type': a.$4,
          'opening_balance': a.$5,
          'is_active': 1,
        });
      }
    }

    final whCount = (await db.rawQuery('SELECT COUNT(*) AS c FROM warehouses')).first['c'] as int? ?? 0;
    if (whCount == 0) {
      await db.insert('warehouses', {
        'id': 'wh_1',
        'code': 'GDG-01',
        'name': 'Gudang Utama',
        'address': 'Lokasi Toko Pusat',
        'pic': 'Admin Gudang',
        'is_active': 1,
      });
      await db.insert('warehouses', {
        'id': 'wh_2',
        'code': 'GDG-02',
        'name': 'Gudang Cabang',
        'address': 'Area Penyimpanan 2',
        'pic': 'Kepala Gudang',
        'is_active': 1,
      });
    }

    final unitCount = (await db.rawQuery('SELECT COUNT(*) AS c FROM units')).first['c'] as int? ?? 0;
    if (unitCount == 0) {
      for (final u in [
        ('u_pcs', 'PCS', 'PCS', 1),
        ('u_box', 'BOX', 'PCS', 12),
        ('u_dus', 'DUS', 'PCS', 24),
        ('u_karton', 'KARTON', 'PCS', 48),
      ]) {
        await db.insert('units', {
          'id': u.$1,
          'name': u.$2,
          'base_unit': u.$3,
          'conversion_ratio': u.$4,
        });
      }
    }

    final masterCount = (await db.rawQuery('SELECT COUNT(*) AS c FROM master_entries')).first['c'] as int? ?? 0;
    if (masterCount == 0) {
      for (final m in [
        ('me_b1', 'brand', 'BR-01', 'Acaresto House', ''),
        ('me_t1', 'tax', 'PPN', 'PPN 10%', '10'),
        ('me_bk1', 'bank', 'BCA', 'Bank BCA 123-456-7890', 'Acaresto'),
        ('me_pm1', 'payment_method', 'QRIS', 'QRIS / E-Wallet', ''),
        ('me_pm2', 'payment_method', 'DEBIT', 'Kartu Debit', ''),
        ('me_cur1', 'currency', 'IDR', 'Indonesian Rupiah', 'Rp'),
        ('me_exp1', 'expedition', 'JNE', 'JNE Express', 'Reguler/YES'),
      ]) {
        await db.insert('master_entries', {
          'id': m.$1,
          'type': m.$2,
          'code': m.$3,
          'name': m.$4,
          'extra': m.$5,
        });
      }
    }
  }

  Future<void> _seedInitialStoreData(Database db) async {
    final cats = await db.query('categories');
    if (cats.isNotEmpty) return;

    final categories = [
      ('cat_makanan', 'K-01', 'Makanan Utama', 'Menu Paket', 'Menu utama'),
      ('cat_minuman', 'K-02', 'Minuman & Kopi', 'Kopi & Non-Kopi', 'Minuman'),
      ('cat_snack', 'K-03', 'Cemilan & Roti', 'Pastry', 'Makanan ringan'),
      ('cat_retail', 'K-04', 'Produk Kemasan', 'Retail', 'Kemasan siap jual'),
    ];
    for (final c in categories) {
      await db.insert('categories', {
        'id': c.$1,
        'code': c.$2,
        'name': c.$3,
        'subcategory': c.$4,
        'description': c.$5,
      });
    }

    final products = [
      ('p1', 'BRG-001', '8991001001', 'Wagyu Rendang Donburi', 'cat_makanan', 'Makanan Utama', 68000, 128000, 115000, 110000, 24, 5, 'PCS'),
      ('p2', 'BRG-002', '8991001002', 'Crispy Duck Sambal Matah', 'cat_makanan', 'Makanan Utama', 62000, 115000, 105000, 100000, 18, 5, 'PCS'),
      ('p3', 'BRG-003', '8991001003', 'Salmon Mentai Aburi', 'cat_makanan', 'Makanan Utama', 60000, 112000, 100000, 96000, 15, 5, 'PCS'),
      ('p4', 'BRG-004', '8991001004', 'Nasi Goreng Kampung Iga', 'cat_makanan', 'Makanan Utama', 48000, 92000, 85000, 80000, 30, 8, 'PCS'),
      ('p5', 'BRG-005', '8991002001', 'Es Kopi Susu Gula Aren', 'cat_minuman', 'Minuman & Kopi', 14000, 34000, 30000, 28000, 65, 15, 'PCS'),
      ('p6', 'BRG-006', '8991002002', 'Matcha Yuzu Sparkle', 'cat_minuman', 'Minuman & Kopi', 18000, 42000, 38000, 35000, 40, 10, 'PCS'),
      ('p7', 'BRG-007', '8991003001', 'Truffle Parmesan Fries', 'cat_snack', 'Cemilan & Roti', 20000, 48000, 42000, 40000, 35, 8, 'PCS'),
      ('p8', 'BRG-008', '8991003002', 'Klepon Lava Cake', 'cat_snack', 'Cemilan & Roti', 22000, 52000, 46000, 44000, 20, 5, 'PCS'),
      ('p9', 'BRG-009', '8991004001', 'Arabika Gayo 250gr', 'cat_retail', 'Produk Kemasan', 55000, 95000, 85000, 80000, 12, 4, 'BOX'),
      ('p10', 'BRG-010', '8991004002', 'Sambal Roa Botol 200ml', 'cat_retail', 'Produk Kemasan', 25000, 45000, 40000, 38000, 3, 5, 'PCS'),
    ];
    for (final pr in products) {
      await db.insert('products', {
        'id': pr.$1,
        'sku': pr.$2,
        'barcode': pr.$3,
        'name': pr.$4,
        'category_id': pr.$5,
        'category_name': pr.$6,
        'brand': 'Acaresto House',
        'buy_price': pr.$7,
        'sell_price': pr.$8,
        'wholesale_price': pr.$9,
        'reseller_price': pr.$10,
        'stock': pr.$11,
        'min_stock': pr.$12,
        'max_stock': 500,
        'unit': pr.$13,
        'description': '',
        'is_active': 1,
      });
      await db.insert('warehouse_stocks', {
        'warehouse_id': 'wh_1',
        'product_id': pr.$1,
        'stock': pr.$11,
      });
    }

    await db.insert('customers', {
      'id': 'cust_umum',
      'code': 'PLG-000',
      'name': 'Pelanggan Umum',
      'phone': '-',
      'email': '-',
      'address': '-',
      'customer_type': 'Reguler',
      'special_discount_pct': 0,
      'credit_limit': 0,
      'notes': 'Walk-in customer',
      'total_spent': 0,
      'receivable_balance': 0,
    });
    await db.insert('customers', {
      'id': 'cust_1',
      'code': 'PLG-001',
      'name': 'Budi Santoso',
      'phone': '0812-8899-1122',
      'email': 'budi@contoh.id',
      'address': 'Jl. Gatot Subroto No. 45',
      'customer_type': 'Grosir',
      'special_discount_pct': 5,
      'credit_limit': 5000000,
      'notes': 'Member Grosir',
      'total_spent': 450000,
      'receivable_balance': 0,
    });

    await db.insert('suppliers', {
      'id': 'sup_1',
      'code': 'SUP-001',
      'name': 'PT Pangan Segar Nusantara',
      'phone': '021-555-0192',
      'email': 'sales@pangansegar.id',
      'address': 'Kawasan Industri Pulogadung, Jakarta',
      'contact_person': 'Andi Wijaya',
      'total_purchased': 2400000,
      'payable_balance': 0,
    });
    await db.insert('suppliers', {
      'id': 'sup_2',
      'code': 'SUP-002',
      'name': 'Roastery Kopi Gayo Mandiri',
      'phone': '0813-4455-6677',
      'email': 'order@gayoroastery.id',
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

  Future<void> _postDoubleEntryJournal(
    DatabaseExecutor db, {
    required String reference,
    required String description,
    required List<JournalLine> lines,
    required String username,
  }) async {
    final totalD = lines.fold<int>(0, (s, l) => s + l.debit);
    final totalC = lines.fold<int>(0, (s, l) => s + l.credit);
    if (totalD != totalC || totalD <= 0) {
      throw StateError('Jurnal tidak seimbang (Debit: $totalD, Kredit: $totalC).');
    }
    final existing = await db.query(
      'journal_entries',
      where: 'reference = ?',
      whereArgs: [reference],
    );
    if (existing.isNotEmpty) return; // Prevent duplicate journal posting

    final now = DateTime.now();
    await db.insert('journal_entries', {
      'id': 'jrn_${now.microsecondsSinceEpoch}',
      'journal_number': 'JRN-${now.millisecondsSinceEpoch % 1000000}',
      'date': now.toIso8601String(),
      'description': description,
      'reference': reference,
      'lines_json': jsonEncode(lines.map((l) => l.toJson()).toList()),
      'username': username,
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

  // --- Company Profile & Settings ---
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

  Future<StoreSettings> loadStoreSettings(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('store_settings', where: 'id = 1');
      if (rows.isEmpty) return const StoreSettings();
      return StoreSettings.fromJson(
        jsonDecode(rows.first['settings_json'] as String) as Map<String, dynamic>,
      );
    } finally {
      await db.close();
    }
  }

  Future<void> saveStoreSettings(String dbName, StoreSettings settings) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'store_settings',
        {'id': 1, 'settings_json': jsonEncode(settings.toJson())},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  // --- Master Data: Categories, Units, Warehouses, Master Entries, Products ---
  Future<List<StoreCategory>> loadCategories(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('categories', orderBy: 'name ASC');
      return rows
          .map((r) => StoreCategory(
                id: r['id'] as String,
                code: (r['code'] as String?) ?? '',
                name: r['name'] as String,
                subcategory: (r['subcategory'] as String?) ?? '',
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
          'code': category.code,
          'name': category.name,
          'subcategory': category.subcategory,
          'description': category.description,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  Future<void> deleteCategory(String dbName, String id) async {
    final db = await _openDb(dbName);
    try {
      await db.delete('categories', where: 'id = ?', whereArgs: [id]);
    } finally {
      await db.close();
    }
  }

  Future<List<StoreUnit>> loadUnits(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('units', orderBy: 'name ASC');
      return rows
          .map((r) => StoreUnit(
                id: r['id'] as String,
                name: r['name'] as String,
                baseUnit: r['base_unit'] as String,
                conversionRatio: r['conversion_ratio'] as int,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveUnit(String dbName, StoreUnit unit) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'units',
        {
          'id': unit.id,
          'name': unit.name,
          'base_unit': unit.baseUnit,
          'conversion_ratio': unit.conversionRatio,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  Future<List<Warehouse>> loadWarehouses(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('warehouses', orderBy: 'code ASC');
      return rows
          .map((r) => Warehouse(
                id: r['id'] as String,
                code: r['code'] as String,
                name: r['name'] as String,
                address: (r['address'] as String?) ?? '',
                pic: (r['pic'] as String?) ?? '',
                isActive: (r['is_active'] as int? ?? 1) == 1,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveWarehouse(String dbName, Warehouse wh) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'warehouses',
        {
          'id': wh.id,
          'code': wh.code,
          'name': wh.name,
          'address': wh.address,
          'pic': wh.pic,
          'is_active': wh.isActive ? 1 : 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  Future<List<MasterItemEntry>> loadMasterEntries(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('master_entries', orderBy: 'type ASC, name ASC');
      return rows
          .map((r) => MasterItemEntry(
                id: r['id'] as String,
                type: r['type'] as String,
                code: r['code'] as String,
                name: r['name'] as String,
                extra: (r['extra'] as String?) ?? '',
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveMasterEntry(String dbName, MasterItemEntry entry) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'master_entries',
        {
          'id': entry.id,
          'type': entry.type,
          'code': entry.code,
          'name': entry.name,
          'extra': entry.extra,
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
                brand: (r['brand'] as String?) ?? 'Umum',
                buyPrice: r['buy_price'] as int,
                sellPrice: r['sell_price'] as int,
                wholesalePrice: (r['wholesale_price'] as int?) ?? 0,
                resellerPrice: (r['reseller_price'] as int?) ?? 0,
                stock: r['stock'] as int,
                minStock: r['min_stock'] as int,
                maxStock: (r['max_stock'] as int?) ?? 500,
                unit: (r['unit'] as String?) ?? 'PCS',
                description: (r['description'] as String?) ?? '',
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
            'brand': product.brand,
            'buy_price': product.buyPrice,
            'sell_price': product.sellPrice,
            'wholesale_price': product.wholesalePrice,
            'reseller_price': product.resellerPrice,
            'stock': product.stock,
            'min_stock': product.minStock,
            'max_stock': product.maxStock,
            'unit': product.unit,
            'description': product.description,
            'is_active': product.isActive ? 1 : 0,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await txn.insert(
          'warehouse_stocks',
          {
            'warehouse_id': 'wh_1',
            'product_id': product.id,
            'stock': product.stock,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        await _writeAudit(
          txn,
          actorUsername,
          'SAVE_PRODUCT',
          'Simpan barang ${product.name} (${product.sku})',
        );
      });
    } finally {
      await db.close();
    }
  }

  Future<void> deleteProduct(
    String dbName,
    String productId,
    String actorUsername,
  ) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        await txn.delete('products', where: 'id = ?', whereArgs: [productId]);
        await _writeAudit(txn, actorUsername, 'DELETE_PRODUCT', 'Hapus barang $productId');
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
                code: (r['code'] as String?) ?? '',
                name: r['name'] as String,
                phone: (r['phone'] as String?) ?? '',
                email: (r['email'] as String?) ?? '',
                address: (r['address'] as String?) ?? '',
                customerType: (r['customer_type'] as String?) ?? 'Reguler',
                specialDiscountPct:
                    (r['special_discount_pct'] as num?)?.toDouble() ?? 0,
                creditLimit: r['credit_limit'] as int? ?? 0,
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
          'code': c.code,
          'name': c.name,
          'phone': c.phone,
          'email': c.email,
          'address': c.address,
          'customer_type': c.customerType,
          'special_discount_pct': c.specialDiscountPct,
          'credit_limit': c.creditLimit,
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
                code: (r['code'] as String?) ?? '',
                name: r['name'] as String,
                phone: (r['phone'] as String?) ?? '',
                email: (r['email'] as String?) ?? '',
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
          'code': s.code,
          'name': s.name,
          'phone': s.phone,
          'email': s.email,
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

  // --- POS Checkout (Transactional + Double-Entry Accounting!) ---
  Future<SaleTransaction> checkoutSale({
    required String dbName,
    required SaleTransaction sale,
    required bool allowNegativeStock,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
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
            'warehouse_name': 'Gudang Utama',
            'type': 'Penjualan',
            'quantity_change': -item.quantity,
            'stock_after': nextStock,
            'reference': sale.invoiceNumber,
            'note': 'Penjualan POS',
            'created_at': sale.createdAt.toIso8601String(),
            'username': sale.cashierUsername,
          });
        }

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

        final netCashIn =
            (sale.cashPaid - sale.changeAmount).clamp(0, sale.totalAmount);
        if (netCashIn > 0) {
          await txn.insert('cash_entries', {
            'id': 'ce_${DateTime.now().microsecondsSinceEpoch}',
            'type': 'Masuk',
            'category': 'Penjualan POS',
            'account_name': 'Kas Utama',
            'amount': netCashIn,
            'description': 'Pembayaran tunai ${sale.invoiceNumber}',
            'reference': sale.invoiceNumber,
            'created_at': sale.createdAt.toIso8601String(),
            'username': sale.cashierUsername,
          });
        }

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
            'due_date':
                sale.createdAt.add(const Duration(days: 30)).toIso8601String(),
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

        // Double-Entry Journal for Sale + COGS
        final journalLines = <JournalLine>[];
        if (netCashIn > 0) {
          journalLines.add(JournalLine(
              accountCode: '101', accountName: 'Kas Utama', debit: netCashIn));
        }
        if (sale.nonCashPaid > 0) {
          journalLines.add(JournalLine(
              accountCode: '102',
              accountName: 'Bank BCA',
              debit: sale.nonCashPaid));
        }
        if (unpaid > 0) {
          journalLines.add(JournalLine(
              accountCode: '103', accountName: 'Piutang Usaha', debit: unpaid));
        }
        final revenue = sale.totalAmount - sale.taxAmount;
        if (revenue > 0) {
          journalLines.add(JournalLine(
              accountCode: '401',
              accountName: 'Pendapatan Penjualan',
              credit: revenue));
        }
        if (sale.taxAmount > 0) {
          journalLines.add(JournalLine(
              accountCode: '202',
              accountName: 'Hutang Pajak PPN',
              credit: sale.taxAmount));
        }
        final cogs = sale.totalCogs;
        if (cogs > 0) {
          journalLines.add(JournalLine(
              accountCode: '501',
              accountName: 'Harga Pokok Penjualan',
              debit: cogs));
          journalLines.add(JournalLine(
              accountCode: '104',
              accountName: 'Persediaan Barang',
              credit: cogs));
        }

        if (journalLines.isNotEmpty) {
          await _postDoubleEntryJournal(
            txn,
            reference: sale.invoiceNumber,
            description: 'Penjualan ${sale.invoiceNumber} (${sale.customerName})',
            lines: journalLines,
            username: sale.cashierUsername,
          );
        }

        await _writeAudit(
          txn,
          sale.cashierUsername,
          'POS_SALE',
          'Transaksi ${sale.invoiceNumber} senilai Rp ${sale.totalAmount}',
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
              'warehouse_name': 'Gudang Utama',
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
            'account_name': 'Kas Utama',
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

  // --- Sales Orders & Deliveries ---
  Future<List<SalesOrder>> loadSalesOrders(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('sales_orders', orderBy: 'created_at DESC');
      return rows
          .map((r) => SalesOrder(
                id: r['id'] as String,
                orderNumber: r['order_number'] as String,
                customerId: r['customer_id'] as String,
                customerName: r['customer_name'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                items: decodeSaleItems(r['items_json'] as String),
                totalAmount: r['total_amount'] as int,
                status: r['status'] as String,
                notes: (r['notes'] as String?) ?? '',
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveSalesOrder(String dbName, SalesOrder so) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'sales_orders',
        {
          'id': so.id,
          'order_number': so.orderNumber,
          'customer_id': so.customerId,
          'customer_name': so.customerName,
          'created_at': so.createdAt.toIso8601String(),
          'items_json': encodeSaleItems(so.items),
          'total_amount': so.totalAmount,
          'status': so.status,
          'notes': so.notes,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  Future<List<DeliveryOrder>> loadDeliveries(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('deliveries', orderBy: 'created_at DESC');
      return rows
          .map((r) => DeliveryOrder(
                id: r['id'] as String,
                deliveryNumber: r['delivery_number'] as String,
                salesOrderNumber: r['sales_order_number'] as String,
                customerName: r['customer_name'] as String,
                expedition: r['expedition'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                items: decodeSaleItems(r['items_json'] as String),
                status: r['status'] as String,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveDelivery(String dbName, DeliveryOrder del) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'deliveries',
        {
          'id': del.id,
          'delivery_number': del.deliveryNumber,
          'sales_order_number': del.salesOrderNumber,
          'customer_name': del.customerName,
          'expedition': del.expedition,
          'created_at': del.createdAt.toIso8601String(),
          'items_json': encodeSaleItems(del.items),
          'status': del.status,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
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

  // --- Purchasing: PO Docs, Goods Receipts, Purchase Invoices ---
  Future<List<PurchaseOrderDoc>> loadPurchaseOrderDocs(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows =
          await db.query('purchase_orders_doc', orderBy: 'created_at DESC');
      return rows
          .map((r) => PurchaseOrderDoc(
                id: r['id'] as String,
                poNumber: r['po_number'] as String,
                supplierId: r['supplier_id'] as String,
                supplierName: r['supplier_name'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                items: decodeSaleItems(r['items_json'] as String),
                discountAmount: r['discount_amount'] as int? ?? 0,
                taxAmount: r['tax_amount'] as int? ?? 0,
                totalAmount: r['total_amount'] as int,
                status: r['status'] as String,
                notes: (r['notes'] as String?) ?? '',
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> savePurchaseOrderDoc(
      String dbName, PurchaseOrderDoc po) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'purchase_orders_doc',
        {
          'id': po.id,
          'po_number': po.poNumber,
          'supplier_id': po.supplierId,
          'supplier_name': po.supplierName,
          'created_at': po.createdAt.toIso8601String(),
          'items_json': encodeSaleItems(po.items),
          'discount_amount': po.discountAmount,
          'tax_amount': po.taxAmount,
          'total_amount': po.totalAmount,
          'status': po.status,
          'notes': po.notes,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  Future<List<GoodsReceipt>> loadGoodsReceipts(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('goods_receipts', orderBy: 'created_at DESC');
      return rows
          .map((r) => GoodsReceipt(
                id: r['id'] as String,
                receiptNumber: r['receipt_number'] as String,
                poNumber: (r['po_number'] as String?) ?? '',
                supplierName: r['supplier_name'] as String,
                warehouseId: r['warehouse_id'] as String,
                warehouseName: r['warehouse_name'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                items: decodeSaleItems(r['items_json'] as String),
                status: r['status'] as String,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> recordGoodsReceipt({
    required String dbName,
    required GoodsReceipt receipt,
    required String actorUsername,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        for (final item in receipt.items) {
          final rows = await txn.query(
            'products',
            where: 'id = ?',
            whereArgs: [item.productId],
          );
          if (rows.isEmpty) continue;
          final nextStock = (rows.first['stock'] as int) + item.quantity;
          await txn.update(
            'products',
            {'stock': nextStock},
            where: 'id = ?',
            whereArgs: [item.productId],
          );
          await txn.insert('stock_movements', {
            'id': 'sm_gr_${DateTime.now().microsecondsSinceEpoch}_${item.productId}',
            'product_id': item.productId,
            'product_name': item.productName,
            'warehouse_name': receipt.warehouseName,
            'type': 'Penerimaan',
            'quantity_change': item.quantity,
            'stock_after': nextStock,
            'reference': receipt.receiptNumber,
            'note': 'Penerimaan barang (${receipt.supplierName})',
            'created_at': receipt.createdAt.toIso8601String(),
            'username': actorUsername,
          });
        }
        await txn.insert('goods_receipts', {
          'id': receipt.id,
          'receipt_number': receipt.receiptNumber,
          'po_number': receipt.poNumber,
          'supplier_name': receipt.supplierName,
          'warehouse_id': receipt.warehouseId,
          'warehouse_name': receipt.warehouseName,
          'created_at': receipt.createdAt.toIso8601String(),
          'items_json': encodeSaleItems(receipt.items),
          'status': receipt.status,
        });
        if (receipt.poNumber.isNotEmpty) {
          await txn.update(
            'purchase_orders_doc',
            {'status': receipt.status == 'Penuh' ? 'Selesai' : 'Diterima Sebagian'},
            where: 'po_number = ?',
            whereArgs: [receipt.poNumber],
          );
        }
        await _writeAudit(
          txn,
          actorUsername,
          'GOODS_RECEIPT',
          'Penerimaan ${receipt.receiptNumber} (${receipt.items.length} item)',
        );
      });
    } finally {
      await db.close();
    }
  }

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
            'warehouse_name': 'Gudang Utama',
            'type': 'Pembelian',
            'quantity_change': item.quantity,
            'stock_after': nextStock,
            'reference': purchase.purchaseNumber,
            'note': 'Faktur Pembelian ${purchase.supplierName}',
            'created_at': purchase.createdAt.toIso8601String(),
            'username': actorUsername,
          });
        }

        await txn.insert('purchases', {
          'id': purchase.id,
          'purchase_number': purchase.purchaseNumber,
          'supplier_invoice_number': purchase.supplierInvoiceNumber,
          'supplier_id': purchase.supplierId,
          'supplier_name': purchase.supplierName,
          'created_at': purchase.createdAt.toIso8601String(),
          'items_json': encodeSaleItems(purchase.items),
          'discount_amount': purchase.discountAmount,
          'tax_amount': purchase.taxAmount,
          'extra_cost': purchase.extraCost,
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
            'account_name': 'Kas Utama',
            'amount': purchase.paidAmount,
            'description':
                'Pembelian ${purchase.purchaseNumber} (${purchase.supplierName})',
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
            'due_date':
                purchase.createdAt.add(const Duration(days: 30)).toIso8601String(),
            'status': 'Belum Lunas',
          });
        }

        await txn.rawUpdate(
          'UPDATE suppliers SET total_purchased = total_purchased + ?, payable_balance = payable_balance + ? WHERE id = ?',
          [purchase.totalAmount, remaining, purchase.supplierId],
        );

        // Double-Entry Journal for Purchase
        final lines = <JournalLine>[
          JournalLine(
              accountCode: '104',
              accountName: 'Persediaan Barang',
              debit: purchase.totalAmount),
          if (purchase.paidAmount > 0)
            JournalLine(
                accountCode: '101',
                accountName: 'Kas Utama',
                credit: purchase.paidAmount),
          if (remaining > 0)
            JournalLine(
                accountCode: '201',
                accountName: 'Hutang Usaha',
                credit: remaining),
        ];
        await _postDoubleEntryJournal(
          txn,
          reference: purchase.purchaseNumber,
          description:
              'Pembelian ${purchase.purchaseNumber} (${purchase.supplierName})',
          lines: lines,
          username: actorUsername,
        );

        await _writeAudit(
          txn,
          actorUsername,
          'PURCHASE',
          'Faktur Pembelian ${purchase.purchaseNumber} Rp ${purchase.totalAmount}',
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
                supplierInvoiceNumber:
                    (r['supplier_invoice_number'] as String?) ?? '',
                supplierId: r['supplier_id'] as String,
                supplierName: r['supplier_name'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                items: decodeSaleItems(r['items_json'] as String),
                discountAmount: r['discount_amount'] as int? ?? 0,
                taxAmount: r['tax_amount'] as int? ?? 0,
                extraCost: r['extra_cost'] as int? ?? 0,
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
            'warehouse_name': 'Gudang Utama',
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
          'account_name': 'Kas Utama',
          'amount': ret.totalAmount,
          'description':
              '${ret.returnNumber} (${ret.referenceNumber}): ${ret.reason}',
          'reference': ret.returnNumber,
          'created_at': ret.createdAt.toIso8601String(),
          'username': actorUsername,
        });

        if (ret.totalAmount > 0) {
          await _postDoubleEntryJournal(
            txn,
            reference: ret.returnNumber,
            description: 'Retur ${ret.type} ${ret.returnNumber}',
            lines: isSalesReturn
                ? [
                    JournalLine(
                        accountCode: '401',
                        accountName: 'Pendapatan Penjualan',
                        debit: ret.totalAmount),
                    JournalLine(
                        accountCode: '101',
                        accountName: 'Kas Utama',
                        credit: ret.totalAmount),
                  ]
                : [
                    JournalLine(
                        accountCode: '101',
                        accountName: 'Kas Utama',
                        debit: ret.totalAmount),
                    JournalLine(
                        accountCode: '104',
                        accountName: 'Persediaan Barang',
                        credit: ret.totalAmount),
                  ],
            username: actorUsername,
          );
        }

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

  // --- Inventory: Adjust, Transfers, Opname, Stock Card ---
  Future<void> adjustStock({
    required String dbName,
    required Product product,
    required int quantityChange,
    required String type,
    String warehouseName = 'Gudang Utama',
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
          'warehouse_name': warehouseName,
          'type': type,
          'quantity_change': quantityChange,
          'stock_after': next,
          'reference': 'STK-${DateTime.now().millisecondsSinceEpoch % 10000}',
          'note': note,
          'created_at': DateTime.now().toIso8601String(),
          'username': actorUsername,
        });

        await _writeAudit(
          txn,
          actorUsername,
          'STOCK_$type',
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
                warehouseName:
                    (r['warehouse_name'] as String?) ?? 'Gudang Utama',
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

  Future<List<StockTransfer>> loadStockTransfers(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('stock_transfers', orderBy: 'created_at DESC');
      return rows
          .map((r) => StockTransfer(
                id: r['id'] as String,
                transferNumber: r['transfer_number'] as String,
                fromWarehouseId: r['from_warehouse_id'] as String,
                fromWarehouseName: r['from_warehouse_name'] as String,
                toWarehouseId: r['to_warehouse_id'] as String,
                toWarehouseName: r['to_warehouse_name'] as String,
                productId: r['product_id'] as String,
                productName: r['product_name'] as String,
                quantity: r['quantity'] as int,
                status: r['status'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveStockTransfer(
    String dbName,
    StockTransfer transfer,
    String actorUsername,
  ) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        await txn.insert(
          'stock_transfers',
          {
            'id': transfer.id,
            'transfer_number': transfer.transferNumber,
            'from_warehouse_id': transfer.fromWarehouseId,
            'from_warehouse_name': transfer.fromWarehouseName,
            'to_warehouse_id': transfer.toWarehouseId,
            'to_warehouse_name': transfer.toWarehouseName,
            'product_id': transfer.productId,
            'product_name': transfer.productName,
            'quantity': transfer.quantity,
            'status': transfer.status,
            'created_at': transfer.createdAt.toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _writeAudit(
          txn,
          actorUsername,
          'STOCK_TRANSFER',
          '${transfer.transferNumber}: ${transfer.quantity}x ${transfer.productName} (${transfer.fromWarehouseName} -> ${transfer.toWarehouseName})',
        );
      });
    } finally {
      await db.close();
    }
  }

  Future<List<StockOpnameSession>> loadStockOpnames(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('stock_opnames', orderBy: 'created_at DESC');
      return rows
          .map((r) => StockOpnameSession(
                id: r['id'] as String,
                opnameNumber: r['opname_number'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                items: (jsonDecode(r['items_json'] as String) as List<dynamic>)
                    .map((e) =>
                        StockOpnameItem.fromJson(e as Map<String, dynamic>))
                    .toList(),
                status: r['status'] as String,
                username: r['username'] as String,
                notes: (r['notes'] as String?) ?? '',
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveAndApproveOpname({
    required String dbName,
    required StockOpnameSession session,
    required bool approveImmediately,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        final finalStatus = approveImmediately ? 'Disetujui' : 'Draft';
        await txn.insert(
          'stock_opnames',
          {
            'id': session.id,
            'opname_number': session.opnameNumber,
            'created_at': session.createdAt.toIso8601String(),
            'items_json':
                jsonEncode(session.items.map((i) => i.toJson()).toList()),
            'status': finalStatus,
            'username': session.username,
            'notes': session.notes,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        if (approveImmediately) {
          for (final item in session.items) {
            if (item.difference == 0) continue;
            await txn.update(
              'products',
              {'stock': item.physicalStock},
              where: 'id = ?',
              whereArgs: [item.productId],
            );
            await txn.insert('stock_movements', {
              'id': 'sm_op_${DateTime.now().microsecondsSinceEpoch}_${item.productId}',
              'product_id': item.productId,
              'product_name': item.productName,
              'warehouse_name': 'Gudang Utama',
              'type': 'Opname',
              'quantity_change': item.difference,
              'stock_after': item.physicalStock,
              'reference': session.opnameNumber,
              'note': 'Stok Opname disetujui',
              'created_at': DateTime.now().toIso8601String(),
              'username': session.username,
            });
          }
          await _writeAudit(
            txn,
            session.username,
            'APPROVE_OPNAME',
            'Setujui Stok Opname ${session.opnameNumber}',
          );
        }
      });
    } finally {
      await db.close();
    }
  }

  // --- Cash, Bank, Debts, & Accounting ---
  Future<List<CashEntry>> loadCashEntries(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('cash_entries', orderBy: 'created_at DESC');
      return rows
          .map((r) => CashEntry(
                id: r['id'] as String,
                type: r['type'] as String,
                category: r['category'] as String,
                accountName: (r['account_name'] as String?) ?? 'Kas Utama',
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
          'account_name': entry.accountName,
          'amount': entry.amount,
          'description': entry.description,
          'reference': entry.reference,
          'created_at': entry.createdAt.toIso8601String(),
          'username': entry.username,
        });

        final ref = 'CASH-${entry.createdAt.microsecondsSinceEpoch}';
        if (entry.type == 'Masuk') {
          await _postDoubleEntryJournal(
            txn,
            reference: ref,
            description: '${entry.category}: ${entry.description}',
            lines: [
              JournalLine(
                  accountCode: '101',
                  accountName: 'Kas Utama',
                  debit: entry.amount),
              JournalLine(
                  accountCode: '301',
                  accountName: 'Modal Pemilik',
                  credit: entry.amount),
            ],
            username: entry.username,
          );
        } else if (entry.type == 'Keluar') {
          await _postDoubleEntryJournal(
            txn,
            reference: ref,
            description: '${entry.category}: ${entry.description}',
            lines: [
              JournalLine(
                  accountCode: '603',
                  accountName: 'Beban Operasional Lainnya',
                  debit: entry.amount),
              JournalLine(
                  accountCode: '101',
                  accountName: 'Kas Utama',
                  credit: entry.amount),
            ],
            username: entry.username,
          );
        } else if (entry.type == 'Transfer') {
          await _postDoubleEntryJournal(
            txn,
            reference: ref,
            description: 'Transfer Kas/Bank: ${entry.description}',
            lines: [
              JournalLine(
                  accountCode: '102',
                  accountName: 'Bank BCA',
                  debit: entry.amount),
              JournalLine(
                  accountCode: '101',
                  accountName: 'Kas Utama',
                  credit: entry.amount),
            ],
            username: entry.username,
          );
        }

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
                dueDate: r['due_date'] != null
                    ? DateTime.parse(r['due_date'] as String)
                    : null,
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
          'account_name': 'Kas Utama',
          'amount': amount,
          'description':
              '${debt.type} ${debt.referenceNumber} (${debt.partyName})',
          'reference': debt.referenceNumber,
          'created_at': DateTime.now().toIso8601String(),
          'username': actorUsername,
        });

        await _postDoubleEntryJournal(
          txn,
          reference: 'PAY-${debt.referenceNumber}-${DateTime.now().microsecondsSinceEpoch}',
          description: 'Pembayaran ${debt.type} ${debt.referenceNumber}',
          lines: isHutang
              ? [
                  JournalLine(
                      accountCode: '201',
                      accountName: 'Hutang Usaha',
                      debit: amount),
                  JournalLine(
                      accountCode: '101',
                      accountName: 'Kas Utama',
                      credit: amount),
                ]
              : [
                  JournalLine(
                      accountCode: '101',
                      accountName: 'Kas Utama',
                      debit: amount),
                  JournalLine(
                      accountCode: '103',
                      accountName: 'Piutang Usaha',
                      credit: amount),
                ],
          username: actorUsername,
        );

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

  Future<List<AccountCoa>> loadAccounts(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('accounts', orderBy: 'code ASC');
      return rows
          .map((r) => AccountCoa(
                id: r['id'] as String,
                code: r['code'] as String,
                name: r['name'] as String,
                type: r['type'] as String,
                openingBalance: r['opening_balance'] as int? ?? 0,
                isActive: (r['is_active'] as int? ?? 1) == 1,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveAccount(String dbName, AccountCoa acc) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'accounts',
        {
          'id': acc.id,
          'code': acc.code,
          'name': acc.name,
          'type': acc.type,
          'opening_balance': acc.openingBalance,
          'is_active': acc.isActive ? 1 : 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  Future<List<JournalEntry>> loadJournals(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('journal_entries', orderBy: 'date DESC');
      return rows
          .map((r) => JournalEntry(
                id: r['id'] as String,
                journalNumber: r['journal_number'] as String,
                date: DateTime.parse(r['date'] as String),
                description: r['description'] as String,
                reference: r['reference'] as String,
                lines: (jsonDecode(r['lines_json'] as String) as List<dynamic>)
                    .map((e) => JournalLine.fromJson(e as Map<String, dynamic>))
                    .toList(),
                username: r['username'] as String,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> postManualJournal(String dbName, JournalEntry entry) async {
    if (!entry.isBalanced) {
      throw StateError('Total Debit dan Kredit harus seimbang.');
    }
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        await txn.insert('journal_entries', {
          'id': entry.id,
          'journal_number': entry.journalNumber,
          'date': entry.date.toIso8601String(),
          'description': entry.description,
          'reference': entry.reference,
          'lines_json':
              jsonEncode(entry.lines.map((l) => l.toJson()).toList()),
          'username': entry.username,
        });
        await _writeAudit(
          txn,
          entry.username,
          'MANUAL_JOURNAL',
          '${entry.journalNumber}: ${entry.description} (Rp ${entry.totalDebit})',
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

  // --- Audit Logs, Integrity, Backup & Restore ---
  Future<List<AuditLog>> loadAuditLogs(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows =
          await db.query('audit_logs', orderBy: 'created_at DESC', limit: 250);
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

  Future<String> checkIntegrity(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final res = await db.rawQuery('PRAGMA integrity_check');
      return res.first.values.first.toString();
    } finally {
      await db.close();
    }
  }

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
    final backupName =
        '${p.basenameWithoutExtension(normalized)}_backup_$stamp.db';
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

  // --- Mini Printer Configs & Print Queue ---
  Future<Map<DocumentPrintType, MiniPrinterConfig>> loadPrinterConfigs(
    String dbName,
  ) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('printer_configs');
      final result = <DocumentPrintType, MiniPrinterConfig>{};
      for (final type in DocumentPrintType.values) {
        result[type] = const MiniPrinterConfig();
      }
      for (final r in rows) {
        final key = r['doc_type'] as String;
        final match = DocumentPrintType.values.where((t) => t.key == key);
        if (match.isNotEmpty) {
          result[match.first] = MiniPrinterConfig.fromJson(
            jsonDecode(r['config_json'] as String) as Map<String, dynamic>,
          );
        }
      }
      return result;
    } finally {
      await db.close();
    }
  }

  Future<void> savePrinterConfig({
    required String dbName,
    required DocumentPrintType docType,
    required MiniPrinterConfig config,
    required String actorUsername,
  }) async {
    final db = await _openDb(dbName);
    try {
      await db.transaction((txn) async {
        await txn.insert(
          'printer_configs',
          {
            'doc_type': docType.key,
            'config_json': jsonEncode(config.toJson()),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await _writeAudit(
          txn,
          actorUsername,
          'SAVE_PRINTER_CONFIG',
          'Simpan pengaturan Mini Printer (${docType.label}) -> ${config.selectedPrinterName}',
        );
      });
    } finally {
      await db.close();
    }
  }

  Future<List<PrintQueueItem>> loadPrintQueue(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('print_queue', orderBy: 'created_at DESC');
      return rows
          .map((r) => PrintQueueItem(
                id: r['id'] as String,
                docType: r['doc_type'] as String,
                referenceNumber: r['reference_number'] as String,
                contentText: r['content_text'] as String,
                status: r['status'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
                errorMessage: (r['error_message'] as String?) ?? '',
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> enqueuePrintJob(String dbName, PrintQueueItem item) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'print_queue',
        {
          'id': item.id,
          'doc_type': item.docType,
          'reference_number': item.referenceNumber,
          'content_text': item.contentText,
          'status': item.status,
          'created_at': item.createdAt.toIso8601String(),
          'error_message': item.errorMessage,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  Future<void> _seedRestaurantTables(Database db) async {
    final cnt = (await db.rawQuery('SELECT COUNT(*) AS c FROM restaurant_tables')).first['c'] as int? ?? 0;
    if (cnt > 0) return;
    final tables = [
      ('t1', 'Meja 01', 'Indoor', 2, 'Tersedia'),
      ('t2', 'Meja 02', 'Indoor', 4, 'Tersedia'),
      ('t3', 'Meja 03', 'Indoor', 4, 'Tersedia'),
      ('t4', 'Meja 04', 'Indoor', 6, 'Tersedia'),
      ('t5', 'Meja 05', 'Indoor', 2, 'Tersedia'),
      ('t6', 'Meja 06', 'Indoor', 4, 'Tersedia'),
      ('t7', 'Patio 01', 'Outdoor Patio', 4, 'Tersedia'),
      ('t8', 'Patio 02', 'Outdoor Patio', 4, 'Tersedia'),
      ('t9', 'VIP Anggrek', 'VIP Room', 8, 'Tersedia'),
      ('t10', 'VIP Cendana', 'VIP Room', 10, 'Tersedia'),
    ];
    for (final t in tables) {
      await db.insert('restaurant_tables', {
        'id': t.$1,
        'name': t.$2,
        'zone': t.$3,
        'capacity': t.$4,
        'status': t.$5,
        'guest_count': 0,
        'active_order_number': null,
      });
    }
  }

  Future<List<RestaurantTableRecord>> loadRestaurantTables(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('restaurant_tables', orderBy: 'id ASC');
      return rows
          .map((r) => RestaurantTableRecord(
                id: r['id'] as String,
                name: r['name'] as String,
                zone: r['zone'] as String,
                capacity: r['capacity'] as int,
                status: r['status'] as String,
                guestCount: r['guest_count'] as int? ?? 0,
                activeOrderNumber: r['active_order_number'] as String?,
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> saveRestaurantTable(
      String dbName, RestaurantTableRecord table) async {
    final db = await _openDb(dbName);
    try {
      await db.insert(
        'restaurant_tables',
        {
          'id': table.id,
          'name': table.name,
          'zone': table.zone,
          'capacity': table.capacity,
          'status': table.status,
          'guest_count': table.guestCount,
          'active_order_number': table.activeOrderNumber,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } finally {
      await db.close();
    }
  }

  Future<List<KitchenTicket>> loadKitchenTickets(String dbName) async {
    final db = await _openDb(dbName);
    try {
      final rows = await db.query('kitchen_orders', orderBy: 'created_at DESC');
      return rows
          .map((r) => KitchenTicket(
                id: r['id'] as String,
                orderNumber: r['order_number'] as String,
                tableName: r['table_name'] as String,
                orderType: r['order_type'] as String,
                items: decodeSaleItems(r['items_json'] as String),
                status: r['status'] as String,
                createdAt: DateTime.parse(r['created_at'] as String),
              ))
          .toList();
    } finally {
      await db.close();
    }
  }

  Future<void> insertKitchenTicket(String dbName, KitchenTicket ticket) async {
    final db = await _openDb(dbName);
    try {
      await db.insert('kitchen_orders', {
        'id': ticket.id,
        'order_number': ticket.orderNumber,
        'table_name': ticket.tableName,
        'order_type': ticket.orderType,
        'items_json': encodeSaleItems(ticket.items),
        'status': ticket.status,
        'created_at': ticket.createdAt.toIso8601String(),
      });
    } finally {
      await db.close();
    }
  }

  Future<void> updateKitchenTicketStatus(
    String dbName,
    String ticketId,
    String status,
  ) async {
    final db = await _openDb(dbName);
    try {
      await db.update(
        'kitchen_orders',
        {'status': status},
        where: 'id = ?',
        whereArgs: [ticketId],
      );
    } finally {
      await db.close();
    }
  }

  Future<void> markPrintJobPrinted(String dbName, String id) async {
    final db = await _openDb(dbName);
    try {
      await db.update(
        'print_queue',
        {'status': 'printed', 'error_message': ''},
        where: 'id = ?',
        whereArgs: [id],
      );
    } finally {
      await db.close();
    }
  }
}
