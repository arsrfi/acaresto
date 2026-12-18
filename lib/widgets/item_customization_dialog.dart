import 'package:material_ui/material_ui.dart';

import '../models/restaurant_models.dart';
import '../theme/app_theme.dart';

class ItemCustomizationResult {
  const ItemCustomizationResult({
    required this.quantity,
    required this.selectedAddOns,
    required this.spiceLevel,
    required this.notes,
  });

  final int quantity;
  final List<MenuAddOn> selectedAddOns;
  final String spiceLevel;
  final String notes;
}

Future<ItemCustomizationResult?> showItemCustomizationDialog(
  BuildContext context,
  MenuItem item,
) {
  return showDialog<ItemCustomizationResult>(
    context: context,
    builder: (context) => _ItemCustomizationDialog(item: item),
  );
}

class _ItemCustomizationDialog extends StatefulWidget {
  const _ItemCustomizationDialog({required this.item});

  final MenuItem item;

  @override
  State<_ItemCustomizationDialog> createState() =>
      _ItemCustomizationDialogState();
}

class _ItemCustomizationDialogState extends State<_ItemCustomizationDialog> {
  int _quantity = 1;
  String _spiceLevel = 'Normal';
  final Set<String> _selectedAddOnIds = {};
  final TextEditingController _notesController = TextEditingController();

  static const _spiceOptions = [
    'Tidak Pedas',
    'Normal',
    'Sedang',
    'Extra Pedas',
  ];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  int get _unitTotal {
    final addOnSum = widget.item.addOns
        .where((a) => _selectedAddOnIds.contains(a.id))
        .fold<int>(0, (sum, a) => sum + a.price);
    return widget.item.price + addOnSum;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final item = widget.item;
    final isDrinkOrDessert =
        item.category == MenuCategory.drinks ||
        item.category == MenuCategory.desserts;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                gradient: LinearGradient(
                  colors: [
                    item.accentColor.withValues(alpha: 0.25),
                    item.accentColor.withValues(alpha: 0.05),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(item.icon, color: item.accentColor, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${formatIdr(item.price)} • ${item.prepMinutes} menit',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),

            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.75,
                        ),
                        height: 1.45,
                      ),
                    ),
                    if (!isDrinkOrDessert) ...[
                      const SizedBox(height: 20),
                      Text(
                        'Tingkat Kepedasan',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _spiceOptions.map((level) {
                          final selected = _spiceLevel == level;
                          return ChoiceChip(
                            label: Text(level),
                            selected: selected,
                            selectedColor: AppTheme.primary.withValues(
                              alpha: 0.2,
                            ),
                            labelStyle: TextStyle(
                              fontWeight: selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: selected ? AppTheme.primary : null,
                            ),
                            onSelected: (_) =>
                                setState(() => _spiceLevel = level),
                          );
                        }).toList(),
                      ),
                    ],
                    if (item.addOns.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        'Tambahan / Kustomisasi',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...item.addOns.map((addOn) {
                        final checked = _selectedAddOnIds.contains(addOn.id);
                        return CheckboxListTile(
                          value: checked,
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          activeColor: AppTheme.primary,
                          title: Text(addOn.name),
                          secondary: Text(
                            addOn.price == 0
                                ? 'Gratis'
                                : '+${formatIdr(addOn.price)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                          onChanged: (val) {
                            setState(() {
                              if (val == true) {
                                _selectedAddOnIds.add(addOn.id);
                              } else {
                                _selectedAddOnIds.remove(addOn.id);
                              }
                            });
                          },
                        );
                      }),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Catatan Dapur',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'Contoh: Tanpa daun bawang, saus dipisah...',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: theme.dividerColor)),
              ),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: _quantity > 1
                              ? () => setState(() => _quantity--)
                              : null,
                          icon: const Icon(Icons.remove_rounded, size: 18),
                        ),
                        Text(
                          '$_quantity',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _quantity++),
                          icon: const Icon(Icons.add_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        final selected = item.addOns
                            .where((a) => _selectedAddOnIds.contains(a.id))
                            .toList();
                        Navigator.pop(
                          context,
                          ItemCustomizationResult(
                            quantity: _quantity,
                            selectedAddOns: selected,
                            spiceLevel: isDrinkOrDessert
                                ? 'Normal'
                                : _spiceLevel,
                            notes: _notesController.text.trim(),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Tambah • ${formatIdr(_unitTotal * _quantity)}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
