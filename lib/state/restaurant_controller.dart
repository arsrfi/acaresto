import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/company_profile.dart';
import '../models/store_models.dart';
import '../services/database_service.dart';

class RestaurantController extends ChangeNotifier {
  RestaurantController({
    DatabaseService? databaseService,
    bool skipInitialLoad = false,
  }) : _db = databaseService ?? DatabaseService() {
    if (!skipInitialLoad) {
      initialize();
    }
  }

  final DatabaseService _db;

  ThemeMode _themeMode = ThemeMode.dark;
  int _selectedNavIndex = 0;

  // Auth & Multi-database state
  bool _isLoading = true;
  bool _isAuthenticated = false;
  List<String> _availableDatabases = ['database1.db'];
  String _activeDatabase = 'database1.db';
  AppUser? _currentUser;
  CompanyProfile _companyProfile = CompanyProfile.defaultProfile;

  // Store Data (per-database)
  List<StoreCategory> _categories = [];
  List<Product> _products = [];
  List<Customer> _customers = [];
  List<Supplier> _suppliers = [];
  List<SaleTransaction> _sales = [];
  List<HeldTransaction> _heldTransactions = [];
  List<PurchaseOrder> _purchases = [];
  List<ReturnRecord> _returns = [];
  List<StockMovement> _stockMovements = [];
  List<CashEntry> _cashEntries = [];
  List<DebtRecord> _debts = [];
  List<CashierShift> _shifts = [];
  List<AppUser> _users = [];
  List<AuditLog> _auditLogs = [];

  // POS Cart State
  final List<PosCartLine> _posCart = [];
  String? _selectedCategoryId;
  String _posSearchQuery = '';
  String? _selectedCustomerId;
  double _discountPercent = 0;
  double _taxPercent = 10;

  // Getters
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  int get selectedNavIndex => _selectedNavIndex;

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  List<String> get availableDatabases => List.unmodifiable(_availableDatabases);
  String get activeDatabase => _activeDatabase;
  AppUser? get currentUser => _currentUser;
  String get currentUsername => _currentUser?.username ?? 'admin';
  UserPermissions get permissions =>
      _currentUser?.permissions ?? UserPermissions.adminAll;
  CompanyProfile get companyProfile => _companyProfile;

  List<StoreCategory> get categories => List.unmodifiable(_categories);
  List<Product> get products => List.unmodifiable(_products);
  List<Customer> get customers => List.unmodifiable(_customers);
  List<Supplier> get suppliers => List.unmodifiable(_suppliers);
  List<SaleTransaction> get sales => List.unmodifiable(_sales);
  List<HeldTransaction> get heldTransactions =>
      List.unmodifiable(_heldTransactions);
  List<PurchaseOrder> get purchases => List.unmodifiable(_purchases);
  List<ReturnRecord> get returns => List.unmodifiable(_returns);
  List<StockMovement> get stockMovements => List.unmodifiable(_stockMovements);
  List<CashEntry> get cashEntries => List.unmodifiable(_cashEntries);
  List<DebtRecord> get debts => List.unmodifiable(_debts);
  List<CashierShift> get shifts => List.unmodifiable(_shifts);
  List<AppUser> get users => List.unmodifiable(_users);
  List<AuditLog> get auditLogs => List.unmodifiable(_auditLogs);

  CashierShift? get activeShift {
    for (final s in _shifts) {
      if (s.status == 'open') return s;
    }
    return null;
  }

  // POS Getters
  List<PosCartLine> get posCart => List.unmodifiable(_posCart);
  String? get selectedCategoryId => _selectedCategoryId;
  String get posSearchQuery => _posSearchQuery;
  String? get selectedCustomerId => _selectedCustomerId;
  double get discountPercent => _discountPercent;
  double get taxPercent => _taxPercent;

  Customer? get selectedCustomer {
    if (_selectedCustomerId == null) {
      return _customers.isNotEmpty ? _customers.first : null;
    }
    return _customers.firstWhere(
      (c) => c.id == _selectedCustomerId,
      orElse: () => _customers.first,
    );
  }

