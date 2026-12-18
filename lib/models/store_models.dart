import 'dart:convert';

class UserPermissions {
  const UserPermissions({
    this.canPos = true,
    this.canVoid = false,
    this.canManageProducts = false,
    this.canManageStock = false,
    this.canPurchase = false,
    this.canFinance = false,
    this.canReports = false,
    this.canManageUsers = false,
    this.allowNegativeStock = false,
  });

  final bool canPos;
  final bool canVoid;
  final bool canManageProducts;
  final bool canManageStock;
  final bool canPurchase;
  final bool canFinance;
  final bool canReports;
  final bool canManageUsers;
  final bool allowNegativeStock;

  static const UserPermissions adminAll = UserPermissions(
    canPos: true,
    canVoid: true,
    canManageProducts: true,
    canManageStock: true,
    canPurchase: true,
    canFinance: true,
    canReports: true,
    canManageUsers: true,
    allowNegativeStock: false,
  );

  static const UserPermissions cashierDefault = UserPermissions(
    canPos: true,
    canVoid: false,
    canManageProducts: false,
    canManageStock: false,
    canPurchase: false,
    canFinance: false,
    canReports: false,
    canManageUsers: false,
    allowNegativeStock: false,
  );

  Map<String, dynamic> toJson() => {
        'canPos': canPos,
        'canVoid': canVoid,
        'canManageProducts': canManageProducts,
        'canManageStock': canManageStock,
        'canPurchase': canPurchase,
        'canFinance': canFinance,
        'canReports': canReports,
        'canManageUsers': canManageUsers,
        'allowNegativeStock': allowNegativeStock,
      };

  factory UserPermissions.fromJson(Map<String, dynamic> json) => UserPermissions(
        canPos: json['canPos'] as bool? ?? true,
        canVoid: json['canVoid'] as bool? ?? false,
        canManageProducts: json['canManageProducts'] as bool? ?? false,
        canManageStock: json['canManageStock'] as bool? ?? false,
        canPurchase: json['canPurchase'] as bool? ?? false,
        canFinance: json['canFinance'] as bool? ?? false,
        canReports: json['canReports'] as bool? ?? false,
        canManageUsers: json['canManageUsers'] as bool? ?? false,
        allowNegativeStock: json['allowNegativeStock'] as bool? ?? false,
      );
}

class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    required this.permissions,
    this.isActive = true,
  });

  final String id;
  final String username;
  final String fullName;
  final String role;
  final UserPermissions permissions;
  final bool isActive;
}

class StoreCategory {
  const StoreCategory({
    required this.id,
    this.code = '',
    required this.name,
    this.subcategory = '',
    this.description = '',
  });

  final String id;
  final String code;
  final String name;
  final String subcategory;
  final String description;
}

class StoreUnit {
  const StoreUnit({
    required this.id,
    required this.name,
    required this.baseUnit,
    required this.conversionRatio,
  });

  final String id;
  final String name;
  final String baseUnit;
  final int conversionRatio;
}

class Warehouse {
  const Warehouse({
    required this.id,
    required this.code,
    required this.name,
    this.address = '',
    this.pic = '',
    this.isActive = true,
  });

  final String id;
  final String code;
  final String name;
  final String address;
  final String pic;
  final bool isActive;
}

class MasterItemEntry {
  const MasterItemEntry({
    required this.id,
    required this.type, // brand, tax, bank, payment_method, currency, expedition
    required this.code,
    required this.name,
    this.extra = '',
  });

  final String id;
  final String type;
  final String code;
  final String name;
  final String extra;
}

class Product {
  const Product({
    required this.id,
    required this.sku,
    required this.barcode,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    this.brand = 'Umum',
    required this.buyPrice,
    required this.sellPrice,
    this.wholesalePrice = 0,
    this.resellerPrice = 0,
    required this.stock,
    required this.minStock,
    this.maxStock = 500,
    this.unit = 'PCS',
    this.description = '',
    this.isActive = true,
  });

  final String id;
  final String sku;
  final String barcode;
  final String name;
  final String categoryId;
  final String categoryName;
  final String brand;
  final int buyPrice;
  final int sellPrice;
  final int wholesalePrice;
  final int resellerPrice;
  final int stock;
  final int minStock;
  final int maxStock;
  final String unit;
  final String description;
  final bool isActive;

