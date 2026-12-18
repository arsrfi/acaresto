import 'package:material_ui/material_ui.dart';
import '../data/sample_data.dart';
import '../models/company_profile.dart';
import '../models/restaurant_models.dart';
import '../services/database_service.dart';

class RestaurantController extends ChangeNotifier {
  RestaurantController({
    DatabaseService? databaseService,
    bool skipInitialLoad = false,
  }) : _db = databaseService ?? DatabaseService() {
    _tables = SampleData.initialTables();
    _orders = SampleData.initialOrders();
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
  String _currentUsername = 'admin';
  CompanyProfile _companyProfile = CompanyProfile.defaultProfile;

  // Menu & filter state
  MenuCategory _selectedCategory = MenuCategory.all;
  String _searchQuery = '';
  String? _selectedTagFilter;

  // Cart & Order state
  final List<CartItem> _cart = [];
  OrderType _orderType = OrderType.dineIn;
  String _selectedTableId = 't2';
  String _promoCode = '';
  int _orderCounter = 1044;

  // Tables & Kitchen
  late List<RestaurantTable> _tables;
  late List<KitchenOrder> _orders;

  // Getters
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  int get selectedNavIndex => _selectedNavIndex;

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  List<String> get availableDatabases => List.unmodifiable(_availableDatabases);
  String get activeDatabase => _activeDatabase;
  String get currentUsername => _currentUsername;
  CompanyProfile get companyProfile => _companyProfile;

  MenuCategory get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  String? get selectedTagFilter => _selectedTagFilter;
  List<CartItem> get cart => List.unmodifiable(_cart);
  OrderType get orderType => _orderType;
  String get selectedTableId => _selectedTableId;
  String get promoCode => _promoCode;
  List<RestaurantTable> get tables => List.unmodifiable(_tables);
  List<KitchenOrder> get orders => List.unmodifiable(_orders);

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
    final ok = await _db.authenticate(dbName, username, password);
    if (!ok) return false;

    _activeDatabase = dbName;
    _currentUsername = username.trim();
    _companyProfile = await _db.loadCompanyProfile(dbName);
    _tables = await _db.loadTables(dbName);
    _orders = await _db.loadOrders(dbName);
    _orderCounter = 1044 + _orders.length;
    _cart.clear();
    _promoCode = '';
    _selectedNavIndex = 0;
    _isAuthenticated = true;
    notifyListeners();
    return true;
  }

  void logout() {
    _isAuthenticated = false;
    _cart.clear();
    _promoCode = '';
    notifyListeners();
  }

