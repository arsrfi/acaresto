import 'package:material_ui/material_ui.dart';
import '../models/company_profile.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';

class DatabaseOnboardingScreen extends StatefulWidget {
  const DatabaseOnboardingScreen({
    super.key,
    required this.controller,
  });

  final RestaurantController controller;

  @override
  State<DatabaseOnboardingScreen> createState() =>
      _DatabaseOnboardingScreenState();
}

class _DatabaseOnboardingScreenState extends State<DatabaseOnboardingScreen> {
  int _step = 0;
  bool _isSaving = false;

  late final TextEditingController _dbNameCtrl;
  final TextEditingController _companyNameCtrl = TextEditingController();
  final TextEditingController _taglineCtrl =
      TextEditingController(text: 'Modern Culinary & Bistro');
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();

  int _logoIndex = 0;
  Color _brandColor = CompanyProfile.brandColors.first;

  @override
  void initState() {
    super.initState();
    final nextNumber = widget.controller.availableDatabases.length + 1;
    _dbNameCtrl = TextEditingController(text: 'database$nextNumber');
  }

  @override
  void dispose() {
    _dbNameCtrl.dispose();
    _companyNameCtrl.dispose();
    _taglineCtrl.dispose();
    _addressCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  bool _validateCurrentStep() {
    switch (_step) {
      case 0:
        if (_dbNameCtrl.text.trim().isEmpty ||
            _companyNameCtrl.text.trim().isEmpty) {
          _showError('Nama database dan nama usaha wajib diisi.');
          return false;
        }
        return true;
      case 1:
        if (_addressCtrl.text.trim().isEmpty) {
          _showError('Alamat usaha wajib diisi.');
          return false;
        }
        return true;
      case 2:
        if (_emailCtrl.text.trim().isEmpty) {
          _showError('Email usaha wajib diisi.');
          return false;
        }
        return true;
      default:
        return true;
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _finishSetup() async {
    setState(() => _isSaving = true);
    final profile = CompanyProfile(
      name: _companyNameCtrl.text.trim(),
      tagline: _taglineCtrl.text.trim().isEmpty
          ? 'Restoran & Kuliner'
          : _taglineCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      phone: _phoneCtrl.text.trim().isEmpty
          ? '-'
          : _phoneCtrl.text.trim(),
      logoIndex: _logoIndex,
      brandColorValue: _brandColor.toARGB32(),
    );

    await widget.controller.createNewDatabase(
      dbName: _dbNameCtrl.text.trim(),
      profile: profile,
    );

    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final progress = (_step + 1) / 4;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Buat Database Baru',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: theme.dividerColor),
              ),
              child: _isSaving
                  ? _buildSavingState(theme)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Animated Progress Bar
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Langkah ${_step + 1} dari 4',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: _brandColor,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Default login: admin / admin',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: progress),
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                            builder: (context, val, _) =>
                                LinearProgressIndicator(
                              value: val,
                              minHeight: 7,
                              color: _brandColor,
                              backgroundColor:
                                  _brandColor.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Animated Step Content
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 320),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            final slide = Tween<Offset>(
                              begin: const Offset(0.08, 0),
                              end: Offset.zero,
                            ).animate(animation);
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: slide,
                                child: child,
                              ),
                            );
                          },
                          child: KeyedSubtree(
                            key: ValueKey(_step),
                            child: _buildStepBody(theme, isDark),
                          ),
                        ),

                        const SizedBox(height: 28),

                        // Navigation Buttons
                        Row(
                          children: [
                            if (_step > 0)
                              OutlinedButton(
                                onPressed: () => setState(() => _step--),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 15,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text('Kembali'),
                              ),
                            const Spacer(),
                            FilledButton(
                              onPressed: () {
                                if (!_validateCurrentStep()) return;
                                if (_step < 3) {
                                  setState(() => _step++);
                                } else {
                                  _finishSetup();
                                }
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: _brandColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 26,
                                  vertical: 15,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                _step < 3
                                    ? 'Lanjutkan'
                                    : 'Simpan & Buat Database',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSavingState(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: _brandColor),
            const SizedBox(height: 20),
            Text(
              'Menyiapkan Database & Profil Usaha...',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Akun default admin / admin sedang dibuat',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepBody(ThemeData theme, bool isDark) {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Identitas Usaha & Database',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Setiap file .db menyimpan data menu, transaksi, dan akun tersendiri.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _dbNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama File Database',
                hintText: 'Contoh: database2 atau cabang_bandung',
                suffixText: '.db',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _companyNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Usaha / Perusahaan',
                hintText: 'Contoh: Warung Nusantara',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _taglineCtrl,
              decoration: const InputDecoration(
                labelText: 'Tagline Usaha (Opsional)',
                hintText: 'Contoh: Authentic Indonesian Dining',
              ),
            ),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Alamat Lokasi Usaha',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Alamat ini akan ditampilkan pada profil usaha dan struk pelanggan.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _addressCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Alamat Lengkap',
                hintText: 'Contoh: Jl. Asia Afrika No. 12, Bandung',
                alignLabelWithHint: true,
              ),
            ),
          ],
        );

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kontak Perusahaan',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Masukkan email resmi dan nomor telepon restoran Anda.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Perusahaan',
                hintText: 'Contoh: info@warungnusantara.id',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Nomor Telepon / WhatsApp',
                hintText: 'Contoh: 0812-9988-7766',
              ),
            ),
          ],
        );

      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Logo & Warna Brand',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pilih ikon logo dan warna utama untuk identitas restoran Anda.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 20),
            // Live Preview Card
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : AppTheme.lightBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _brandColor.withValues(alpha: 0.5),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: _brandColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      CompanyProfile.logoIcons[_logoIndex],
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _companyNameCtrl.text.trim().isEmpty
                              ? 'Nama Usaha'
                              : _companyNameCtrl.text.trim(),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${_emailCtrl.text.trim()} • ${_addressCtrl.text.trim()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Pilih Logo',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children:
                  List.generate(CompanyProfile.logoIcons.length, (index) {
                final selected = _logoIndex == index;
                return InkWell(
                  onTap: () => setState(() => _logoIndex = index),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: selected
                          ? _brandColor.withValues(alpha: 0.18)
                          : (isDark ? AppTheme.darkCard : AppTheme.lightBg),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? _brandColor : theme.dividerColor,
                        width: selected ? 1.8 : 1,
                      ),
                    ),
                    child: Icon(
                      CompanyProfile.logoIcons[index],
                      color: selected ? _brandColor : null,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 18),
            Text(
              'Pilih Warna Brand',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              children: CompanyProfile.brandColors.map((color) {
                final selected =
                    _brandColor.toARGB32() == color.toARGB32();
                return InkWell(
                  onTap: () => setState(() => _brandColor = color),
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(
                              color: isDark ? Colors.white : Colors.black87,
                              width: 2.5,
                            )
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
          ],
        );
    }
  }
}

