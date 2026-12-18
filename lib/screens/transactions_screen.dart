import 'package:material_ui/material_ui.dart';
import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _query = '';
  String _statusFilter = 'Semua';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctrl = widget.controller;

    final filtered = ctrl.sales.where((s) {
      final q = _query.trim().toLowerCase();
      final matchesQ = q.isEmpty ||
          s.invoiceNumber.toLowerCase().contains(q) ||
          s.customerName.toLowerCase().contains(q) ||
          s.cashierUsername.toLowerCase().contains(q);
      final matchesStatus = _statusFilter == 'Semua' ||
          (_statusFilter == 'Selesai' && s.status == 'completed') ||
          (_statusFilter == 'Dibatalkan' && s.status == 'voided');
      return matchesQ && matchesStatus;
    }).toList();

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
                    'Riwayat Transaksi Penjualan',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Setiap transaksi tercatat permanen dengan nomor faktur unik',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 12,
                children: [
                  SizedBox(
                    width: 240,
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: const InputDecoration(
                        hintText: 'Cari No. Faktur / Pelanggan...',
                        isDense: true,
                        prefixIcon: Icon(Icons.search_rounded, size: 18),
                      ),
                    ),
                  ),
                  DropdownButton<String>(
                    value: _statusFilter,
                    items: const ['Semua', 'Selesai', 'Dibatalkan']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _statusFilter = v);
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.dividerColor),
              ),
              child: filtered.isEmpty
                  ? const Center(child: Text('Belum ada transaksi ditemukan.'))
                  : SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('No. Transaksi')),
                            DataColumn(label: Text('Tanggal')),
                            DataColumn(label: Text('Pelanggan')),
                            DataColumn(label: Text('Kasir')),
                            DataColumn(label: Text('Metode')),
                            DataColumn(label: Text('Total')),
                            DataColumn(label: Text('Status')),
                            DataColumn(label: Text('Aksi')),
                          ],
                          rows: filtered.map((s) {
                            final isVoid = s.status == 'voided';
                            return DataRow(
                              cells: [
                                DataCell(Text(s.invoiceNumber,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700))),
                                DataCell(Text(
                                    '${s.createdAt.day}/${s.createdAt.month}/${s.createdAt.year} ${s.createdAt.hour.toString().padLeft(2, '0')}:${s.createdAt.minute.toString().padLeft(2, '0')}')),
                                DataCell(Text(s.customerName)),
                                DataCell(Text(s.cashierUsername)),
                                DataCell(Text(s.paymentType)),
                                DataCell(Text(
                                  formatIdr(s.totalAmount),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800),
                                )),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: (isVoid
                                              ? AppTheme.danger
                                              : AppTheme.secondary)
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      isVoid ? 'Dibatalkan' : 'Selesai',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: isVoid
                                            ? AppTheme.danger
                                            : AppTheme.secondary,
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton(
                                        onPressed: () =>
                                            _showDetailDialog(context, s),
                                        child: const Text('Detail'),
                                      ),
                                      if (!isVoid && ctrl.permissions.canVoid)
                                        TextButton(
                                          onPressed: () =>
                                              _showVoidDialog(context, s),
                                          style: TextButton.styleFrom(
                                              foregroundColor: AppTheme.danger),
                                          child: const Text('Void'),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDetailDialog(BuildContext context, SaleTransaction s) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Faktur ${s.invoiceNumber}'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pelanggan: ${s.customerName}'),
              Text('Kasir: ${s.cashierUsername} • Metode: ${s.paymentType}'),
              if (s.notes.isNotEmpty) Text('Catatan: ${s.notes}'),
              const Divider(height: 20),
              ...s.items.map((i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                            child: Text('${i.quantity}x ${i.productName}')),
                        Text(formatIdr(i.subtotal)),
                      ],
                    ),
                  )),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                  Text(formatIdr(s.totalAmount),
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppTheme.primary)),
                ],
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _showVoidDialog(BuildContext context, SaleTransaction s) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Batalkan ${s.invoiceNumber}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Pembatalan akan mengembalikan stok barang dan mencatat aktivitas di Audit Log.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Alasan Pembatalan (Wajib)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Konfirmasi Void'),
          ),
        ],
      ),
    );
    if (ok == true && reasonCtrl.text.trim().isNotEmpty) {
      await widget.controller.voidSaleTransaction(
        sale: s,
        reason: reasonCtrl.text.trim(),
      );
    }
    reasonCtrl.dispose();
  }
}