  bool get isLowStock => stock <= minStock;
  bool get isOutOfStock => stock <= 0;
}

class Customer {
  const Customer({
    required this.id,
    this.code = '',
    required this.name,
    this.phone = '',
    this.email = '',
    this.address = '',
    this.customerType = 'Reguler', // Reguler, Grosir, Reseller, VIP
    this.specialDiscountPct = 0,
    this.creditLimit = 0,
    this.notes = '',
    this.totalSpent = 0,
    this.receivableBalance = 0,
  });

  final String id;
  final String code;
  final String name;
  final String phone;
  final String email;
  final String address;
  final String customerType;
  final double specialDiscountPct;
  final int creditLimit;
  final String notes;
  final int totalSpent;
  final int receivableBalance;
}

class Supplier {
  const Supplier({
    required this.id,
    this.code = '',
    required this.name,
    this.phone = '',
    this.email = '',
    this.address = '',
    this.contactPerson = '',
    this.totalPurchased = 0,
    this.payableBalance = 0,
  });

  final String id;
  final String code;
  final String name;
  final String phone;
  final String email;
  final String address;
  final String contactPerson;
  final int totalPurchased;
  final int payableBalance;
}

class PosCartLine {
  PosCartLine({
    required this.product,
    this.quantity = 1,
    this.itemDiscount = 0,
    this.priceTier = 'Eceran', // Eceran, Grosir, Reseller
  });

  final Product product;
  int quantity;
  int itemDiscount;
  String priceTier;

  int get activeUnitPrice {
    switch (priceTier) {
      case 'Grosir':
        return product.wholesalePrice > 0
            ? product.wholesalePrice
            : product.sellPrice;
      case 'Reseller':
        return product.resellerPrice > 0
            ? product.resellerPrice
            : product.sellPrice;
      default:
        return product.sellPrice;
    }
  }

  int get lineSubtotal => (activeUnitPrice * quantity) - itemDiscount;
}

class SaleItemRecord {
  const SaleItemRecord({
    required this.productId,
    required this.productName,
    required this.barcode,
    required this.quantity,
    required this.buyPrice,
    required this.sellPrice,
    this.discount = 0,
  });

  final String productId;
  final String productName;
  final String barcode;
  final int quantity;
  final int buyPrice;
  final int sellPrice;
  final int discount;

  int get subtotal => (sellPrice * quantity) - discount;
  int get costTotal => buyPrice * quantity;

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'productName': productName,
        'barcode': barcode,
        'quantity': quantity,
        'buyPrice': buyPrice,
        'sellPrice': sellPrice,
        'discount': discount,
      };

  factory SaleItemRecord.fromJson(Map<String, dynamic> json) => SaleItemRecord(
        productId: json['productId'] as String,
        productName: json['productName'] as String,
        barcode: (json['barcode'] as String?) ?? '',
        quantity: json['quantity'] as int,
        buyPrice: json['buyPrice'] as int,
        sellPrice: json['sellPrice'] as int,
        discount: (json['discount'] as int?) ?? 0,
      );
}

class SaleTransaction {
  const SaleTransaction({
    required this.id,
    required this.invoiceNumber,
    required this.createdAt,
    this.customerId,
    required this.customerName,
    required this.cashierUsername,
    this.shiftId,
    required this.items,
    required this.subtotal,
    required this.discountAmount,
    required this.taxAmount,
    required this.totalAmount,
    required this.cashPaid,
    required this.nonCashPaid,
    required this.nonCashMethod,
    required this.changeAmount,
    required this.paymentType,
    required this.status,
    this.notes = '',
  });

  final String id;
  final String invoiceNumber;
  final DateTime createdAt;
  final String? customerId;
  final String customerName;
  final String cashierUsername;
  final String? shiftId;
  final List<SaleItemRecord> items;
  final int subtotal;
  final int discountAmount;
  final int taxAmount;
  final int totalAmount;
  final int cashPaid;
  final int nonCashPaid;
  final String nonCashMethod;
  final int changeAmount;
  final String paymentType; // Tunai, Non-Tunai, Campuran, Piutang
  final String status; // completed, voided
  final String notes;

  int get totalCogs => items.fold<int>(0, (sum, i) => sum + i.costTotal);
}

