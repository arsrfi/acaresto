import 'package:material_ui/material_ui.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/acaresto_logo.dart';
import 'database_onboarding_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameCtrl =
      TextEditingController(text: 'admin');
  final TextEditingController _passwordCtrl =
      TextEditingController(text: 'admin');
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      final ok = await widget.controller.login(
        dbName: widget.controller.activeDatabase,
        username: _usernameCtrl.text,
        password: _passwordCtrl.text,
      );
      if (mounted && !ok) {
        setState(() {
          _errorText = 'Username atau password salah untuk database ini.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorText = 'Gagal membuka database: $e';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctrl = widget.controller;
    final profile = ctrl.companyProfile;

    return Scaffold(
      body: Stack(
        children: [
          // Theme switcher top-right
          Positioned(
            top: 20,
            right: 20,
            child: OutlinedButton.icon(
              onPressed: ctrl.toggleTheme,
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: Icon(
                ctrl.isDarkMode
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
                size: 18,
              ),
              label: Text(ctrl.isDarkMode ? 'Light' : 'Dark'),
            ),
          ),

          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) {
                  return Opacity(
                    opacity: t,
                    child: Transform.translate(
                      offset: Offset(0, 18 * (1 - t)),
                      child: child,
                    ),
                  );
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color:
                          isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Acaresto Brand Logo & Selected Database Preview
                        const Center(child: AcarestoLogo(height: 52)),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark ? AppTheme.darkCard : AppTheme.lightBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: theme.dividerColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                profile.tagline,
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
                        const SizedBox(height: 22),

                        // Database Selector
                        DropdownButtonFormField<String>(
                          initialValue: ctrl.activeDatabase,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Pilih Database (.db)',
                          ),
                          items: ctrl.availableDatabases.map((db) {
                            return DropdownMenuItem(
                              value: db,
                              child: Text(db),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              ctrl.selectDatabaseForLogin(val);
                              setState(() => _errorText = null);
                            }
                          },
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () async {
                              await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DatabaseOnboardingScreen(
                                    controller: ctrl,
                                  ),
                                ),
                              );
                            },
                            child: const Text('+ Buat Database Baru'),
                          ),
                        ),
                        const SizedBox(height: 12),

                        TextField(
                          controller: _usernameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Username',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _passwordCtrl,
                          obscureText: _obscurePassword,
                          onSubmitted: (_) => _handleLogin(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                size: 20,
                              ),
                            ),
                          ),
                        ),

                        if (_errorText != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _errorText!,
                            style: const TextStyle(
                              color: AppTheme.danger,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],

                        const SizedBox(height: 22),
                        FilledButton(
                          onPressed: _submitting ? null : _handleLogin,
                          style: FilledButton.styleFrom(
                            backgroundColor: profile.brandColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _submitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Masuk ke Aplikasi',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Default akun baru: admin / admin',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

