import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/company_profile.dart';
import '../models/printer_models.dart';
import '../models/store_models.dart';
import '../services/database_service.dart';
import '../services/printer_service.dart';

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
  final PrinterService printerService = const PrinterService();

  ThemeMode _themeMode = ThemeMode.dark;
  String _selectedMenuKey = 'dashboard';
  Widget? _subPage;

  // Auth & Multi-database state
  bool _isLoading = true;
  bool _isAuthenticated = false;
  List<String> _availableDatabases = ['database1.db'];
  String _activeDatabase = 'database1.db';
  String _activeDatabasePath = '';
  AppUser? _currentUser;
  CompanyProfile _companyProfile = CompanyProfile.defaultProfile;
  StoreSettings _storeSettings = const StoreSettings();

  // Store Data (per-database)
  List<StoreCategory> _categories = [];
  List<StoreUnit> _units = [];
  List<Warehouse> _warehouses = [];
  List<MasterItemEntry> _masterEntries = [];
  List<Product> _products = [];
  List<Customer> _customers = [];
  List<Supplier> _suppliers = [];
  List<PurchaseOrderDoc> _purchaseOrderDocs = [];
  List<GoodsReceipt> _goodsReceipts = [];
  List<PurchaseOrder> _purchases = [];
  List<SalesOrder> _salesOrders = [];
  List<DeliveryOrder> _deliveries = [];
  List<SaleTransaction> _sales = [];
  List<HeldTransaction> _heldTransactions = [];
  List<ReturnRecord> _returns = [];
  List<StockMovement> _stockMovements = [];
  List<StockTransfer> _stockTransfers = [];
  List<StockOpnameSession> _stockOpnames = [];
  List<CashEntry> _cashEntries = [];
  List<DebtRecord> _debts = [];
  List<AccountCoa> _accounts = [];
  List<JournalEntry> _journals = [];
  List<CashierShift> _shifts = [];
  List<AppUser> _users = [];
  List<AuditLog> _auditLogs = [];
  Map<DocumentPrintType, MiniPrinterConfig> _printerConfigs = {};
  List<PrintQueueItem> _printQueue = [];
  List<RestaurantTableRecord> _restaurantTables = [];
  List<KitchenTicket> _kitchenTickets = [];

  // Restaurant POS Order Type & Table State
  String _posOrderType = 'Dine-In'; // Dine-In, Takeaway, Delivery
  String _selectedTableId = 't1';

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
  String get selectedMenuKey => _selectedMenuKey;
  Widget? get subPage => _subPage;

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  List<String> get availableDatabases => List.unmodifiable(_availableDatabases);
  String get activeDatabase => _activeDatabase;
  String get activeDatabasePath => _activeDatabasePath;
  AppUser? get currentUser => _currentUser;
  String get currentUsername => _currentUser?.username ?? 'admin';
  UserPermissions get permissions =>
      _currentUser?.permissions ?? UserPermissions.adminAll;
  CompanyProfile get companyProfile => _companyProfile;
  StoreSettings get storeSettings => _storeSettings;

  List<StoreCategory> get categories => List.unmodifiable(_categories);
  List<StoreUnit> get units => List.unmodifiable(_units);
  List<Warehouse> get warehouses => List.unmodifiable(_warehouses);
  List<MasterItemEntry> get masterEntries => List.unmodifiable(_masterEntries);
  List<Product> get products => List.unmodifiable(_products);
  List<Customer> get customers => List.unmodifiable(_customers);
  List<Supplier> get suppliers => List.unmodifiable(_suppliers);
  List<PurchaseOrderDoc> get purchaseOrderDocs =>
      List.unmodifiable(_purchaseOrderDocs);
  List<GoodsReceipt> get goodsReceipts => List.unmodifiable(_goodsReceipts);
  List<PurchaseOrder> get purchases => List.unmodifiable(_purchases);
  List<SalesOrder> get salesOrders => List.unmodifiable(_salesOrders);
  List<DeliveryOrder> get deliveries => List.unmodifiable(_deliveries);
  List<SaleTransaction> get sales => List.unmodifiable(_sales);
  List<HeldTransaction> get heldTransactions =>
      List.unmodifiable(_heldTransactions);
  List<ReturnRecord> get returns => List.unmodifiable(_returns);
  List<StockMovement> get stockMovements => List.unmodifiable(_stockMovements);
  List<StockTransfer> get stockTransfers => List.unmodifiable(_stockTransfers);
  List<StockOpnameSession> get stockOpnames => List.unmodifiable(_stockOpnames);
  List<CashEntry> get cashEntries => List.unmodifiable(_cashEntries);
  List<DebtRecord> get debts => List.unmodifiable(_debts);
  List<AccountCoa> get accounts => List.unmodifiable(_accounts);
  List<JournalEntry> get journals => List.unmodifiable(_journals);
  List<CashierShift> get shifts => List.unmodifiable(_shifts);
  List<AppUser> get users => List.unmodifiable(_users);
  List<AuditLog> get auditLogs => List.unmodifiable(_auditLogs);
  List<PrintQueueItem> get printQueue => List.unmodifiable(_printQueue);
  List<PrintQueueItem> get pendingPrintQueue =>
      _printQueue.where((q) => q.status == 'queued').toList();
  List<RestaurantTableRecord> get restaurantTables =>
      List.unmodifiable(_restaurantTables);
  List<KitchenTicket> get kitchenTickets => List.unmodifiable(_kitchenTickets);
  int get activeKitchenCount => _kitchenTickets
      .where((k) => k.status == 'Menunggu' || k.status == 'Dimasak')
      .length;
  String get posOrderType => _posOrderType;
  String get selectedTableId => _selectedTableId;
  RestaurantTableRecord? get selectedTable {
    if (_restaurantTables.isEmpty) return null;
    return _restaurantTables.firstWhere(
      (t) => t.id == _selectedTableId,
      orElse: () => _restaurantTables.first,
    );
  }

  MiniPrinterConfig getPrinterConfig(DocumentPrintType type) =>
      _printerConfigs[type] ?? const MiniPrinterConfig();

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
    if (_customers.isEmpty) return null;
    if (_selectedCustomerId == null) return _customers.first;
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

  // Dashboard & Report KPIs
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

  int get totalPurchasesAmount =>
      _purchases.fold<int>(0, (sum, p) => sum + p.totalAmount);

  int get totalInventoryAssetValue => _products.fold<int>(
        0,
        (sum, p) => sum + (p.buyPrice * p.stock.clamp(0, 999999)),
      );

  List<Product> get lowStockProducts =>
      _products.where((p) => p.isLowStock && !p.isOutOfStock).toList();

  List<Product> get outOfStockProducts =>
      _products.where((p) => p.isOutOfStock).toList();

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

  // --- Full-Screen Navigation ---
  void selectMenu(String key) {
    _selectedMenuKey = key;
    _subPage = null;
    notifyListeners();
  }

  void openFullScreenPage(Widget page) {
    _subPage = page;
    notifyListeners();
  }

  void closeFullScreenPage() {
    _subPage = null;
    notifyListeners();
  }

  // --- Lifecycle ---
  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    try {
      _availableDatabases = await _db.listDatabases();
      if (!_availableDatabases.contains(_activeDatabase)) {
        _activeDatabase = _availableDatabases.first;
      }
      _activeDatabasePath = await _db.getDatabaseFilePath(_activeDatabase);
      _companyProfile = await _db.loadCompanyProfile(_activeDatabase);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectDatabaseForLogin(String dbName) async {
    _activeDatabase = dbName;
    _activeDatabasePath = await _db.getDatabaseFilePath(dbName);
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
    _activeDatabasePath = await _db.getDatabaseFilePath(dbName);
    _currentUser = user;
    _selectedMenuKey = 'dashboard';
    _subPage = null;
    await reloadAllData();
    _isAuthenticated = true;
    notifyListeners();
    return true;
  }

  void logout() {
    _isAuthenticated = false;
    _currentUser = null;
    _subPage = null;
    _posCart.clear();
    notifyListeners();
  }

  Future<void> reloadAllData() async {
    _companyProfile = await _db.loadCompanyProfile(_activeDatabase);
    _storeSettings = await _db.loadStoreSettings(_activeDatabase);
    _taxPercent = _storeSettings.defaultTaxPct;
    _categories = await _db.loadCategories(_activeDatabase);
    _units = await _db.loadUnits(_activeDatabase);
    _warehouses = await _db.loadWarehouses(_activeDatabase);
    _masterEntries = await _db.loadMasterEntries(_activeDatabase);
    _products = await _db.loadProducts(_activeDatabase);
    _customers = await _db.loadCustomers(_activeDatabase);
    _suppliers = await _db.loadSuppliers(_activeDatabase);
    _purchaseOrderDocs = await _db.loadPurchaseOrderDocs(_activeDatabase);
    _goodsReceipts = await _db.loadGoodsReceipts(_activeDatabase);
    _purchases = await _db.loadPurchases(_activeDatabase);
    _salesOrders = await _db.loadSalesOrders(_activeDatabase);
    _deliveries = await _db.loadDeliveries(_activeDatabase);
    _sales = await _db.loadSales(_activeDatabase);
    _heldTransactions = await _db.loadHeldTransactions(_activeDatabase);
    _returns = await _db.loadReturns(_activeDatabase);
    _stockMovements = await _db.loadStockMovements(_activeDatabase);
    _stockTransfers = await _db.loadStockTransfers(_activeDatabase);
    _stockOpnames = await _db.loadStockOpnames(_activeDatabase);
    _cashEntries = await _db.loadCashEntries(_activeDatabase);
    _debts = await _db.loadDebts(_activeDatabase);
    _accounts = await _db.loadAccounts(_activeDatabase);
    _journals = await _db.loadJournals(_activeDatabase);
    _shifts = await _db.loadShifts(_activeDatabase);
    _users = await _db.loadUsers(_activeDatabase);
    _auditLogs = await _db.loadAuditLogs(_activeDatabase);
    _printerConfigs = await _db.loadPrinterConfigs(_activeDatabase);
    _printQueue = await _db.loadPrintQueue(_activeDatabase);
    _restaurantTables = await _db.loadRestaurantTables(_activeDatabase);
    _kitchenTickets = await _db.loadKitchenTickets(_activeDatabase);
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
    _activeDatabasePath = await _db.getDatabaseFilePath(created);
    _companyProfile = profile;
    notifyListeners();
    return created;
  }

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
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
    final cust = selectedCustomer;
    if (cust != null && cust.specialDiscountPct > 0) {
      _discountPercent = cust.specialDiscountPct;
    }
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

  String? addToPosCart(Product product, {int qty = 1, String? priceTier}) {
    final existingIdx =
        _posCart.indexWhere((line) => line.product.id == product.id);
    final currentQty = existingIdx >= 0 ? _posCart[existingIdx].quantity : 0;
    final nextQty = currentQty + qty;

    if (nextQty > product.stock && !permissions.allowNegativeStock) {
      return 'Stok ${product.name} tidak mencukupi (tersedia: ${product.stock}).';
    }

    final custType = selectedCustomer?.customerType ?? 'Reguler';
    final tier = priceTier ??
        (custType == 'Grosir' || custType == 'Reseller' ? custType : 'Eceran');

    if (existingIdx >= 0) {
      _posCart[existingIdx].quantity = nextQty;
    } else {
      _posCart.add(PosCartLine(product: product, quantity: qty, priceTier: tier));
    }
    notifyListeners();
    return null;
  }

  String? scanBarcodeAndAdd(String barcode) {
    final code = barcode.trim().toLowerCase();
    if (code.isEmpty) return 'Masukkan barcode atau kode barang.';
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

  void updatePosCartTier(String productId, String tier) {
    final idx = _posCart.indexWhere((l) => l.product.id == productId);
    if (idx >= 0) {
      _posCart[idx].priceTier = tier;
      notifyListeners();
    }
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
                sellPrice: l.activeUnitPrice,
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
    final invoiceNumber = '${_storeSettings.invoicePrefix}-$dateTag-$seq';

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
                sellPrice: l.activeUnitPrice,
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

    // Send to Kitchen Display & mark Dine-In table occupied
    final tbl = selectedTable;
    final tableLabel =
        _posOrderType == 'Dine-In' && tbl != null ? tbl.name : _posOrderType;
    await _db.insertKitchenTicket(
      _activeDatabase,
      KitchenTicket(
        id: 'kt_${now.microsecondsSinceEpoch}',
        orderNumber: sale.invoiceNumber,
        tableName: tableLabel,
        orderType: _posOrderType,
        items: sale.items,
        status: 'Menunggu',
        createdAt: now,
      ),
    );
    if (_posOrderType == 'Dine-In' && tbl != null) {
      tbl.status = 'Terisi';
      tbl.activeOrderNumber = sale.invoiceNumber;
      if (tbl.guestCount == 0) tbl.guestCount = 2;
      await _db.saveRestaurantTable(_activeDatabase, tbl);
    }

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

  // --- Master Data CRUD ---
  Future<void> saveCategory(StoreCategory category) async {
    await _db.saveCategory(_activeDatabase, category);
    await reloadAllData();
  }

  Future<void> deleteCategory(String id) async {
    await _db.deleteCategory(_activeDatabase, id);
    await reloadAllData();
  }

  Future<void> saveUnit(StoreUnit unit) async {
    await _db.saveUnit(_activeDatabase, unit);
    await reloadAllData();
  }

  Future<void> saveWarehouse(Warehouse wh) async {
    await _db.saveWarehouse(_activeDatabase, wh);
    await reloadAllData();
  }

  Future<void> saveMasterEntry(MasterItemEntry entry) async {
    await _db.saveMasterEntry(_activeDatabase, entry);
    await reloadAllData();
  }

  Future<void> saveProduct(Product product) async {
    await _db.saveProduct(_activeDatabase, product, currentUsername);
    await reloadAllData();
  }

  Future<void> deleteProduct(String id) async {
    await _db.deleteProduct(_activeDatabase, id, currentUsername);
    await reloadAllData();
  }

  Future<void> saveCustomer(Customer customer) async {
    await _db.saveCustomer(_activeDatabase, customer);
    await reloadAllData();
  }

  Future<void> saveSupplier(Supplier supplier) async {
    await _db.saveSupplier(_activeDatabase, supplier);
    await reloadAllData();
  }

  // --- Purchasing ---
  Future<void> savePurchaseOrderDoc(PurchaseOrderDoc po) async {
    await _db.savePurchaseOrderDoc(_activeDatabase, po);
    await reloadAllData();
  }

  Future<void> recordGoodsReceipt(GoodsReceipt receipt) async {
    await _db.recordGoodsReceipt(
      dbName: _activeDatabase,
      receipt: receipt,
      actorUsername: currentUsername,
    );
    await reloadAllData();
  }

  Future<void> recordPurchase({
    required Supplier supplier,
    String supplierInvoiceNumber = '',
    required List<SaleItemRecord> items,
    int discountAmount = 0,
    int taxAmount = 0,
    int extraCost = 0,
    required int paidAmount,
    String notes = '',
  }) async {
    final now = DateTime.now();
    final itemsTotal =
        items.fold<int>(0, (s, i) => s + (i.buyPrice * i.quantity));
    final total =
        (itemsTotal - discountAmount + taxAmount + extraCost).clamp(0, 999999999);
    final seq = (_purchases.length + 1).toString().padLeft(4, '0');
    final po = PurchaseOrder(
      id: 'po_${now.microsecondsSinceEpoch}',
      purchaseNumber: '${_storeSettings.purchasePrefix}-${now.year}-$seq',
      supplierInvoiceNumber: supplierInvoiceNumber,
      supplierId: supplier.id,
      supplierName: supplier.name,
      createdAt: now,
      items: items,
      discountAmount: discountAmount,
      taxAmount: taxAmount,
      extraCost: extraCost,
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

  // --- Sales Orders & Deliveries ---
  Future<void> saveSalesOrder(SalesOrder so) async {
    await _db.saveSalesOrder(_activeDatabase, so);
    await reloadAllData();
  }

  Future<void> saveDelivery(DeliveryOrder del) async {
    await _db.saveDelivery(_activeDatabase, del);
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
      (s, i) =>
          s + ((type == 'Penjualan' ? i.sellPrice : i.buyPrice) * i.quantity),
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

  // --- Inventory ---
  Future<void> adjustStock({
    required Product product,
    required int quantityChange,
    required String type,
    String warehouseName = 'Gudang Utama',
    required String note,
  }) async {
    await _db.adjustStock(
      dbName: _activeDatabase,
      product: product,
      quantityChange: quantityChange,
      type: type,
      warehouseName: warehouseName,
      note: note,
      actorUsername: currentUsername,
    );
    await reloadAllData();
  }

  Future<void> saveStockTransfer(StockTransfer transfer) async {
    await _db.saveStockTransfer(_activeDatabase, transfer, currentUsername);
    await reloadAllData();
  }

  Future<void> saveAndApproveOpname(
      StockOpnameSession session, bool approve) async {
    await _db.saveAndApproveOpname(
      dbName: _activeDatabase,
      session: session,
      approveImmediately: approve,
    );
    await reloadAllData();
  }

  // --- Finance & Accounting ---
  Future<void> addManualCashEntry({
    required String type,
    required String category,
    String accountName = 'Kas Utama',
    required int amount,
    required String description,
  }) async {
    final entry = CashEntry(
      id: 'ce_${DateTime.now().microsecondsSinceEpoch}',
      type: type,
      category: category,
      accountName: accountName,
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

  Future<void> saveAccount(AccountCoa acc) async {
    await _db.saveAccount(_activeDatabase, acc);
    await reloadAllData();
  }

  Future<void> postManualJournal(JournalEntry entry) async {
    await _db.postManualJournal(_activeDatabase, entry);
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

  // --- Users, Settings & Backup ---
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

  Future<void> saveStoreSettings(StoreSettings settings) async {
    _storeSettings = settings;
    _taxPercent = settings.defaultTaxPct;
    await _db.saveStoreSettings(_activeDatabase, settings);
    notifyListeners();
  }

  Future<String> checkDatabaseIntegrity() =>
      _db.checkIntegrity(_activeDatabase);

  Future<String> backupActiveDatabase() => _db.backupDatabase(_activeDatabase);

  Future<List<File>> listBackups() => _db.listBackups();

  Future<void> restoreBackup(String backupFilePath) async {
    await _db.restoreDatabase(_activeDatabase, backupFilePath);
    await reloadAllData();
  }

  // --- Mini Printer & Print Queue ---
  void setPosOrderType(String type) {
    _posOrderType = type;
    notifyListeners();
  }

  void setSelectedTable(String tableId) {
    _selectedTableId = tableId;
    notifyListeners();
  }

  Future<void> updateTableStatus(
    String tableId,
    String status, {
    int? guests,
  }) async {
    final idx = _restaurantTables.indexWhere((t) => t.id == tableId);
    if (idx < 0) return;
    _restaurantTables[idx].status = status;
    if (status == 'Tersedia' || status == 'Dibersihkan') {
      _restaurantTables[idx].guestCount = 0;
      _restaurantTables[idx].activeOrderNumber = null;
    } else if (guests != null) {
      _restaurantTables[idx].guestCount = guests;
    }
    await _db.saveRestaurantTable(_activeDatabase, _restaurantTables[idx]);
    notifyListeners();
  }

  Future<void> advanceKitchenTicket(String ticketId) async {
    final idx = _kitchenTickets.indexWhere((k) => k.id == ticketId);
    if (idx < 0) return;
    final t = _kitchenTickets[idx];
    String next = t.status;
    if (t.status == 'Menunggu') {
      next = 'Dimasak';
    } else if (t.status == 'Dimasak') {
      next = 'Siap Saji';
    } else if (t.status == 'Siap Saji') {
      next = 'Selesai';
      final tblIdx = _restaurantTables
          .indexWhere((tb) => tb.activeOrderNumber == t.orderNumber);
      if (tblIdx >= 0) {
        _restaurantTables[tblIdx].status = 'Dibersihkan';
        _restaurantTables[tblIdx].activeOrderNumber = null;
        _restaurantTables[tblIdx].guestCount = 0;
        await _db.saveRestaurantTable(
            _activeDatabase, _restaurantTables[tblIdx]);
      }
    }
    await _db.updateKitchenTicketStatus(_activeDatabase, t.id, next);
    await reloadAllData();
  }

  Future<void> savePrinterConfig(
    DocumentPrintType type,
    MiniPrinterConfig config,
  ) async {
    await _db.savePrinterConfig(
      dbName: _activeDatabase,
      docType: type,
      config: config,
      actorUsername: currentUsername,
    );
    await reloadAllData();
  }

  Future<PrinterConnectionResult> printSaleReceipt(
    SaleTransaction sale, {
    bool isReprint = false,
  }) async {
    final cfg = getPrinterConfig(DocumentPrintType.notaKasir);
    var content = printerService.formatSaleReceipt(
      config: cfg,
      company: _companyProfile,
      sale: sale,
    );
    if (isReprint) {
      content = '*** CETAK ULANG (REPRINT) ***\n$content';
    }
    final res = await printerService.printTextDocument(
      config: cfg,
      content: content,
    );
    if (!res.ok) {
      await _db.enqueuePrintJob(
        _activeDatabase,
        PrintQueueItem(
          id: 'pq_${DateTime.now().microsecondsSinceEpoch}',
          docType: DocumentPrintType.notaKasir.key,
          referenceNumber: sale.invoiceNumber,
          contentText: content,
          status: 'queued',
          createdAt: DateTime.now(),
          errorMessage: res.message,
        ),
      );
      await reloadAllData();
    }
    return res;
  }

  Future<PrinterConnectionResult> retryPrintQueueItem(
    PrintQueueItem item,
  ) async {
    final docType = DocumentPrintType.values.firstWhere(
      (t) => t.key == item.docType,
      orElse: () => DocumentPrintType.notaKasir,
    );
    final cfg = getPrinterConfig(docType);
    final res = await printerService.printTextDocument(
      config: cfg,
      content: item.contentText,
    );
    if (res.ok) {
      await _db.markPrintJobPrinted(_activeDatabase, item.id);
      await reloadAllData();
    }
    return res;
  }
}