class SalesOrder {
  const SalesOrder({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.customerName,
    required this.createdAt,
    required this.items,
    required this.totalAmount,
    required this.status, // Menunggu, Dikirim, Selesai
    this.notes = '',
  });

  final String id;
  final String orderNumber;
  final String customerId;
  final String customerName;
  final DateTime createdAt;
  final List<SaleItemRecord> items;
  final int totalAmount;
  final String status;
  final String notes;
}

class DeliveryOrder {
  const DeliveryOrder({
    required this.id,
    required this.deliveryNumber,
    required this.salesOrderNumber,
    required this.customerName,
    required this.expedition,
    required this.createdAt,
    required this.items,
    required this.status, // Dikirim, Diterima
  });

  final String id;
  final String deliveryNumber;
  final String salesOrderNumber;
  final String customerName;
  final String expedition;
  final DateTime createdAt;
  final List<SaleItemRecord> items;
  final String status;
}

class HeldTransaction {
  const HeldTransaction({
    required this.id,
    required this.label,
    this.customerId,
    required this.customerName,
    required this.items,
    required this.discountPercent,
    required this.createdAt,
  });

  final String id;
  final String label;
  final String? customerId;
  final String customerName;
  final List<SaleItemRecord> items;
  final double discountPercent;
  final DateTime createdAt;
}

class PurchaseOrderDoc {
  const PurchaseOrderDoc({
    required this.id,
    required this.poNumber,
    required this.supplierId,
    required this.supplierName,
    required this.createdAt,
    required this.items,
    required this.discountAmount,
    required this.taxAmount,
    required this.totalAmount,
    required this.status, // Draft, Dipesan, Diterima Sebagian, Selesai
    this.notes = '',
  });

  final String id;
  final String poNumber;
  final String supplierId;
  final String supplierName;
  final DateTime createdAt;
  final List<SaleItemRecord> items;
  final int discountAmount;
  final int taxAmount;
  final int totalAmount;
  final String status;
  final String notes;
}

class GoodsReceipt {
  const GoodsReceipt({
    required this.id,
    required this.receiptNumber,
    this.poNumber = '',
    required this.supplierName,
    required this.warehouseId,
    required this.warehouseName,
    required this.createdAt,
    required this.items,
    required this.status, // Sebagian, Penuh
  });

  final String id;
  final String receiptNumber;
  final String poNumber;
  final String supplierName;
  final String warehouseId;
  final String warehouseName;
  final DateTime createdAt;
  final List<SaleItemRecord> items;
  final String status;
}

class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    required this.purchaseNumber,
    this.supplierInvoiceNumber = '',
    required this.supplierId,
    required this.supplierName,
    required this.createdAt,
    required this.items,
    this.discountAmount = 0,
    this.taxAmount = 0,
    this.extraCost = 0,
    required this.totalAmount,
    required this.paidAmount,
    required this.status, // Lunas, Hutang
    this.notes = '',
  });

  final String id;
  final String purchaseNumber;
  final String supplierInvoiceNumber;
  final String supplierId;
  final String supplierName;
  final DateTime createdAt;
  final List<SaleItemRecord> items;
  final int discountAmount;
  final int taxAmount;
  final int extraCost;
  final int totalAmount;
  final int paidAmount;
  final String status;
  final String notes;

  int get remainingDebt => (totalAmount - paidAmount).clamp(0, totalAmount);
}

class ReturnRecord {
  const ReturnRecord({
    required this.id,
    required this.returnNumber,
    required this.type, // Penjualan, Pembelian
    required this.referenceNumber,
    required this.partyName,
    required this.createdAt,
    required this.items,
    required this.totalAmount,
    required this.reason,
  });

  final String id;
  final String returnNumber;
  final String type;
  final String referenceNumber;
  final String partyName;
  final DateTime createdAt;
  final List<SaleItemRecord> items;
  final int totalAmount;
  final String reason;
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.productId,
    required this.productName,
    this.warehouseName = 'Gudang Utama',
    required this.type,
    required this.quantityChange,
    required this.stockAfter,
    required this.reference,
    required this.note,
    required this.createdAt,
    required this.username,
  });

  final String id;
  final String productId;
  final String productName;
  final String warehouseName;
  final String type;
  final int quantityChange;
  final int stockAfter;
  final String reference;
  final String note;
  final DateTime createdAt;
  final String username;
}

