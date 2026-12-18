import 'package:material_ui/material_ui.dart';
import '../models/restaurant_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import 'payment_dialog.dart';

class CartPanel extends StatefulWidget {
  const CartPanel({
    super.key,
    required this.controller,
    this.isModal = false,
  });

  final RestaurantController controller;
  final bool isModal;

  @override
  State<CartPanel> createState() => _CartPanelState();
}

class _CartPanelState extends State<CartPanel> {
  final TextEditingController _promoController = TextEditingController();

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctrl = widget.controller;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        border: widget.isModal
            ? null
            : Border(left: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 14, 12),
            child: Row(
              children: [
                const Icon(Icons.receipt_long_rounded, color: AppTheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pesanan Aktif',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${ctrl.totalCartItems} item dipilih',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                if (ctrl.cart.isNotEmpty)
                  IconButton(
                    tooltip: 'Kosongkan Keranjang',
                    onPressed: ctrl.clearCart,
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  ),
              ],
            ),
          ),

          // Order Type Selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : AppTheme.lightBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: OrderType.values.map((type) {
                  final selected = ctrl.orderType == type;
                  return Expanded(
                    child: InkWell(
                      onTap: () => ctrl.setOrderType(type),
                      borderRadius: BorderRadius.circular(9),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppTheme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                type.icon,
                                size: 13,
                                color: selected
                                    ? Colors.white
                                    : theme.colorScheme.onSurface
                                        .withValues(alpha: 0.7),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  type.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: selected ? Colors.white : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Table Picker (Dine-In)
          if (ctrl.orderType == OrderType.dineIn)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: DropdownButtonFormField<String>(
                initialValue: ctrl.selectedTableId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Pilih Meja',
                  prefixIcon: Icon(Icons.table_restaurant_rounded, size: 18),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                items: ctrl.tables.map((t) {
                  return DropdownMenuItem(
                    value: t.id,
                    child: Text(
                      '${t.name} (${t.zone} • ${t.capacity} kursi)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) ctrl.selectTable(val);
                },
              ),
            ),

          const Divider(height: 20),

          // Cart Items List
          Expanded(
            child: ctrl.cart.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.shopping_bag_outlined,
                            size: 52,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.28),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Keranjang masih kosong',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pilih menu di sebelah kiri untuk mulai membuat pesanan.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: ctrl.cart.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = ctrl.cart[index];
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkCard : AppTheme.lightBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: item.menuItem.accentColor
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    item.menuItem.icon,
                                    color: item.menuItem.accentColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.menuItem.name,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        formatIdr(item.unitPrice),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: AppTheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () =>
                                      ctrl.removeCartItem(item.id),
                                  icon: const Icon(Icons.close_rounded,
                                      size: 16),
                                ),
                              ],
                            ),
                            if (item.spiceLevel != 'Normal' ||
                                item.selectedAddOns.isNotEmpty ||
                                item.notes.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                [
                                  if (item.spiceLevel != 'Normal')
                                    item.spiceLevel,
                                  ...item.selectedAddOns.map((a) => a.name),
                                  if (item.notes.isNotEmpty) '"${item.notes}"',
                                ].join(' • '),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppTheme.darkSurface
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border:
                                        Border.all(color: theme.dividerColor),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      InkWell(
                                        onTap: () =>
                                            ctrl.decrementCartItem(item.id),
                                        child: const Padding(
                                          padding: EdgeInsets.all(6),
                                          child: Icon(Icons.remove_rounded,
                                              size: 15),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10),
                                        child: Text(
                                          '${item.quantity}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () =>
                                            ctrl.incrementCartItem(item.id),
                                        child: const Padding(
                                          padding: EdgeInsets.all(6),
                                          child:
                                              Icon(Icons.add_rounded, size: 15),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  formatIdr(item.totalPrice),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // Summary & Checkout Footer
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightBg,
              border: Border(top: BorderSide(color: theme.dividerColor)),
            ),
            child: Column(
              children: [
                // Promo Code
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promoController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'Kode promo (ACARESTO10)',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          suffixIcon: ctrl.hasValidPromo
                              ? const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppTheme.secondary,
                                  size: 18,
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () {
                        final valid =
                            ctrl.applyPromoCode(_promoController.text);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                valid
                                    ? 'Promo ACARESTO10 aktif (Diskon 10%)'
                                    : 'Kode promo tidak valid',
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Pakai'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _summaryRow('Subtotal', formatIdr(ctrl.subtotal), theme),
                if (ctrl.discountAmount > 0)
                  _summaryRow(
                    'Diskon (10%)',
                    '-${formatIdr(ctrl.discountAmount)}',
                    theme,
                    valueColor: AppTheme.secondary,
                  ),
                _summaryRow('PB1 (10%)', formatIdr(ctrl.taxAmount), theme),
                _summaryRow(
                  'Service (5%)',
                  formatIdr(ctrl.serviceChargeAmount),
                  theme,
                ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Bayar',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          formatIdr(ctrl.grandTotal),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: ctrl.cart.isEmpty
                        ? null
                        : () {
                            showPaymentAndReceiptDialog(
                              context: context,
                              grandTotal: ctrl.grandTotal,
                              onConfirmPayment: (method) async {
                                final order =
                                    ctrl.placeOrder(paymentMethod: method);
                                _promoController.clear();
                                return order;
                              },
                            );
                          },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.payments_rounded),
                    label: const Text(
                      'Bayar & Proses Pesanan',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(
    String label,
    String value,
    ThemeData theme, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
