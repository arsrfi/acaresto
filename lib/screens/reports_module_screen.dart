import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/full_screen_scaffold.dart';

class ReportsModuleScreen extends StatefulWidget {
  const ReportsModuleScreen({
    super.key,
    required this.controller,
    required this.sectionKey,
  });

  final RestaurantController controller;
  final String sectionKey;

  @override
  State<ReportsModuleScreen> createState() => _ReportsModuleScreenState();
}

class _ReportsModuleScreenState extends State<ReportsModuleScreen> {
  String _period = 'Semua';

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
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _title(),
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              Wrap(
                spacing: 10,
                children: [
                  DropdownButton<String>(
                    value: _period,
                    items: const ['Semua', 'Harian', 'Bulanan', 'Tahunan']
                        .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _period = v);
                    },
                  ),
                  OutlinedButton(
                    onPressed: () => _openPrintPreview(ctrl),
                    child: const Text('Preview Cetak'),
                  ),
                  FilledButton(
                    onPressed: () => _exportCsv(context, ctrl),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Export Excel (CSV)'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.dividerColor),
              ),
              child: _buildReportContent(theme, ctrl),
            ),
          ),
        ],
      ),
    );
  }

  String _title() {
    switch (widget.sectionKey) {
      case 'rep_sales':
        return 'Laporan › Laporan Penjualan';
      case 'rep_purchase':
        return 'Laporan › Laporan Pembelian';
      case 'rep_inventory':
        return 'Laporan › Laporan Persediaan';
      case 'rep_finance':
        return 'Laporan › Laporan Keuangan';
      default:
        return 'Laporan › Laporan Kasir & Shift';
    }
  }

  List<(String, String)> _getRows(RestaurantController ctrl) {
    final now = DateTime.now();
    bool inPeriod(DateTime dt) {
      switch (_period) {
        case 'Harian':
          return dt.year == now.year &&
              dt.month == now.month &&
              dt.day == now.day;
        case 'Bulanan':
          return dt.year == now.year && dt.month == now.month;
        case 'Tahunan':
          return dt.year == now.year;
        default:
          return true;
      }
    }

    switch (widget.sectionKey) {
      case 'rep_sales':
        final sales =
            ctrl.completedSales.where((s) => inPeriod(s.createdAt)).toList();
        final gross = sales.fold<int>(0, (s, e) => s + e.totalAmount);
        final disc = sales.fold<int>(0, (s, e) => s + e.discountAmount);
        final tax = sales.fold<int>(0, (s, e) => s + e.taxAmount);
        return [
          ('Periode Laporan', _period),
          ('Jumlah Faktur Penjualan', '${sales.length} transaksi'),
          ('Total Penjualan', formatIdr(gross)),
          ('Total Diskon', formatIdr(disc)),
          ('Total Pajak', formatIdr(tax)),
          ('Total Piutang Aktif', formatIdr(ctrl.totalReceivables)),
        ];

      case 'rep_purchase':
        final pos =
            ctrl.purchases.where((p) => inPeriod(p.createdAt)).toList();
        final total = pos.fold<int>(0, (s, e) => s + e.totalAmount);
        final paid = pos.fold<int>(0, (s, e) => s + e.paidAmount);
        return [
          ('Periode Laporan', _period),
          ('Jumlah Faktur Pembelian', '${pos.length} faktur'),
          ('Total Pembelian', formatIdr(total)),
          ('Pembelian Tunai/Dibayar', formatIdr(paid)),
          ('Hutang Pembelian', formatIdr(total - paid)),
        ];

      case 'rep_inventory':
        final totalUnits = ctrl.products.fold<int>(0, (s, p) => s + p.stock);
        return [
          ('Total SKU Barang', '${ctrl.products.length} produk'),
          ('Total Unit Fisik', '$totalUnits unit'),
          ('Barang Stok Menipis', '${ctrl.lowStockProducts.length} produk'),
          ('Barang Stok Kosong', '${ctrl.outOfStockProducts.length} produk'),
          ('Nilai Persediaan (HPP)', formatIdr(ctrl.totalInventoryAssetValue)),
        ];

      case 'rep_finance':
        return [
          ('Pendapatan Penjualan', formatIdr(ctrl.totalGrossSales)),
          ('Harga Pokok Penjualan (HPP)', formatIdr(ctrl.totalCogs)),
          ('Laba Kotor', formatIdr(ctrl.totalGrossProfit)),
          ('Total Kas Masuk', formatIdr(ctrl.totalCashIn)),
          ('Total Kas Keluar', formatIdr(ctrl.totalCashOut)),
          ('Saldo Kas Bersih', formatIdr(ctrl.netCashBalance)),
        ];

      default:
        final active = ctrl.activeShift;
        return [
          ('Status Shift Saat Ini', active == null ? 'Belum Dibuka' : 'Aktif (${active.cashierUsername})'),
          ('Modal Awal Shift', formatIdr(active?.openingCash ?? 0)),
          ('Penjualan Tunai Shift', formatIdr(active?.totalSalesCash ?? 0)),
          ('Penjualan Non-Tunai Shift', formatIdr(active?.totalSalesNonCash ?? 0)),
          ('Estimasi Kas Laci', formatIdr(active?.expectedCash ?? 0)),
          ('Total Riwayat Shift', '${ctrl.shifts.length} sesi'),
        ];
    }
  }

  Widget _buildReportContent(ThemeData theme, RestaurantController ctrl) {
    final rows = _getRows(ctrl);
    return ListView.separated(
      itemCount: rows.length,
      separatorBuilder: (_, _) => const Divider(height: 22),
      itemBuilder: (context, idx) {
        final r = rows[idx];
        return Row(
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
        );
      },
    );
  }

  void _openPrintPreview(RestaurantController ctrl) {
    final rows = _getRows(ctrl);
    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Laporan', 'Preview Cetak'],
        title: _title(),
        subtitle: '${ctrl.companyProfile.name} • Periode: $_period',
        onBack: ctrl.closeFullScreenPage,
        showFooter: false,
        body: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ctrl.companyProfile.name,
                  style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 20,
                      fontWeight: FontWeight.w900)),
              Text(ctrl.companyProfile.address,
                  style: const TextStyle(color: Colors.black54)),
              const Divider(height: 24),
              ...rows.map((r) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(r.$1,
                            style: const TextStyle(color: Colors.black87)),
                        Text(r.$2,
                            style: const TextStyle(
                                color: Colors.black87,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportCsv(
      BuildContext context, RestaurantController ctrl) async {
    final docs = await getApplicationDocumentsDirectory();
    final exportDir = Directory(p.join(docs.path, 'AcaResto', 'exports'));
    if (!exportDir.existsSync()) exportDir.createSync(recursive: true);
    final file = File(p.join(
      exportDir.path,
      '${widget.sectionKey}_${DateTime.now().millisecondsSinceEpoch}.csv',
    ));
    final rows = _getRows(ctrl);
    final csv = rows.map((r) => '"${r.$1}","${r.$2}"').join('\n');
    await file.writeAsString('Metrik,Nilai\n$csv');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Berhasil export ke ${file.path}')),
      );
    }
  }
}