  Future<String> createNewDatabase({
    required String dbName,
    required CompanyProfile profile,
  }) async {
    final createdName = await _db.createDatabase(
      dbName,
      profile,
      seedSampleOrders: false,
    );
    _availableDatabases = await _db.listDatabases();
    _activeDatabase = createdName;
    _companyProfile = profile;
    notifyListeners();
    return createdName;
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
      currentUsername: _currentUsername,
      newUsername: newUsername,
      newPassword: newPassword,
    );
    _currentUsername = newUsername.trim();
    notifyListeners();
  }

  int get totalCartItems => _cart.fold<int>(0, (sum, item) => sum + item.quantity);

  int get subtotal => _cart.fold<int>(0, (sum, item) => sum + item.totalPrice);

  bool get hasValidPromo => _promoCode.trim().toUpperCase() == 'ACARESTO10';

  int get discountAmount => hasValidPromo ? (subtotal * 0.10).round() : 0;

  int get taxableAmount => (subtotal - discountAmount).clamp(0, subtotal);

  int get taxAmount => (taxableAmount * 0.10).round();

  int get serviceChargeAmount => (taxableAmount * 0.05).round();

  int get grandTotal => taxableAmount + taxAmount + serviceChargeAmount;

  RestaurantTable get selectedTable {
    return _tables.firstWhere(
      (t) => t.id == _selectedTableId,
      orElse: () => _tables.first,
    );
  }

  List<MenuItem> get filteredMenu {
    return SampleData.menuItems.where((item) {
      final matchesCategory = _selectedCategory == MenuCategory.all ||
          item.category == _selectedCategory;
      final q = _searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          item.name.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q) ||
          item.tags.any((t) => t.toLowerCase().contains(q));
      final matchesTag = _selectedTagFilter == null ||
          item.tags.contains(_selectedTagFilter);
      return matchesCategory && matchesQuery && matchesTag;
    }).toList();
  }

  int countByCategory(MenuCategory category) {
    if (category == MenuCategory.all) return SampleData.menuItems.length;
    return SampleData.menuItems.where((m) => m.category == category).length;
  }

  int get activeKitchenOrdersCount => _orders
      .where((o) =>
          o.status == KitchenStatus.pending ||
          o.status == KitchenStatus.cooking)
      .length;

  int get totalDailyRevenue =>
      _orders.fold<int>(0, (sum, order) => sum + order.total);

  int get totalOrdersCount => _orders.length;

  int get averageTicketSize =>
      _orders.isEmpty ? 0 : (totalDailyRevenue / _orders.length).round();

  int get occupiedTablesCount =>
      _tables.where((t) => t.status == TableStatus.occupied).length;

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  void setNavIndex(int index) {
    _selectedNavIndex = index;
    notifyListeners();
  }

  void setCategory(MenuCategory category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setTagFilter(String? tag) {
    _selectedTagFilter = _selectedTagFilter == tag ? null : tag;
    notifyListeners();
  }

  void setOrderType(OrderType type) {
    _orderType = type;
    notifyListeners();
  }

  void selectTable(String tableId) {
    _selectedTableId = tableId;
    notifyListeners();
  }

  bool applyPromoCode(String code) {
    _promoCode = code.trim().toUpperCase();
    notifyListeners();
    return hasValidPromo;
  }

  void clearPromoCode() {
    _promoCode = '';
    notifyListeners();
  }

  void addToCart(
    MenuItem item, {
    int quantity = 1,
    List<MenuAddOn> addOns = const [],
    String spiceLevel = 'Normal',
    String notes = '',
  }) {
    final addOnIds = addOns.map((a) => a.id).toList()..sort();
    final existingIndex = _cart.indexWhere((c) {
      final existingAddOnIds =
          c.selectedAddOns.map((a) => a.id).toList()..sort();
      return c.menuItem.id == item.id &&
          c.spiceLevel == spiceLevel &&
          c.notes == notes &&
          existingAddOnIds.join(',') == addOnIds.join(',');
    });

    if (existingIndex >= 0) {
      _cart[existingIndex].quantity += quantity;
    } else {
      _cart.add(
        CartItem(
          id: '${item.id}_${DateTime.now().microsecondsSinceEpoch}',
          menuItem: item,
          quantity: quantity,
          selectedAddOns: List.of(addOns),
          spiceLevel: spiceLevel,
          notes: notes,
        ),
      );
    }
    notifyListeners();
  }

  int quantityInCartForMenu(String menuItemId) {
    return _cart
        .where((c) => c.menuItem.id == menuItemId)
        .fold<int>(0, (sum, c) => sum + c.quantity);
  }

  void incrementCartItem(String cartItemId) {
    final index = _cart.indexWhere((c) => c.id == cartItemId);
    if (index >= 0) {
      _cart[index].quantity += 1;
      notifyListeners();
    }
  }

  void decrementCartItem(String cartItemId) {
    final index = _cart.indexWhere((c) => c.id == cartItemId);
    if (index >= 0) {
      if (_cart[index].quantity > 1) {
        _cart[index].quantity -= 1;
      } else {
        _cart.removeAt(index);
      }
      notifyListeners();
    }
  }

  void removeCartItem(String cartItemId) {
    _cart.removeWhere((c) => c.id == cartItemId);
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    _promoCode = '';
    notifyListeners();
  }

  Future<KitchenOrder> placeOrder({required String paymentMethod}) async {
    final orderNumber = '#ORD-${_orderCounter++}';
    final tableName = _orderType == OrderType.dineIn
        ? selectedTable.name
        : _orderType.label;

    final orderItems = _cart.map((c) {
      final parts = <String>[];
      if (c.spiceLevel != 'Normal') parts.add(c.spiceLevel);
      if (c.selectedAddOns.isNotEmpty) {
        parts.add(c.selectedAddOns.map((a) => a.name).join(', '));
      }
      if (c.notes.isNotEmpty) parts.add('"${c.notes}"');
      return KitchenOrderItem(
        name: c.menuItem.name,
        quantity: c.quantity,
        variantSummary: parts.join(' • '),
      );
    }).toList();

    final order = KitchenOrder(
      id: 'ord_${DateTime.now().microsecondsSinceEpoch}',
      orderNumber: orderNumber,
      tableName: tableName,
      orderType: _orderType,
      items: orderItems,
      status: KitchenStatus.pending,
      createdAt: DateTime.now(),
      subtotal: subtotal,
      discount: discountAmount,
      tax: taxAmount,
      serviceCharge: serviceChargeAmount,
      total: grandTotal,
      paymentMethod: paymentMethod,
    );

    _orders.insert(0, order);
    await _db.insertOrder(_activeDatabase, order);

    if (_orderType == OrderType.dineIn) {
      final tableIdx = _tables.indexWhere((t) => t.id == _selectedTableId);
      if (tableIdx >= 0) {
        _tables[tableIdx].status = TableStatus.occupied;
        _tables[tableIdx].guestCount =
            _tables[tableIdx].guestCount == 0 ? 2 : _tables[tableIdx].guestCount;
        _tables[tableIdx].activeOrderNumber = orderNumber;
        await _db.saveTable(_activeDatabase, _tables[tableIdx]);
      }
    }

    _cart.clear();
    _promoCode = '';
    notifyListeners();
    return order;
  }

  Future<void> updateTableStatus(
    String tableId,
    TableStatus status, {
    int? guests,
  }) async {
    final idx = _tables.indexWhere((t) => t.id == tableId);
    if (idx >= 0) {
      _tables[idx].status = status;
      if (status == TableStatus.available || status == TableStatus.cleaning) {
        _tables[idx].guestCount = 0;
        _tables[idx].activeOrderNumber = null;
      } else if (guests != null) {
        _tables[idx].guestCount = guests;
      }
      await _db.saveTable(_activeDatabase, _tables[idx]);
      notifyListeners();
    }
  }

  Future<void> advanceKitchenOrder(String orderId) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) return;

    final current = _orders[idx].status;
    switch (current) {
      case KitchenStatus.pending:
        _orders[idx].status = KitchenStatus.cooking;
      case KitchenStatus.cooking:
        _orders[idx].status = KitchenStatus.ready;
      case KitchenStatus.ready:
        _orders[idx].status = KitchenStatus.completed;
        final tableIdx = _tables.indexWhere(
          (t) => t.activeOrderNumber == _orders[idx].orderNumber,
        );
        if (tableIdx >= 0) {
          _tables[tableIdx].status = TableStatus.cleaning;
          _tables[tableIdx].activeOrderNumber = null;
          _tables[tableIdx].guestCount = 0;
          await _db.saveTable(_activeDatabase, _tables[tableIdx]);
        }
      case KitchenStatus.completed:
        break;
    }
    await _db.updateOrderStatus(
      _activeDatabase,
      _orders[idx].id,
      _orders[idx].status,
    );
    notifyListeners();
  }
}
