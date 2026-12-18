import 'package:material_ui/material_ui.dart';
import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/full_screen_scaffold.dart';

class MasterDataScreen extends StatefulWidget {
  const MasterDataScreen({
    super.key,
    required this.controller,
    required this.sectionKey,
  });

  final RestaurantController controller;
  final String sectionKey;

  @override
  State<MasterDataScreen> createState() => _MasterDataScreenState();
}

class _MasterDataScreenState extends State<MasterDataScreen> {
  String _query = '';
  String _otherType = 'brand';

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
          _buildHeader(context, theme, ctrl),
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

  Widget _buildHeader(
    BuildContext context,
    ThemeData theme,
    RestaurantController ctrl,
  ) {
    String title = 'Master Data';
    String addLabel = '+ Tambah Data';
    VoidCallback? onAdd;

    switch (widget.sectionKey) {
      case 'master_products':
        title = 'Master Data › Data Barang';
        addLabel = '+ Tambah Barang';
        onAdd = () => _openProductForm(ctrl, null);
      case 'master_categories':
        title = 'Master Data › Kategori Barang';
        addLabel = '+ Tambah Kategori';
        onAdd = () => _openCategoryForm(ctrl, null);
      case 'master_units':
        title = 'Master Data › Data Satuan';
        addLabel = '+ Tambah Satuan';
        onAdd = () => _openUnitForm(ctrl, null);
      case 'master_suppliers':
        title = 'Master Data › Data Supplier';
        addLabel = '+ Tambah Supplier';
        onAdd = () => _openSupplierForm(ctrl, null);
      case 'master_customers':
        title = 'Master Data › Data Pelanggan';
        addLabel = '+ Tambah Pelanggan';
        onAdd = () => _openCustomerForm(ctrl, null);
      case 'master_users':
        title = 'Master Data › Kasir & Pengguna';
        addLabel = '+ Tambah Pengguna';
        onAdd = ctrl.permissions.canManageUsers
            ? () => _openUserForm(ctrl, null)
            : null;
      case 'master_warehouses':
        title = 'Master Data › Data Gudang';
        addLabel = '+ Tambah Gudang';
        onAdd = () => _openWarehouseForm(ctrl, null);
      case 'master_others':
        title = 'Master Data › Data Lainnya';
        addLabel = '+ Tambah Item';
        onAdd = () => _openOtherForm(ctrl);
    }

    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            SizedBox(
              width: 240,
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Cari data...',
                  isDense: true,
                  prefixIcon: Icon(Icons.search_rounded, size: 18),
                ),
              ),
            ),
            if (widget.sectionKey == 'master_others')
              DropdownButton<String>(
                value: _otherType,
                items: const [
                  DropdownMenuItem(value: 'brand', child: Text('Merek')),
                  DropdownMenuItem(value: 'tax', child: Text('Pajak')),
                  DropdownMenuItem(value: 'bank', child: Text('Rekening')),
                  DropdownMenuItem(
                      value: 'payment_method', child: Text('Metode Bayar')),
                  DropdownMenuItem(value: 'currency', child: Text('Mata Uang')),
                  DropdownMenuItem(
                      value: 'expedition', child: Text('Ekspedisi')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _otherType = v);
                },
              ),
            FilledButton(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
              ),
              child: Text(addLabel),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTable(
    BuildContext context,
    ThemeData theme,
    RestaurantController ctrl,
  ) {
    final q = _query.trim().toLowerCase();
    switch (widget.sectionKey) {
      case 'master_products':
        final list = ctrl.products
            .where((p) =>
                q.isEmpty ||
                p.name.toLowerCase().contains(q) ||
                p.sku.toLowerCase().contains(q) ||
                p.barcode.toLowerCase().contains(q))
            .toList();
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Kode')),
                DataColumn(label: Text('Barcode')),
                DataColumn(label: Text('Nama Barang')),
                DataColumn(label: Text('Kategori')),
                DataColumn(label: Text('Beli')),
                DataColumn(label: Text('Jual')),
                DataColumn(label: Text('Grosir')),
                DataColumn(label: Text('Stok')),
                DataColumn(label: Text('Status')),
                DataColumn(label: Text('Aksi')),
              ],
              rows: list.map((p) {
                return DataRow(cells: [
                  DataCell(Text(p.sku)),
                  DataCell(Text(p.barcode)),
                  DataCell(Text(p.name,
                      style: const TextStyle(fontWeight: FontWeight.w700))),
                  DataCell(Text(p.categoryName)),
                  DataCell(Text(formatIdr(p.buyPrice))),
                  DataCell(Text(formatIdr(p.sellPrice))),
                  DataCell(Text(formatIdr(p.wholesalePrice))),
                  DataCell(Text('${p.stock} ${p.unit}')),
                  DataCell(Text(p.isActive ? 'Aktif' : 'Nonaktif')),
                  DataCell(Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                          onPressed: () => _openProductDetail(ctrl, p),
                          child: const Text('Detail')),
                      TextButton(
                          onPressed: () => _openProductForm(ctrl, p),
                          child: const Text('Edit')),
                      TextButton(
                        onPressed: () => _confirmDelete(
                          context,
                          'Hapus ${p.name}?',
                          () => ctrl.deleteProduct(p.id),
                        ),
                        style: TextButton.styleFrom(
                            foregroundColor: AppTheme.danger),
                        child: const Text('Hapus'),
                      ),
                    ],
                  )),
                ]);
              }).toList(),
            ),
          ),
        );

      case 'master_categories':
        final list = ctrl.categories
            .where((c) => q.isEmpty || c.name.toLowerCase().contains(q))
            .toList();
        return SingleChildScrollView(
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Kode')),
              DataColumn(label: Text('Nama Kategori')),
              DataColumn(label: Text('Subkategori')),
              DataColumn(label: Text('Keterangan')),
              DataColumn(label: Text('Aksi')),
            ],
            rows: list.map((c) {
              return DataRow(cells: [
                DataCell(Text(c.code)),
                DataCell(Text(c.name,
                    style: const TextStyle(fontWeight: FontWeight.w700))),
                DataCell(Text(c.subcategory)),
                DataCell(Text(c.description)),
                DataCell(Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                        onPressed: () => _openCategoryForm(ctrl, c),
                        child: const Text('Edit')),
                    TextButton(
                      onPressed: () => _confirmDelete(
                        context,
                        'Hapus kategori ${c.name}?',
                        () => ctrl.deleteCategory(c.id),
                      ),
                      style:
                          TextButton.styleFrom(foregroundColor: AppTheme.danger),
                      child: const Text('Hapus'),
                    ),
                  ],
                )),
              ]);
            }).toList(),
          ),
        );

      case 'master_units':
        return SingleChildScrollView(
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Satuan')),
              DataColumn(label: Text('Satuan Dasar')),
              DataColumn(label: Text('Rasio Konversi')),
              DataColumn(label: Text('Aksi')),
            ],
            rows: ctrl.units.map((u) {
              return DataRow(cells: [
                DataCell(Text(u.name,
                    style: const TextStyle(fontWeight: FontWeight.w700))),
                DataCell(Text(u.baseUnit)),
                DataCell(Text('1 ${u.name} = ${u.conversionRatio} ${u.baseUnit}')),
                DataCell(TextButton(
                  onPressed: () => _openUnitForm(ctrl, u),
                  child: const Text('Edit'),
                )),
              ]);
            }).toList(),
          ),
        );

      case 'master_suppliers':
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Kode')),
                DataColumn(label: Text('Nama Supplier')),
                DataColumn(label: Text('Telepon')),
                DataColumn(label: Text('Kontak')),
                DataColumn(label: Text('Saldo Hutang')),
                DataColumn(label: Text('Aksi')),
              ],
              rows: ctrl.suppliers.map((s) {
                return DataRow(cells: [
                  DataCell(Text(s.code)),
                  DataCell(Text(s.name,
                      style: const TextStyle(fontWeight: FontWeight.w700))),
                  DataCell(Text(s.phone)),
                  DataCell(Text(s.contactPerson)),
                  DataCell(Text(formatIdr(s.payableBalance))),
                  DataCell(Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                          onPressed: () => _openSupplierDetail(ctrl, s),
                          child: const Text('Detail')),
                      TextButton(
                          onPressed: () => _openSupplierForm(ctrl, s),
                          child: const Text('Edit')),
                    ],
                  )),
                ]);
              }).toList(),
            ),
          ),
        );

      case 'master_customers':
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Kode')),
                DataColumn(label: Text('Nama Pelanggan')),
                DataColumn(label: Text('Jenis')),
                DataColumn(label: Text('Diskon Khusus')),
                DataColumn(label: Text('Batas Kredit')),
                DataColumn(label: Text('Saldo Piutang')),
                DataColumn(label: Text('Aksi')),
              ],
              rows: ctrl.customers.map((c) {
                return DataRow(cells: [
                  DataCell(Text(c.code)),
                  DataCell(Text(c.name,
                      style: const TextStyle(fontWeight: FontWeight.w700))),
                  DataCell(Text(c.customerType)),
                  DataCell(Text('${c.specialDiscountPct}%')),
                  DataCell(Text(formatIdr(c.creditLimit))),
                  DataCell(Text(formatIdr(c.receivableBalance))),
                  DataCell(Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                          onPressed: () => _openCustomerDetail(ctrl, c),
                          child: const Text('Detail')),
                      TextButton(
                          onPressed: () => _openCustomerForm(ctrl, c),
                          child: const Text('Edit')),
                    ],
                  )),
                ]);
              }).toList(),
            ),
          ),
        );

      case 'master_users':
        return SingleChildScrollView(
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Username')),
              DataColumn(label: Text('Nama Lengkap')),
              DataColumn(label: Text('Role')),
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Aksi')),
            ],
            rows: ctrl.users.map((u) {
              return DataRow(cells: [
                DataCell(Text(u.username,
                    style: const TextStyle(fontWeight: FontWeight.w700))),
                DataCell(Text(u.fullName)),
                DataCell(Text(u.role)),
                DataCell(Text(u.isActive ? 'Aktif' : 'Nonaktif')),
                DataCell(TextButton(
                  onPressed: ctrl.permissions.canManageUsers
                      ? () => _openUserForm(ctrl, u)
                      : null,
                  child: const Text('Edit'),
                )),
              ]);
            }).toList(),
          ),
        );

      case 'master_warehouses':
        return SingleChildScrollView(
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Kode')),
              DataColumn(label: Text('Nama Gudang')),
              DataColumn(label: Text('Alamat')),
              DataColumn(label: Text('Penanggung Jawab')),
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Aksi')),
            ],
            rows: ctrl.warehouses.map((w) {
              return DataRow(cells: [
                DataCell(Text(w.code)),
                DataCell(Text(w.name,
                    style: const TextStyle(fontWeight: FontWeight.w700))),
                DataCell(Text(w.address)),
                DataCell(Text(w.pic)),
                DataCell(Text(w.isActive ? 'Aktif' : 'Nonaktif')),
                DataCell(TextButton(
                  onPressed: () => _openWarehouseForm(ctrl, w),
                  child: const Text('Edit'),
                )),
              ]);
            }).toList(),
          ),
        );

      default:
        final entries =
            ctrl.masterEntries.where((e) => e.type == _otherType).toList();
        return SingleChildScrollView(
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Kode')),
              DataColumn(label: Text('Nama')),
              DataColumn(label: Text('Keterangan')),
            ],
            rows: entries.map((e) {
              return DataRow(cells: [
                DataCell(Text(e.code)),
                DataCell(Text(e.name,
                    style: const TextStyle(fontWeight: FontWeight.w700))),
                DataCell(Text(e.extra)),
              ]);
            }).toList(),
          ),
        );
    }
  }

  // --- Full-Screen Forms & Details (NO MODAL FORMS!) ---
  void _openProductForm(RestaurantController ctrl, Product? existing) {
    final skuCtrl = TextEditingController(
      text: existing?.sku ??
          'BRG-${(ctrl.products.length + 1).toString().padLeft(3, '0')}',
    );
    final barcodeCtrl = TextEditingController(
      text: existing?.barcode ?? '899100${ctrl.products.length + 1001}',
    );
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final brandCtrl = TextEditingController(text: existing?.brand ?? 'Umum');
    final buyCtrl = TextEditingController(text: '${existing?.buyPrice ?? 15000}');
    final sellCtrl =
        TextEditingController(text: '${existing?.sellPrice ?? 25000}');
    final wholesaleCtrl =
        TextEditingController(text: '${existing?.wholesalePrice ?? 22000}');
    final resellerCtrl =
        TextEditingController(text: '${existing?.resellerPrice ?? 21000}');
    final stockCtrl = TextEditingController(text: '${existing?.stock ?? 0}');
    final minCtrl = TextEditingController(text: '${existing?.minStock ?? 5}');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    String catId = existing?.categoryId ??
        (ctrl.categories.isNotEmpty ? ctrl.categories.first.id : 'cat_makanan');
    String unit = existing?.unit ?? 'PCS';
    bool isActive = existing?.isActive ?? true;

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) {
          Future<void> save({bool addNew = false}) async {
            if (nameCtrl.text.trim().isEmpty) return;
            final catName = ctrl.categories
                .firstWhere((c) => c.id == catId,
                    orElse: () =>
                        const StoreCategory(id: 'cat_umum', name: 'Umum'))
                .name;
            await ctrl.saveProduct(Product(
              id: existing?.id ?? 'p_${DateTime.now().microsecondsSinceEpoch}',
              sku: skuCtrl.text.trim(),
              barcode: barcodeCtrl.text.trim(),
              name: nameCtrl.text.trim(),
              categoryId: catId,
              categoryName: catName,
              brand: brandCtrl.text.trim(),
              buyPrice: int.tryParse(buyCtrl.text) ?? 0,
              sellPrice: int.tryParse(sellCtrl.text) ?? 0,
              wholesalePrice: int.tryParse(wholesaleCtrl.text) ?? 0,
              resellerPrice: int.tryParse(resellerCtrl.text) ?? 0,
              stock: int.tryParse(stockCtrl.text) ?? 0,
              minStock: int.tryParse(minCtrl.text) ?? 5,
              unit: unit,
              description: descCtrl.text.trim(),
              isActive: isActive,
            ));
            if (addNew) {
              _openProductForm(ctrl, null);
            } else {
              ctrl.closeFullScreenPage();
            }
          }

          return FullScreenPageScaffold(
            breadcrumbs: const ['Master Data', 'Data Barang', 'Form Barang'],
            title: existing == null ? 'Tambah Barang Baru' : 'Edit Data Barang',
            subtitle: 'Lengkapi informasi harga, kategori, satuan, dan stok.',
            onBack: ctrl.closeFullScreenPage,
            onSave: () => save(),
            onSaveAndNew: existing == null ? () => save(addNew: true) : null,
            body: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: TextField(
                              controller: skuCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Kode Barang (Otomatis)'))),
                      const SizedBox(width: 16),
                      Expanded(
                          child: TextField(
                              controller: barcodeCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Barcode Barang'))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                      controller: nameCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Nama Barang')),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: catId,
                          decoration:
                              const InputDecoration(labelText: 'Kategori'),
                          items: ctrl.categories
                              .map((c) => DropdownMenuItem(
                                  value: c.id, child: Text(c.name)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setLocal(() => catId = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                          child: TextField(
                              controller: brandCtrl,
                              decoration: const InputDecoration(
                                  labelText: 'Merek Barang'))),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue:
                              ctrl.units.any((u) => u.name == unit) ? unit : null,
                          decoration:
                              const InputDecoration(labelText: 'Satuan'),
                          items: ctrl.units
                              .map((u) => DropdownMenuItem(
                                  value: u.name, child: Text(u.name)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setLocal(() => unit = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                          child: TextField(
                              controller: buyCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'Harga Beli (HPP)'))),
                      const SizedBox(width: 16),
                      Expanded(
                          child: TextField(
                              controller: sellCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'Harga Jual Eceran'))),
                      const SizedBox(width: 16),
                      Expanded(
                          child: TextField(
                              controller: wholesaleCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'Harga Grosir'))),
                      const SizedBox(width: 16),
                      Expanded(
                          child: TextField(
                              controller: resellerCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'Harga Reseller'))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                          child: TextField(
                              controller: stockCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'Stok Awal'))),
                      const SizedBox(width: 16),
                      Expanded(
                          child: TextField(
                              controller: minCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'Stok Minimum'))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                          labelText: 'Deskripsi Barang')),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Status Barang Aktif'),
                    value: isActive,
                    onChanged: (v) => setLocal(() => isActive = v),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openProductDetail(RestaurantController ctrl, Product p) {
    final moves =
        ctrl.stockMovements.where((m) => m.productId == p.id).toList();
    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Master Data', 'Data Barang', 'Detail Barang'],
        title: p.name,
        subtitle: '${p.sku} • Barcode: ${p.barcode} • ${p.categoryName}',
        onBack: ctrl.closeFullScreenPage,
        showFooter: false,
        extraActions: [
          FilledButton(
            onPressed: () => _openProductForm(ctrl, p),
            child: const Text('Edit Barang'),
          ),
        ],
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                Text('Merek: ${p.brand}'),
                Text('Harga Beli: ${formatIdr(p.buyPrice)}'),
                Text('Harga Jual: ${formatIdr(p.sellPrice)}'),
                Text('Grosir: ${formatIdr(p.wholesalePrice)}'),
                Text('Reseller: ${formatIdr(p.resellerPrice)}'),
                Text('Stok Saat Ini: ${p.stock} ${p.unit}'),
              ],
            ),
            const SizedBox(height: 24),
            const Text('Riwayat Pergerakan Stok',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),
            if (moves.isEmpty)
              const Text('Belum ada pergerakan stok untuk barang ini.')
            else
              DataTable(
                columns: const [
                  DataColumn(label: Text('Jenis')),
                  DataColumn(label: Text('Referensi')),
                  DataColumn(label: Text('Perubahan')),
                  DataColumn(label: Text('Stok Akhir')),
                  DataColumn(label: Text('Keterangan')),
                ],
                rows: moves
                    .take(20)
                    .map((m) => DataRow(cells: [
                          DataCell(Text(m.type)),
                          DataCell(Text(m.reference)),
                          DataCell(Text('${m.quantityChange}')),
                          DataCell(Text('${m.stockAfter}')),
                          DataCell(Text(m.note)),
                        ]))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  void _openCategoryForm(RestaurantController ctrl, StoreCategory? existing) {
    final codeCtrl = TextEditingController(
        text: existing?.code ?? 'K-0${ctrl.categories.length + 1}');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final subCtrl = TextEditingController(text: existing?.subcategory ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Master Data', 'Kategori Barang', 'Form Kategori'],
        title: existing == null ? 'Tambah Kategori' : 'Edit Kategori',
        onBack: ctrl.closeFullScreenPage,
        onSave: () async {
          if (nameCtrl.text.trim().isEmpty) return;
          await ctrl.saveCategory(StoreCategory(
            id: existing?.id ?? 'cat_${DateTime.now().microsecondsSinceEpoch}',
            code: codeCtrl.text.trim(),
            name: nameCtrl.text.trim(),
            subcategory: subCtrl.text.trim(),
            description: descCtrl.text.trim(),
          ));
          ctrl.closeFullScreenPage();
        },
        body: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            children: [
              TextField(
                  controller: codeCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Kode Kategori')),
              const SizedBox(height: 16),
              TextField(
                  controller: nameCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Nama Kategori')),
              const SizedBox(height: 16),
              TextField(
                  controller: subCtrl,
                  decoration: const InputDecoration(labelText: 'Subkategori')),
              const SizedBox(height: 16),
              TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Keterangan')),
            ],
          ),
        ),
      ),
    );
  }

  void _openUnitForm(RestaurantController ctrl, StoreUnit? existing) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final baseCtrl =
        TextEditingController(text: existing?.baseUnit ?? 'PCS');
    final ratioCtrl =
        TextEditingController(text: '${existing?.conversionRatio ?? 1}');

    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Master Data', 'Data Satuan', 'Form Satuan'],
        title: existing == null ? 'Tambah Satuan' : 'Edit Satuan',
        onBack: ctrl.closeFullScreenPage,
        onSave: () async {
          if (nameCtrl.text.trim().isEmpty) return;
          await ctrl.saveUnit(StoreUnit(
            id: existing?.id ?? 'u_${DateTime.now().microsecondsSinceEpoch}',
            name: nameCtrl.text.trim().toUpperCase(),
            baseUnit: baseCtrl.text.trim().toUpperCase(),
            conversionRatio: int.tryParse(ratioCtrl.text) ?? 1,
          ));
          ctrl.closeFullScreenPage();
        },
        body: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Nama Satuan (Contoh: BOX, DUS)')),
              const SizedBox(height: 16),
              TextField(
                  controller: baseCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Satuan Dasar (Contoh: PCS)')),
              const SizedBox(height: 16),
              TextField(
                  controller: ratioCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Rasio Konversi ke Satuan Dasar')),
            ],
          ),
        ),
      ),
    );
  }

  void _openSupplierForm(RestaurantController ctrl, Supplier? existing) {
    final codeCtrl = TextEditingController(
        text: existing?.code ?? 'SUP-00${ctrl.suppliers.length + 1}');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final contactCtrl =
        TextEditingController(text: existing?.contactPerson ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');

    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Master Data', 'Data Supplier', 'Form Supplier'],
        title: existing == null ? 'Tambah Supplier' : 'Edit Supplier',
        onBack: ctrl.closeFullScreenPage,
        onSave: () async {
          if (nameCtrl.text.trim().isEmpty) return;
          await ctrl.saveSupplier(Supplier(
            id: existing?.id ?? 'sup_${DateTime.now().microsecondsSinceEpoch}',
            code: codeCtrl.text.trim(),
            name: nameCtrl.text.trim(),
            phone: phoneCtrl.text.trim(),
            email: emailCtrl.text.trim(),
            contactPerson: contactCtrl.text.trim(),
            address: addrCtrl.text.trim(),
            totalPurchased: existing?.totalPurchased ?? 0,
            payableBalance: existing?.payableBalance ?? 0,
          ));
          ctrl.closeFullScreenPage();
        },
        body: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: codeCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Kode'))),
                  const SizedBox(width: 16),
                  Expanded(
                      flex: 2,
                      child: TextField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Nama Supplier'))),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: phoneCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Telepon'))),
                  const SizedBox(width: 16),
                  Expanded(
                      child: TextField(
                          controller: emailCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Email'))),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                  controller: contactCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Kontak Person')),
              const SizedBox(height: 16),
              TextField(
                  controller: addrCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Alamat')),
            ],
          ),
        ),
      ),
    );
  }

  void _openSupplierDetail(RestaurantController ctrl, Supplier s) {
    final pos = ctrl.purchases.where((p) => p.supplierId == s.id).toList();
    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Master Data', 'Data Supplier', 'Detail Supplier'],
        title: s.name,
        subtitle: '${s.code} • ${s.phone} • Saldo Hutang: ${formatIdr(s.payableBalance)}',
        onBack: ctrl.closeFullScreenPage,
        showFooter: false,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Alamat: ${s.address}'),
            Text('Kontak Person: ${s.contactPerson} • Email: ${s.email}'),
            const SizedBox(height: 20),
            const Text('Riwayat Pembelian',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),
            if (pos.isEmpty)
              const Text('Belum ada riwayat pembelian dari supplier ini.')
            else
              DataTable(
                columns: const [
                  DataColumn(label: Text('No. Pembelian')),
                  DataColumn(label: Text('Total')),
                  DataColumn(label: Text('Dibayar')),
                  DataColumn(label: Text('Status')),
                ],
                rows: pos
                    .map((p) => DataRow(cells: [
                          DataCell(Text(p.purchaseNumber)),
                          DataCell(Text(formatIdr(p.totalAmount))),
                          DataCell(Text(formatIdr(p.paidAmount))),
                          DataCell(Text(p.status)),
                        ]))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  void _openCustomerForm(RestaurantController ctrl, Customer? existing) {
    final codeCtrl = TextEditingController(
        text: existing?.code ?? 'PLG-00${ctrl.customers.length + 1}');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final discCtrl = TextEditingController(
        text: '${existing?.specialDiscountPct ?? 0}');
    final limitCtrl =
        TextEditingController(text: '${existing?.creditLimit ?? 0}');
    String custType = existing?.customerType ?? 'Reguler';

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Master Data', 'Data Pelanggan', 'Form Pelanggan'],
          title: existing == null ? 'Tambah Pelanggan' : 'Edit Pelanggan',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            if (nameCtrl.text.trim().isEmpty) return;
            await ctrl.saveCustomer(Customer(
              id: existing?.id ??
                  'cust_${DateTime.now().microsecondsSinceEpoch}',
              code: codeCtrl.text.trim(),
              name: nameCtrl.text.trim(),
              phone: phoneCtrl.text.trim(),
              email: emailCtrl.text.trim(),
              address: addrCtrl.text.trim(),
              customerType: custType,
              specialDiscountPct: double.tryParse(discCtrl.text) ?? 0,
              creditLimit: int.tryParse(limitCtrl.text) ?? 0,
              totalSpent: existing?.totalSpent ?? 0,
              receivableBalance: existing?.receivableBalance ?? 0,
            ));
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: codeCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Kode'))),
                    const SizedBox(width: 16),
                    Expanded(
                        flex: 2,
                        child: TextField(
                            controller: nameCtrl,
                            decoration: const InputDecoration(
                                labelText: 'Nama Pelanggan'))),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: custType,
                        decoration: const InputDecoration(
                            labelText: 'Jenis Pelanggan'),
                        items: const ['Reguler', 'Grosir', 'Reseller', 'VIP']
                            .map((t) =>
                                DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setLocal(() => custType = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                        child: TextField(
                            controller: discCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Diskon Khusus (%)'))),
                    const SizedBox(width: 16),
                    Expanded(
                        child: TextField(
                            controller: limitCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Batas Kredit (Rp)'))),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: phoneCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Telepon'))),
                    const SizedBox(width: 16),
                    Expanded(
                        child: TextField(
                            controller: emailCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Email'))),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                    controller: addrCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Alamat')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openCustomerDetail(RestaurantController ctrl, Customer c) {
    final txns = ctrl.sales.where((s) => s.customerId == c.id).toList();
    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const [
          'Master Data',
          'Data Pelanggan',
          'Detail Pelanggan'
        ],
        title: c.name,
        subtitle:
            '${c.code} • ${c.customerType} • Saldo Piutang: ${formatIdr(c.receivableBalance)}',
        onBack: ctrl.closeFullScreenPage,
        showFooter: false,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Telepon: ${c.phone} • Email: ${c.email}'),
            Text('Alamat: ${c.address}'),
            const SizedBox(height: 20),
            const Text('Riwayat Transaksi',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),
            if (txns.isEmpty)
              const Text('Belum ada transaksi untuk pelanggan ini.')
            else
              DataTable(
                columns: const [
                  DataColumn(label: Text('No. Faktur')),
                  DataColumn(label: Text('Total')),
                  DataColumn(label: Text('Pembayaran')),
                  DataColumn(label: Text('Status')),
                ],
                rows: txns
                    .map((s) => DataRow(cells: [
                          DataCell(Text(s.invoiceNumber)),
                          DataCell(Text(formatIdr(s.totalAmount))),
                          DataCell(Text(s.paymentType)),
                          DataCell(Text(s.status)),
                        ]))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }

  void _openUserForm(RestaurantController ctrl, AppUser? existing) {
    final userCtrl = TextEditingController(text: existing?.username ?? '');
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final passCtrl = TextEditingController();
    String role = existing?.role ?? 'Kasir';
    bool canVoid = existing?.permissions.canVoid ?? false;
    bool canProd = existing?.permissions.canManageProducts ?? false;
    bool canPurch = existing?.permissions.canPurchase ?? false;
    bool canFin = existing?.permissions.canFinance ?? false;
    bool canUsers = existing?.permissions.canManageUsers ?? false;
    bool allowNeg = existing?.permissions.allowNegativeStock ?? false;

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Master Data', 'Kasir & Pengguna', 'Form User'],
          title: existing == null ? 'Tambah Pengguna' : 'Edit Pengguna',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            if (userCtrl.text.trim().isEmpty) return;
            await ctrl.saveUser(
              AppUser(
                id: existing?.id ??
                    'u_${DateTime.now().microsecondsSinceEpoch}',
                username: userCtrl.text.trim(),
                fullName: nameCtrl.text.trim(),
                role: role,
                permissions: UserPermissions(
                  canPos: true,
                  canVoid: canVoid || role == 'Admin',
                  canManageProducts: canProd || role == 'Admin',
                  canManageStock: canProd || role == 'Admin',
                  canPurchase: canPurch || role == 'Admin',
                  canFinance: canFin || role == 'Admin',
                  canReports: true,
                  canManageUsers: canUsers || role == 'Admin',
                  allowNegativeStock: allowNeg,
                ),
              ),
              password:
                  passCtrl.text.trim().isEmpty ? null : passCtrl.text.trim(),
            );
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                TextField(
                    controller: userCtrl,
                    decoration: const InputDecoration(labelText: 'Username')),
                const SizedBox(height: 16),
                TextField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nama Lengkap')),
                const SizedBox(height: 16),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: existing == null
                        ? 'Password'
                        : 'Password Baru (Kosongkan jika tetap)',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: const ['Admin', 'Supervisor', 'Kasir', 'Gudang']
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => role = v);
                  },
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  title: const Text('Hak Akses Pembatalan / Void Transaksi'),
                  value: canVoid,
                  onChanged: (v) => setLocal(() => canVoid = v ?? false),
                ),
                CheckboxListTile(
                  title: const Text('Hak Akses Produk & Stok'),
                  value: canProd,
                  onChanged: (v) => setLocal(() => canProd = v ?? false),
                ),
                CheckboxListTile(
                  title: const Text('Hak Akses Pembelian'),
                  value: canPurch,
                  onChanged: (v) => setLocal(() => canPurch = v ?? false),
                ),
                CheckboxListTile(
                  title: const Text('Hak Akses Keuangan & Akuntansi'),
                  value: canFin,
                  onChanged: (v) => setLocal(() => canFin = v ?? false),
                ),
                CheckboxListTile(
                  title: const Text('Hak Akses Manajemen Pengguna'),
                  value: canUsers,
                  onChanged: (v) => setLocal(() => canUsers = v ?? false),
                ),
                CheckboxListTile(
                  title: const Text('Izinkan Stok Negatif'),
                  value: allowNeg,
                  onChanged: (v) => setLocal(() => allowNeg = v ?? false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openWarehouseForm(RestaurantController ctrl, Warehouse? existing) {
    final codeCtrl = TextEditingController(
        text: existing?.code ?? 'GDG-0${ctrl.warehouses.length + 1}');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final picCtrl = TextEditingController(text: existing?.pic ?? '');
    bool isActive = existing?.isActive ?? true;

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Master Data', 'Data Gudang', 'Form Gudang'],
          title: existing == null ? 'Tambah Gudang' : 'Edit Gudang',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            if (nameCtrl.text.trim().isEmpty) return;
            await ctrl.saveWarehouse(Warehouse(
              id: existing?.id ?? 'wh_${DateTime.now().microsecondsSinceEpoch}',
              code: codeCtrl.text.trim(),
              name: nameCtrl.text.trim(),
              address: addrCtrl.text.trim(),
              pic: picCtrl.text.trim(),
              isActive: isActive,
            ));
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                TextField(
                    controller: codeCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Kode Gudang')),
                const SizedBox(height: 16),
                TextField(
                    controller: nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nama Gudang')),
                const SizedBox(height: 16),
                TextField(
                    controller: addrCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Alamat Gudang')),
                const SizedBox(height: 16),
                TextField(
                    controller: picCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Penanggung Jawab')),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Status Gudang Aktif'),
                  value: isActive,
                  onChanged: (v) => setLocal(() => isActive = v),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openOtherForm(RestaurantController ctrl) {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final extraCtrl = TextEditingController();

    ctrl.openFullScreenPage(
      FullScreenPageScaffold(
        breadcrumbs: const ['Master Data', 'Data Lainnya', 'Tambah Data'],
        title: 'Tambah Data ($_otherType)',
        onBack: ctrl.closeFullScreenPage,
        onSave: () async {
          if (nameCtrl.text.trim().isEmpty) return;
          await ctrl.saveMasterEntry(MasterItemEntry(
            id: 'me_${DateTime.now().microsecondsSinceEpoch}',
            type: _otherType,
            code: codeCtrl.text.trim(),
            name: nameCtrl.text.trim(),
            extra: extraCtrl.text.trim(),
          ));
          ctrl.closeFullScreenPage();
        },
        body: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(labelText: 'Kode')),
              const SizedBox(height: 16),
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama')),
              const SizedBox(height: 16),
              TextField(
                  controller: extraCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Keterangan / Nilai Tambahan')),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    String message,
    Future<void> Function() onConfirm,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text(message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) await onConfirm();
  }
}

