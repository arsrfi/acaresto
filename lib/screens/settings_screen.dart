import 'package:material_ui/material_ui.dart';
import '../models/company_profile.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import 'database_onboarding_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _taglineCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;

  late TextEditingController _usernameCtrl;
  final TextEditingController _passwordCtrl = TextEditingController();

  late int _logoIndex;
  late int _brandColorValue;

  @override
  void initState() {
    super.initState();
    final p = widget.controller.companyProfile;
    _nameCtrl = TextEditingController(text: p.name);
    _taglineCtrl = TextEditingController(text: p.tagline);
    _addressCtrl = TextEditingController(text: p.address);
    _emailCtrl = TextEditingController(text: p.email);
    _phoneCtrl = TextEditingController(text: p.phone);
    _usernameCtrl =
        TextEditingController(text: widget.controller.currentUsername);
    _logoIndex = p.logoIndex;
    _brandColorValue = p.brandColorValue;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _taglineCtrl.dispose();
    _addressCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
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
        constraints: const BoxConstraints(maxWidth: 820),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pengaturan',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Database aktif: ${ctrl.activeDatabase}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 24),

            // Tampilan Dark / Light
            _sectionCard(
              theme: theme,
              isDark: isDark,
              title: 'Tampilan Aplikasi',
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Mode Gelap (Dark Mode)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  ctrl.isDarkMode
                      ? 'Tema gelap aktif — nyaman untuk ruangan redup'
                      : 'Tema terang aktif — bersih & cerah',
                ),
                value: ctrl.isDarkMode,
                onChanged: (_) => ctrl.toggleTheme(),
              ),
            ),
            const SizedBox(height: 18),

            // Profil Perusahaan
            _sectionCard(
              theme: theme,
              isDark: isDark,
              title: 'Profil Perusahaan (${ctrl.activeDatabase})',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nama Usaha'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _taglineCtrl,
                    decoration: const InputDecoration(labelText: 'Tagline'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _addressCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Alamat'),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _emailCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Email'),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: TextField(
                          controller: _phoneCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Telepon'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: List.generate(CompanyProfile.logoIcons.length, (i) {
                      final selected = _logoIndex == i;
                      final c = Color(_brandColorValue);
                      return InkWell(
                        onTap: () => setState(() => _logoIndex = i),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: selected ? c.withValues(alpha: 0.16) : null,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected ? c : theme.dividerColor,
                            ),
                          ),
                          child: Icon(
                            CompanyProfile.logoIcons[i],
                            color: selected ? c : null,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      await ctrl.updateCompanyProfile(
                        CompanyProfile(
                          name: _nameCtrl.text.trim(),
                          tagline: _taglineCtrl.text.trim(),
                          address: _addressCtrl.text.trim(),
                          email: _emailCtrl.text.trim(),
                          phone: _phoneCtrl.text.trim(),
                          logoIndex: _logoIndex,
                          brandColorValue: _brandColorValue,
                        ),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Profil perusahaan disimpan'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Simpan Profil'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Akun Login Database Ini
            _sectionCard(
              theme: theme,
              isDark: isDark,
              title: 'Akun Login (${ctrl.activeDatabase})',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _usernameCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Username Baru'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password Baru',
                      hintText: 'Masukkan password baru',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      if (_usernameCtrl.text.trim().isEmpty ||
                          _passwordCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Username dan password baru wajib diisi'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                        return;
                      }
                      await ctrl.updateCredentials(
                        newUsername: _usernameCtrl.text.trim(),
                        newPassword: _passwordCtrl.text,
                      );
                      _passwordCtrl.clear();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Username & password berhasil diperbarui',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.secondary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Perbarui Akun'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Manajemen Database
            _sectionCard(
              theme: theme,
              isDark: isDark,
              title: 'Manajemen Database',
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  OutlinedButton(
                    onPressed: () async {
                      final created = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DatabaseOnboardingScreen(
                            controller: ctrl,
                          ),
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({
    required ThemeData theme,
    required bool isDark,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

