import 'package:material_ui/material_ui.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/cart_panel.dart';
import 'analytics_screen.dart';
import 'kitchen_screen.dart';
import 'menu_pos_screen.dart';
import 'settings_screen.dart';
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
          MenuPosScreen(key: const ValueKey(0), controller: controller),
          TablesScreen(key: const ValueKey(1), controller: controller),
          KitchenScreen(key: const ValueKey(2), controller: controller),
          AnalyticsScreen(key: const ValueKey(3), controller: controller),
          SettingsScreen(key: const ValueKey(4), controller: controller),
        ];

        final activeKitchen = controller.activeKitchenOrdersCount;
        final profile = controller.companyProfile;

        final mainBody = AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
          child: screens[controller.selectedNavIndex],
        );

        if (!isTabletOrDesktop) {
          return Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  _brandBadge(profile.brandColor, profile.logoIcon),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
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
                mainBody,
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
                const NavigationDestination(
                  icon: Icon(Icons.settings_rounded),
                  label: 'Atur',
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
              Container(
                width: 88,
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
                  border: Border(
                    right: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    _brandBadge(profile.brandColor, profile.logoIcon),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        profile.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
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
                            profile.brandColor.withValues(alpha: 0.16),
                        selectedIconTheme:
                            IconThemeData(color: profile.brandColor),
                        selectedLabelTextStyle: TextStyle(
                          color: profile.brandColor,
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
                          const NavigationRailDestination(
                            icon: Icon(Icons.settings_rounded),
                            label: Text('Atur'),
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

              Expanded(child: mainBody),

              if (isDesktopWide && controller.selectedNavIndex == 0)
                SizedBox(
                  width: 350,
                  child: CartPanel(controller: controller),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _brandBadge(Color color, IconData icon) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(
        icon,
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