class StockTransfer {
  const StockTransfer({
    required this.id,
    required this.transferNumber,
    required this.fromWarehouseId,
    required this.fromWarehouseName,
    required this.toWarehouseId,
    required this.toWarehouseName,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.status, // Dikirim, Diterima
    required this.createdAt,
  });

  final String id;
  final String transferNumber;
  final String fromWarehouseId;
  final String fromWarehouseName;
  final String toWarehouseId;
  final String toWarehouseName;
  final String productId;
  final String productName;
  final int quantity;
  final String status;
  final DateTime createdAt;
}

class StockOpnameItem {
  const StockOpnameItem({
    required this.productId,
    required this.productName,
    required this.systemStock,
    required this.physicalStock,
  });

  final String productId;
  final String productName;
  final int systemStock;
  final int physicalStock;

  int get difference => physicalStock - systemStock;

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'productName': productName,
        'systemStock': systemStock,
        'physicalStock': physicalStock,
      };

  factory StockOpnameItem.fromJson(Map<String, dynamic> json) =>
      StockOpnameItem(
        productId: json['productId'] as String,
        productName: json['productName'] as String,
        systemStock: json['systemStock'] as int,
        physicalStock: json['physicalStock'] as int,
      );
}

class StockOpnameSession {
  const StockOpnameSession({
    required this.id,
    required this.opnameNumber,
    required this.createdAt,
    required this.items,
    required this.status, // Draft, Disetujui
    required this.username,
    this.notes = '',
  });

  final String id;
  final String opnameNumber;
  final DateTime createdAt;
  final List<StockOpnameItem> items;
  final String status;
  final String username;
  final String notes;
}

class CashEntry {
  const CashEntry({
    required this.id,
    required this.type, // Masuk, Keluar, Transfer
    required this.category,
    this.accountName = 'Kas Utama',
    required this.amount,
    required this.description,
    required this.reference,
    required this.createdAt,
    required this.username,
  });

  final String id;
  final String type;
  final String category;
  final String accountName;
  final int amount;
  final String description;
  final String reference;
  final DateTime createdAt;
  final String username;
}

class DebtRecord {
  const DebtRecord({
    required this.id,
    required this.type, // Hutang, Piutang
    required this.referenceNumber,
    required this.partyId,
    required this.partyName,
    required this.totalAmount,
    required this.paidAmount,
    required this.createdAt,
    this.dueDate,
    required this.status, // Belum Lunas, Lunas
  });

  final String id;
  final String type;
  final String referenceNumber;
  final String partyId;
  final String partyName;
  final int totalAmount;
  final int paidAmount;
  final DateTime createdAt;
  final DateTime? dueDate;
  final String status;

  int get remaining => (totalAmount - paidAmount).clamp(0, totalAmount);
}

// --- Accounting (Double-Entry Bookkeeping) ---
class AccountCoa {
  const AccountCoa({
    required this.id,
    required this.code,
    required this.name,
    required this.type, // Aset, Kewajiban, Modal, Pendapatan, HPP, Beban
    this.openingBalance = 0,
    this.isActive = true,
  });

  final String id;
  final String code;
  final String name;
  final String type;
  final int openingBalance;
  final bool isActive;

  bool get isDebitNormal => type == 'Aset' || type == 'HPP' || type == 'Beban';
}

class JournalLine {
  const JournalLine({
    required this.accountCode,
    required this.accountName,
    this.debit = 0,
    this.credit = 0,
  });

  final String accountCode;
  final String accountName;
  final int debit;
  final int credit;

  Map<String, dynamic> toJson() => {
        'accountCode': accountCode,
        'accountName': accountName,
        'debit': debit,
        'credit': credit,
      };

  factory JournalLine.fromJson(Map<String, dynamic> json) => JournalLine(
        accountCode: json['accountCode'] as String,
        accountName: json['accountName'] as String,
        debit: json['debit'] as int? ?? 0,
        credit: json['credit'] as int? ?? 0,
      );
}

class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.journalNumber,
    required this.date,
    required this.description,
    required this.reference,
    required this.lines,
    required this.username,
  });

  final String id;
  final String journalNumber;
  final DateTime date;
  final String description;
  final String reference;
  final List<JournalLine> lines;
  final String username;

  int get totalDebit => lines.fold<int>(0, (s, l) => s + l.debit);
  int get totalCredit => lines.fold<int>(0, (s, l) => s + l.credit);
  bool get isBalanced => totalDebit == totalCredit && totalDebit > 0;
}

