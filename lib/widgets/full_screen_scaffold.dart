import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Standard full-screen form/detail scaffold following the Global UI/UX Rule.
class FullScreenPageScaffold extends StatelessWidget {
  const FullScreenPageScaffold({
    super.key,
    required this.breadcrumbs,
    required this.title,
    this.subtitle = '',
    required this.onBack,
    required this.body,
    this.onSave,
    this.onSaveAndNew,
    this.saveLabel = 'Simpan',
    this.showFooter = true,
    this.isSaving = false,
    this.extraActions = const [],
  });

  final List<String> breadcrumbs;
  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final Widget body;
  final VoidCallback? onSave;
  final VoidCallback? onSaveAndNew;
  final String saveLabel;
  final bool showFooter;
  final bool isSaving;
  final List<Widget> extraActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        // Header with Breadcrumb & Actions
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
            border: Border(bottom: BorderSide(color: theme.dividerColor)),
          ),
          child: Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    breadcrumbs.join('  ›  '),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: isSaving ? null : onBack,
                    child: const Text('Kembali'),
                  ),
                  ...extraActions,
                  if (onSaveAndNew != null)
                    OutlinedButton(
                      onPressed: isSaving ? null : onSaveAndNew,
                      child: const Text('Simpan & Tambah Baru'),
                    ),
                  if (onSave != null)
                    FilledButton(
                      onPressed: isSaving ? null : onSave,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(saveLabel),
                    ),
                ],
              ),
            ],
          ),
        ),

        // Full-Screen Content
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: body,
          ),
        ),

        // Footer
        if (showFooter && onSave != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
              border: Border(top: BorderSide(color: theme.dividerColor)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: isSaving ? null : onBack,
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: isSaving ? null : onSave,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                  ),
                  child: Text(saveLabel),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

