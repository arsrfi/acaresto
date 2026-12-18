import 'package:material_ui/material_ui.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/cart_panel.dart';
import 'analytics_screen.dart';
import 'kitchen_screen.dart';
import 'menu_pos_screen.dart';
import 'tables_screen.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.controller});

  final RestaurantController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final width = MediaQuery.sizeOf(context).width;
        final isDesktopWide = width >= 1080;
        final isTabletOrDesktop = width >= 700;

        final screens = [
          MenuPosScreen(controller: controller),
          TablesScreen(controller: controller),
          KitchenScreen(controller: controller),
          AnalyticsScreen(controller: controller),
        ];

        final activeKitchen = controller.activeKitchenOrdersCount;

        if (!isTabletOrDesktop) {
          // Mobile / Compact Layout
          return Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  _brandBadge(),
                  const SizedBox(width: 10),
                  const Text(
                    'AcaResto',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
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
                if (controller.selectedNavIndex == 0)
                  IconButton(
                    tooltip: 'Keranjang',
                    onPressed: () => _openCartSheet(context),
                    icon: Badge.count(
                      count: controller.totalCartItems,
                      isLabelVisible: controller.totalCartItems > 0,
                      child: const Icon(Icons.shopping_bag_rounded),
                    ),
                  ),
              ],
            ),
            body: Stack(
              children: [
                screens[controller.selectedNavIndex],
                if (controller.selectedNavIndex == 0 &&
                    controller.totalCartItems > 0)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12,
                    child: _floatingCartBar(context),
                  ),
              ],
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: controller.selectedNavIndex,
              onDestinationSelected: controller.setNavIndex,
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.restaurant_menu_rounded),
                  label: 'Menu',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.table_restaurant_rounded),
                  label: 'Meja',
                ),
                NavigationDestination(
                  icon: Badge.count(
                    count: activeKitchen,
                    isLabelVisible: activeKitchen > 0,
                    child: const Icon(Icons.soup_kitchen_rounded),
                  ),
                  label: 'Dapur',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.analytics_rounded),
                  label: 'Laporan',
                ),
              ],
            ),
          );
        }

        // Tablet & Desktop Layout
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Scaffold(
          body: Row(
            children: [
              // Side Navigation Rail
              Container(
                width: 84,
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                  border: Border(
                    right: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 18),
                    _brandBadge(),
                    const SizedBox(height: 6),
                    const Text(
                      'AcaResto',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: NavigationRail(
                        backgroundColor: Colors.transparent,
                        selectedIndex: controller.selectedNavIndex,
                        onDestinationSelected: controller.setNavIndex,
                        labelType: NavigationRailLabelType.all,
                        indicatorColor:
                            AppTheme.primary.withValues(alpha: 0.18),
                        selectedIconTheme:
                            const IconThemeData(color: AppTheme.primary),
                        selectedLabelTextStyle: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                        destinations: [
                          const NavigationRailDestination(
                            icon: Icon(Icons.restaurant_menu_rounded),
                            label: Text('Menu'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(Icons.table_restaurant_rounded),
                            label: Text('Meja'),
                          ),
                          NavigationRailDestination(
                            icon: Badge.count(
                              count: activeKitchen,
                              isLabelVisible: activeKitchen > 0,
                              child: const Icon(Icons.soup_kitchen_rounded),
                            ),
                            label: const Text('Dapur'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(Icons.analytics_rounded),
                            label: Text('Laporan'),
                          ),
                        ],
                      ),
                    ),
                    if (!isDesktopWide && controller.selectedNavIndex == 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: IconButton.filledTonal(
                          tooltip: 'Buka Keranjang',
                          onPressed: () => _openCartSheet(context),
                          icon: Badge.count(
                            count: controller.totalCartItems,
                            isLabelVisible: controller.totalCartItems > 0,
                            child: const Icon(Icons.shopping_bag_rounded),
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: controller.isDarkMode
                          ? 'Mode Terang'
                          : 'Mode Gelap',
                      onPressed: controller.toggleTheme,
                      icon: Icon(
                        controller.isDarkMode
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),

              // Main Content Area
              Expanded(
                child: screens[controller.selectedNavIndex],
              ),

              // Persistent Right Cart Panel on Wide Desktop when on Menu POS
              if (isDesktopWide && controller.selectedNavIndex == 0)
                SizedBox(
                  width: 345,
                  child: CartPanel(controller: controller),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _brandBadge() {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primary, AppTheme.accentGold],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.restaurant_rounded,
        color: Colors.white,
        size: 22,
      ),
    );
  }

  Widget _floatingCartBar(BuildContext context) {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(16),
      color: AppTheme.primary,
      child: InkWell(
        onTap: () => _openCartSheet(context),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.shopping_bag_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${controller.totalCartItems} Item • ${formatIdr(controller.grandTotal)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              const Text(
                'Lihat Pesanan',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  void _openCartSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.88,
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => CartPanel(
            controller: controller,
            isModal: true,
          ),
        ),
      ),
    );
  }
}