class CashierShift {
  const CashierShift({
    required this.id,
    required this.cashierUsername,
    required this.openedAt,
    this.closedAt,
    required this.openingCash,
    required this.expectedCash,
    required this.actualCash,
    required this.difference,
    required this.totalSalesCash,
    required this.totalSalesNonCash,
    required this.status,
    this.notes = '',
  });

  final String id;
  final String cashierUsername;
  final DateTime openedAt;
  final DateTime? closedAt;
  final int openingCash;
  final int expectedCash;
  final int actualCash;
  final int difference;
  final int totalSalesCash;
  final int totalSalesNonCash;
  final String status;
  final String notes;
}

class StoreSettings {
  const StoreSettings({
    this.invoicePrefix = 'INV',
    this.purchasePrefix = 'PO',
    this.defaultTaxPct = 10.0,
    this.paperSize = '80mm',
    this.mainWarehouseId = 'wh_1',
    this.valuationMethod = 'Average',
    this.autoJournal = true,
    this.accountingYear = '2026',
    this.compactMode = false,
  });

  final String invoicePrefix;
  final String purchasePrefix;
  final double defaultTaxPct;
  final String paperSize; // 58mm, 80mm, A4
  final String mainWarehouseId;
  final String valuationMethod; // Average, FIFO
  final bool autoJournal;
  final String accountingYear;
  final bool compactMode;

  Map<String, dynamic> toJson() => {
        'invoicePrefix': invoicePrefix,
        'purchasePrefix': purchasePrefix,
        'defaultTaxPct': defaultTaxPct,
        'paperSize': paperSize,
        'mainWarehouseId': mainWarehouseId,
        'valuationMethod': valuationMethod,
        'autoJournal': autoJournal,
        'accountingYear': accountingYear,
        'compactMode': compactMode,
      };

  factory StoreSettings.fromJson(Map<String, dynamic> json) => StoreSettings(
        invoicePrefix: json['invoicePrefix'] as String? ?? 'INV',
        purchasePrefix: json['purchasePrefix'] as String? ?? 'PO',
        defaultTaxPct: (json['defaultTaxPct'] as num?)?.toDouble() ?? 10.0,
        paperSize: json['paperSize'] as String? ?? '80mm',
        mainWarehouseId: json['mainWarehouseId'] as String? ?? 'wh_1',
        valuationMethod: json['valuationMethod'] as String? ?? 'Average',
        autoJournal: json['autoJournal'] as bool? ?? true,
        accountingYear: json['accountingYear'] as String? ?? '2026',
        compactMode: json['compactMode'] as bool? ?? false,
      );
}

class RestaurantTableRecord {
  RestaurantTableRecord({
    required this.id,
    required this.name,
    required this.zone,
    required this.capacity,
    required this.status, // Tersedia, Terisi, Dipesan, Dibersihkan
    this.guestCount = 0,
    this.activeOrderNumber,
  });

  final String id;
  final String name;
  final String zone;
  final int capacity;
  String status;
  int guestCount;
  String? activeOrderNumber;
}

class KitchenTicket {
  KitchenTicket({
    required this.id,
    required this.orderNumber,
    required this.tableName,
    required this.orderType,
    required this.items,
    required this.status, // Menunggu, Dimasak, Siap Saji, Selesai
    required this.createdAt,
  });

  final String id;
  final String orderNumber;
  final String tableName;
  final String orderType;
  final List<SaleItemRecord> items;
  String status;
  final DateTime createdAt;
}

class AuditLog {
  const AuditLog({
    required this.id,
    required this.username,
    required this.action,
    required this.details,
    required this.createdAt,
  });

  final String id;
  final String username;
  final String action;
  final String details;
  final DateTime createdAt;
}

String encodeSaleItems(List<SaleItemRecord> items) =>
    jsonEncode(items.map((e) => e.toJson()).toList());

List<SaleItemRecord> decodeSaleItems(String raw) {
  final list = jsonDecode(raw) as List<dynamic>;
  return list
      .map((e) => SaleItemRecord.fromJson(e as Map<String, dynamic>))
      .toList();
}
