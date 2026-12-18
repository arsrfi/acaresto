import 'package:material_ui/material_ui.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Laporan & Analitik Restoran',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Ringkasan performa penjualan, okupansi meja, dan transaksi terbaru',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 18),

          // KPI Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final kpis = [
                (
                  'Pendapatan Hari Ini',
                  formatIdr(controller.totalDailyRevenue),
                  Icons.account_balance_wallet_rounded,
                  AppTheme.primary,
                  '+14.2% vs kemarin',
                ),
                (
                  'Total Pesanan',
                  '${controller.totalOrdersCount} Transaksi',
                  Icons.receipt_long_rounded,
                  AppTheme.secondary,
                  '${controller.activeKitchenOrdersCount} sedang diproses',
                ),
                (
                  'Rata-rata Transaksi',
                  formatIdr(controller.averageTicketSize),
                  Icons.trending_up_rounded,
                  AppTheme.accentGold,
                  'Target harian tercapai',
                ),
                (
                  'Okupansi Meja',
                  '${controller.occupiedTablesCount} / ${controller.tables.length} Meja',
                  Icons.table_restaurant_rounded,
                  AppTheme.info,
                  'Area Indoor & Patio aktif',
                ),
              ];

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 310,
                  mainAxisExtent: 132,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                ),
                itemCount: kpis.length,
                itemBuilder: (context, index) {
                  final kpi = kpis[index];
                  return Card(
                    color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                kpi.$1,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.65),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: kpi.$4.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(kpi.$3, size: 16, color: kpi.$4),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            kpi.$2,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            kpi.$5,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: kpi.$4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),

          const SizedBox(height: 18),

          // Chart + Recent Transactions
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 860;
              final chartCard = Card(
                color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tren Penjualan Per Jam',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Puncak kunjungan terjadi pada jam makan siang (12:00) & makan malam (19:00)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 210,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _RevenueBarPainter(
                            isDark: isDark,
                            values: const [
                              0.32,
                              0.55,
                              0.88,
                              0.64,
                              0.48,
                              0.75,
                              0.95,
                              0.68,
                            ],
                            labels: const [
                              '10:00',
                              '11:00',
                              '12:00',
                              '14:00',
                              '16:00',
                              '18:00',
                              '19:00',
                              '21:00',
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );

              final recentCard = Card(
                color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Transaksi Terbaru',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...controller.orders.take(5).map((order) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: order.status.color
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  order.orderType.icon,
                                  size: 18,
                                  color: order.status.color,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${order.orderNumber} • ${order.tableName}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Text(
                                      '${order.items.length} menu • ${order.paymentMethod}',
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
                                formatIdr(order.total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: chartCard),
                    const SizedBox(width: 14),
                    Expanded(flex: 2, child: recentCard),
                  ],
                );
              }

              return Column(
                children: [
                  chartCard,
                  const SizedBox(height: 14),
                  recentCard,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _RevenueBarPainter extends CustomPainter {
  _RevenueBarPainter({
    required this.isDark,
    required this.values,
    required this.labels,
  });

  final bool isDark;
  final List<double> values;
  final List<String> labels;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08)
      ..strokeWidth = 1;

    const bottomMargin = 26.0;
    final chartHeight = size.height - bottomMargin;

    // Horizontal grid lines
    for (int i = 0; i <= 4; i++) {
      final y = chartHeight * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / values.length;
    final barWidth = (slotWidth * 0.48).clamp(14.0, 36.0);

    for (int i = 0; i < values.length; i++) {
      final barHeight = chartHeight * values[i];
      final x = i * slotWidth + (slotWidth - barWidth) / 2;
      final top = chartHeight - barHeight;

      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, top, barWidth, barHeight),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      );

      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.primary,
            AppTheme.primary.withValues(alpha: 0.45),
          ],
        ).createShader(rect.outerRect);

      canvas.drawRRect(rect, paint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color:
                (isDark ? Colors.white : Colors.black).withValues(alpha: 0.6),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(
          i * slotWidth + (slotWidth - textPainter.width) / 2,
          chartHeight + 6,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RevenueBarPainter oldDelegate) => false;
}
