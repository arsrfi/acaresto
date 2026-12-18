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
    required this.name,
    this.description = '',
  });

  final String id;
  final String name;
  final String description;
}

class Product {
  const Product({
    required this.id,
    required this.sku,
    required this.barcode,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.buyPrice,
    required this.sellPrice,
    required this.stock,
    required this.minStock,
    this.unit = 'Pcs',
    this.isActive = true,
  });

  final String id;
  final String sku;
  final String barcode;
  final String name;
  final String categoryId;
  final String categoryName;
  final int buyPrice;
  final int sellPrice;
  final int stock;
  final int minStock;
  final String unit;
  final bool isActive;

  bool get isLowStock => stock <= minStock;
}

class Customer {
  const Customer({
    required this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.notes = '',
    this.totalSpent = 0,
    this.receivableBalance = 0,
  });

  final String id;
  final String name;
  final String phone;
  final String address;
  final String notes;
  final int totalSpent;
  final int receivableBalance;
}

class Supplier {
  const Supplier({
    required this.id,
    required this.name,
    this.phone = '',
    this.address = '',
    this.contactPerson = '',
    this.totalPurchased = 0,
    this.payableBalance = 0,
  });

  final String id;
  final String name;
  final String phone;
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
  });

  final Product product;
  int quantity;
  int itemDiscount;

  int get lineSubtotal => (product.sellPrice * quantity) - itemDiscount;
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

class PurchaseOrder {
  const PurchaseOrder({
    required this.id,
    required this.purchaseNumber,
    required this.supplierId,
    required this.supplierName,
    required this.createdAt,
    required this.items,
    required this.totalAmount,
    required this.paidAmount,
    required this.status,
    this.notes = '',
  });

  final String id;
  final String purchaseNumber;
  final String supplierId;
  final String supplierName;
  final DateTime createdAt;
  final List<SaleItemRecord> items;
  final int totalAmount;
  final int paidAmount;
  final String status; // Lunas, Hutang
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
  final String type;
  final int quantityChange;
  final int stockAfter;
  final String reference;
  final String note;
  final DateTime createdAt;
  final String username;
}

class CashEntry {
  const CashEntry({
    required this.id,
    required this.type, // Masuk, Keluar
    required this.category,
    required this.amount,
    required this.description,
    required this.reference,
    required this.createdAt,
    required this.username,
  });

  final String id;
  final String type;
  final String category;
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
  final String status;

  int get remaining => (totalAmount - paidAmount).clamp(0, totalAmount);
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
    required this.status, // open, closed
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

