import 'package:material_ui/material_ui.dart';
import '../models/printer_models.dart';
import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final TextEditingController _barcodeCtrl = TextEditingController();
  final FocusNode _barcodeFocus = FocusNode();

  @override
  void dispose() {
    _barcodeCtrl.dispose();
    _barcodeFocus.dispose();
    super.dispose();
  }

  void _handleBarcodeSubmit(String value) {
    final err = widget.controller.scanBarcodeAndAdd(value);
    _barcodeCtrl.clear();
    _barcodeFocus.requestFocus();
    if (err != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(err)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctrl = widget.controller;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1050;

    final catalogPane = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top POS Bar: Barcode Scanner + Search
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 14),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: isWide ? 280 : double.infinity,
                child: TextField(
                  controller: _barcodeCtrl,
                  focusNode: _barcodeFocus,
                  onSubmitted: _handleBarcodeSubmit,
                  decoration: InputDecoration(
                    labelText: 'Scan Barcode / SKU (Enter)',
                    hintText: 'Contoh: 8991001001',
                    prefixIcon: const Icon(Icons.qr_code_scanner_rounded),
                    suffixIcon: IconButton(
                      tooltip: 'Tambah',
                      onPressed: () => _handleBarcodeSubmit(_barcodeCtrl.text),
                      icon: const Icon(Icons.keyboard_return_rounded),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: isWide ? 260 : double.infinity,
                child: TextField(
                  onChanged: ctrl.setPosSearchQuery,
                  decoration: const InputDecoration(
                    labelText: 'Cari Produk',
                    hintText: 'Ketik nama barang...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),
              if (ctrl.heldTransactions.isNotEmpty)
                OutlinedButton(
                  onPressed: () => _showHeldTransactionsDialog(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                  ),
                  child: Text(
                    'Tertunda (${ctrl.heldTransactions.length})',
                  ),
                ),
            ],
          ),
        ),

        // Category Filter Pills
        SizedBox(
          height: 42,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            scrollDirection: Axis.horizontal,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: const Text('Semua'),
                  selected: ctrl.selectedCategoryId == null,
                  selectedColor: AppTheme.primary,
                  labelStyle: TextStyle(
                    color: ctrl.selectedCategoryId == null ? Colors.white : null,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => ctrl.setCategoryFilter(null),
                ),
              ),
              ...ctrl.categories.map((cat) {
                final selected = ctrl.selectedCategoryId == cat.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat.name),
                    selected: selected,
                    selectedColor: AppTheme.primary,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : null,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => ctrl.setCategoryFilter(cat.id),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Product Grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 250,
              mainAxisExtent: 156,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: ctrl.filteredPosProducts.length,
            itemBuilder: (context, index) {
              final p = ctrl.filteredPosProducts[index];
              final outOfStock = p.stock <= 0;
              return Material(
                color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    final err = ctrl.addToPosCart(p);
                    if (err != null) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(content: Text(err)));
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: outOfStock
                            ? AppTheme.danger.withValues(alpha: 0.45)
                            : theme.dividerColor,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              p.sku,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: (p.isLowStock
                                        ? AppTheme.danger
                                        : AppTheme.secondary)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Stok: ${p.stock}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: p.isLowStock
                                      ? AppTheme.danger
                                      : AppTheme.secondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: Text(
                            p.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              formatIdr(p.sellPrice),
                              style: const TextStyle(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              p.unit,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );

    if (!isWide) {
      return Scaffold(
        body: catalogPane,
        floatingActionButton: ctrl.posCart.isNotEmpty
            ? FloatingActionButton.extended(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => SizedBox(
                      height: MediaQuery.sizeOf(context).height * 0.88,
                      child: ListenableBuilder(
                        listenable: ctrl,
                        builder: (context, _) => _buildCartPane(context, isDark),
                      ),
                    ),
                  );
                },
                label: Text(
                  '${ctrl.posTotalItems} Item • ${formatIdr(ctrl.posGrandTotal)}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              )
            : null,
      );
    }

    return Row(
      children: [
        Expanded(child: catalogPane),
        SizedBox(
          width: 390,
          child: _buildCartPane(context, isDark),
        ),
      ],
    );
  }

  Widget _buildCartPane(BuildContext context, bool isDark) {
    final theme = Theme.of(context);
    final ctrl = widget.controller;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        border: Border(left: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Keranjang POS (${ctrl.posTotalItems})',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Row(
                  children: [
                    if (ctrl.posCart.isNotEmpty)
                      TextButton(
                        onPressed: () => _showHoldDialog(context),
                        child: const Text('Tunda'),
                      ),
                    if (ctrl.posCart.isNotEmpty)
                      TextButton(
                        onPressed: ctrl.clearPosCart,
                        child: const Text('Kosongkan'),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Restaurant Order Type & Table Selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Dine-In', label: Text('Dine-In')),
                    ButtonSegment(value: 'Takeaway', label: Text('Takeaway')),
                    ButtonSegment(value: 'Delivery', label: Text('Delivery')),
                  ],
                  selected: {ctrl.posOrderType},
                  onSelectionChanged: (v) => ctrl.setPosOrderType(v.first),
                ),
                if (ctrl.posOrderType == 'Dine-In' &&
                    ctrl.restaurantTables.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: ctrl.selectedTable?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Meja Restoran',
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: ctrl.restaurantTables.map((t) {
                      return DropdownMenuItem(
                        value: t.id,
                        child: Text(
                          '${t.name} (${t.zone} • ${t.status})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (id) {
                      if (id != null) ctrl.setSelectedTable(id);
                    },
                  ),
                ],
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: ctrl.selectedCustomer?.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Pelanggan',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: ctrl.customers.map((c) {
                    return DropdownMenuItem(
                      value: c.id,
                      child: Text(c.name, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: ctrl.setSelectedCustomer,
                ),
              ],
            ),
          ),
          const Divider(height: 20),

          // Cart Lines
          Expanded(
            child: ctrl.posCart.isEmpty
                ? Center(
                    child: Text(
                      'Scan barcode atau klik produk\nuntuk memulai transaksi cepat',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    itemCount: ctrl.posCart.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, idx) {
                      final line = ctrl.posCart[idx];
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? AppTheme.darkCard : AppTheme.lightBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    line.product.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () =>
                                      ctrl.updatePosCartQty(line.product.id, 0),
                                  icon: const Icon(Icons.close_rounded,
                                      size: 16),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    IconButton.outlined(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => ctrl.updatePosCartQty(
                                        line.product.id,
                                        line.quantity - 1,
                                      ),
                                      icon: const Icon(Icons.remove_rounded,
                                          size: 16),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10),
                                      child: Text(
                                        '${line.quantity}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    IconButton.outlined(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () {
                                        final err = ctrl.updatePosCartQty(
                                          line.product.id,
                                          line.quantity + 1,
                                        );
                                        if (err != null) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(content: Text(err)),
                                          );
                                        }
                                      },
                                      icon: const Icon(Icons.add_rounded,
                                          size: 16),
                                    ),
                                  ],
                                ),
                                Text(
                                  formatIdr(line.lineSubtotal),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),

          // Discount, Tax, & Checkout
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightBg,
              border: Border(top: BorderSide(color: theme.dividerColor)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        initialValue: ctrl.discountPercent,
                        decoration: const InputDecoration(
                          labelText: 'Diskon',
                          isDense: true,
                        ),
                        items: const [0.0, 5.0, 10.0, 15.0, 20.0]
                            .map((d) => DropdownMenuItem(
                                  value: d,
                                  child: Text('${d.toInt()}%'),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) ctrl.setDiscountPercent(v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        initialValue: ctrl.taxPercent,
                        decoration: const InputDecoration(
                          labelText: 'Pajak PPN',
                          isDense: true,
                        ),
                        items: const [0.0, 10.0, 11.0]
                            .map((t) => DropdownMenuItem(
                                  value: t,
                                  child: Text('${t.toInt()}%'),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) ctrl.setTaxPercent(v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _sumRow('Subtotal', formatIdr(ctrl.posSubtotal)),
                if (ctrl.posDiscountAmount > 0)
                  _sumRow('Diskon', '-${formatIdr(ctrl.posDiscountAmount)}'),
                _sumRow('Pajak (${ctrl.taxPercent.toInt()}%)',
                    formatIdr(ctrl.posTaxAmount)),
                const Divider(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Tagihan',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      formatIdr(ctrl.posGrandTotal),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: ctrl.posCart.isEmpty
                        ? null
                        : () => _showCheckoutDialog(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Bayar Sekarang',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sumRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          Text(value,
              style:
                  const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Future<void> _showHoldDialog(BuildContext context) async {
    final labelCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tunda Transaksi'),
        content: TextField(
          controller: labelCtrl,
          decoration: const InputDecoration(
            labelText: 'Nama / Catatan Antrean',
            hintText: 'Contoh: Meja 4 / Pak Budi',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan Tertunda'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.controller.holdCurrentCart(labelCtrl.text);
    }
    labelCtrl.dispose();
  }

  void _showHeldTransactionsDialog(BuildContext context) {
    final ctrl = widget.controller;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Transaksi Tertunda'),
        content: SizedBox(
          width: 420,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: ctrl.heldTransactions.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, idx) {
              final h = ctrl.heldTransactions[idx];
              return ListTile(
                title: Text(h.label,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${h.customerName} • ${h.items.length} item'),
                trailing: FilledButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await ctrl.resumeHeldTransaction(h);
                  },
                  child: const Text('Lanjutkan'),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showCheckoutDialog(BuildContext context) async {
    final ctrl = widget.controller;
    final total = ctrl.posGrandTotal;
    String paymentType = 'Tunai';
    String nonCashMethod = 'QRIS';
    final cashCtrl = TextEditingController(text: '$total');
    final nonCashCtrl = TextEditingController(text: '0');
    SaleTransaction? completedSale;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          if (completedSale != null) {
            final s = completedSale!;
            return AlertDialog(
              title: const Text('Transaksi Berhasil & Struk'),
              content: SizedBox(
                width: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${ctrl.companyProfile.name}\n${ctrl.companyProfile.address}',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const Divider(),
                    Text('No: ${s.invoiceNumber}'),
                    Text('Kasir: ${s.cashierUsername} • Pelanggan: ${s.customerName}'),
                    Text('Metode: ${s.paymentType}'),
                    const Divider(),
                    ...s.items.map((i) => Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text('${i.quantity}x ${i.productName}')),
                            Text(formatIdr(i.subtotal)),
                          ],
                        )),
                    const Divider(),
                    _sumRow('Total', formatIdr(s.totalAmount)),
                    _sumRow('Tunai', formatIdr(s.cashPaid)),
                    if (s.nonCashPaid > 0)
                      _sumRow(s.nonCashMethod, formatIdr(s.nonCashPaid)),
                    _sumRow('Kembalian', formatIdr(s.changeAmount)),
                  ],
                ),
              ),
              actions: [
                OutlinedButton(
                  onPressed: () async {
                    final res = await ctrl.printSaleReceipt(s, isReprint: true);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(res.message)),
                      );
                    }
                  },
                  child: const Text('Cetak Ulang'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup'),
                ),
              ],
            );
          }

          final cashVal = int.tryParse(cashCtrl.text) ?? 0;
          final nonCashVal = int.tryParse(nonCashCtrl.text) ?? 0;
          final totalPaid = cashVal + nonCashVal;
          final change = (totalPaid - total).clamp(0, 999999999);

          return AlertDialog(
            title: Text('Pembayaran (${formatIdr(total)})'),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'Tunai', label: Text('Tunai')),
                      ButtonSegment(value: 'Non-Tunai', label: Text('Non-Tunai')),
                      ButtonSegment(value: 'Campuran', label: Text('Campuran')),
                      ButtonSegment(value: 'Piutang', label: Text('Piutang')),
                    ],
                    selected: {paymentType},
                    onSelectionChanged: (val) {
                      setState(() {
                        paymentType = val.first;
                        if (paymentType == 'Tunai') {
                          cashCtrl.text = '$total';
                          nonCashCtrl.text = '0';
                        } else if (paymentType == 'Non-Tunai') {
                          cashCtrl.text = '0';
                          nonCashCtrl.text = '$total';
                        } else if (paymentType == 'Campuran') {
                          final half = (total / 2).round();
                          cashCtrl.text = '$half';
                          nonCashCtrl.text = '${total - half}';
                        } else {
                          cashCtrl.text = '0';
                          nonCashCtrl.text = '0';
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  if (paymentType == 'Tunai' || paymentType == 'Campuran')
                    TextField(
                      controller: cashCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Nominal Tunai (Rp)',
                      ),
                    ),
                  if (paymentType == 'Non-Tunai' || paymentType == 'Campuran') ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: nonCashMethod,
                      decoration: const InputDecoration(
                        labelText: 'Kanal Non-Tunai',
                      ),
                      items: const ['QRIS', 'Transfer Bank', 'Kartu Debit', 'Kartu Kredit']
                          .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => nonCashMethod = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nonCashCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Nominal Non-Tunai (Rp)',
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Kembalian:',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                        formatIdr(change),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppTheme.secondary,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: (paymentType != 'Piutang' && totalPaid < total)
                    ? null
                    : () async {
                        try {
                          final sale = await ctrl.checkoutPos(
                            cashPaid: cashVal,
                            nonCashPaid: nonCashVal,
                            nonCashMethod: nonCashMethod,
                            paymentType: paymentType,
                          );
                          final printerCfg =
                              ctrl.getPrinterConfig(DocumentPrintType.notaKasir);
                          if (printerCfg.autoPrintOnSale) {
                            final printRes = await ctrl.printSaleReceipt(sale);
                            if (context.mounted && !printRes.ok) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      'Printer offline — nota masuk antrean cetak (${printRes.message})'),
                                ),
                              );
                            }
                          }
                          setState(() => completedSale = sale);
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        }
                      },
                child: const Text('Proses & Cetak Struk'),
              ),
            ],
          );
        },
      ),
    );
    cashCtrl.dispose();
    nonCashCtrl.dispose();
  }
}

