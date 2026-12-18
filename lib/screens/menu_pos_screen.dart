import 'package:material_ui/material_ui.dart';
import '../models/restaurant_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/item_customization_dialog.dart';
import '../widgets/menu_item_card.dart';

class MenuPosScreen extends StatelessWidget {
  const MenuPosScreen({
    super.key,
    required this.controller,
  });

  final RestaurantController controller;

  static const _quickTags = ['Best Seller', 'Chef\'s Pick', 'Pedas', 'Vegan'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = controller.filteredMenu;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Header + Search
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 620;
              final searchField = TextField(
                onChanged: controller.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Cari menu, bahan, atau tag...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: controller.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () => controller.setSearchQuery(''),
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              );

              if (isCompact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTitleBlock(theme),
                    const SizedBox(height: 12),
                    searchField,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: _buildTitleBlock(theme)),
                  const SizedBox(width: 16),
                  SizedBox(width: 300, child: searchField),
                ],
              );
            },
          ),
        ),

        // Category Chips
        SizedBox(
          height: 46,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: MenuCategory.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = MenuCategory.values[index];
              final selected = controller.selectedCategory == category;
              final count = controller.countByCategory(category);

              return FilterChip(
                selected: selected,
                showCheckmark: false,
                avatar: Icon(
                  category.icon,
                  size: 16,
                  color: selected ? Colors.white : AppTheme.primary,
                ),
                label: Text('${category.label} ($count)'),
                selectedColor: AppTheme.primary,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: selected ? Colors.white : null,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onSelected: (_) => controller.setCategory(category),
              );
            },
          ),
        ),

        // Quick Tag Filter Row
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Text(
                  'Filter:',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                ..._quickTags.map((tag) {
                  final active = controller.selectedTagFilter == tag;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(tag),
                      backgroundColor: active
                          ? AppTheme.primary.withValues(alpha: 0.18)
                          : null,
                      side: active
                          ? const BorderSide(color: AppTheme.primary)
                          : null,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? AppTheme.primary : null,
                      ),
                      onPressed: () => controller.setTagFilter(tag),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),

        // Responsive Menu Grid
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 56,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.35),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Menu tidak ditemukan',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Coba ubah kata kunci atau filter kategori.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 270,
                    mainAxisExtent: 278,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return MenuItemCard(
                      item: item,
                      quantityInCart: controller.quantityInCartForMenu(item.id),
                      onQuickAdd: () {
                        controller.addToCart(item);
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text('${item.name} ditambahkan ke pesanan'),
                              duration: const Duration(seconds: 1),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                      },
                      onTapCard: () async {
                        final result =
                            await showItemCustomizationDialog(context, item);
                        if (result != null) {
                          controller.addToCart(
                            item,
                            quantity: result.quantity,
                            addOns: result.selectedAddOns,
                            spiceLevel: result.spiceLevel,
                            notes: result.notes,
                          );
                        }
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTitleBlock(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Katalog Menu & Kasir',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Pilih hidangan atau klik kartu untuk kustomisasi tingkat pedas & add-on',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}
