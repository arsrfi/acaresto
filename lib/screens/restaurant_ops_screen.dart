import 'package:material_ui/material_ui.dart';
import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/full_screen_scaffold.dart';

class RestaurantOpsScreen extends StatefulWidget {
  const RestaurantOpsScreen({
    super.key,
    required this.controller,
    required this.sectionKey,
  });

  final RestaurantController controller;
  final String sectionKey;

  @override
  State<RestaurantOpsScreen> createState() => _RestaurantOpsScreenState();
}

class _RestaurantOpsScreenState extends State<RestaurantOpsScreen> {
  String _selectedZone = 'Semua';
  String _kitchenFilter = 'Semua';

  Color _tableStatusColor(String status) {
    switch (status) {
      case 'Tersedia':
        return AppTheme.secondary;
      case 'Terisi':
        return AppTheme.primary;
      case 'Dipesan':
        return AppTheme.info;
      default:
        return AppTheme.purple;
    }
  }

  Color _kitchenStatusColor(String status) {
    switch (status) {
      case 'Menunggu':
        return AppTheme.accentGold;
      case 'Dimasak':
        return AppTheme.primary;
      case 'Siap Saji':
        return AppTheme.secondary;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctrl = widget.controller;

    if (widget.sectionKey == 'resto_kitchen') {
      return _buildKitchenView(theme, isDark, ctrl);
    }
    return _buildTablesView(theme, isDark, ctrl);
  }

  Widget _buildTablesView(
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    const zones = ['Semua', 'Indoor', 'Outdoor Patio', 'VIP Room'];
    final tables = ctrl.restaurantTables
        .where((t) => _selectedZone == 'Semua' || t.zone == _selectedZone)
        .toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Restoran › Denah & Manajemen Meja',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Pilih meja untuk membuat pesanan Dine-In atau ubah status meja',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                children: zones.map((z) {
                  final sel = _selectedZone == z;
                  return ChoiceChip(
                    label: Text(z),
                    selected: sel,
                    selectedColor: AppTheme.primary,
                    labelStyle: TextStyle(
                      color: sel ? Colors.white : null,
                      fontWeight: FontWeight.w500,
                    ),
                    onSelected: (_) => setState(() => _selectedZone = z),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 250,
                mainAxisExtent: 164,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: tables.length,
              itemBuilder: (context, idx) {
                final t = tables[idx];
                final color = _tableStatusColor(t.status);
                return Material(
                  color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _openTableManagePage(ctrl, t),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: color.withValues(alpha: 0.55),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  t.status,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: color,
                                  ),
                                ),
                              ),
                              Text(
                                t.zone,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.55),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            t.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Kapasitas ${t.capacity} kursi',
                            style: theme.textTheme.bodySmall,
                          ),
                          const Spacer(),
                          Text(
                            t.activeOrderNumber ?? 'Siap digunakan',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: t.activeOrderNumber != null
                                  ? AppTheme.primary
                                  : theme.colorScheme.onSurface
                                      .withValues(alpha: 0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openTableManagePage(
    RestaurantController ctrl,
    RestaurantTableRecord table,
  ) {
    String nextStatus = table.status;
    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Restoran', 'Denah Meja', 'Kelola Meja'],
          title: '${table.name} (${table.zone})',
          subtitle: 'Kapasitas ${table.capacity} kursi • Status: ${table.status}',
          onBack: ctrl.closeFullScreenPage,
          saveLabel: 'Simpan Status',
          onSave: () async {
            await ctrl.updateTableStatus(table.id, nextStatus);
            ctrl.closeFullScreenPage();
          },
          extraActions: [
            FilledButton(
              onPressed: () {
                ctrl.setPosOrderType('Dine-In');
                ctrl.setSelectedTable(table.id);
                ctrl.selectMenu('sell_pos');
              },
              child: const Text('Buat Pesanan di POS'),
            ),
          ],
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ubah Status Meja',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: const [
                    'Tersedia',
                    'Terisi',
                    'Dipesan',
                    'Dibersihkan',
                  ].map((s) {
                    return ChoiceChip(
                      label: Text(s),
                      selected: nextStatus == s,
                      onSelected: (_) => setLocal(() => nextStatus = s),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKitchenView(
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    const filters = ['Semua', 'Menunggu', 'Dimasak', 'Siap Saji', 'Selesai'];
    final tickets = ctrl.kitchenTickets
        .where((k) => _kitchenFilter == 'Semua' || k.status == _kitchenFilter)
        .toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Restoran › Kitchen Display System (Dapur)',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Wrap(
                spacing: 8,
                children: filters.map((f) {
                  final sel = _kitchenFilter == f;
                  return ChoiceChip(
                    label: Text(f),
                    selected: sel,
                    selectedColor: AppTheme.primary,
                    labelStyle: TextStyle(
                      color: sel ? Colors.white : null,
                      fontWeight: FontWeight.w500,
                    ),
                    onSelected: (_) => setState(() => _kitchenFilter = f),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: tickets.isEmpty
                ? const Center(
                    child: Text('Belum ada tiket pesanan dapur.'),
                  )
                : GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 340,
                      mainAxisExtent: 280,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: tickets.length,
                    itemBuilder: (context, idx) {
                      final k = tickets[idx];
                      final color = _kitchenStatusColor(k.status);
                      return Container(
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: color.withValues(alpha: 0.55),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.14),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(15),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${k.orderNumber} • ${k.tableName}',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    k.status,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: color,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              child: ListView.separated(
                                padding: const EdgeInsets.all(12),
                                itemCount: k.items.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 10),
                                itemBuilder: (context, i) {
                                  final item = k.items[i];
                                  return Text(
                                    '${item.quantity}x ${item.productName}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  );
                                },
                              ),
                            ),
                            if (k.status != 'Selesai')
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: FilledButton(
                                    onPressed: () =>
                                        ctrl.advanceKitchenTicket(k.id),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: color,
                                      foregroundColor: Colors.white,
                                    ),
                                    child: Text(
                                      k.status == 'Menunggu'
                                          ? 'Mulai Masak'
                                          : (k.status == 'Dimasak'
                                              ? 'Tandai Siap Saji'
                                              : 'Selesaikan'),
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
      ),
    );
  }
}

