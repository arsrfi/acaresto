import 'package:material_ui/material_ui.dart';

import '../models/restaurant_models.dart';
import '../theme/app_theme.dart';

Future<void> showPaymentAndReceiptDialog({
  required BuildContext context,
  required int grandTotal,
  required Future<KitchenOrder> Function(String paymentMethod) onConfirmPayment,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _PaymentDialog(
      grandTotal: grandTotal,
      onConfirmPayment: onConfirmPayment,
    ),
  );
}

class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog({
    required this.grandTotal,
    required this.onConfirmPayment,
  });

  final int grandTotal;
  final Future<KitchenOrder> Function(String paymentMethod) onConfirmPayment;

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  String _selectedMethod = 'QRIS';
  int _cashReceived = 0;
  KitchenOrder? _completedOrder;

  static const _methods = [
    ('QRIS', Icons.qr_code_2_rounded),
    ('Tunai', Icons.payments_rounded),
    ('Kartu Debit', Icons.credit_card_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _cashReceived = widget.grandTotal;
  }

  List<int> get _quickCashOptions {
    final total = widget.grandTotal;
    final rounded50k = ((total / 50000).ceil()) * 50000;
    final rounded100k = ((total / 100000).ceil()) * 100000;
    return {total, rounded50k, rounded100k, rounded100k + 50000}.toList()
      ..sort();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_completedOrder != null) {
      return _buildReceiptView(context, theme, isDark, _completedOrder!);
    }

    final change = _cashReceived - widget.grandTotal;
    final canConfirm =
        _selectedMethod != 'Tunai' || _cashReceived >= widget.grandTotal;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.point_of_sale_rounded,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pembayaran Pesanan',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Total Tagihan: ${formatIdr(widget.grandTotal)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Metode Pembayaran',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: _methods.map((m) {
                  final selected = _selectedMethod == m.$1;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: InkWell(
                        onTap: () => setState(() => _selectedMethod = m.$1),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTheme.primary.withValues(alpha: 0.15)
                                : (isDark
                                      ? AppTheme.darkCard
                                      : AppTheme.lightBg),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? AppTheme.primary
                                  : theme.dividerColor,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              Icon(
                                m.$2,
                                color: selected ? AppTheme.primary : null,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                m.$1,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected ? AppTheme.primary : null,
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
              if (_selectedMethod == 'Tunai') ...[
                const SizedBox(height: 18),
                Text(
                  'Nominal Diterima',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _quickCashOptions.map((amount) {
                    final selected = _cashReceived == amount;
                    return ChoiceChip(
                      label: Text(
                        amount == widget.grandTotal
                            ? 'Uang Pas'
                            : formatIdr(amount),
                      ),
                      selected: selected,
                      selectedColor: AppTheme.primary.withValues(alpha: 0.2),
                      onSelected: (_) => setState(() => _cashReceived = amount),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Kembalian',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        formatIdr(change < 0 ? 0 : change),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.secondary,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_selectedMethod == 'QRIS') ...[
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkCard : AppTheme.lightBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.qr_code_2_rounded,
                          size: 88,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Scan QRIS AcaResto • Otomatis Terverifikasi',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: canConfirm
                      ? () async {
                          final order = await widget.onConfirmPayment(
                            _selectedMethod,
                          );
                          if (mounted) {
                            setState(() => _completedOrder = order);
                          }
                        }
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_rounded),
                  label: const Text(
                    'Konfirmasi & Kirim ke Dapur',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptView(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    KitchenOrder order,
  ) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: AppTheme.secondary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Pembayaran Berhasil!',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${order.orderNumber} • ${order.tableName} • ${order.paymentMethod}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkCard : AppTheme.lightBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Column(
                  children: [
                    ...order.items.map(
                      (i) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${i.quantity}x ${i.name}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 18),
                    _receiptRow('Subtotal', formatIdr(order.subtotal)),
                    if (order.discount > 0)
                      _receiptRow('Diskon', '-${formatIdr(order.discount)}'),
                    _receiptRow('PB1 (10%)', formatIdr(order.tax)),
                    _receiptRow('Service (5%)', formatIdr(order.serviceCharge)),
                    const Divider(height: 14),
                    _receiptRow(
                      'Total Bayar',
                      formatIdr(order.total),
                      isBold: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Selesai',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _receiptRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 14 : 12,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 15 : 12,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              color: isBold ? AppTheme.primary : null,
            ),
          ),
        ],
      ),
    );
  }
}
