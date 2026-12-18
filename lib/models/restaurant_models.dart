import 'package:material_ui/material_ui.dart';

enum MenuCategory {
  all('Semua', Icons.restaurant_menu_rounded),
  specials('Chef\'s Pick', Icons.auto_awesome_rounded),
  mains('Hidangan Utama', Icons.dinner_dining_rounded),
  appetizers('Pembuka', Icons.tapas_rounded),
  drinks('Minuman', Icons.local_bar_rounded),
  desserts('Penutup', Icons.cake_rounded);

  const MenuCategory(this.label, this.icon);
  final String label;
  final IconData icon;
}

class MenuAddOn {
  const MenuAddOn({
    required this.id,
    required this.name,
    required this.price,
  });

  final String id;
  final String name;
  final int price;
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.category,
    required this.rating,
    required this.prepMinutes,
    required this.accentColor,
    required this.icon,
    this.tags = const [],
    this.addOns = const [],
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String description;
  final int price;
  final MenuCategory category;
  final double rating;
  final int prepMinutes;
  final Color accentColor;
  final IconData icon;
  final List<String> tags;
  final List<MenuAddOn> addOns;
  final bool isAvailable;
}

class CartItem {
  CartItem({
    required this.id,
    required this.menuItem,
    this.quantity = 1,
    this.selectedAddOns = const [],
    this.spiceLevel = 'Normal',
    this.notes = '',
  });

  final String id;
  final MenuItem menuItem;
  int quantity;
  final List<MenuAddOn> selectedAddOns;
  final String spiceLevel;
  final String notes;

  int get unitPrice {
    final addOnTotal = selectedAddOns.fold<int>(0, (sum, a) => sum + a.price);
    return menuItem.price + addOnTotal;
  }

  int get totalPrice => unitPrice * quantity;
}

enum OrderType {
  dineIn('Dine-In', Icons.table_restaurant_rounded),
  takeaway('Takeaway', Icons.shopping_bag_rounded),
  delivery('Delivery', Icons.delivery_dining_rounded);

  const OrderType(this.label, this.icon);
  final String label;
  final IconData icon;
}

enum TableStatus {
  available('Tersedia', Color(0xFF2E7D5B)),
  occupied('Terisi', Color(0xFFE06D3B)),
  reserved('Dipesan', Color(0xFF3B82F6)),
  cleaning('Dibersihkan', Color(0xFF8B5CF6));

  const TableStatus(this.label, this.color);
  final String label;
  final Color color;
}

class RestaurantTable {
  RestaurantTable({
    required this.id,
    required this.name,
    required this.zone,
    required this.capacity,
    required this.status,
    this.guestCount = 0,
    this.activeOrderNumber,
  });

  final String id;
  final String name;
  final String zone;
  final int capacity;
  TableStatus status;
  int guestCount;
  String? activeOrderNumber;
}

enum KitchenStatus {
  pending('Menunggu', Color(0xFFD99B26)),
  cooking('Dimasak', Color(0xFFE06D3B)),
  ready('Siap Saji', Color(0xFF2E7D5B)),
  completed('Selesai', Color(0xFF6B7280));

  const KitchenStatus(this.label, this.color);
  final String label;
  final Color color;
}

class KitchenOrderItem {
  const KitchenOrderItem({
    required this.name,
    required this.quantity,
    this.variantSummary = '',
  });

  final String name;
  final int quantity;
  final String variantSummary;
}

class KitchenOrder {
  KitchenOrder({
    required this.id,
    required this.orderNumber,
    required this.tableName,
    required this.orderType,
    required this.items,
    required this.status,
    required this.createdAt,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.serviceCharge,
    required this.total,
    required this.paymentMethod,
  });

  final String id;
  final String orderNumber;
  final String tableName;
  final OrderType orderType;
  final List<KitchenOrderItem> items;
  KitchenStatus status;
  final DateTime createdAt;
  final int subtotal;
  final int discount;
  final int tax;
  final int serviceCharge;
  final int total;
  final String paymentMethod;
}
