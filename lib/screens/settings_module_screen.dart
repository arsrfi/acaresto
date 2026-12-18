import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../models/store_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import 'database_onboarding_screen.dart';

class SettingsModuleScreen extends StatefulWidget {
  const SettingsModuleScreen({
    super.key,
    required this.controller,
    required this.sectionKey,
  });

  final RestaurantController controller;
  final String sectionKey;

  @override
  State<SettingsModuleScreen> createState() => _SettingsModuleScreenState();
}

class _SettingsModuleScreenState extends State<SettingsModuleScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _taglineCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;

  late TextEditingController _invPrefixCtrl;
  late TextEditingController _poPrefixCtrl;
  late TextEditingController _taxCtrl;
  late TextEditingController _accYearCtrl;
  late String _paperSize;
  late String _valuationMethod;
  late bool _autoJournal;
  late bool _compactMode;

  String? _integrityStatus;
  List<File> _backups = [];

  @override
  void initState() {
    super.initState();
    final prof = widget.controller.companyProfile;
    final st = widget.controller.storeSettings;
    _nameCtrl = TextEditingController(text: prof.name);
    _taglineCtrl = TextEditingController(text: prof.tagline);
    _addressCtrl = TextEditingController(text: prof.address);
    _emailCtrl = TextEditingController(text: prof.email);
    _phoneCtrl = TextEditingController(text: prof.phone);

    _invPrefixCtrl = TextEditingController(text: st.invoicePrefix);
    _poPrefixCtrl = TextEditingController(text: st.purchasePrefix);
    _taxCtrl = TextEditingController(text: '${st.defaultTaxPct}');
    _accYearCtrl = TextEditingController(text: st.accountingYear);
    _paperSize = st.paperSize;
    _valuationMethod = st.valuationMethod;
    _autoJournal = st.autoJournal;
    _compactMode = st.compactMode;
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    final files = await widget.controller.listBackups();
    if (mounted) setState(() => _backups = files);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _taglineCtrl.dispose();
    _addressCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _invPrefixCtrl.dispose();
    _poPrefixCtrl.dispose();
    _taxCtrl.dispose();
    _accYearCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctrl = widget.controller;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 840),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _title(),
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.dividerColor),
              ),
              child: _buildBody(context, ctrl),
            ),
          ],
        ),
      ),
    );
  }

  String _title() {
    switch (widget.sectionKey) {
      case 'set_company':
        return 'Pengaturan › Perusahaan';
      case 'set_database':
        return 'Pengaturan › Database & Integritas';
      case 'set_users':
        return 'Pengaturan › Pengguna & Hak Akses';
      case 'set_sales':
        return 'Pengaturan › Penjualan';
      case 'set_purchase':
        return 'Pengaturan › Pembelian';
      case 'set_inventory':
        return 'Pengaturan › Persediaan';
      case 'set_accounting':
        return 'Pengaturan › Akuntansi';
      case 'set_appearance':
        return 'Pengaturan › Tampilan';
      default:
        return 'Pengaturan › Backup & Restore';
    }
  }

  Widget _buildBody(BuildContext context, RestaurantController ctrl) {
    switch (widget.sectionKey) {
      case 'set_company':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
                controller: _nameCtrl,
                decoration:
                    const InputDecoration(labelText: 'Nama Perusahaan')),
            const SizedBox(height: 14),
            TextField(
                controller: _taglineCtrl,
                decoration: const InputDecoration(labelText: 'Tagline')),
            const SizedBox(height: 14),
            TextField(
                controller: _addressCtrl,
                decoration: const InputDecoration(labelText: 'Alamat')),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                    child: TextField(
                        controller: _emailCtrl,
                        decoration: const InputDecoration(labelText: 'Email'))),
                const SizedBox(width: 14),
                Expanded(
                    child: TextField(
                        controller: _phoneCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Telepon'))),
              ],
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () async {
                await ctrl.updateCompanyProfile(ctrl.companyProfile.copyWith(
                  name: _nameCtrl.text.trim(),
                  tagline: _taglineCtrl.text.trim(),
                  address: _addressCtrl.text.trim(),
                  email: _emailCtrl.text.trim(),
                  phone: _phoneCtrl.text.trim(),
                ));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profil perusahaan disimpan')),
                  );
                }
              },
              child: const Text('Simpan Pengaturan Perusahaan'),
            ),
          ],
        );

      case 'set_database':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Database Aktif: ${ctrl.activeDatabase}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Lokasi File: ${ctrl.activeDatabasePath}'),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                FilledButton(
                  onPressed: () async {
                    final res = await ctrl.checkDatabaseIntegrity();
                    setState(() => _integrityStatus = res);
                  },
                  child: const Text('Database Integrity Check'),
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
                    if (created == true && context.mounted) ctrl.logout();
                  },
                  child: const Text('+ Buat Database Baru'),
                ),
                OutlinedButton(
                  onPressed: ctrl.logout,
                  child: const Text('Ganti Database'),
                ),
              ],
            ),
            if (_integrityStatus != null) ...[
              const SizedBox(height: 14),
              Text('Hasil Integrity Check: $_integrityStatus',
                  style: const TextStyle(
                      color: AppTheme.secondary, fontWeight: FontWeight.w700)),
            ],
          ],
        );

      case 'set_users':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pengguna Aktif: ${ctrl.currentUsername} (${ctrl.currentUser?.role ?? 'Admin'})'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => ctrl.selectMenu('master_users'),
              child: const Text('Buka Manajemen Pengguna & Hak Akses'),
            ),
          ],
        );

      case 'set_sales':
      case 'set_purchase':
      case 'set_inventory':
      case 'set_accounting':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
                controller: _invPrefixCtrl,
                decoration:
                    const InputDecoration(labelText: 'Format Awalan Faktur Penjualan')),
            const SizedBox(height: 14),
            TextField(
                controller: _poPrefixCtrl,
                decoration:
                    const InputDecoration(labelText: 'Format Awalan Pembelian')),
            const SizedBox(height: 14),
            TextField(
                controller: _taxCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Pajak Default (%)')),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _paperSize,
              decoration:
                  const InputDecoration(labelText: 'Ukuran Kertas Struk'),
              items: const ['58mm', '80mm', 'A4']
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _paperSize = v);
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _valuationMethod,
              decoration: const InputDecoration(
                  labelText: 'Metode Penilaian Persediaan'),
              items: const ['Average', 'FIFO']
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _valuationMethod = v);
              },
            ),
            const SizedBox(height: 14),
            TextField(
                controller: _accYearCtrl,
                decoration: const InputDecoration(labelText: 'Tahun Buku')),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Jurnal Otomatis Double-Entry'),
              value: _autoJournal,
              onChanged: (v) => setState(() => _autoJournal = v),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                await ctrl.saveStoreSettings(StoreSettings(
                  invoicePrefix: _invPrefixCtrl.text.trim(),
                  purchasePrefix: _poPrefixCtrl.text.trim(),
                  defaultTaxPct: double.tryParse(_taxCtrl.text) ?? 10.0,
                  paperSize: _paperSize,
                  valuationMethod: _valuationMethod,
                  autoJournal: _autoJournal,
                  accountingYear: _accYearCtrl.text.trim(),
                  compactMode: _compactMode,
                ));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Pengaturan operasional disimpan')),
                  );
                }
              },
              child: const Text('Simpan Pengaturan'),
            ),
          ],
        );

      case 'set_appearance':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Dark Mode (Utama)'),
              subtitle: const Text('Aktifkan tema gelap profesional'),
              value: ctrl.isDarkMode,
              onChanged: (_) => ctrl.toggleTheme(),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Compact Mode'),
              value: _compactMode,
              onChanged: (v) => setState(() => _compactMode = v),
            ),
          ],
        );

      default:
        // set_backup
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FilledButton(
              onPressed: () async {
                final path = await ctrl.backupActiveDatabase();
                await _loadBackups();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Backup tersimpan: ${p.basename(path)}')),
                  );
                }
              },
              child: const Text('Backup Database Sekarang'),
            ),
            const SizedBox(height: 16),
            const Text('Riwayat Backup (Klik Restore):',
                style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (_backups.isEmpty)
              const Text('Belum ada file backup.')
            else
              ..._backups.map((f) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(p.basename(f.path)),
                    trailing: TextButton(
                      onPressed: () async {
                        await ctrl.restoreBackup(f.path);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Database berhasil di-restore')),
                          );
                        }
                      },
                      child: const Text('Restore'),
                    ),
                  )),
          ],
        );
    }
  }
}

