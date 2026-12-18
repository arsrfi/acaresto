import 'package:material_ui/material_ui.dart';
import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  String _search = '';
  bool _onlyLowStock = false;
  Product? _barcodeProduct;
  int _barcodeCopies = 6;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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

    if (ctrl.products.isNotEmpty && _barcodeProduct == null) {
      _barcodeProduct = ctrl.products.first;
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Produk, Kategori, Stok & Barcode',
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
              Tab(text: 'Produk & Kategori'),
              Tab(text: 'Manajemen Stok'),
              Tab(text: 'Cetak Barcode'),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildProductsTab(context, theme, isDark, ctrl),
                _buildStockTab(context, theme, isDark, ctrl),
                _buildBarcodeTab(context, theme, isDark, ctrl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsTab(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    final filtered = ctrl.products.where((p) {
      final q = _search.trim().toLowerCase();
      return q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.sku.toLowerCase().contains(q) ||
          p.barcode.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          children: [
            SizedBox(
              width: 280,
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  hintText: 'Cari nama, SKU, atau barcode...',
                  isDense: true,
                  prefixIcon: Icon(Icons.search_rounded, size: 18),
                ),
              ),
            ),
            Wrap(
              spacing: 10,
              children: [
                OutlinedButton(
                  onPressed: () => _showAddCategoryDialog(context),
                  child: const Text('+ Kategori'),
                ),
                FilledButton(
                  onPressed: () => _showProductDialog(context, null),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('+ Tambah Produk'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.dividerColor),
            ),
            child: SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('SKU')),
                    DataColumn(label: Text('Barcode')),
                    DataColumn(label: Text('Nama Produk')),
                    DataColumn(label: Text('Kategori')),
                    DataColumn(label: Text('Harga Beli')),
                    DataColumn(label: Text('Harga Jual')),
                    DataColumn(label: Text('Stok')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: filtered.map((p) {
                    return DataRow(
                      cells: [
                        DataCell(Text(p.sku)),
                        DataCell(Text(p.barcode)),
                        DataCell(Text(p.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700))),
                        DataCell(Text(p.categoryName)),
                        DataCell(Text(formatIdr(p.buyPrice))),
                        DataCell(Text(formatIdr(p.sellPrice))),
                        DataCell(Text(
                          '${p.stock} ${p.unit}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: p.isLowStock ? AppTheme.danger : null,
                          ),
                        )),
                        DataCell(
                          TextButton(
                            onPressed: () => _showProductDialog(context, p),
                            child: const Text('Edit'),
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

  Widget _buildStockTab(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    final list = ctrl.products
        .where((p) => !_onlyLowStock || p.isLowStock)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            FilterChip(
              label: Text('Stok Menipis (${ctrl.lowStockProducts.length})'),
              selected: _onlyLowStock,
              onSelected: (v) => setState(() => _onlyLowStock = v),
            ),
            const Spacer(),
            Text(
              'Riwayat Mutasi: ${ctrl.stockMovements.length} catatan',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(height: 16),
                    itemBuilder: (context, idx) {
                      final p = list[idx];
                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                Text(
                                  '${p.sku} • Min: ${p.minStock} ${p.unit}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${p.stock} ${p.unit}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: p.isLowStock
                                  ? AppTheme.danger
                                  : AppTheme.secondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton(
                            onPressed: () =>
                                _showStockAdjustDialog(context, p),
                            child: const Text('Sesuaikan'),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              if (MediaQuery.sizeOf(context).width > 960) ...[
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mutasi Stok Terbaru',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: ListView.separated(
                            itemCount: ctrl.stockMovements.take(20).length,
                            separatorBuilder: (_, _) =>
                                const Divider(height: 12),
                            itemBuilder: (context, idx) {
                              final m = ctrl.stockMovements[idx];
                              final plus = m.quantityChange >= 0;
                              return Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(m.productName,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 12)),
                                        Text('${m.type} • ${m.reference}',
                                            style: const TextStyle(fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${plus ? '+' : ''}${m.quantityChange}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: plus
                                          ? AppTheme.secondary
                                          : AppTheme.danger,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBarcodeTab(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    final prod = _barcodeProduct;
    if (prod == null) {
      return const Center(child: Text('Belum ada produk.'));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 300,
              child: DropdownButtonFormField<String>(
                initialValue: prod.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Pilih Produk',
                  isDense: true,
                ),
                items: ctrl.products
                    .map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.name} (${p.barcode})'),
                        ))
                    .toList(),
                onChanged: (id) {
                  if (id != null) {
                    setState(() {
                      _barcodeProduct =
                          ctrl.products.firstWhere((p) => p.id == id);
                    });
                  }
                },
              ),
            ),
            DropdownButton<int>(
              value: _barcodeCopies,
              items: const [3, 6, 9, 12]
                  .map((c) => DropdownMenuItem(
                        value: c,
                        child: Text('$c Label'),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _barcodeCopies = v);
              },
            ),
            FilledButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        '$_barcodeCopies label barcode ${prod.barcode} siap dicetak'),
                  ),
                );
              },
              child: const Text('Cetak Label Barcode'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Expanded(
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisExtent: 136,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
            ),
            itemCount: _barcodeCopies,
            itemBuilder: (context, idx) {
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.black12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      prod.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 44,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _BarcodePainter(prod.barcode),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${prod.barcode} • ${formatIdr(prod.sellPrice)}',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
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

  Future<void> _showAddCategoryDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Kategori'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Nama Kategori'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await widget.controller.saveCategory(
        StoreCategory(
          id: 'cat_${DateTime.now().microsecondsSinceEpoch}',
          name: nameCtrl.text.trim(),
        ),
      );
    }
    nameCtrl.dispose();
  }

  Future<void> _showProductDialog(BuildContext context, Product? existing) async {
    final ctrl = widget.controller;
    final skuCtrl = TextEditingController(
      text: existing?.sku ?? 'SKU-${ctrl.products.length + 11}',
    );
    final barcodeCtrl = TextEditingController(
      text: existing?.barcode ?? '899100${ctrl.products.length + 1001}',
    );
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final buyCtrl =
        TextEditingController(text: '${existing?.buyPrice ?? 15000}');
    final sellCtrl =
        TextEditingController(text: '${existing?.sellPrice ?? 25000}');
    final stockCtrl = TextEditingController(text: '${existing?.stock ?? 10}');
    final minStockCtrl =
        TextEditingController(text: '${existing?.minStock ?? 5}');
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'Pcs');
    String catId = existing?.categoryId ??
        (ctrl.categories.isNotEmpty ? ctrl.categories.first.id : 'cat_makanan');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Produk' : 'Edit Produk'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: skuCtrl,
                          decoration: const InputDecoration(labelText: 'SKU'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: barcodeCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Barcode'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nama Produk'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: catId,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: ctrl.categories
                        .map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => catId = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: buyCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Harga Beli'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: sellCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Harga Jual'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Stok'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: minStockCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Stok Min'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: unitCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Satuan'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final catName = ctrl.categories
          .firstWhere(
            (c) => c.id == catId,
            orElse: () => const StoreCategory(id: 'cat_umum', name: 'Umum'),
          )
          .name;
      await ctrl.saveProduct(
        Product(
          id: existing?.id ?? 'p_${DateTime.now().microsecondsSinceEpoch}',
          sku: skuCtrl.text.trim(),
          barcode: barcodeCtrl.text.trim(),
          name: nameCtrl.text.trim(),
          categoryId: catId,
          categoryName: catName,
          buyPrice: int.tryParse(buyCtrl.text) ?? 0,
          sellPrice: int.tryParse(sellCtrl.text) ?? 0,
          stock: int.tryParse(stockCtrl.text) ?? 0,
          minStock: int.tryParse(minStockCtrl.text) ?? 5,
          unit: unitCtrl.text.trim().isEmpty ? 'Pcs' : unitCtrl.text.trim(),
        ),
      );
    }

    skuCtrl.dispose();
    barcodeCtrl.dispose();
    nameCtrl.dispose();
    buyCtrl.dispose();
    sellCtrl.dispose();
    stockCtrl.dispose();
    minStockCtrl.dispose();
    unitCtrl.dispose();
  }

  Future<void> _showStockAdjustDialog(BuildContext context, Product p) async {
    final qtyCtrl = TextEditingController(text: '0');
    final noteCtrl = TextEditingController(text: 'Stock Opname');
    String type = 'Masuk';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Penyesuaian Stok: ${p.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Stok saat ini: ${p.stock} ${p.unit}'),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'Masuk', label: Text('Masuk (+)')),
                  ButtonSegment(value: 'Keluar', label: Text('Keluar (-)')),
                ],
                selected: {type},
                onSelectionChanged: (v) => setState(() => type = v.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Jumlah'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Keterangan'),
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
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      final rawQty = int.tryParse(qtyCtrl.text) ?? 0;
      if (rawQty > 0) {
        try {
          await widget.controller.adjustStock(
            product: p,
            quantityChange: type == 'Masuk' ? rawQty : -rawQty,
            type: type,
            note: noteCtrl.text.trim(),
          );
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(e.toString())));
          }
        }
      }
    }
    qtyCtrl.dispose();
    noteCtrl.dispose();
  }
}

class _BarcodePainter extends CustomPainter {
  _BarcodePainter(this.code);

  final String code;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black87;
    final units = code.codeUnits;
    if (units.isEmpty) return;

    final totalBars = units.length * 4 + 4;
    final barUnit = size.width / totalBars;
    double x = 0;

    // Start guard
    canvas.drawRect(Rect.fromLTWH(x, 0, barUnit * 1.4, size.height), paint);
    x += barUnit * 2.5;

    for (final u in units) {
      final w1 = ((u % 3) + 1) * barUnit * 0.65;
      final gap = (((u ~/ 3) % 2) + 1) * barUnit * 0.65;
      canvas.drawRect(Rect.fromLTWH(x, 0, w1, size.height), paint);
      x += w1 + gap;
      final w2 = ((u % 2) + 1) * barUnit * 0.55;
      if (x + w2 < size.width - barUnit * 2) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w2, size.height), paint);
      }
      x += w2 + barUnit * 0.6;
    }

    // End guard
    canvas.drawRect(
      Rect.fromLTWH(size.width - barUnit * 1.5, 0, barUnit * 1.4, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter oldDelegate) =>
      oldDelegate.code != code;
}

