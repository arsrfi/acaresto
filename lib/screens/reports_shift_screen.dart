import 'package:material_ui/material_ui.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';

class ReportsShiftScreen extends StatefulWidget {
  const ReportsShiftScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<ReportsShiftScreen> createState() => _ReportsShiftScreenState();
}

class _ReportsShiftScreenState extends State<ReportsShiftScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctrl = widget.controller;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Shift Kasir & Laporan Lengkap',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: const [
              Tab(text: 'Shift & Tutup Kasir'),
              Tab(text: 'Laporan Penjualan'),
              Tab(text: 'Laporan Pembelian'),
              Tab(text: 'Laporan Stok'),
              Tab(text: 'Laporan Keuntungan'),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildShiftTab(context, theme, isDark, ctrl),
                _buildSalesReport(theme, isDark, ctrl),
                _buildPurchaseReport(theme, isDark, ctrl),
                _buildStockReport(theme, isDark, ctrl),
                _buildProfitReport(theme, isDark, ctrl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShiftTab(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    final active = ctrl.activeShift;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.dividerColor),
          ),
          child: active == null
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Belum Ada Shift Aktif',
                            style: TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 16)),
                        SizedBox(height: 4),
                        Text('Buka shift kasir untuk mencatat modal awal laci.'),
                      ],
                    ),
                    FilledButton(
                      onPressed: () => _showOpenShiftDialog(context),
                      child: const Text('Buka Shift Kasir'),
                    ),
                  ],
                )
              : Wrap(
                  spacing: 24,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Shift Aktif: ${active.cashierUsername}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                              color: AppTheme.secondary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Modal Awal: ${formatIdr(active.openingCash)} • Penjualan Tunai: ${formatIdr(active.totalSalesCash)} • Non-Tunai: ${formatIdr(active.totalSalesNonCash)}',
                        ),
                        Text(
                          'Estimasi Kas Laci: ${formatIdr(active.expectedCash)}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.danger),
                      onPressed: () => _showCloseShiftDialog(context, active.expectedCash),
                      child: const Text('Tutup Kasir'),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 18),
        const Text('Riwayat Shift',
            style: TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.dividerColor),
            ),
            child: ctrl.shifts.isEmpty
                ? const Center(child: Text('Belum ada riwayat shift.'))
                : SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Kasir')),
                          DataColumn(label: Text('Modal Awal')),
                          DataColumn(label: Text('Kas Sistem')),
                          DataColumn(label: Text('Kas Aktual')),
                          DataColumn(label: Text('Selisih')),
                          DataColumn(label: Text('Status')),
                        ],
                        rows: ctrl.shifts.map((s) {
                          return DataRow(cells: [
                            DataCell(Text(s.cashierUsername)),
                            DataCell(Text(formatIdr(s.openingCash))),
                            DataCell(Text(formatIdr(s.expectedCash))),
                            DataCell(Text(formatIdr(s.actualCash))),
                            DataCell(Text(formatIdr(s.difference))),
                            DataCell(Text(s.status == 'open' ? 'Aktif' : 'Tutup')),
                          ]);
                        }).toList(),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildSalesReport(
      ThemeData theme, bool isDark, RestaurantController ctrl) {
    final completed = ctrl.completedSales;
    final totalTax = completed.fold<int>(0, (s, e) => s + e.taxAmount);
    final totalDisc = completed.fold<int>(0, (s, e) => s + e.discountAmount);
    return _reportCard(
      theme: theme,
      isDark: isDark,
      rows: [
        ('Jumlah Transaksi Selesai', '${completed.length} faktur'),
        ('Total Penjualan Kotor', formatIdr(ctrl.totalGrossSales)),
        ('Total Diskon Diberikan', formatIdr(totalDisc)),
        ('Total Pajak Terkumpul', formatIdr(totalTax)),
        ('Total Piutang Belum Lunas', formatIdr(ctrl.totalReceivables)),
      ],
    );
  }

  Widget _buildPurchaseReport(
      ThemeData theme, bool isDark, RestaurantController ctrl) {
    final totalPo = ctrl.purchases.fold<int>(0, (s, e) => s + e.totalAmount);
    final totalPaid = ctrl.purchases.fold<int>(0, (s, e) => s + e.paidAmount);
    return _reportCard(
      theme: theme,
      isDark: isDark,
      rows: [
        ('Jumlah Transaksi Pembelian', '${ctrl.purchases.length} PO'),
        ('Total Nilai Pembelian', formatIdr(totalPo)),
        ('Total Sudah Dibayar', formatIdr(totalPaid)),
        ('Total Hutang Usaha', formatIdr(ctrl.totalPayables)),
      ],
    );
  }

  Widget _buildStockReport(
      ThemeData theme, bool isDark, RestaurantController ctrl) {
    final totalUnits = ctrl.products.fold<int>(0, (s, p) => s + p.stock);
    return _reportCard(
      theme: theme,
      isDark: isDark,
      rows: [
        ('Total SKU Produk', '${ctrl.products.length} produk'),
        ('Total Unit Fisik di Gudang', '$totalUnits unit'),
        ('Produk Stok Menipis', '${ctrl.lowStockProducts.length} produk'),
        ('Total Nilai Aset Stok (HPP)',
            formatIdr(ctrl.totalInventoryAssetValue)),
      ],
    );
  }

  Widget _buildProfitReport(
      ThemeData theme, bool isDark, RestaurantController ctrl) {
    final expenses = ctrl.cashEntries
        .where((e) =>
            e.type == 'Keluar' &&
            e.category != 'Pembelian Barang' &&
            e.category != 'Pembayaran Hutang')
        .fold<int>(0, (s, e) => s + e.amount);
    final netProfit = ctrl.totalGrossProfit - expenses;

    return _reportCard(
      theme: theme,
      isDark: isDark,
      rows: [
        ('Total Pendapatan Penjualan', formatIdr(ctrl.totalGrossSales)),
        ('Harga Pokok Penjualan (HPP)', formatIdr(ctrl.totalCogs)),
        ('Laba Kotor (Gross Profit)', formatIdr(ctrl.totalGrossProfit)),
        ('Biaya Operasional & Retur', formatIdr(expenses)),
        ('Estimasi Laba Bersih', formatIdr(netProfit)),
      ],
    );
  }

  Widget _reportCard({
    required ThemeData theme,
    required bool isDark,
    required List<(String, String)> rows,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: rows.map((r) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(r.$1, style: const TextStyle(fontSize: 15)),
                Text(
                  r.$2,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Future<void> _showOpenShiftDialog(BuildContext context) async {
    final cashCtrl = TextEditingController(text: '500000');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buka Shift Kasir'),
        content: TextField(
          controller: cashCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Modal Awal Laci (Rp)'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Buka Shift')),
        ],
      ),
    );
    if (ok == true) {
      await widget.controller.openShift(int.tryParse(cashCtrl.text) ?? 0);
    }
    cashCtrl.dispose();
  }

  Future<void> _showCloseShiftDialog(
      BuildContext context, int expectedCash) async {
    final actualCtrl = TextEditingController(text: '$expectedCash');
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tutup Kasir (Closing Shift)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Estimasi kas sistem: ${formatIdr(expectedCash)}'),
            const SizedBox(height: 12),
            TextField(
              controller: actualCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'Kas Fisik Aktual (Rp)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Catatan Shift'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tutup Kasir'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.controller.closeActiveShift(
        int.tryParse(actualCtrl.text) ?? expectedCash,
        noteCtrl.text.trim(),
      );
    }
    actualCtrl.dispose();
    noteCtrl.dispose();
  }
}

