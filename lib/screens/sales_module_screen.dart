import 'package:material_ui/material_ui.dart';
import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/full_screen_scaffold.dart';

class SalesModuleScreen extends StatefulWidget {
  const SalesModuleScreen({
    super.key,
    required this.controller,
    required this.sectionKey,
  });

  final RestaurantController controller;
  final String sectionKey;

  @override
  State<SalesModuleScreen> createState() => _SalesModuleScreenState();
}

class _SalesModuleScreenState extends State<SalesModuleScreen> {
  String _query = '';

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
          _buildHeader(theme, ctrl),
          const SizedBox(height: 18),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.dividerColor),
              ),
              child: _buildTable(context, ctrl),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, RestaurantController ctrl) {
    String title = 'Penjualan';
    String? btnLabel;
    VoidCallback? onBtn;

    switch (widget.sectionKey) {
      case 'sell_order':
        title = 'Penjualan › Pesanan Penjualan';
        btnLabel = '+ Buat Pesanan';
        onBtn = () => _openSalesOrderForm(ctrl);
      case 'sell_delivery':
        title = 'Penjualan › Pengiriman Barang';
        btnLabel = '+ Buat Surat Jalan';
        onBtn = () => _openDeliveryForm(ctrl);
      case 'sell_invoice':
        title = 'Penjualan › Faktur Penjualan';
        btnLabel = '+ Buat Faktur di POS';
        onBtn = () => ctrl.selectMenu('sell_pos');
      case 'sell_receivable':
        title = 'Penjualan › Pembayaran Piutang';
      case 'sell_return':
        title = 'Penjualan › Retur Penjualan';
        btnLabel = '+ Buat Retur Penjualan';
        onBtn = ctrl.completedSales.isEmpty
            ? null
            : () => _openReturnForm(ctrl);
      case 'sell_history':
        title = 'Penjualan › Riwayat Penjualan';
    }

    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          title,
          style: theme.textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        Wrap(
          spacing: 12,
          children: [
            SizedBox(
              width: 240,
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Cari nomor / pelanggan...',
                  isDense: true,
                  prefixIcon: Icon(Icons.search_rounded, size: 18),
                ),
              ),
            ),
            if (btnLabel != null)
              FilledButton(
                onPressed: onBtn,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                ),
                child: Text(btnLabel),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildTable(BuildContext context, RestaurantController ctrl) {
    final q = _query.trim().toLowerCase();

    switch (widget.sectionKey) {
      case 'sell_order':
        return ctrl.salesOrders.isEmpty
            ? const Center(child: Text('Belum ada pesanan penjualan.'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('No. Pesanan')),
                    DataColumn(label: Text('Pelanggan')),
                    DataColumn(label: Text('Total')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: ctrl.salesOrders.map((so) {
                    return DataRow(cells: [
                      DataCell(Text(so.orderNumber,
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text(so.customerName)),
                      DataCell(Text(formatIdr(so.totalAmount))),
                      DataCell(Text(so.status)),
                      DataCell(TextButton(
                        onPressed: () => ctrl.selectMenu('sell_pos'),
                        child: const Text('Konversi ke POS'),
                      )),
                    ]);
                  }).toList(),
                ),
              );

      case 'sell_delivery':
        return ctrl.deliveries.isEmpty
            ? const Center(child: Text('Belum ada surat jalan pengiriman.'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('No. Surat Jalan')),
                    DataColumn(label: Text('Ref Pesanan')),
                    DataColumn(label: Text('Pelanggan')),
                    DataColumn(label: Text('Ekspedisi')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: ctrl.deliveries
                      .map((d) => DataRow(cells: [
                            DataCell(Text(d.deliveryNumber)),
                            DataCell(Text(d.salesOrderNumber)),
                            DataCell(Text(d.customerName)),
                            DataCell(Text(d.expedition)),
                            DataCell(Text(d.status)),
                          ]))
                      .toList(),
                ),
              );

      case 'sell_receivable':
        final list = ctrl.debts.where((d) => d.type == 'Piutang').toList();
        return list.isEmpty
            ? const Center(child: Text('Tidak ada piutang pelanggan.'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Faktur')),
                    DataColumn(label: Text('Pelanggan')),
                    DataColumn(label: Text('Total')),
                    DataColumn(label: Text('Sisa Piutang')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: list.map((d) {
                    return DataRow(cells: [
                      DataCell(Text(d.referenceNumber)),
                      DataCell(Text(d.partyName)),
                      DataCell(Text(formatIdr(d.totalAmount))),
                      DataCell(Text(formatIdr(d.remaining))),
                      DataCell(Text(d.status)),
                      DataCell(d.status == 'Lunas'
                          ? const Text('-')
                          : TextButton(
                              onPressed: () => _openPayReceivablePage(ctrl, d),
                              child: const Text('Terima Bayar'),
                            )),
                    ]);
                  }).toList(),
                ),
              );

      case 'sell_return':
        final rets =
            ctrl.returns.where((r) => r.type == 'Penjualan').toList();
        return rets.isEmpty
            ? const Center(child: Text('Belum ada retur penjualan.'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('No. Retur')),
                    DataColumn(label: Text('Faktur')),
                    DataColumn(label: Text('Pelanggan')),
                    DataColumn(label: Text('Total')),
                    DataColumn(label: Text('Alasan')),
                  ],
                  rows: rets
                      .map((r) => DataRow(cells: [
                            DataCell(Text(r.returnNumber)),
                            DataCell(Text(r.referenceNumber)),
                            DataCell(Text(r.partyName)),
                            DataCell(Text(formatIdr(r.totalAmount))),
                            DataCell(Text(r.reason)),
                          ]))
                      .toList(),
                ),
              );

      default:
        // sell_invoice, sell_history
        final list = ctrl.sales
            .where((s) =>
                q.isEmpty ||
                s.invoiceNumber.toLowerCase().contains(q) ||
                s.customerName.toLowerCase().contains(q))
            .toList();
        return list.isEmpty
            ? const Center(child: Text('Belum ada transaksi penjualan.'))
            : SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('No. Faktur')),
                      DataColumn(label: Text('Pelanggan')),
                      DataColumn(label: Text('Kasir')),
                      DataColumn(label: Text('Metode')),
                      DataColumn(label: Text('Total')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Aksi')),
                    ],
                    rows: list.map((s) {
                      final isVoid = s.status == 'voided';
                      return DataRow(cells: [
                        DataCell(Text(s.invoiceNumber,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700))),
                        DataCell(Text(s.customerName)),
                        DataCell(Text(s.cashierUsername)),
                        DataCell(Text(s.paymentType)),
                        DataCell(Text(formatIdr(s.totalAmount))),
                        DataCell(Text(isVoid ? 'Dibatalkan' : 'Selesai')),
                        DataCell(Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              onPressed: () => _openSaleDetailPage(ctrl, s),
                              child: const Text('Detail'),
                            ),
                            TextButton(
                              onPressed: () async {
                                final res = await ctrl.printSaleReceipt(
                                  s,
                                  isReprint: true,
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(res.message)),
                                  );
                                }
                              },
                              child: const Text('Cetak Ulang'),
                            ),
                            if (!isVoid && ctrl.permissions.canVoid)
                              TextButton(
                                onPressed: () => _confirmVoid(context, ctrl, s),
                                style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.danger),
                                child: const Text('Void'),
                              ),
                          ],
                        )),
                      ]);
                    }).toList(),
                  ),
                ),
              );
    }
  }

  void _openSaleDetailPage(RestaurantController ctrl, SaleTransaction s) {
    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Penjualan', 'Riwayat', 'Detail Faktur'],
        title: s.invoiceNumber,
        subtitle: '${s.customerName} • Kasir: ${s.cashierUsername}',
        onBack: ctrl.closeFullScreenPage,
        showFooter: false,
        body: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DataTable(
                columns: const [
                  DataColumn(label: Text('Barang')),
                  DataColumn(label: Text('Qty')),
                  DataColumn(label: Text('Harga')),
                  DataColumn(label: Text('Subtotal')),
                ],
                rows: s.items
                    .map((i) => DataRow(cells: [
                          DataCell(Text(i.productName)),
                          DataCell(Text('${i.quantity}')),
                          DataCell(Text(formatIdr(i.sellPrice))),
                          DataCell(Text(formatIdr(i.subtotal))),
                        ]))
                    .toList(),
              ),
              const Divider(height: 24),
              Text('Total: ${formatIdr(s.totalAmount)}',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primary)),
            ],
          ),
        ),
      ),
    );
  }

  void _openSalesOrderForm(RestaurantController ctrl) {
    if (ctrl.customers.isEmpty || ctrl.products.isEmpty) return;
    Customer cust = ctrl.customers.first;
    Product prod = ctrl.products.first;
    final qtyCtrl = TextEditingController(text: '2');

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Penjualan', 'Pesanan Penjualan', 'Buat Pesanan'],
          title: 'Buat Pesanan Penjualan',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            final qty = int.tryParse(qtyCtrl.text) ?? 0;
            if (qty <= 0) return;
            await ctrl.saveSalesOrder(SalesOrder(
              id: 'so_${DateTime.now().microsecondsSinceEpoch}',
              orderNumber: 'SO-${DateTime.now().millisecondsSinceEpoch % 100000}',
              customerId: cust.id,
              customerName: cust.name,
              createdAt: DateTime.now(),
              items: [
                SaleItemRecord(
                  productId: prod.id,
                  productName: prod.name,
                  barcode: prod.barcode,
                  quantity: qty,
                  buyPrice: prod.buyPrice,
                  sellPrice: prod.sellPrice,
                ),
              ],
              totalAmount: qty * prod.sellPrice,
              status: 'Menunggu',
            ));
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: cust.id,
                  decoration: const InputDecoration(labelText: 'Pelanggan'),
                  items: ctrl.customers
                      .map((c) =>
                          DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  onChanged: (id) {
                    if (id != null) {
                      setLocal(() =>
                          cust = ctrl.customers.firstWhere((c) => c.id == id));
                    }
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: prod.id,
                  decoration: const InputDecoration(labelText: 'Barang'),
                  items: ctrl.products
                      .map((p) =>
                          DropdownMenuItem(value: p.id, child: Text(p.name)))
                      .toList(),
                  onChanged: (id) {
                    if (id != null) {
                      setLocal(() =>
                          prod = ctrl.products.firstWhere((p) => p.id == id));
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Jumlah')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openDeliveryForm(RestaurantController ctrl) {
    final soCtrl = TextEditingController(
      text: ctrl.salesOrders.isNotEmpty
          ? ctrl.salesOrders.first.orderNumber
          : 'SO-MANUAL',
    );
    final custCtrl = TextEditingController(
      text: ctrl.salesOrders.isNotEmpty
          ? ctrl.salesOrders.first.customerName
          : 'Pelanggan Umum',
    );
    final expCtrl = TextEditingController(text: 'JNE Express');

    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Penjualan', 'Pengiriman', 'Surat Jalan'],
        title: 'Buat Surat Jalan Pengiriman',
        onBack: ctrl.closeFullScreenPage,
        onSave: () async {
          await ctrl.saveDelivery(DeliveryOrder(
            id: 'del_${DateTime.now().microsecondsSinceEpoch}',
            deliveryNumber:
                'SJ-${DateTime.now().millisecondsSinceEpoch % 100000}',
            salesOrderNumber: soCtrl.text.trim(),
            customerName: custCtrl.text.trim(),
            expedition: expCtrl.text.trim(),
            createdAt: DateTime.now(),
            items: const [],
            status: 'Dikirim',
          ));
          ctrl.closeFullScreenPage();
        },
        body: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            children: [
              TextField(
                  controller: soCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Nomor Pesanan')),
              const SizedBox(height: 16),
              TextField(
                  controller: custCtrl,
                  decoration: const InputDecoration(labelText: 'Pelanggan')),
              const SizedBox(height: 16),
              TextField(
                  controller: expCtrl,
                  decoration: const InputDecoration(labelText: 'Ekspedisi')),
            ],
          ),
        ),
      ),
    );
  }

  void _openPayReceivablePage(RestaurantController ctrl, DebtRecord debt) {
    final amtCtrl = TextEditingController(text: '${debt.remaining}');
    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Penjualan', 'Pembayaran Piutang', 'Terima'],
        title: 'Pembayaran Piutang ${debt.referenceNumber}',
        subtitle: '${debt.partyName} • Sisa: ${formatIdr(debt.remaining)}',
        onBack: ctrl.closeFullScreenPage,
        onSave: () async {
          final amt = int.tryParse(amtCtrl.text) ?? 0;
          if (amt > 0) await ctrl.payDebt(debt, amt);
          ctrl.closeFullScreenPage();
        },
        body: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: TextField(
            controller: amtCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Nominal Bayar (Rp)'),
          ),
        ),
      ),
    );
  }

  void _openReturnForm(RestaurantController ctrl) {
    final sale = ctrl.completedSales.first;
    final reasonCtrl = TextEditingController(text: 'Barang dikembalikan');
    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Penjualan', 'Retur Penjualan', 'Buat Retur'],
        title: 'Retur Penjualan (${sale.invoiceNumber})',
        subtitle: 'Pelanggan: ${sale.customerName}',
        onBack: ctrl.closeFullScreenPage,
        onSave: () async {
          await ctrl.recordReturn(
            type: 'Penjualan',
            referenceNumber: sale.invoiceNumber,
            partyName: sale.customerName,
            items: [sale.items.first],
            reason: reasonCtrl.text.trim(),
          );
          ctrl.closeFullScreenPage();
        },
        body: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Barang diretur: ${sale.items.first.quantity}x ${sale.items.first.productName}'),
              const SizedBox(height: 16),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(labelText: 'Alasan Retur'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmVoid(
      BuildContext context, RestaurantController ctrl, SaleTransaction s) async {
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Batalkan ${s.invoiceNumber}?'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: 'Alasan Pembatalan'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Void'),
          ),
        ],
      ),
    );
    if (ok == true && reasonCtrl.text.trim().isNotEmpty) {
      await ctrl.voidSaleTransaction(sale: s, reason: reasonCtrl.text.trim());
    }
    reasonCtrl.dispose();
  }
}

