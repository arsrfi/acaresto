import 'package:material_ui/material_ui.dart';
import '../models/restaurant_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';

class KitchenScreen extends StatefulWidget {
  const KitchenScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<KitchenScreen> createState() => _KitchenScreenState();
}

class _KitchenScreenState extends State<KitchenScreen> {
  KitchenStatus? _filterStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final orders = widget.controller.orders.where((o) {
      return _filterStatus == null || o.status == _filterStatus;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kitchen Display System (KDS)',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Pantau antrean dapur dan perbarui status pesanan secara real-time',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),

        // Status filter chips
        SizedBox(
          height: 44,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('Semua (${widget.controller.orders.length})'),
                  selected: _filterStatus == null,
                  selectedColor: AppTheme.primary,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _filterStatus == null ? Colors.white : null,
                  ),
                  onSelected: (_) => setState(() => _filterStatus = null),
                ),
              ),
              ...KitchenStatus.values.map((status) {
                final count = widget.controller.orders
                    .where((o) => o.status == status)
                    .length;
                final selected = _filterStatus == status;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('${status.label} ($count)'),
                    selected: selected,
                    selectedColor: status.color,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : null,
                    ),
                    onSelected: (_) => setState(() => _filterStatus = status),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Order Tickets Grid
        Expanded(
          child: orders.isEmpty
              ? Center(
                  child: Text(
                    'Tidak ada tiket pesanan pada status ini.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 360,
                    mainAxisExtent: 310,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    final elapsedMin =
                        DateTime.now().difference(order.createdAt).inMinutes;
                    final statusColor = order.status.color;

                    return Card(
                      color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: statusColor.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          // Ticket Header
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(17),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${order.orderNumber} • ${order.tableName}',
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${order.orderType.label} • $elapsedMin mnt lalu',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.7),
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    order.status.label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Items list
                          Expanded(
                            child: ListView.separated(
                              padding: const EdgeInsets.all(14),
                              itemCount: order.items.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 12),
                              itemBuilder: (context, idx) {
                                final item = order.items[idx];
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primary
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${item.quantity}x',
                                        style: const TextStyle(
                                          color: AppTheme.primary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                          if (item.variantSummary.isNotEmpty)
                                            Text(
                                              item.variantSummary,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                fontSize: 11,
                                                color: theme
                                                    .colorScheme.onSurface
                                                    .withValues(alpha: 0.65),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),

                          // Action Footer
                          if (order.status != KitchenStatus.completed)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                              child: SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: () => widget.controller
                                      .advanceKitchenOrder(order.id),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: statusColor,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  icon: Icon(_nextIcon(order.status), size: 18),
                                  label: Text(
                                    _nextLabel(order.status),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _nextLabel(KitchenStatus status) {
    switch (status) {
      case KitchenStatus.pending:
        return 'Mulai Masak';
      case KitchenStatus.cooking:
        return 'Tandai Siap Saji';
      case KitchenStatus.ready:
        return 'Selesaikan Pesanan';
      case KitchenStatus.completed:
        return 'Selesai';
    }
  }

  IconData _nextIcon(KitchenStatus status) {
    switch (status) {
      case KitchenStatus.pending:
        return Icons.local_fire_department_rounded;
      case KitchenStatus.cooking:
        return Icons.notifications_active_rounded;
      case KitchenStatus.ready:
        return Icons.check_circle_rounded;
      case KitchenStatus.completed:
        return Icons.done_all_rounded;
    }
  }
}
