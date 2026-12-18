import 'package:material_ui/material_ui.dart';
import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/full_screen_scaffold.dart';

class PurchasingModuleScreen extends StatefulWidget {
  const PurchasingModuleScreen({
    super.key,
    required this.controller,
    required this.sectionKey,
  });

  final RestaurantController controller;
  final String sectionKey;

  @override
  State<PurchasingModuleScreen> createState() => _PurchasingModuleScreenState();
}

class _PurchasingModuleScreenState extends State<PurchasingModuleScreen> {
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
              child: _buildTable(context, theme, ctrl),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, RestaurantController ctrl) {
    String title = 'Pembelian';
    String? btnLabel;
    VoidCallback? onBtn;

    switch (widget.sectionKey) {
      case 'buy_po':
        title = 'Pembelian › Pesanan Pembelian (PO)';
        btnLabel = '+ Buat PO Baru';
        onBtn = () => _openPoForm(ctrl);
      case 'buy_receipt':
        title = 'Pembelian › Penerimaan Barang';
        btnLabel = '+ Terima Barang';
        onBtn = () => _openReceiptForm(ctrl);
      case 'buy_invoice':
        title = 'Pembelian › Faktur Pembelian';
        btnLabel = '+ Input Faktur Pembelian';
        onBtn = () => _openPurchaseInvoiceForm(ctrl);
      case 'buy_debt':
        title = 'Pembelian › Pembayaran Hutang';
      case 'buy_return':
        title = 'Pembelian › Retur Pembelian';
        btnLabel = '+ Buat Retur Pembelian';
        onBtn = ctrl.purchases.isEmpty ? null : () => _openReturnForm(ctrl);
      case 'buy_report':
        title = 'Pembelian › Laporan Pembelian';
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
                  hintText: 'Cari nomor / supplier...',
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

  Widget _buildTable(
      BuildContext context, ThemeData theme, RestaurantController ctrl) {
    final q = _query.trim().toLowerCase();

    switch (widget.sectionKey) {
      case 'buy_po':
        final list = ctrl.purchaseOrderDocs
            .where((p) =>
                q.isEmpty ||
                p.poNumber.toLowerCase().contains(q) ||
                p.supplierName.toLowerCase().contains(q))
            .toList();
        return list.isEmpty
            ? const Center(child: Text('Belum ada Pesanan Pembelian (PO).'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('No. PO')),
                    DataColumn(label: Text('Supplier')),
                    DataColumn(label: Text('Item')),
                    DataColumn(label: Text('Total')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: list
                      .map((po) => DataRow(cells: [
                            DataCell(Text(po.poNumber,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700))),
                            DataCell(Text(po.supplierName)),
                            DataCell(Text('${po.items.length} barang')),
                            DataCell(Text(formatIdr(po.totalAmount))),
                            DataCell(Text(po.status)),
                          ]))
                      .toList(),
                ),
              );

      case 'buy_receipt':
        final list = ctrl.goodsReceipts;
        return list.isEmpty
            ? const Center(child: Text('Belum ada penerimaan barang.'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('No. Penerimaan')),
                    DataColumn(label: Text('Ref PO')),
                    DataColumn(label: Text('Supplier')),
                    DataColumn(label: Text('Gudang')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: list
                      .map((r) => DataRow(cells: [
                            DataCell(Text(r.receiptNumber,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700))),
                            DataCell(Text(r.poNumber.isEmpty ? 'Tanpa PO' : r.poNumber)),
                            DataCell(Text(r.supplierName)),
                            DataCell(Text(r.warehouseName)),
                            DataCell(Text(r.status)),
                          ]))
                      .toList(),
                ),
              );

      case 'buy_debt':
        final debts = ctrl.debts.where((d) => d.type == 'Hutang').toList();
        return debts.isEmpty
            ? const Center(child: Text('Tidak ada hutang supplier.'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Referensi')),
                    DataColumn(label: Text('Supplier')),
                    DataColumn(label: Text('Total')),
                    DataColumn(label: Text('Sisa Hutang')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: debts.map((d) {
                    return DataRow(cells: [
                      DataCell(Text(d.referenceNumber)),
                      DataCell(Text(d.partyName)),
                      DataCell(Text(formatIdr(d.totalAmount))),
                      DataCell(Text(formatIdr(d.remaining))),
                      DataCell(Text(d.status)),
                      DataCell(d.status == 'Lunas'
                          ? const Text('-')
                          : TextButton(
                              onPressed: () => _openPayDebtPage(ctrl, d),
                              child: const Text('Bayar'),
                            )),
                    ]);
                  }).toList(),
                ),
              );

      case 'buy_return':
        final rets =
            ctrl.returns.where((r) => r.type == 'Pembelian').toList();
        return rets.isEmpty
            ? const Center(child: Text('Belum ada retur pembelian.'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('No. Retur')),
                    DataColumn(label: Text('Faktur')),
                    DataColumn(label: Text('Supplier')),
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

      case 'buy_report':
        final total = ctrl.totalPurchasesAmount;
        final hutang = ctrl.totalPayables;
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total Transaksi Pembelian: ${ctrl.purchases.length} faktur',
                  style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              Text('Total Nilai Pembelian: ${formatIdr(total)}',
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary)),
              const SizedBox(height: 8),
              Text('Total Hutang Belum Lunas: ${formatIdr(hutang)}',
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.accentGold)),
            ],
          ),
        );

      default:
        // buy_invoice
        final list = ctrl.purchases
            .where((p) =>
                q.isEmpty ||
                p.purchaseNumber.toLowerCase().contains(q) ||
                p.supplierName.toLowerCase().contains(q))
            .toList();
        return list.isEmpty
            ? const Center(child: Text('Belum ada faktur pembelian.'))
            : SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('No. Pembelian')),
                      DataColumn(label: Text('Faktur Supplier')),
                      DataColumn(label: Text('Supplier')),
                      DataColumn(label: Text('Total')),
                      DataColumn(label: Text('Dibayar')),
                      DataColumn(label: Text('Status')),
                    ],
                    rows: list
                        .map((po) => DataRow(cells: [
                              DataCell(Text(po.purchaseNumber,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700))),
                              DataCell(Text(po.supplierInvoiceNumber)),
                              DataCell(Text(po.supplierName)),
                              DataCell(Text(formatIdr(po.totalAmount))),
                              DataCell(Text(formatIdr(po.paidAmount))),
                              DataCell(Text(po.status)),
                            ]))
                        .toList(),
                  ),
                ),
              );
    }
  }

  void _openPoForm(RestaurantController ctrl) {
    if (ctrl.suppliers.isEmpty || ctrl.products.isEmpty) return;
    Supplier sup = ctrl.suppliers.first;
    Product prod = ctrl.products.first;
    final qtyCtrl = TextEditingController(text: '10');
    final priceCtrl = TextEditingController(text: '${prod.buyPrice}');

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Pembelian', 'Pesanan Pembelian', 'Buat PO'],
          title: 'Buat Pesanan Pembelian (PO)',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            final qty = int.tryParse(qtyCtrl.text) ?? 0;
            final price = int.tryParse(priceCtrl.text) ?? 0;
            if (qty <= 0) return;
            await ctrl.savePurchaseOrderDoc(PurchaseOrderDoc(
              id: 'pod_${DateTime.now().microsecondsSinceEpoch}',
              poNumber: 'PO-${DateTime.now().millisecondsSinceEpoch % 100000}',
              supplierId: sup.id,
              supplierName: sup.name,
              createdAt: DateTime.now(),
              items: [
                SaleItemRecord(
                  productId: prod.id,
                  productName: prod.name,
                  barcode: prod.barcode,
                  quantity: qty,
                  buyPrice: price,
                  sellPrice: prod.sellPrice,
                ),
              ],
              discountAmount: 0,
              taxAmount: 0,
              totalAmount: qty * price,
              status: 'Dipesan',
            ));
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: sup.id,
                  decoration: const InputDecoration(labelText: 'Supplier'),
                  items: ctrl.suppliers
                      .map((s) =>
                          DropdownMenuItem(value: s.id, child: Text(s.name)))
                      .toList(),
                  onChanged: (id) {
                    if (id != null) {
                      setLocal(() =>
                          sup = ctrl.suppliers.firstWhere((s) => s.id == id));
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
                      setLocal(() {
                        prod = ctrl.products.firstWhere((p) => p.id == id);
                        priceCtrl.text = '${prod.buyPrice}';
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Jumlah'))),
                    const SizedBox(width: 16),
                    Expanded(
                        child: TextField(
                            controller: priceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Harga Beli'))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openReceiptForm(RestaurantController ctrl) {
    if (ctrl.suppliers.isEmpty || ctrl.products.isEmpty) return;
    Supplier sup = ctrl.suppliers.first;
    Product prod = ctrl.products.first;
    Warehouse wh = ctrl.warehouses.first;
    final poCtrl = TextEditingController(
      text: ctrl.purchaseOrderDocs.isNotEmpty
          ? ctrl.purchaseOrderDocs.first.poNumber
          : '',
    );
    final qtyCtrl = TextEditingController(text: '10');
    String status = 'Penuh';

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Pembelian', 'Penerimaan Barang', 'Form Terima'],
          title: 'Penerimaan Barang',
          subtitle: 'Stok barang bertambah otomatis setelah disimpan.',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            final qty = int.tryParse(qtyCtrl.text) ?? 0;
            if (qty <= 0) return;
            await ctrl.recordGoodsReceipt(GoodsReceipt(
              id: 'gr_${DateTime.now().microsecondsSinceEpoch}',
              receiptNumber:
                  'GR-${DateTime.now().millisecondsSinceEpoch % 100000}',
              poNumber: poCtrl.text.trim(),
              supplierName: sup.name,
              warehouseId: wh.id,
              warehouseName: wh.name,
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
              status: status,
            ));
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                TextField(
                    controller: poCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Nomor PO (Kosongkan jika tanpa PO)')),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: sup.id,
                  decoration: const InputDecoration(labelText: 'Supplier'),
                  items: ctrl.suppliers
                      .map((s) =>
                          DropdownMenuItem(value: s.id, child: Text(s.name)))
                      .toList(),
                  onChanged: (id) {
                    if (id != null) {
                      setLocal(() =>
                          sup = ctrl.suppliers.firstWhere((s) => s.id == id));
                    }
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: wh.id,
                  decoration: const InputDecoration(labelText: 'Gudang Tujuan'),
                  items: ctrl.warehouses
                      .map((w) =>
                          DropdownMenuItem(value: w.id, child: Text(w.name)))
                      .toList(),
                  onChanged: (id) {
                    if (id != null) {
                      setLocal(() =>
                          wh = ctrl.warehouses.firstWhere((w) => w.id == id));
                    }
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: prod.id,
                        decoration:
                            const InputDecoration(labelText: 'Barang Diterima'),
                        items: ctrl.products
                            .map((p) => DropdownMenuItem(
                                value: p.id, child: Text(p.name)))
                            .toList(),
                        onChanged: (id) {
                          if (id != null) {
                            setLocal(() => prod =
                                ctrl.products.firstWhere((p) => p.id == id));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                        child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Jumlah'))),
                  ],
                ),
                const SizedBox(height: 16),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Penuh', label: Text('Seluruh Barang')),
                    ButtonSegment(value: 'Sebagian', label: Text('Sebagian')),
                  ],
                  selected: {status},
                  onSelectionChanged: (v) => setLocal(() => status = v.first),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openPurchaseInvoiceForm(RestaurantController ctrl) {
    if (ctrl.suppliers.isEmpty || ctrl.products.isEmpty) return;
    Supplier sup = ctrl.suppliers.first;
    Product prod = ctrl.products.first;
    final supInvCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '10');
    final buyCtrl = TextEditingController(text: '${prod.buyPrice}');
    bool isCredit = false;

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Pembelian', 'Faktur Pembelian', 'Input Faktur'],
          title: 'Faktur Pembelian',
          subtitle: 'Menambah stok, mencatat hutang (jika kredit) & jurnal.',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            final qty = int.tryParse(qtyCtrl.text) ?? 0;
            final buy = int.tryParse(buyCtrl.text) ?? 0;
            if (qty <= 0) return;
            await ctrl.recordPurchase(
              supplier: sup,
              supplierInvoiceNumber: supInvCtrl.text.trim(),
              items: [
                SaleItemRecord(
                  productId: prod.id,
                  productName: prod.name,
                  barcode: prod.barcode,
                  quantity: qty,
                  buyPrice: buy,
                  sellPrice: prod.sellPrice,
                ),
              ],
              paidAmount: isCredit ? 0 : qty * buy,
            );
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                TextField(
                    controller: supInvCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Nomor Faktur Supplier')),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: sup.id,
                  decoration: const InputDecoration(labelText: 'Supplier'),
                  items: ctrl.suppliers
                      .map((s) =>
                          DropdownMenuItem(value: s.id, child: Text(s.name)))
                      .toList(),
                  onChanged: (id) {
                    if (id != null) {
                      setLocal(() =>
                          sup = ctrl.suppliers.firstWhere((s) => s.id == id));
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
                      setLocal(() {
                        prod = ctrl.products.firstWhere((p) => p.id == id);
                        buyCtrl.text = '${prod.buyPrice}';
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration:
                                const InputDecoration(labelText: 'Jumlah'))),
                    const SizedBox(width: 16),
                    Expanded(
                        child: TextField(
                            controller: buyCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Harga Beli'))),
                  ],
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pembelian Kredit (Catat Hutang)'),
                  value: isCredit,
                  onChanged: (v) => setLocal(() => isCredit = v),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openPayDebtPage(RestaurantController ctrl, DebtRecord debt) {
    final amtCtrl = TextEditingController(text: '${debt.remaining}');
    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Pembelian', 'Pembayaran Hutang', 'Bayar'],
        title: 'Pembayaran Hutang ${debt.referenceNumber}',
        subtitle: '${debt.partyName} • Sisa: ${formatIdr(debt.remaining)}',
        onBack: ctrl.closeFullScreenPage,
        onSave: () async {
          final amt = int.tryParse(amtCtrl.text) ?? 0;
          if (amt > 0) {
            await ctrl.payDebt(debt, amt);
          }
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
    final po = ctrl.purchases.first;
    final reasonCtrl = TextEditingController(text: 'Barang cacat / salah kirim');
    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Pembelian', 'Retur Pembelian', 'Buat Retur'],
        title: 'Retur Pembelian (${po.purchaseNumber})',
        subtitle: 'Supplier: ${po.supplierName}',
        onBack: ctrl.closeFullScreenPage,
        onSave: () async {
          await ctrl.recordReturn(
            type: 'Pembelian',
            referenceNumber: po.purchaseNumber,
            partyName: po.supplierName,
            items: [po.items.first],
            reason: reasonCtrl.text.trim(),
          );
          ctrl.closeFullScreenPage();
        },
        body: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Barang diretur: ${po.items.first.quantity}x ${po.items.first.productName}'),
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
}

