import 'package:material_ui/material_ui.dart';
import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';

class PurchasingScreen extends StatefulWidget {
  const PurchasingScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<PurchasingScreen> createState() => _PurchasingScreenState();
}

class _PurchasingScreenState extends State<PurchasingScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
            'Pembelian Barang & Retur',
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
              Tab(text: 'Pembelian Barang (PO)'),
              Tab(text: 'Retur Penjualan & Pembelian'),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildPurchasesTab(context, theme, isDark, ctrl),
                _buildReturnsTab(context, theme, isDark, ctrl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPurchasesTab(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: ctrl.suppliers.isEmpty || ctrl.products.isEmpty
                ? null
                : () => _showNewPurchaseDialog(context),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('+ Buat Pembelian Baru'),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.dividerColor),
            ),
            child: ctrl.purchases.isEmpty
                ? const Center(child: Text('Belum ada transaksi pembelian.'))
                : SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('No. PO')),
                          DataColumn(label: Text('Supplier')),
                          DataColumn(label: Text('Item')),
                          DataColumn(label: Text('Total')),
                          DataColumn(label: Text('Dibayar')),
                          DataColumn(label: Text('Status')),
                        ],
                        rows: ctrl.purchases.map((po) {
                          final isDebt = po.status == 'Hutang';
                          return DataRow(
                            cells: [
                              DataCell(Text(po.purchaseNumber,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700))),
                              DataCell(Text(po.supplierName)),
                              DataCell(Text('${po.items.length} produk')),
                              DataCell(Text(formatIdr(po.totalAmount))),
                              DataCell(Text(formatIdr(po.paidAmount))),
                              DataCell(
                                Text(
                                  po.status,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: isDebt
                                        ? AppTheme.accentGold
                                        : AppTheme.secondary,
                                  ),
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
    );
  }

  Widget _buildReturnsTab(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Wrap(
            spacing: 10,
            children: [
              OutlinedButton(
                onPressed: ctrl.completedSales.isEmpty
                    ? null
                    : () => _showReturnDialog(context, 'Penjualan'),
                child: const Text('+ Retur Penjualan'),
              ),
              FilledButton(
                onPressed: ctrl.purchases.isEmpty
                    ? null
                    : () => _showReturnDialog(context, 'Pembelian'),
                child: const Text('+ Retur Pembelian'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.dividerColor),
            ),
            child: ctrl.returns.isEmpty
                ? const Center(child: Text('Belum ada data retur.'))
                : SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('No. Retur')),
                          DataColumn(label: Text('Jenis')),
                          DataColumn(label: Text('Referensi')),
                          DataColumn(label: Text('Pihak')),
                          DataColumn(label: Text('Nilai Retur')),
                          DataColumn(label: Text('Alasan')),
                        ],
                        rows: ctrl.returns.map((r) {
                          return DataRow(
                            cells: [
                              DataCell(Text(r.returnNumber,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700))),
                              DataCell(Text(r.type)),
                              DataCell(Text(r.referenceNumber)),
                              DataCell(Text(r.partyName)),
                              DataCell(Text(formatIdr(r.totalAmount))),
                              DataCell(Text(r.reason)),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Future<void> _showNewPurchaseDialog(BuildContext context) async {
    final ctrl = widget.controller;
    Supplier selectedSupplier = ctrl.suppliers.first;
    Product selectedProduct = ctrl.products.first;
    final qtyCtrl = TextEditingController(text: '10');
    final buyPriceCtrl =
        TextEditingController(text: '${selectedProduct.buyPrice}');
    bool isCredit = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Pembelian Barang ke Supplier'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedSupplier.id,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Supplier'),
                  items: ctrl.suppliers
                      .map((s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(s.name),
                          ))
                      .toList(),
                  onChanged: (id) {
                    if (id != null) {
                      setState(() {
                        selectedSupplier =
                            ctrl.suppliers.firstWhere((s) => s.id == id);
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedProduct.id,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Produk'),
                  items: ctrl.products
                      .map((p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(p.name),
                          ))
                      .toList(),
                  onChanged: (id) {
                    if (id != null) {
                      setState(() {
                        selectedProduct =
                            ctrl.products.firstWhere((p) => p.id == id);
                        buyPriceCtrl.text = '${selectedProduct.buyPrice}';
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Jumlah'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: buyPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Harga Beli/Unit'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Bayar Tempo (Catat sebagai Hutang)'),
                  value: isCredit,
                  onChanged: (v) => setState(() => isCredit = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan Pembelian'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      final qty = int.tryParse(qtyCtrl.text) ?? 0;
      final buyPrice = int.tryParse(buyPriceCtrl.text) ?? 0;
      if (qty > 0) {
        final total = qty * buyPrice;
        await ctrl.recordPurchase(
          supplier: selectedSupplier,
          items: [
            SaleItemRecord(
              productId: selectedProduct.id,
              productName: selectedProduct.name,
              barcode: selectedProduct.barcode,
              quantity: qty,
              buyPrice: buyPrice,
              sellPrice: selectedProduct.sellPrice,
            ),
          ],
          paidAmount: isCredit ? 0 : total,
        );
      }
    }
    qtyCtrl.dispose();
    buyPriceCtrl.dispose();
  }

  Future<void> _showReturnDialog(BuildContext context, String type) async {
    final ctrl = widget.controller;
    final reasonCtrl = TextEditingController(text: 'Barang rusak / salah kirim');
    String refNumber = '';
    String partyName = '';
    List<SaleItemRecord> items = [];

    if (type == 'Penjualan') {
      final sale = ctrl.completedSales.first;
      refNumber = sale.invoiceNumber;
      partyName = sale.customerName;
      items = sale.items;
    } else {
      final po = ctrl.purchases.first;
      refNumber = po.purchaseNumber;
      partyName = po.supplierName;
      items = po.items;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Retur $type ($refNumber)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pihak: $partyName'),
            Text('Item diretur: ${items.first.quantity}x ${items.first.productName}'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Alasan Retur'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Proses Retur'),
          ),
        ],
      ),
    );

    if (ok == true) {
      try {
        await ctrl.recordReturn(
          type: type,
          referenceNumber: refNumber,
          partyName: partyName,
          items: [items.first],
          reason: reasonCtrl.text.trim(),
        );
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
    reasonCtrl.dispose();
  }
}

