import 'package:material_ui/material_ui.dart';
import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/full_screen_scaffold.dart';

class InventoryModuleScreen extends StatefulWidget {
  const InventoryModuleScreen({
    super.key,
    required this.controller,
    required this.sectionKey,
  });

  final RestaurantController controller;
  final String sectionKey;

  @override
  State<InventoryModuleScreen> createState() => _InventoryModuleScreenState();
}

class _InventoryModuleScreenState extends State<InventoryModuleScreen> {
  String _query = '';
  String _selectedProductId = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctrl = widget.controller;

    if (ctrl.products.isNotEmpty && _selectedProductId.isEmpty) {
      _selectedProductId = ctrl.products.first.id;
    }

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
              child: _buildBody(theme, ctrl),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, RestaurantController ctrl) {
    String title = 'Persediaan';
    String? actionLabel;
    VoidCallback? onAction;

    switch (widget.sectionKey) {
      case 'inv_stock':
        title = 'Persediaan › Stok Barang';
      case 'inv_in':
        title = 'Persediaan › Stok Masuk';
        actionLabel = '+ Input Stok Masuk';
        onAction = () => _openStockInOutForm(ctrl, 'Masuk');
      case 'inv_out':
        title = 'Persediaan › Stok Keluar';
        actionLabel = '+ Input Stok Keluar';
        onAction = () => _openStockInOutForm(ctrl, 'Keluar');
      case 'inv_transfer':
        title = 'Persediaan › Transfer Stok Gudang';
        actionLabel = '+ Transfer Gudang';
        onAction = () => _openTransferForm(ctrl);
      case 'inv_adjust':
        title = 'Persediaan › Penyesuaian Stok';
        actionLabel = '+ Buat Penyesuaian';
        onAction = () => _openStockInOutForm(ctrl, 'Penyesuaian');
      case 'inv_opname':
        title = 'Persediaan › Stok Opname';
        actionLabel = '+ Sesi Opname Baru';
        onAction = () => _openOpnameForm(ctrl);
      case 'inv_card':
        title = 'Persediaan › Kartu Stok';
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
                  hintText: 'Cari barang / referensi...',
                  isDense: true,
                  prefixIcon: Icon(Icons.search_rounded, size: 18),
                ),
              ),
            ),
            if (actionLabel != null && onAction != null)
              FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                ),
                child: Text(actionLabel),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildBody(ThemeData theme, RestaurantController ctrl) {
    final q = _query.trim().toLowerCase();

    switch (widget.sectionKey) {
      case 'inv_stock':
        final list = ctrl.products
            .where((p) => q.isEmpty || p.name.toLowerCase().contains(q))
            .toList();
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Kode')),
                DataColumn(label: Text('Barang')),
                DataColumn(label: Text('Stok Tersedia')),
                DataColumn(label: Text('Stok Min')),
                DataColumn(label: Text('Stok Max')),
                DataColumn(label: Text('Nilai Persediaan')),
              ],
              rows: list.map((p) {
                return DataRow(cells: [
                  DataCell(Text(p.sku)),
                  DataCell(Text(p.name,
                      style: const TextStyle(fontWeight: FontWeight.w700))),
                  DataCell(Text(
                    '${p.stock} ${p.unit}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: p.isLowStock ? AppTheme.danger : AppTheme.secondary,
                    ),
                  )),
                  DataCell(Text('${p.minStock}')),
                  DataCell(Text('${p.maxStock}')),
                  DataCell(Text(formatIdr(p.buyPrice * p.stock))),
                ]);
              }).toList(),
            ),
          ),
        );

      case 'inv_transfer':
        return ctrl.stockTransfers.isEmpty
            ? const Center(child: Text('Belum ada transfer antar gudang.'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('No. Transfer')),
                    DataColumn(label: Text('Dari Gudang')),
                    DataColumn(label: Text('Ke Gudang')),
                    DataColumn(label: Text('Barang')),
                    DataColumn(label: Text('Jumlah')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: ctrl.stockTransfers.map((t) {
                    return DataRow(cells: [
                      DataCell(Text(t.transferNumber)),
                      DataCell(Text(t.fromWarehouseName)),
                      DataCell(Text(t.toWarehouseName)),
                      DataCell(Text(t.productName)),
                      DataCell(Text('${t.quantity}')),
                      DataCell(Text(t.status)),
                    ]);
                  }).toList(),
                ),
              );

      case 'inv_opname':
        return ctrl.stockOpnames.isEmpty
            ? const Center(child: Text('Belum ada sesi stok opname.'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('No. Opname')),
                    DataColumn(label: Text('Jumlah Item')),
                    DataColumn(label: Text('Petugas')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Catatan')),
                  ],
                  rows: ctrl.stockOpnames.map((o) {
                    return DataRow(cells: [
                      DataCell(Text(o.opnameNumber)),
                      DataCell(Text('${o.items.length} barang')),
                      DataCell(Text(o.username)),
                      DataCell(Text(o.status)),
                      DataCell(Text(o.notes)),
                    ]);
                  }).toList(),
                ),
              );

      default:
        // inv_in, inv_out, inv_adjust, inv_card -> Stock Movements
        final list = ctrl.stockMovements.where((m) {
          if (widget.sectionKey == 'inv_in' && m.quantityChange <= 0) {
            return false;
          }
          if (widget.sectionKey == 'inv_out' && m.quantityChange >= 0) {
            return false;
          }
          if (widget.sectionKey == 'inv_card' &&
              _selectedProductId.isNotEmpty &&
              q.isEmpty) {
            // show all or matching search
          }
          return q.isEmpty ||
              m.productName.toLowerCase().contains(q) ||
              m.reference.toLowerCase().contains(q);
        }).toList();

        return list.isEmpty
            ? const Center(child: Text('Belum ada mutasi stok.'))
            : SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Referensi')),
                      DataColumn(label: Text('Jenis')),
                      DataColumn(label: Text('Barang')),
                      DataColumn(label: Text('Gudang')),
                      DataColumn(label: Text('Perubahan')),
                      DataColumn(label: Text('Stok Akhir')),
                      DataColumn(label: Text('Keterangan')),
                    ],
                    rows: list.map((m) {
                      final plus = m.quantityChange >= 0;
                      return DataRow(cells: [
                        DataCell(Text(m.reference)),
                        DataCell(Text(m.type)),
                        DataCell(Text(m.productName,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700))),
                        DataCell(Text(m.warehouseName)),
                        DataCell(Text(
                          '${plus ? '+' : ''}${m.quantityChange}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: plus ? AppTheme.secondary : AppTheme.danger,
                          ),
                        )),
                        DataCell(Text('${m.stockAfter}')),
                        DataCell(Text(m.note)),
                      ]);
                    }).toList(),
                  ),
                ),
              );
    }
  }

  void _openStockInOutForm(RestaurantController ctrl, String mode) {
    if (ctrl.products.isEmpty) return;
    Product selectedProd = ctrl.products.first;
    String whName = ctrl.warehouses.isNotEmpty
        ? ctrl.warehouses.first.name
        : 'Gudang Utama';
    final qtyCtrl = TextEditingController(text: '1');
    final noteCtrl = TextEditingController();
    bool isAdd = mode != 'Keluar';

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: ['Persediaan', 'Stok $mode', 'Form Stok'],
          title: 'Input Stok $mode',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            final qty = int.tryParse(qtyCtrl.text) ?? 0;
            if (qty <= 0) return;
            try {
              await ctrl.adjustStock(
                product: selectedProd,
                quantityChange: isAdd ? qty : -qty,
                type: mode,
                warehouseName: whName,
                note: noteCtrl.text.trim().isEmpty
                    ? 'Stok $mode'
                    : noteCtrl.text.trim(),
              );
              ctrl.closeFullScreenPage();
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(e.toString())));
              }
            }
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                if (mode == 'Penyesuaian') ...[
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('Tambah (+)')),
                      ButtonSegment(value: false, label: Text('Kurangi (-)')),
                    ],
                    selected: {isAdd},
                    onSelectionChanged: (v) => setLocal(() => isAdd = v.first),
                  ),
                  const SizedBox(height: 16),
                ],
                DropdownButtonFormField<String>(
                  initialValue: selectedProd.id,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Pilih Barang'),
                  items: ctrl.products
                      .map((p) => DropdownMenuItem(
                            value: p.id,
                            child: Text('${p.name} (Stok: ${p.stock})'),
                          ))
                      .toList(),
                  onChanged: (id) {
                    if (id != null) {
                      setLocal(() => selectedProd =
                          ctrl.products.firstWhere((p) => p.id == id));
                    }
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: whName,
                  decoration: const InputDecoration(labelText: 'Gudang'),
                  items: ctrl.warehouses
                      .map((w) => DropdownMenuItem(
                            value: w.name,
                            child: Text(w.name),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => whName = v);
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Jumlah'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: noteCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Sumber / Tujuan / Alasan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openTransferForm(RestaurantController ctrl) {
    if (ctrl.products.isEmpty || ctrl.warehouses.length < 2) return;
    Warehouse fromWh = ctrl.warehouses.first;
    Warehouse toWh = ctrl.warehouses[1];
    Product prod = ctrl.products.first;
    final qtyCtrl = TextEditingController(text: '5');

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Persediaan', 'Transfer Stok', 'Form Transfer'],
          title: 'Transfer Stok Antar Gudang',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            final qty = int.tryParse(qtyCtrl.text) ?? 0;
            if (qty <= 0 || fromWh.id == toWh.id) return;
            await ctrl.saveStockTransfer(StockTransfer(
              id: 'trf_${DateTime.now().microsecondsSinceEpoch}',
              transferNumber:
                  'TRF-${DateTime.now().millisecondsSinceEpoch % 100000}',
              fromWarehouseId: fromWh.id,
              fromWarehouseName: fromWh.name,
              toWarehouseId: toWh.id,
              toWarehouseName: toWh.name,
              productId: prod.id,
              productName: prod.name,
              quantity: qty,
              status: 'Diterima',
              createdAt: DateTime.now(),
            ));
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: fromWh.id,
                        decoration:
                            const InputDecoration(labelText: 'Gudang Asal'),
                        items: ctrl.warehouses
                            .map((w) => DropdownMenuItem(
                                value: w.id, child: Text(w.name)))
                            .toList(),
                        onChanged: (id) {
                          if (id != null) {
                            setLocal(() => fromWh =
                                ctrl.warehouses.firstWhere((w) => w.id == id));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: toWh.id,
                        decoration:
                            const InputDecoration(labelText: 'Gudang Tujuan'),
                        items: ctrl.warehouses
                            .map((w) => DropdownMenuItem(
                                value: w.id, child: Text(w.name)))
                            .toList(),
                        onChanged: (id) {
                          if (id != null) {
                            setLocal(() => toWh =
                                ctrl.warehouses.firstWhere((w) => w.id == id));
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: prod.id,
                  isExpanded: true,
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
                  decoration: const InputDecoration(labelText: 'Jumlah'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openOpnameForm(RestaurantController ctrl) {
    final physicalControllers = {
      for (final p in ctrl.products)
        p.id: TextEditingController(text: '${p.stock}'),
    };
    final notesCtrl = TextEditingController(text: 'Stok opname berkala');

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Persediaan', 'Stok Opname', 'Sesi Opname'],
          title: 'Sesi Stok Opname',
          subtitle: 'Bandingkan stok fisik dengan stok sistem dan setujui.',
          saveLabel: 'Setujui & Update Stok',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            final items = ctrl.products.map((p) {
              final phys =
                  int.tryParse(physicalControllers[p.id]!.text) ?? p.stock;
              return StockOpnameItem(
                productId: p.id,
                productName: p.name,
                systemStock: p.stock,
                physicalStock: phys,
              );
            }).toList();
            await ctrl.saveAndApproveOpname(
              StockOpnameSession(
                id: 'op_${DateTime.now().microsecondsSinceEpoch}',
                opnameNumber:
                    'OPN-${DateTime.now().millisecondsSinceEpoch % 100000}',
                createdAt: DateTime.now(),
                items: items,
                status: 'Disetujui',
                username: ctrl.currentUsername,
                notes: notesCtrl.text.trim(),
              ),
              true,
            );
            ctrl.closeFullScreenPage();
          },
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Catatan Opname'),
              ),
              const SizedBox(height: 16),
              DataTable(
                columns: const [
                  DataColumn(label: Text('Barang')),
                  DataColumn(label: Text('Stok Sistem')),
                  DataColumn(label: Text('Stok Fisik')),
                  DataColumn(label: Text('Selisih')),
                ],
                rows: ctrl.products.map((p) {
                  final phys =
                      int.tryParse(physicalControllers[p.id]!.text) ?? p.stock;
                  final diff = phys - p.stock;
                  return DataRow(cells: [
                    DataCell(Text(p.name)),
                    DataCell(Text('${p.stock}')),
                    DataCell(SizedBox(
                      width: 90,
                      child: TextField(
                        controller: physicalControllers[p.id],
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setLocal(() {}),
                        decoration: const InputDecoration(isDense: true),
                      ),
                    )),
                    DataCell(Text(
                      '${diff >= 0 ? '+' : ''}$diff',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: diff == 0
                            ? null
                            : (diff > 0 ? AppTheme.secondary : AppTheme.danger),
                      ),
                    )),
                  ]);
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