  List<Product> get filteredPosProducts {
    final q = _posSearchQuery.trim().toLowerCase();
    return _products.where((p) {
      if (!p.isActive) return false;
      final matchesCat =
          _selectedCategoryId == null || p.categoryId == _selectedCategoryId;
      final matchesQ = q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.sku.toLowerCase().contains(q) ||
          p.barcode.toLowerCase().contains(q);
      return matchesCat && matchesQ;
    }).toList();
  }

  int get posTotalItems =>
      _posCart.fold<int>(0, (sum, line) => sum + line.quantity);

  int get posSubtotal =>
      _posCart.fold<int>(0, (sum, line) => sum + line.lineSubtotal);

  int get posDiscountAmount => (posSubtotal * (_discountPercent / 100)).round();

  int get posTaxable => (posSubtotal - posDiscountAmount).clamp(0, posSubtotal);

  int get posTaxAmount => (posTaxable * (_taxPercent / 100)).round();

  int get posGrandTotal => posTaxable + posTaxAmount;

  // Dashboard & Report KPIs (calculated from real SQLite data)
  List<SaleTransaction> get completedSales =>
      _sales.where((s) => s.status == 'completed').toList();

  int get todayRevenue {
    final now = DateTime.now();
    return completedSales
        .where((s) =>
            s.createdAt.year == now.year &&
            s.createdAt.month == now.month &&
            s.createdAt.day == now.day)
        .fold<int>(0, (sum, s) => sum + s.totalAmount);
  }

  int get todayTransactionsCount {
    final now = DateTime.now();
    return completedSales
        .where((s) =>
            s.createdAt.year == now.year &&
            s.createdAt.month == now.month &&
            s.createdAt.day == now.day)
        .length;
  }

  int get totalInventoryAssetValue => _products.fold<int>(
        0,
        (sum, p) => sum + (p.buyPrice * p.stock.clamp(0, 999999)),
      );

  List<Product> get lowStockProducts =>
      _products.where((p) => p.isLowStock).toList();

  int get totalReceivables => _debts
      .where((d) => d.type == 'Piutang' && d.status != 'Lunas')
      .fold<int>(0, (sum, d) => sum + d.remaining);

  int get totalPayables => _debts
      .where((d) => d.type == 'Hutang' && d.status != 'Lunas')
      .fold<int>(0, (sum, d) => sum + d.remaining);

  int get totalCashIn => _cashEntries
      .where((e) => e.type == 'Masuk')
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get totalCashOut => _cashEntries
      .where((e) => e.type == 'Keluar')
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get netCashBalance => totalCashIn - totalCashOut;

  int get totalGrossSales =>
      completedSales.fold<int>(0, (sum, s) => sum + s.totalAmount);

  int get totalCogs =>
      completedSales.fold<int>(0, (sum, s) => sum + s.totalCogs);

  int get totalGrossProfit => totalGrossSales - totalCogs;

