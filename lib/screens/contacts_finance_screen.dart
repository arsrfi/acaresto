import 'package:material_ui/material_ui.dart';
import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';

class ContactsFinanceScreen extends StatefulWidget {
  const ContactsFinanceScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<ContactsFinanceScreen> createState() => _ContactsFinanceScreenState();
}

class _ContactsFinanceScreenState extends State<ContactsFinanceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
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
            'Keuangan, Hutang/Piutang & Relasi',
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
              Tab(text: 'Kas Masuk & Keluar'),
              Tab(text: 'Hutang & Piutang'),
              Tab(text: 'Pelanggan'),
              Tab(text: 'Supplier'),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCashTab(context, theme, isDark, ctrl),
                _buildDebtsTab(context, theme, isDark, ctrl),
                _buildCustomersTab(context, theme, isDark, ctrl),
                _buildSuppliersTab(context, theme, isDark, ctrl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashTab(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    return Column(
      children: [
        Wrap(
          spacing: 14,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 16,
              children: [
                Text('Kas Masuk: ${formatIdr(ctrl.totalCashIn)}',
                    style: const TextStyle(
                        color: AppTheme.secondary,
                        fontWeight: FontWeight.w800)),
                Text('Kas Keluar: ${formatIdr(ctrl.totalCashOut)}',
                    style: const TextStyle(
                        color: AppTheme.danger, fontWeight: FontWeight.w800)),
                Text('Saldo: ${formatIdr(ctrl.netCashBalance)}',
                    style: const TextStyle(
                        color: AppTheme.primary, fontWeight: FontWeight.w900)),
              ],
            ),
            FilledButton(
              onPressed: () => _showAddCashDialog(context),
              child: const Text('+ Catat Kas'),
            ),
          ],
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
            child: ctrl.cashEntries.isEmpty
                ? const Center(child: Text('Belum ada catatan kas.'))
                : SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Jenis')),
                          DataColumn(label: Text('Kategori')),
                          DataColumn(label: Text('Keterangan')),
                          DataColumn(label: Text('Nominal')),
                          DataColumn(label: Text('User')),
                        ],
                        rows: ctrl.cashEntries.map((e) {
                          final isIn = e.type == 'Masuk';
                          return DataRow(cells: [
                            DataCell(Text(
                              e.type,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color:
                                    isIn ? AppTheme.secondary : AppTheme.danger,
                              ),
                            )),
                            DataCell(Text(e.category)),
                            DataCell(Text(e.description)),
                            DataCell(Text(formatIdr(e.amount),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700))),
                            DataCell(Text(e.username)),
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

  Widget _buildDebtsTab(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: ctrl.debts.isEmpty
          ? const Center(child: Text('Tidak ada data hutang atau piutang.'))
          : SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Jenis')),
                    DataColumn(label: Text('Referensi')),
                    DataColumn(label: Text('Pihak')),
                    DataColumn(label: Text('Total')),
                    DataColumn(label: Text('Sisa')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: ctrl.debts.map((d) {
                    final paid = d.status == 'Lunas';
                    return DataRow(cells: [
                      DataCell(Text(d.type,
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text(d.referenceNumber)),
                      DataCell(Text(d.partyName)),
                      DataCell(Text(formatIdr(d.totalAmount))),
                      DataCell(Text(formatIdr(d.remaining),
                          style: const TextStyle(fontWeight: FontWeight.w800))),
                      DataCell(Text(
                        d.status,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: paid ? AppTheme.secondary : AppTheme.accentGold,
                        ),
                      )),
                      DataCell(
                        paid
                            ? const Text('-')
                            : TextButton(
                                onPressed: () => _showPayDebtDialog(context, d),
                                child: const Text('Bayar'),
                              ),
                      ),
                    ]);
                  }).toList(),
                ),
              ),
            ),
    );
  }

  Widget _buildCustomersTab(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: () => _showCustomerDialog(context, null),
            child: const Text('+ Tambah Pelanggan'),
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
            child: SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Nama')),
                    DataColumn(label: Text('Telepon')),
                    DataColumn(label: Text('Alamat')),
                    DataColumn(label: Text('Total Belanja')),
                    DataColumn(label: Text('Piutang')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: ctrl.customers.map((c) {
                    return DataRow(cells: [
                      DataCell(Text(c.name,
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text(c.phone)),
                      DataCell(Text(c.address)),
                      DataCell(Text(formatIdr(c.totalSpent))),
                      DataCell(Text(formatIdr(c.receivableBalance))),
                      DataCell(TextButton(
                        onPressed: () => _showCustomerDialog(context, c),
                        child: const Text('Edit'),
                      )),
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

  Widget _buildSuppliersTab(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: () => _showSupplierDialog(context, null),
            child: const Text('+ Tambah Supplier'),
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
            child: SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Supplier')),
                    DataColumn(label: Text('Kontak')),
                    DataColumn(label: Text('Telepon')),
                    DataColumn(label: Text('Total Pembelian')),
                    DataColumn(label: Text('Hutang')),
                    DataColumn(label: Text('Aksi')),
                  ],
                  rows: ctrl.suppliers.map((s) {
                    return DataRow(cells: [
                      DataCell(Text(s.name,
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                      DataCell(Text(s.contactPerson)),
                      DataCell(Text(s.phone)),
                      DataCell(Text(formatIdr(s.totalPurchased))),
                      DataCell(Text(formatIdr(s.payableBalance))),
                      DataCell(TextButton(
                        onPressed: () => _showSupplierDialog(context, s),
                        child: const Text('Edit'),
                      )),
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

  Future<void> _showAddCashDialog(BuildContext context) async {
    String type = 'Keluar';
    final catCtrl = TextEditingController(text: 'Operasional Toko');
    final amountCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Catat Kas Masuk / Keluar'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Masuk', label: Text('Kas Masuk')),
                    ButtonSegment(value: 'Keluar', label: Text('Kas Keluar')),
                  ],
                  selected: {type},
                  onSelectionChanged: (v) => setState(() => type = v.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Nominal (Rp)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descCtrl,
                  decoration: const InputDecoration(labelText: 'Keterangan'),
                ),
              ],
            ),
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
      ),
    );

    if (ok == true) {
      final amt = int.tryParse(amountCtrl.text) ?? 0;
      if (amt > 0) {
        await widget.controller.addManualCashEntry(
          type: type,
          category: catCtrl.text.trim(),
          amount: amt,
          description: descCtrl.text.trim(),
        );
      }
    }
    catCtrl.dispose();
    amountCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _showPayDebtDialog(BuildContext context, DebtRecord debt) async {
    final amtCtrl = TextEditingController(text: '${debt.remaining}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Bayar ${debt.type} (${debt.referenceNumber})'),
        content: TextField(
          controller: amtCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Nominal Bayar (Sisa: ${formatIdr(debt.remaining)})',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Bayar')),
        ],
      ),
    );
    if (ok == true) {
      final amt = int.tryParse(amtCtrl.text) ?? 0;
      if (amt > 0) {
        await widget.controller.payDebt(debt, amt);
      }
    }
    amtCtrl.dispose();
  }

  Future<void> _showCustomerDialog(
      BuildContext context, Customer? existing) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah Pelanggan' : 'Edit Pelanggan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama')),
            const SizedBox(height: 10),
            TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Telepon')),
            const SizedBox(height: 10),
            TextField(
                controller: addrCtrl,
                decoration: const InputDecoration(labelText: 'Alamat')),
          ],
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
      await widget.controller.saveCustomer(Customer(
        id: existing?.id ?? 'cust_${DateTime.now().microsecondsSinceEpoch}',
        name: nameCtrl.text.trim(),
        phone: phoneCtrl.text.trim(),
        address: addrCtrl.text.trim(),
        totalSpent: existing?.totalSpent ?? 0,
        receivableBalance: existing?.receivableBalance ?? 0,
      ));
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
    addrCtrl.dispose();
  }

  Future<void> _showSupplierDialog(
      BuildContext context, Supplier? existing) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final contactCtrl =
        TextEditingController(text: existing?.contactPerson ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Tambah Supplier' : 'Edit Supplier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Nama Supplier')),
            const SizedBox(height: 10),
            TextField(
                controller: contactCtrl,
                decoration: const InputDecoration(labelText: 'Kontak Person')),
            const SizedBox(height: 10),
            TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Telepon')),
            const SizedBox(height: 10),
            TextField(
                controller: addrCtrl,
                decoration: const InputDecoration(labelText: 'Alamat')),
          ],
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
      await widget.controller.saveSupplier(Supplier(
        id: existing?.id ?? 'sup_${DateTime.now().microsecondsSinceEpoch}',
        name: nameCtrl.text.trim(),
        contactPerson: contactCtrl.text.trim(),
        phone: phoneCtrl.text.trim(),
        address: addrCtrl.text.trim(),
        totalPurchased: existing?.totalPurchased ?? 0,
        payableBalance: existing?.payableBalance ?? 0,
      ));
    }
    nameCtrl.dispose();
    contactCtrl.dispose();
    phoneCtrl.dispose();
    addrCtrl.dispose();
  }
}

