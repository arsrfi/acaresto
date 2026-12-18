import 'package:material_ui/material_ui.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final shift = controller.activeShift;
    final lowStock = controller.lowStockProducts;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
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
                    'Dashboard Toko — ${controller.companyProfile.name}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Database: ${controller.activeDatabase} • Kasir: ${controller.currentUsername} (${controller.currentUser?.role ?? 'Admin'})',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                children: [
                  FilledButton(
                    onPressed: () => controller.selectMenu('sell_pos'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Buka Kasir POS'),
                  ),
                  OutlinedButton(
                    onPressed: () => controller.selectMenu('rep_cashier'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                    ),
                    child: Text(
                      shift == null ? 'Buka Shift' : 'Shift Aktif',
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // KPI Grid
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 320,
              mainAxisExtent: 148,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
            ),
            children: [
              _kpiCard(
                theme: theme,
                isDark: isDark,
                label: 'Omzet Hari Ini',
                value: formatIdr(controller.todayRevenue),
                sub: '${controller.todayTransactionsCount} transaksi selesai',
                accent: AppTheme.primary,
              ),
              _kpiCard(
                theme: theme,
                isDark: isDark,
                label: 'Laba Kotor Total',
                value: formatIdr(controller.totalGrossProfit),
                sub: 'Dari total ${controller.completedSales.length} penjualan',
                accent: AppTheme.secondary,
              ),
              _kpiCard(
                theme: theme,
                isDark: isDark,
                label: 'Nilai Aset Stok',
                value: formatIdr(controller.totalInventoryAssetValue),
                sub: '${controller.products.length} produk terdaftar',
                accent: AppTheme.accentGold,
              ),
              _kpiCard(
                theme: theme,
                isDark: isDark,
                label: 'Saldo Kas Bersih',
                value: formatIdr(controller.netCashBalance),
                sub:
                    'Piutang: ${formatIdr(controller.totalReceivables)} • Hutang: ${formatIdr(controller.totalPayables)}',
                accent: AppTheme.info,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Shift Status + Low Stock Table
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 860;
              final lowStockCard = _panel(
                theme: theme,
                isDark: isDark,
                title: 'Peringatan Stok Menipis (${lowStock.length})',
                child: lowStock.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text('Semua stok produk dalam kondisi aman.'),
                      )
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowHeight: 40,
                          dataRowMinHeight: 42,
                          dataRowMaxHeight: 48,
                          columns: const [
                            DataColumn(label: Text('SKU')),
                            DataColumn(label: Text('Produk')),
                            DataColumn(label: Text('Stok')),
                            DataColumn(label: Text('Min')),
                          ],
                          rows: lowStock.take(6).map((p) {
                            return DataRow(
                              cells: [
                                DataCell(Text(p.sku)),
                                DataCell(Text(p.name)),
                                DataCell(
                                  Text(
                                    '${p.stock} ${p.unit}',
                                    style: const TextStyle(
                                      color: AppTheme.danger,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                DataCell(Text('${p.minStock}')),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
              );

              final recentSalesCard = _panel(
                theme: theme,
                isDark: isDark,
                title: 'Transaksi Terbaru',
                child: controller.sales.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text('Belum ada transaksi penjualan.'),
                      )
                    : Column(
                        children: controller.sales.take(5).map((s) {
                          final isVoid = s.status == 'voided';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${s.invoiceNumber} • ${s.customerName}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          decoration: isVoid
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                      Text(
                                        '${s.paymentType} • ${s.items.length} item • ${s.cashierUsername}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  formatIdr(s.totalAmount),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: isVoid
                                        ? AppTheme.danger
                                        : AppTheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: lowStockCard),
                    const SizedBox(width: 18),
                    Expanded(flex: 2, child: recentSalesCard),
                  ],
                );
              }

              return Column(
                children: [
                  lowStockCard,
                  const SizedBox(height: 18),
                  recentSalesCard,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _kpiCard({
    required ThemeData theme,
    required bool isDark,
    required String label,
    required String value,
    required String sub,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              fontWeight: FontWeight.w600,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: accent,
              ),
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _panel({
    required ThemeData theme,
    required bool isDark,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

