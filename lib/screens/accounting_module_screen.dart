import 'package:material_ui/material_ui.dart';
import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/full_screen_scaffold.dart';

class AccountingModuleScreen extends StatefulWidget {
  const AccountingModuleScreen({
    super.key,
    required this.controller,
    required this.sectionKey,
  });

  final RestaurantController controller;
  final String sectionKey;

  @override
  State<AccountingModuleScreen> createState() =>
      _AccountingModuleScreenState();
}

class _AccountingModuleScreenState extends State<AccountingModuleScreen> {
  String _selectedAccountCode = '101';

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
              child: _buildBody(theme, ctrl),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, RestaurantController ctrl) {
    String title = 'Akuntansi';
    String? btnLabel;
    VoidCallback? onBtn;

    switch (widget.sectionKey) {
      case 'acc_coa':
        title = 'Akuntansi › Daftar Akun (COA)';
        btnLabel = '+ Tambah Akun';
        onBtn = () => _openAccountForm(ctrl, null);
      case 'acc_journal':
        title = 'Akuntansi › Jurnal Umum';
        btnLabel = '+ Input Jurnal Manual';
        onBtn = () => _openJournalForm(ctrl);
      case 'acc_ledger':
        title = 'Akuntansi › Buku Besar';
      case 'acc_cashbank':
        title = 'Akuntansi › Kas dan Bank';
        btnLabel = '+ Mutasi Kas / Transfer';
        onBtn = () => _openCashBankForm(ctrl);
      case 'acc_debts':
        title = 'Akuntansi › Hutang dan Piutang';
      case 'acc_expenses':
        title = 'Akuntansi › Biaya Operasional';
        btnLabel = '+ Catat Biaya Operasional';
        onBtn = () => _openExpenseForm(ctrl);
      case 'acc_reports':
        title = 'Akuntansi › Laporan Keuangan';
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
    );
  }

  Map<String, int> _computeAccountBalances(RestaurantController ctrl) {
    final balances = <String, int>{};
    for (final acc in ctrl.accounts) {
      balances[acc.code] = acc.openingBalance;
    }
    for (final j in ctrl.journals) {
      for (final line in j.lines) {
        final acc = ctrl.accounts.where((a) => a.code == line.accountCode);
        final isDebitNormal =
            acc.isNotEmpty ? acc.first.isDebitNormal : true;
        final delta =
            isDebitNormal ? (line.debit - line.credit) : (line.credit - line.debit);
        balances[line.accountCode] =
            (balances[line.accountCode] ?? 0) + delta;
      }
    }
    return balances;
  }

  Widget _buildBody(ThemeData theme, RestaurantController ctrl) {
    final balances = _computeAccountBalances(ctrl);

    switch (widget.sectionKey) {
      case 'acc_coa':
        return SingleChildScrollView(
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Kode')),
              DataColumn(label: Text('Nama Akun')),
              DataColumn(label: Text('Kategori')),
              DataColumn(label: Text('Saldo Awal')),
              DataColumn(label: Text('Saldo Saat Ini')),
              DataColumn(label: Text('Aksi')),
            ],
            rows: ctrl.accounts.map((a) {
              return DataRow(cells: [
                DataCell(Text(a.code,
                    style: const TextStyle(fontWeight: FontWeight.w700))),
                DataCell(Text(a.name)),
                DataCell(Text(a.type)),
                DataCell(Text(formatIdr(a.openingBalance))),
                DataCell(Text(formatIdr(balances[a.code] ?? a.openingBalance),
                    style: const TextStyle(fontWeight: FontWeight.w800))),
                DataCell(TextButton(
                  onPressed: () => _openAccountForm(ctrl, a),
                  child: const Text('Edit'),
                )),
              ]);
            }).toList(),
          ),
        );

      case 'acc_journal':
        return ctrl.journals.isEmpty
            ? const Center(child: Text('Belum ada jurnal tercatat.'))
            : ListView.separated(
                padding: const EdgeInsets.all(18),
                itemCount: ctrl.journals.length,
                separatorBuilder: (_, _) => const Divider(height: 22),
                itemBuilder: (context, idx) {
                  final j = ctrl.journals[idx];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${j.journalNumber} • ${j.reference} • ${j.description}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      ...j.lines.map((l) => Padding(
                            padding: const EdgeInsets.only(left: 14, bottom: 2),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${l.accountCode} - ${l.accountName}'),
                                Text(
                                  l.debit > 0
                                      ? 'D: ${formatIdr(l.debit)}'
                                      : 'K: ${formatIdr(l.credit)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: l.debit > 0
                                        ? AppTheme.secondary
                                        : AppTheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          )),
                    ],
                  );
                },
              );

      case 'acc_ledger':
        final acc = ctrl.accounts.firstWhere(
          (a) => a.code == _selectedAccountCode,
          orElse: () => ctrl.accounts.first,
        );
        final ledgerRows = <(String, String, int, int)>[];
        for (final j in ctrl.journals) {
          for (final l in j.lines) {
            if (l.accountCode == acc.code) {
              ledgerRows.add((j.journalNumber, j.description, l.debit, l.credit));
            }
          }
        }
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 280,
                    child: DropdownButtonFormField<String>(
                      initialValue: acc.code,
                      decoration: const InputDecoration(
                          labelText: 'Pilih Akun Buku Besar', isDense: true),
                      items: ctrl.accounts
                          .map((a) => DropdownMenuItem(
                              value: a.code,
                              child: Text('${a.code} - ${a.name}')))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedAccountCode = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 20),
                  Text('Saldo Awal: ${formatIdr(acc.openingBalance)}'),
                  const SizedBox(width: 20),
                  Text(
                    'Saldo Akhir: ${formatIdr(balances[acc.code] ?? acc.openingBalance)}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, color: AppTheme.primary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ledgerRows.isEmpty
                    ? const Center(
                        child: Text('Belum ada mutasi untuk akun ini.'))
                    : SingleChildScrollView(
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('No. Jurnal')),
                            DataColumn(label: Text('Keterangan')),
                            DataColumn(label: Text('Debit')),
                            DataColumn(label: Text('Kredit')),
                          ],
                          rows: ledgerRows
                              .map((r) => DataRow(cells: [
                                    DataCell(Text(r.$1)),
                                    DataCell(Text(r.$2)),
                                    DataCell(Text(formatIdr(r.$3))),
                                    DataCell(Text(formatIdr(r.$4))),
                                  ]))
                              .toList(),
                        ),
                      ),
              ),
            ],
          ),
        );

      case 'acc_cashbank':
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 24,
                children: [
                  Text('Saldo Kas Utama (101): ${formatIdr(balances['101'] ?? 0)}',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('Saldo Bank BCA (102): ${formatIdr(balances['102'] ?? 0)}',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Jenis')),
                      DataColumn(label: Text('Akun')),
                      DataColumn(label: Text('Kategori')),
                      DataColumn(label: Text('Nominal')),
                      DataColumn(label: Text('Keterangan')),
                    ],
                    rows: ctrl.cashEntries
                        .map((e) => DataRow(cells: [
                              DataCell(Text(e.type)),
                              DataCell(Text(e.accountName)),
                              DataCell(Text(e.category)),
                              DataCell(Text(formatIdr(e.amount))),
                              DataCell(Text(e.description)),
                            ]))
                        .toList(),
                  ),
                ),
              ),
            ],
          ),
        );

      case 'acc_debts':
        return ctrl.debts.isEmpty
            ? const Center(child: Text('Belum ada data hutang / piutang.'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Jenis')),
                    DataColumn(label: Text('Referensi')),
                    DataColumn(label: Text('Pihak')),
                    DataColumn(label: Text('Sisa')),
                    DataColumn(label: Text('Umur (Hari)')),
                    DataColumn(label: Text('Status')),
                  ],
                  rows: ctrl.debts.map((d) {
                    final age = DateTime.now().difference(d.createdAt).inDays;
                    return DataRow(cells: [
                      DataCell(Text(d.type)),
                      DataCell(Text(d.referenceNumber)),
                      DataCell(Text(d.partyName)),
                      DataCell(Text(formatIdr(d.remaining))),
                      DataCell(Text('$age hari')),
                      DataCell(Text(d.status)),
                    ]);
                  }).toList(),
                ),
              );

      case 'acc_expenses':
        final expenses = ctrl.cashEntries
            .where((e) =>
                e.type == 'Keluar' &&
                e.category != 'Pembelian Barang' &&
                e.category != 'Pembayaran Hutang')
            .toList();
        return expenses.isEmpty
            ? const Center(child: Text('Belum ada biaya operasional tercatat.'))
            : SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Kategori Biaya')),
                    DataColumn(label: Text('Nominal')),
                    DataColumn(label: Text('Keterangan')),
                    DataColumn(label: Text('User')),
                  ],
                  rows: expenses
                      .map((e) => DataRow(cells: [
                            DataCell(Text(e.category)),
                            DataCell(Text(formatIdr(e.amount))),
                            DataCell(Text(e.description)),
                            DataCell(Text(e.username)),
                          ]))
                      .toList(),
                ),
              );

      default:
        // acc_reports: Neraca, Laba Rugi, Arus Kas, Perubahan Modal
        final totalAssets = ctrl.accounts
            .where((a) => a.type == 'Aset')
            .fold<int>(0, (s, a) => s + (balances[a.code] ?? 0));
        final totalLiab = ctrl.accounts
            .where((a) => a.type == 'Kewajiban')
            .fold<int>(0, (s, a) => s + (balances[a.code] ?? 0));
        final totalEq = ctrl.accounts
            .where((a) => a.type == 'Modal')
            .fold<int>(0, (s, a) => s + (balances[a.code] ?? 0));
        final rev = balances['401'] ?? 0;
        final cogs = balances['501'] ?? 0;
        final exp = ctrl.accounts
            .where((a) => a.type == 'Beban')
            .fold<int>(0, (s, a) => s + (balances[a.code] ?? 0));
        final netIncome = rev - cogs - exp;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ringkasan Laba Rugi',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Pendapatan Penjualan: ${formatIdr(rev)}'),
              Text('Harga Pokok Penjualan (HPP): ${formatIdr(cogs)}'),
              Text('Beban Operasional: ${formatIdr(exp)}'),
              Text('Laba / Rugi Bersih: ${formatIdr(netIncome)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, color: AppTheme.secondary)),
              const Divider(height: 32),
              const Text('Ringkasan Neraca & Perubahan Modal',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Total Aset: ${formatIdr(totalAssets)}'),
              Text('Total Kewajiban: ${formatIdr(totalLiab)}'),
              Text('Modal Awal + Tambahan: ${formatIdr(totalEq)}'),
              Text('Modal Akhir (Termasuk Laba): ${formatIdr(totalEq + netIncome)}'),
              const Divider(height: 32),
              const Text('Ringkasan Arus Kas',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Kas Masuk: ${formatIdr(ctrl.totalCashIn)}'),
              Text('Kas Keluar: ${formatIdr(ctrl.totalCashOut)}'),
              Text('Arus Kas Bersih: ${formatIdr(ctrl.netCashBalance)}'),
            ],
          ),
        );
    }
  }

  void _openAccountForm(RestaurantController ctrl, AccountCoa? existing) {
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final openCtrl =
        TextEditingController(text: '${existing?.openingBalance ?? 0}');
    String type = existing?.type ?? 'Aset';

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Akuntansi', 'Daftar Akun', 'Form Akun'],
          title: existing == null ? 'Tambah Akun COA' : 'Edit Akun COA',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            if (codeCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty) {
              return;
            }
            await ctrl.saveAccount(AccountCoa(
              id: existing?.id ??
                  'acc_${DateTime.now().microsecondsSinceEpoch}',
              code: codeCtrl.text.trim(),
              name: nameCtrl.text.trim(),
              type: type,
              openingBalance: int.tryParse(openCtrl.text) ?? 0,
            ));
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                TextField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(labelText: 'Kode Akun')),
                const SizedBox(height: 16),
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Akun')),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Jenis Akun'),
                  items: const [
                    'Aset',
                    'Kewajiban',
                    'Modal',
                    'Pendapatan',
                    'HPP',
                    'Beban',
                  ]
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => type = v);
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                    controller: openCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Saldo Awal (Rp)')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openJournalForm(RestaurantController ctrl) {
    if (ctrl.accounts.length < 2) return;
    AccountCoa debitAcc = ctrl.accounts.first;
    AccountCoa creditAcc = ctrl.accounts[1];
    final amtCtrl = TextEditingController(text: '100000');
    final descCtrl = TextEditingController();

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Akuntansi', 'Jurnal Umum', 'Input Jurnal'],
          title: 'Input Jurnal Umum (Double-Entry)',
          subtitle: 'Total Debit dan Kredit otomatis tervalidasi seimbang.',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            final amt = int.tryParse(amtCtrl.text) ?? 0;
            if (amt <= 0) return;
            final now = DateTime.now();
            await ctrl.postManualJournal(JournalEntry(
              id: 'jrn_${now.microsecondsSinceEpoch}',
              journalNumber: 'JRN-${now.millisecondsSinceEpoch % 100000}',
              date: now,
              description: descCtrl.text.trim().isEmpty
                  ? 'Jurnal Manual'
                  : descCtrl.text.trim(),
              reference: 'MANUAL-${now.millisecondsSinceEpoch % 10000}',
              lines: [
                JournalLine(
                    accountCode: debitAcc.code,
                    accountName: debitAcc.name,
                    debit: amt),
                JournalLine(
                    accountCode: creditAcc.code,
                    accountName: creditAcc.name,
                    credit: amt),
              ],
              username: ctrl.currentUsername,
            ));
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: debitAcc.code,
                  decoration: const InputDecoration(labelText: 'Akun Debit'),
                  items: ctrl.accounts
                      .map((a) => DropdownMenuItem(
                          value: a.code, child: Text('${a.code} - ${a.name}')))
                      .toList(),
                  onChanged: (c) {
                    if (c != null) {
                      setLocal(() => debitAcc =
                          ctrl.accounts.firstWhere((a) => a.code == c));
                    }
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: creditAcc.code,
                  decoration: const InputDecoration(labelText: 'Akun Kredit'),
                  items: ctrl.accounts
                      .map((a) => DropdownMenuItem(
                          value: a.code, child: Text('${a.code} - ${a.name}')))
                      .toList(),
                  onChanged: (c) {
                    if (c != null) {
                      setLocal(() => creditAcc =
                          ctrl.accounts.firstWhere((a) => a.code == c));
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Nominal (Rp)')),
                const SizedBox(height: 16),
                TextField(
                    controller: descCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Keterangan Jurnal')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openCashBankForm(RestaurantController ctrl) {
    String type = 'Masuk';
    final amtCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Akuntansi', 'Kas & Bank', 'Mutasi Kas'],
          title: 'Catat Kas / Transfer Rekening',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            final amt = int.tryParse(amtCtrl.text) ?? 0;
            if (amt <= 0) return;
            await ctrl.addManualCashEntry(
              type: type,
              category: type == 'Transfer' ? 'Transfer Kas ke Bank' : 'Kas $type',
              amount: amt,
              description: descCtrl.text.trim(),
            );
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Masuk', label: Text('Kas Masuk')),
                    ButtonSegment(value: 'Keluar', label: Text('Kas Keluar')),
                    ButtonSegment(
                        value: 'Transfer', label: Text('Transfer Kas→Bank')),
                  ],
                  selected: {type},
                  onSelectionChanged: (v) => setLocal(() => type = v.first),
                ),
                const SizedBox(height: 16),
                TextField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Nominal (Rp)')),
                const SizedBox(height: 16),
                TextField(
                    controller: descCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Keterangan')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openExpenseForm(RestaurantController ctrl) {
    String category = 'Biaya Listrik';
    final amtCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    ctrl.openFullScreenPage(
      StatefulBuilder(
        builder: (context, setLocal) => FullScreenPageScaffold(
          breadcrumbs: const ['Akuntansi', 'Biaya Operasional', 'Catat Biaya'],
          title: 'Catat Biaya Operasional',
          onBack: ctrl.closeFullScreenPage,
          onSave: () async {
            final amt = int.tryParse(amtCtrl.text) ?? 0;
            if (amt <= 0) return;
            await ctrl.addManualCashEntry(
              type: 'Keluar',
              category: category,
              amount: amt,
              description: descCtrl.text.trim().isEmpty
                  ? category
                  : descCtrl.text.trim(),
            );
            ctrl.closeFullScreenPage();
          },
          body: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration:
                      const InputDecoration(labelText: 'Kategori Biaya'),
                  items: const [
                    'Biaya Listrik',
                    'Biaya Air',
                    'Biaya Internet',
                    'Biaya Transportasi',
                    'Biaya Gaji',
                    'Biaya Operasional Lainnya',
                  ]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => category = v);
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                    controller: amtCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Nominal (Rp)')),
                const SizedBox(height: 16),
                TextField(
                    controller: descCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Keterangan')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

