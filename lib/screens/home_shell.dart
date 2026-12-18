import 'package:material_ui/material_ui.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/acaresto_logo.dart';
import 'admin_settings_screen.dart';
import 'contacts_finance_screen.dart';
import 'dashboard_screen.dart';
import 'inventory_screen.dart';
import 'pos_screen.dart';
import 'purchasing_screen.dart';
import 'reports_shift_screen.dart';
import 'transactions_screen.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.controller});

  final RestaurantController controller;

  static const _navItems = [
    ('Dashboard', Icons.dashboard_outlined),
    ('Kasir POS', Icons.point_of_sale_outlined),
    ('Transaksi', Icons.receipt_long_outlined),
    ('Produk & Stok', Icons.inventory_2_outlined),
    ('Pembelian & Retur', Icons.shopping_cart_outlined),
    ('Keuangan & Relasi', Icons.account_balance_wallet_outlined),
    ('Shift & Laporan', Icons.assessment_outlined),
    ('Pengaturan', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final width = MediaQuery.sizeOf(context).width;
        final isDesktop = width >= 860;

        final screens = [
          DashboardScreen(key: const ValueKey(0), controller: controller),
          PosScreen(key: const ValueKey(1), controller: controller),
          TransactionsScreen(key: const ValueKey(2), controller: controller),
          InventoryScreen(key: const ValueKey(3), controller: controller),
          PurchasingScreen(key: const ValueKey(4), controller: controller),
          ContactsFinanceScreen(key: const ValueKey(5), controller: controller),
          ReportsShiftScreen(key: const ValueKey(6), controller: controller),
          AdminSettingsScreen(key: const ValueKey(7), controller: controller),
        ];

        final mainContent = AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: screens[controller.selectedNavIndex],
        );

        if (!isDesktop) {
          return Scaffold(
            appBar: AppBar(
              title: const AcarestoLogo(height: 30),
              actions: [
                IconButton(
                  tooltip: 'Ganti Tema',
                  onPressed: controller.toggleTheme,
                  icon: Icon(
                    controller.isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                  ),
                ),
              ],
            ),
            drawer: Drawer(
              child: _buildSidebarContent(context, closeDrawerOnTap: true),
            ),
            body: mainContent,
            bottomNavigationBar: NavigationBar(
              selectedIndex: controller.selectedNavIndex.clamp(0, 3),
              onDestinationSelected: controller.setNavIndex,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.point_of_sale_outlined),
                  label: 'POS',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  label: 'Transaksi',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  label: 'Stok',
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: Row(
            children: [
              SizedBox(
                width: 230,
                child: _buildSidebarContent(context),
              ),
              Expanded(child: mainContent),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSidebarContent(
    BuildContext context, {
    bool closeDrawerOnTap = false,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        border: Border(right: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AcarestoLogo(height: 36),
                const SizedBox(height: 10),
                Text(
                  controller.companyProfile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  controller.activeDatabase,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 24),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _navItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final item = _navItems[index];
                final selected = controller.selectedNavIndex == index;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    controller.setNavIndex(index);
                    if (closeDrawerOnTap) {
                      Navigator.pop(context);
                    }
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppTheme.primary.withValues(alpha: 0.14)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item.$2,
                          size: 19,
                          color: selected
                              ? AppTheme.primary
                              : theme.colorScheme.onSurface
                                  .withValues(alpha: 0.65),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.$1,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight:
                                  selected ? FontWeight.w800 : FontWeight.w500,
                              color: selected ? AppTheme.primary : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: controller.toggleTheme,
                    child: Text(
                      controller.isDarkMode ? 'Light Mode' : 'Dark Mode',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
