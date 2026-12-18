import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import 'database_onboarding_screen.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late TextEditingController _nameCtrl;
  late TextEditingController _taglineCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;
  List<File> _backups = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    final prof = widget.controller.companyProfile;
    _nameCtrl = TextEditingController(text: prof.name);
    _taglineCtrl = TextEditingController(text: prof.tagline);
    _addressCtrl = TextEditingController(text: prof.address);
    _emailCtrl = TextEditingController(text: prof.email);
    _phoneCtrl = TextEditingController(text: prof.phone);
    _refreshBackups();
  }

  Future<void> _refreshBackups() async {
    final files = await widget.controller.listBackups();
    if (mounted) setState(() => _backups = files);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameCtrl.dispose();
    _taglineCtrl.dispose();
    _addressCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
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
            'Pengaturan, Hak Akses & Audit Log',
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
              Tab(text: 'Toko, Backup & Tema'),
              Tab(text: 'Pengguna & Hak Akses'),
              Tab(text: 'Audit Log'),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildStoreBackupTab(context, theme, isDark, ctrl),
                _buildUsersTab(context, theme, isDark, ctrl),
                _buildAuditTab(theme, isDark, ctrl),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreBackupTab(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _card(
              theme,
              isDark,
              'Tampilan',
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mode Gelap (Dark Mode)'),
                subtitle: const Text('Utamakan Dark Mode untuk kenyamanan kasir'),
                value: ctrl.isDarkMode,
                onChanged: (_) => ctrl.toggleTheme(),
              ),
            ),
            const SizedBox(height: 16),
            _card(
              theme,
              isDark,
              'Profil Toko (${ctrl.activeDatabase})',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                      controller: _nameCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Nama Usaha')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: _taglineCtrl,
                      decoration: const InputDecoration(labelText: 'Tagline')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: _addressCtrl,
                      decoration: const InputDecoration(labelText: 'Alamat')),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                            controller: _emailCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Email')),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                            controller: _phoneCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Telepon')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () async {
                      await ctrl.updateCompanyProfile(
                        ctrl.companyProfile.copyWith(
                          name: _nameCtrl.text.trim(),
                          tagline: _taglineCtrl.text.trim(),
                          address: _addressCtrl.text.trim(),
                          email: _emailCtrl.text.trim(),
                          phone: _phoneCtrl.text.trim(),
                        ),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Profil toko berhasil disimpan')),
                        );
                      }
                    },
                    child: const Text('Simpan Profil Toko'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _card(
              theme,
              isDark,
              'Database, Backup & Restore',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton(
                        onPressed: () async {
                          final path = await ctrl.backupActiveDatabase();
                          await _refreshBackups();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      'Backup dibuat: ${p.basename(path)}')),
                            );
                          }
                        },
                        child: const Text('Backup Database Sekarang'),
                      ),
                      OutlinedButton(
                        onPressed: () async {
                          final created = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DatabaseOnboardingScreen(controller: ctrl),
                            ),
                          );
                          if (created == true && context.mounted) {
                            ctrl.logout();
                          }
                        },
                        child: const Text('+ Buat Database Baru'),
                      ),
                      FilledButton.tonal(
                        onPressed: ctrl.logout,
                        child: const Text('Keluar / Ganti Database'),
                      ),
                    ],
                  ),
                  if (_backups.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text('Daftar File Backup (Klik Restore):',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    ..._backups.take(5).map((f) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(p.basename(f.path)),
                          trailing: TextButton(
                            onPressed: () async {
                              await ctrl.restoreBackup(f.path);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content:
                                          Text('Database berhasil di-restore')),
                                );
                              }
                            },
                            child: const Text('Restore'),
                          ),
                        )),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab(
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
            onPressed: ctrl.permissions.canManageUsers
                ? () => _showUserDialog(context, null)
                : null,
            child: const Text('+ Tambah Pengguna'),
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
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Username')),
                  DataColumn(label: Text('Nama Lengkap')),
                  DataColumn(label: Text('Role')),
                  DataColumn(label: Text('Void')),
                  DataColumn(label: Text('Stok Negatif')),
                  DataColumn(label: Text('Aksi')),
                ],
                rows: ctrl.users.map((u) {
                  return DataRow(cells: [
                    DataCell(Text(u.username,
                        style: const TextStyle(fontWeight: FontWeight.w700))),
                    DataCell(Text(u.fullName)),
                    DataCell(Text(u.role)),
                    DataCell(Text(u.permissions.canVoid ? 'Ya' : 'Tidak')),
                    DataCell(
                        Text(u.permissions.allowNegativeStock ? 'Ya' : 'Tidak')),
                    DataCell(
                      TextButton(
                        onPressed: ctrl.permissions.canManageUsers
                            ? () => _showUserDialog(context, u)
                            : null,
                        child: const Text('Edit'),
                      ),
                    ),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAuditTab(
      ThemeData theme, bool isDark, RestaurantController ctrl) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: ctrl.auditLogs.isEmpty
          ? const Center(child: Text('Belum ada aktivitas tercatat.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: ctrl.auditLogs.length,
              separatorBuilder: (_, _) => const Divider(height: 16),
              itemBuilder: (context, idx) {
                final log = ctrl.auditLogs[idx];
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${log.action} • ${log.username}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          Text(log.details, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    Text(
                      '${log.createdAt.hour.toString().padLeft(2, '0')}:${log.createdAt.minute.toString().padLeft(2, '0')}',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _card(ThemeData theme, bool isDark, String title, Widget child) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Future<void> _showUserDialog(BuildContext context, AppUser? existing) async {
    final userCtrl = TextEditingController(text: existing?.username ?? '');
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final passCtrl = TextEditingController();
    String role = existing?.role ?? 'Kasir';
    bool canVoid = existing?.permissions.canVoid ?? false;
    bool canProducts = existing?.permissions.canManageProducts ?? false;
    bool canPurchase = existing?.permissions.canPurchase ?? false;
    bool canFinance = existing?.permissions.canFinance ?? false;
    bool canUsers = existing?.permissions.canManageUsers ?? false;
    bool allowNeg = existing?.permissions.allowNegativeStock ?? false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Pengguna' : 'Edit Pengguna'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                      controller: userCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Username')),
                  const SizedBox(height: 10),
                  TextField(
                      controller: nameCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Nama Lengkap')),
                  const SizedBox(height: 10),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: existing == null
                          ? 'Password'
                          : 'Password Baru (Kosongkan jika tetap)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: role,
                    decoration: const InputDecoration(labelText: 'Role'),
                    items: const ['Admin', 'Supervisor', 'Kasir', 'Gudang']
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => role = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    dense: true,
                    title: const Text('Boleh Batalkan Transaksi (Void)'),
                    value: canVoid,
                    onChanged: (v) => setState(() => canVoid = v ?? false),
                  ),
                  CheckboxListTile(
                    dense: true,
                    title: const Text('Kelola Produk & Stok'),
                    value: canProducts,
                    onChanged: (v) => setState(() => canProducts = v ?? false),
                  ),
                  CheckboxListTile(
                    dense: true,
                    title: const Text('Pembelian & Retur'),
                    value: canPurchase,
                    onChanged: (v) => setState(() => canPurchase = v ?? false),
                  ),
                  CheckboxListTile(
                    dense: true,
                    title: const Text('Keuangan & Kas'),
                    value: canFinance,
                    onChanged: (v) => setState(() => canFinance = v ?? false),
                  ),
                  CheckboxListTile(
                    dense: true,
                    title: const Text('Kelola Pengguna'),
                    value: canUsers,
                    onChanged: (v) => setState(() => canUsers = v ?? false),
                  ),
                  CheckboxListTile(
                    dense: true,
                    title: const Text('Izinkan Stok Negatif'),
                    value: allowNeg,
                    onChanged: (v) => setState(() => allowNeg = v ?? false),
                  ),
                ],
              ),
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

    if (ok == true && userCtrl.text.trim().isNotEmpty) {
      await widget.controller.saveUser(
        AppUser(
          id: existing?.id ?? 'u_${DateTime.now().microsecondsSinceEpoch}',
          username: userCtrl.text.trim(),
          fullName: nameCtrl.text.trim(),
          role: role,
          permissions: UserPermissions(
            canPos: true,
            canVoid: canVoid || role == 'Admin',
            canManageProducts: canProducts || role == 'Admin',
            canManageStock: canProducts || role == 'Admin',
            canPurchase: canPurchase || role == 'Admin',
            canFinance: canFinance || role == 'Admin',
            canReports: true,
            canManageUsers: canUsers || role == 'Admin',
            allowNegativeStock: allowNeg,
          ),
        ),
        password: passCtrl.text.trim().isEmpty ? null : passCtrl.text.trim(),
      );
    }

    userCtrl.dispose();
    nameCtrl.dispose();
    passCtrl.dispose();
  }
}