  // --- Lifecycle ---
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    try {
      _availableDatabases = await _db.listDatabases();
      if (!_availableDatabases.contains(_activeDatabase)) {
        _activeDatabase = _availableDatabases.first;
      }
      _companyProfile = await _db.loadCompanyProfile(_activeDatabase);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectDatabaseForLogin(String dbName) async {
    _activeDatabase = dbName;
    _companyProfile = await _db.loadCompanyProfile(dbName);
    notifyListeners();
  }

  Future<bool> login({
    required String dbName,
    required String username,
    required String password,
  }) async {
    final user = await _db.authenticate(dbName, username, password);
    if (user == null) return false;

    _activeDatabase = dbName;
    _currentUser = user;
    _selectedNavIndex = 0;
    await reloadAllData();
    _isAuthenticated = true;
    notifyListeners();
    return true;
  }

  void logout() {
    _isAuthenticated = false;
    _currentUser = null;
    _posCart.clear();
    notifyListeners();
  }

  Future<void> reloadAllData() async {
    _companyProfile = await _db.loadCompanyProfile(_activeDatabase);
    _categories = await _db.loadCategories(_activeDatabase);
    _products = await _db.loadProducts(_activeDatabase);
    _customers = await _db.loadCustomers(_activeDatabase);
    _suppliers = await _db.loadSuppliers(_activeDatabase);
    _sales = await _db.loadSales(_activeDatabase);
    _heldTransactions = await _db.loadHeldTransactions(_activeDatabase);
    _purchases = await _db.loadPurchases(_activeDatabase);
    _returns = await _db.loadReturns(_activeDatabase);
    _stockMovements = await _db.loadStockMovements(_activeDatabase);
    _cashEntries = await _db.loadCashEntries(_activeDatabase);
    _debts = await _db.loadDebts(_activeDatabase);
    _shifts = await _db.loadShifts(_activeDatabase);
    _users = await _db.loadUsers(_activeDatabase);
    _auditLogs = await _db.loadAuditLogs(_activeDatabase);
    if (_customers.isNotEmpty && _selectedCustomerId == null) {
      _selectedCustomerId = _customers.first.id;
    }
    notifyListeners();
  }

  Future<String> createNewDatabase({
    required String dbName,
    required CompanyProfile profile,
  }) async {
    final created = await _db.createDatabase(
      dbName,
      profile,
      seedSampleData: true,
    );
    _availableDatabases = await _db.listDatabases();
    _activeDatabase = created;
    _companyProfile = profile;
    notifyListeners();
    return created;
  }

  // --- Theme & Navigation ---
  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setNavIndex(int index) {
    _selectedNavIndex = index;
    notifyListeners();
  }

  // --- POS Actions ---
  void setCategoryFilter(String? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setPosSearchQuery(String q) {
    _posSearchQuery = q;
    notifyListeners();
  }

  void setSelectedCustomer(String? customerId) {
    _selectedCustomerId = customerId;
    notifyListeners();
  }

  void setDiscountPercent(double pct) {
    _discountPercent = pct.clamp(0, 100);
    notifyListeners();
  }

  void setTaxPercent(double pct) {
    _taxPercent = pct.clamp(0, 100);
    notifyListeners();
  }

  String? addToPosCart(Product product, {int qty = 1}) {
    final existingIdx =
        _posCart.indexWhere((line) => line.product.id == product.id);
    final currentQty = existingIdx >= 0 ? _posCart[existingIdx].quantity : 0;
    final nextQty = currentQty + qty;

    if (nextQty > product.stock && !permissions.allowNegativeStock) {
      return 'Stok ${product.name} tidak mencukupi (tersedia: ${product.stock}).';
    }

    if (existingIdx >= 0) {
      _posCart[existingIdx].quantity = nextQty;
    } else {
      _posCart.add(PosCartLine(product: product, quantity: qty));
    }
    notifyListeners();
    return null;
  }

  String? scanBarcodeAndAdd(String barcode) {
    final code = barcode.trim().toLowerCase();
    if (code.isEmpty) return 'Masukkan barcode atau SKU.';
    final match = _products.where(
      (p) =>
          p.isActive &&
          (p.barcode.toLowerCase() == code || p.sku.toLowerCase() == code),
    );
    if (match.isEmpty) {
      return 'Barcode "$barcode" tidak ditemukan.';
    }
    return addToPosCart(match.first);
  }

  String? updatePosCartQty(String productId, int newQty) {
    final idx = _posCart.indexWhere((l) => l.product.id == productId);
    if (idx < 0) return null;
    if (newQty <= 0) {
      _posCart.removeAt(idx);
      notifyListeners();
      return null;
    }
    final stock = _posCart[idx].product.stock;
    if (newQty > stock && !permissions.allowNegativeStock) {
      return 'Maksimal stok tersedia: $stock';
    }
    _posCart[idx].quantity = newQty;
    notifyListeners();
    return null;
  }

  void clearPosCart() {
    _posCart.clear();
    _discountPercent = 0;
    notifyListeners();
  }

  Future<void> holdCurrentCart(String label) async {
    if (_posCart.isEmpty) return;
    final cust = selectedCustomer;
    final held = HeldTransaction(
      id: 'hold_${DateTime.now().microsecondsSinceEpoch}',
      label: label.trim().isEmpty ? 'Tertunda' : label.trim(),
      customerId: cust?.id,
      customerName: cust?.name ?? 'Pelanggan Umum',
      items: _posCart
          .map((l) => SaleItemRecord(
                productId: l.product.id,
                productName: l.product.name,
                barcode: l.product.barcode,
                quantity: l.quantity,
                buyPrice: l.product.buyPrice,
                sellPrice: l.product.sellPrice,
                discount: l.itemDiscount,
              ))
          .toList(),
      discountPercent: _discountPercent,
      createdAt: DateTime.now(),
    );
    await _db.saveHeldTransaction(_activeDatabase, held);
    clearPosCart();
    await reloadAllData();
  }

  Future<void> resumeHeldTransaction(HeldTransaction held) async {
    _posCart.clear();
    for (final item in held.items) {
      final prod = _products.where((p) => p.id == item.productId);
      if (prod.isNotEmpty) {
        _posCart.add(
          PosCartLine(
            product: prod.first,
            quantity: item.quantity,
            itemDiscount: item.discount,
          ),
        );
      }
    }
    _selectedCustomerId = held.customerId;
    _discountPercent = held.discountPercent;
    await _db.deleteHeldTransaction(_activeDatabase, held.id);
    await reloadAllData();
  }

  Future<SaleTransaction> checkoutPos({
    required int cashPaid,
    required int nonCashPaid,
    required String nonCashMethod,
    required String paymentType,
    String notes = '',
  }) async {
    if (_posCart.isEmpty) {
      throw StateError('Keranjang POS masih kosong.');
    }

    final now = DateTime.now();
    final dateTag =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final seq = (_sales.length + 1).toString().padLeft(4, '0');
    final invoiceNumber = 'INV-$dateTag-$seq';

    final totalPaid = cashPaid + nonCashPaid;
    final changeAmount =
        totalPaid > posGrandTotal ? totalPaid - posGrandTotal : 0;

    final cust = selectedCustomer;
    final sale = SaleTransaction(
      id: 'sale_${now.microsecondsSinceEpoch}',
      invoiceNumber: invoiceNumber,
      createdAt: now,
      customerId: cust?.id,
      customerName: cust?.name ?? 'Pelanggan Umum',
      cashierUsername: currentUsername,
      shiftId: activeShift?.id,
      items: _posCart
          .map((l) => SaleItemRecord(
                productId: l.product.id,
                productName: l.product.name,
                barcode: l.product.barcode,
                quantity: l.quantity,
                buyPrice: l.product.buyPrice,
                sellPrice: l.product.sellPrice,
                discount: l.itemDiscount,
              ))
          .toList(),
      subtotal: posSubtotal,
      discountAmount: posDiscountAmount,
      taxAmount: posTaxAmount,
      totalAmount: posGrandTotal,
      cashPaid: cashPaid,
      nonCashPaid: nonCashPaid,
      nonCashMethod: nonCashMethod,
      changeAmount: changeAmount,
      paymentType: paymentType,
      status: 'completed',
      notes: notes,
    );

    await _db.checkoutSale(
      dbName: _activeDatabase,
      sale: sale,
      allowNegativeStock: permissions.allowNegativeStock,
    );

    _posCart.clear();
    _discountPercent = 0;
    await reloadAllData();
    return sale;
  }

  Future<void> voidSaleTransaction({
    required SaleTransaction sale,
    required String reason,
  }) async {
    if (!permissions.canVoid) {
      throw StateError('Anda tidak memiliki hak akses pembatalan transaksi.');
    }
    await _db.voidSale(
      dbName: _activeDatabase,
      sale: sale,
      actorUsername: currentUsername,
      reason: reason,
    );
    await reloadAllData();
  }

  // --- Products & Categories ---
  Future<void> saveCategory(StoreCategory category) async {
    await _db.saveCategory(_activeDatabase, category);
    await reloadAllData();
  }

  Future<void> saveProduct(Product product) async {
    await _db.saveProduct(_activeDatabase, product, currentUsername);
    await reloadAllData();
  }

  Future<void> adjustStock({
    required Product product,
    required int quantityChange,
    required String type,
    required String note,
  }) async {
    await _db.adjustStock(
      dbName: _activeDatabase,
      product: product,
      quantityChange: quantityChange,
      type: type,
      note: note,
      actorUsername: currentUsername,
    );
    await reloadAllData();
  }

  // --- Customers & Suppliers ---
  Future<void> saveCustomer(Customer customer) async {
    await _db.saveCustomer(_activeDatabase, customer);
    await reloadAllData();
  }

  Future<void> saveSupplier(Supplier supplier) async {
    await _db.saveSupplier(_activeDatabase, supplier);
    await reloadAllData();
  }

  // --- Purchases & Returns ---
  Future<void> recordPurchase({
    required Supplier supplier,
    required List<SaleItemRecord> items,
    required int paidAmount,
    String notes = '',
  }) async {
    final now = DateTime.now();
    final total = items.fold<int>(0, (s, i) => s + (i.buyPrice * i.quantity));
    final seq = (_purchases.length + 1).toString().padLeft(4, '0');
    final po = PurchaseOrder(
      id: 'po_${now.microsecondsSinceEpoch}',
      purchaseNumber: 'PO-${now.year}-$seq',
      supplierId: supplier.id,
      supplierName: supplier.name,
      createdAt: now,
      items: items,
      totalAmount: total,
      paidAmount: paidAmount.clamp(0, total),
      status: paidAmount >= total ? 'Lunas' : 'Hutang',
      notes: notes,
    );
    await _db.recordPurchase(
      dbName: _activeDatabase,
      purchase: po,
      actorUsername: currentUsername,
    );
    await reloadAllData();
  }

  Future<void> recordReturn({
    required String type,
    required String referenceNumber,
    required String partyName,
    required List<SaleItemRecord> items,
    required String reason,
  }) async {
    final now = DateTime.now();
    final total = items.fold<int>(
      0,
      (s, i) => s + ((type == 'Penjualan' ? i.sellPrice : i.buyPrice) * i.quantity),
    );
    final seq = (_returns.length + 1).toString().padLeft(4, '0');
    final ret = ReturnRecord(
      id: 'ret_${now.microsecondsSinceEpoch}',
      returnNumber: 'RET-${now.year}-$seq',
      type: type,
      referenceNumber: referenceNumber,
      partyName: partyName,
      createdAt: now,
      items: items,
      totalAmount: total,
      reason: reason,
    );
    await _db.recordReturn(
      dbName: _activeDatabase,
      ret: ret,
      actorUsername: currentUsername,
    );
    await reloadAllData();
  }

  // --- Cash & Debts ---
  Future<void> addManualCashEntry({
    required String type,
    required String category,
    required int amount,
    required String description,
  }) async {
    final entry = CashEntry(
      id: 'ce_${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      category: category,
      amount: amount,
      description: description,
      reference: 'MANUAL',
      createdAt: DateTime.now(),
      username: currentUsername,
    );
    await _db.addManualCashEntry(_activeDatabase, entry);
    await reloadAllData();
  }

  Future<void> payDebt(DebtRecord debt, int amount) async {
    await _db.payDebt(
      dbName: _activeDatabase,
      debt: debt,
      amount: amount,
      actorUsername: currentUsername,
    );
    await reloadAllData();
  }

  // --- Shifts ---
  Future<void> openShift(int openingCash) async {
    await _db.openShift(
      dbName: _activeDatabase,
      cashierUsername: currentUsername,
      openingCash: openingCash,
    );
    await reloadAllData();
  }

  Future<void> closeActiveShift(int actualCash, String notes) async {
    final shift = activeShift;
    if (shift == null) return;
    await _db.closeShift(
      dbName: _activeDatabase,
      shift: shift,
      actualCash: actualCash,
      notes: notes,
    );
    await reloadAllData();
  }

  // --- Users & Settings & Backup ---
  Future<void> saveUser(AppUser user, {String? password}) async {
    await _db.saveUser(
      dbName: _activeDatabase,
      user: user,
      password: password,
      actorUsername: currentUsername,
    );
    await reloadAllData();
  }

  Future<void> updateCompanyProfile(CompanyProfile profile) async {
    _companyProfile = profile;
    await _db.saveCompanyProfile(_activeDatabase, profile);
    notifyListeners();
  }

  Future<void> updateCredentials({
    required String newUsername,
    required String newPassword,
  }) async {
    await _db.updateCredentials(
      dbName: _activeDatabase,
      currentUsername: currentUsername,
      newUsername: newUsername,
      newPassword: newPassword,
    );
    await reloadAllData();
  }

  Future<String> backupActiveDatabase() => _db.backupDatabase(_activeDatabase);

  Future<List<File>> listBackups() => _db.listBackups();

  Future<void> restoreBackup(String backupFilePath) async {
    await _db.restoreDatabase(_activeDatabase, backupFilePath);
    await reloadAllData();
  }
}
