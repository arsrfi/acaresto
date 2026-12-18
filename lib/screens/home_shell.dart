import 'package:material_ui/material_ui.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/acaresto_logo.dart';
import 'accounting_module_screen.dart';
import 'dashboard_screen.dart';
import 'inventory_module_screen.dart';
import 'master_data_screen.dart';
import 'mini_printer_screen.dart';
import 'pos_screen.dart';
import 'purchasing_module_screen.dart';
import 'reports_module_screen.dart';
import 'restaurant_ops_screen.dart';
import 'sales_module_screen.dart';
import 'settings_module_screen.dart';

class _SidebarGroup {
  const _SidebarGroup({
    required this.key,
    required this.title,
    required this.icon,
    this.children = const [],
  });

  final String key;
  final String title;
  final IconData icon;
  final List<(String key, String label)> children;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final Set<String> _expandedGroups = {'sales'};

  static const List<_SidebarGroup> _groups = [
    _SidebarGroup(
      key: 'dashboard',
      title: 'Dashboard',
      icon: Icons.dashboard_outlined,
    ),
    _SidebarGroup(
      key: 'restaurant',
      title: 'Restoran & Dapur',
      icon: Icons.restaurant_outlined,
      children: [
        ('resto_tables', 'Denah & Meja'),
        ('resto_kitchen', 'Kitchen Display (Dapur)'),
      ],
    ),
    _SidebarGroup(
      key: 'master',
      title: '1. Master Data',
      icon: Icons.folder_copy_outlined,
      children: [
        ('master_products', 'Data Barang'),
        ('master_categories', 'Kategori Barang'),
        ('master_units', 'Data Satuan'),
        ('master_suppliers', 'Data Supplier'),
        ('master_customers', 'Data Pelanggan'),
        ('master_users', 'Kasir & Pengguna'),
        ('master_warehouses', 'Data Gudang'),
        ('master_others', 'Data Lainnya'),
      ],
    ),
    _SidebarGroup(
      key: 'purchasing',
      title: '2. Pembelian',
      icon: Icons.shopping_cart_outlined,
      children: [
        ('buy_po', 'Pesanan Pembelian (PO)'),
        ('buy_receipt', 'Penerimaan Barang'),
        ('buy_invoice', 'Faktur Pembelian'),
        ('buy_debt', 'Pembayaran Hutang'),
        ('buy_return', 'Retur Pembelian'),
        ('buy_report', 'Laporan Pembelian'),
      ],
    ),
    _SidebarGroup(
      key: 'sales',
      title: '3. Penjualan',
      icon: Icons.point_of_sale_outlined,
      children: [
        ('sell_pos', 'Penjualan POS (Kasir)'),
        ('sell_order', 'Pesanan Penjualan'),
        ('sell_delivery', 'Pengiriman Barang'),
        ('sell_invoice', 'Faktur Penjualan'),
        ('sell_receivable', 'Pembayaran Piutang'),
        ('sell_return', 'Retur Penjualan'),
        ('sell_history', 'Riwayat Penjualan'),
      ],
    ),
    _SidebarGroup(
      key: 'accounting',
      title: '4. Akuntansi',
      icon: Icons.account_balance_outlined,
      children: [
        ('acc_coa', 'Daftar Akun (COA)'),
        ('acc_journal', 'Jurnal Umum'),
        ('acc_ledger', 'Buku Besar'),
        ('acc_cashbank', 'Kas dan Bank'),
        ('acc_debts', 'Hutang dan Piutang'),
        ('acc_expenses', 'Biaya Operasional'),
        ('acc_reports', 'Laporan Keuangan'),
      ],
    ),
    _SidebarGroup(
      key: 'reports',
      title: '5. Laporan',
      icon: Icons.assessment_outlined,
      children: [
        ('rep_sales', 'Laporan Penjualan'),
        ('rep_purchase', 'Laporan Pembelian'),
        ('rep_inventory', 'Laporan Persediaan'),
        ('rep_finance', 'Laporan Keuangan'),
        ('rep_cashier', 'Laporan Kasir & Shift'),
      ],
    ),
    _SidebarGroup(
      key: 'inventory',
      title: '6. Persediaan',
      icon: Icons.inventory_2_outlined,
      children: [
        ('inv_stock', 'Stok Barang'),
        ('inv_in', 'Stok Masuk'),
        ('inv_out', 'Stok Keluar'),
        ('inv_transfer', 'Transfer Stok'),
        ('inv_adjust', 'Penyesuaian Stok'),
        ('inv_opname', 'Stok Opname'),
        ('inv_card', 'Kartu Stok'),
      ],
    ),
    _SidebarGroup(
      key: 'settings',
      title: '7. Pengaturan',
      icon: Icons.settings_outlined,
      children: [
        ('set_company', 'Perusahaan'),
        ('set_database', 'Database'),
        ('set_users', 'Pengguna'),
        ('set_sales', 'Penjualan'),
        ('set_purchase', 'Pembelian'),
        ('set_inventory', 'Persediaan'),
        ('set_accounting', 'Akuntansi'),
        ('set_appearance', 'Tampilan'),
        ('set_miniprinter', 'Perangkat: Mini Printer'),
        ('set_backup', 'Backup & Restore'),
      ],
    ),
  ];

  Widget _resolveMainPage(RestaurantController ctrl) {
    if (ctrl.subPage != null) {
      return KeyedSubtree(
        key: ValueKey('sub_${ctrl.subPage.hashCode}'),
        child: ctrl.subPage!,
      );
    }

    final k = ctrl.selectedMenuKey;
    if (k == 'dashboard') {
      return DashboardScreen(key: const ValueKey('dashboard'), controller: ctrl);
    }
    if (k.startsWith('resto_')) {
      return RestaurantOpsScreen(
        key: ValueKey(k),
        controller: ctrl,
        sectionKey: k,
      );
    }
    if (k.startsWith('master_')) {
      return MasterDataScreen(
        key: ValueKey(k),
        controller: ctrl,
        sectionKey: k,
      );
    }
    if (k.startsWith('buy_')) {
      return PurchasingModuleScreen(
        key: ValueKey(k),
        controller: ctrl,
        sectionKey: k,
      );
    }
    if (k == 'sell_pos') {
      return PosScreen(key: const ValueKey('sell_pos'), controller: ctrl);
    }
    if (k.startsWith('sell_')) {
      return SalesModuleScreen(
        key: ValueKey(k),
        controller: ctrl,
        sectionKey: k,
      );
    }
    if (k.startsWith('acc_')) {
      return AccountingModuleScreen(
        key: ValueKey(k),
        controller: ctrl,
        sectionKey: k,
      );
    }
    if (k.startsWith('rep_')) {
      return ReportsModuleScreen(
        key: ValueKey(k),
        controller: ctrl,
        sectionKey: k,
      );
    }
    if (k.startsWith('inv_')) {
      return InventoryModuleScreen(
        key: ValueKey(k),
        controller: ctrl,
        sectionKey: k,
      );
    }
    if (k == 'set_miniprinter') {
      return MiniPrinterScreen(
        key: const ValueKey('set_miniprinter'),
        controller: ctrl,
      );
    }
    if (k.startsWith('set_')) {
      return SettingsModuleScreen(
        key: ValueKey(k),
        controller: ctrl,
        sectionKey: k,
      );
    }
    return DashboardScreen(key: const ValueKey('dashboard'), controller: ctrl);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final width = MediaQuery.sizeOf(context).width;
        final isDesktop = width >= 900;

        final mainContent = AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _resolveMainPage(ctrl),
        );

        if (!isDesktop) {
          return Scaffold(
            appBar: AppBar(
              title: const AcarestoLogo(height: 28),
              actions: [
                TextButton(
                  onPressed: () => ctrl.selectMenu('sell_pos'),
                  child: const Text('Kasir POS'),
                ),
                IconButton(
                  tooltip: 'Ganti Tema',
                  onPressed: ctrl.toggleTheme,
                  icon: Icon(
                    ctrl.isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                  ),
                ),
              ],
            ),
            drawer: Drawer(
              child: _buildSidebar(context, closeDrawerOnTap: true),
            ),
            body: mainContent,
            bottomNavigationBar: NavigationBar(
              selectedIndex: ctrl.selectedMenuKey == 'dashboard'
                  ? 0
                  : ctrl.selectedMenuKey == 'sell_pos'
                      ? 1
                      : ctrl.selectedMenuKey == 'inv_stock'
                          ? 2
                          : 3,
              onDestinationSelected: (idx) {
                switch (idx) {
                  case 0:
                    ctrl.selectMenu('dashboard');
                  case 1:
                    ctrl.selectMenu('sell_pos');
                  case 2:
                    ctrl.selectMenu('inv_stock');
                  case 3:
                    ctrl.selectMenu('rep_sales');
                }
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Icon(Icons.point_of_sale_outlined),
                  label: 'Kasir POS',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  label: 'Stok',
                ),
                NavigationDestination(
                  icon: Icon(Icons.assessment_outlined),
                  label: 'Laporan',
                ),
              ],
            ),
          );
        }

        return Scaffold(
          body: Row(
            children: [
              SizedBox(
                width: 256,
                child: _buildSidebar(context),
              ),
              Expanded(child: mainContent),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSidebar(BuildContext context, {bool closeDrawerOnTap = false}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctrl = widget.controller;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        border: Border(right: BorderSide(color: theme.dividerColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AcarestoLogo(height: 34),
                const SizedBox(height: 10),
                Text(
                  ctrl.companyProfile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${ctrl.activeDatabase} • ${ctrl.currentUsername}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 16),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              itemCount: _groups.length,
              itemBuilder: (context, idx) {
                final g = _groups[idx];
                if (g.children.isEmpty) {
                  final selected = ctrl.selectedMenuKey == g.key;
                  return _sidebarLeaf(
                    theme: theme,
                    title: g.title,
                    icon: g.icon,
                    selected: selected,
                    onTap: () {
                      ctrl.selectMenu(g.key);
                      if (closeDrawerOnTap) Navigator.pop(context);
                    },
                  );
                }

                final isExpanded = _expandedGroups.contains(g.key);
                final hasActiveChild =
                    g.children.any((c) => c.$1 == ctrl.selectedMenuKey);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        setState(() {
                          if (isExpanded) {
                            _expandedGroups.remove(g.key);
                          } else {
                            _expandedGroups.add(g.key);
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              g.icon,
                              size: 18,
                              color: hasActiveChild
                                  ? AppTheme.primary
                                  : theme.colorScheme.onSurface
                                      .withValues(alpha: 0.7),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                g.title,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: hasActiveChild
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: hasActiveChild
                                      ? AppTheme.primary
                                      : null,
                                ),
                              ),
                            ),
                            Icon(
                              isExpanded
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              size: 18,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.5),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedCrossFade(
                      duration: const Duration(milliseconds: 200),
                      crossFadeState: isExpanded
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      firstChild: const SizedBox.shrink(),
                      secondChild: Padding(
                        padding: const EdgeInsets.only(left: 26, bottom: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: g.children.map((sub) {
                            final active = ctrl.selectedMenuKey == sub.$1;
                            return InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                ctrl.selectMenu(sub.$1);
                                if (closeDrawerOnTap) Navigator.pop(context);
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: active
                                      ? AppTheme.primary.withValues(alpha: 0.14)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  sub.$2,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: active
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: active ? AppTheme.primary : null,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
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
                    onPressed: ctrl.toggleTheme,
                    child: Text(
                      ctrl.isDarkMode ? 'Light Mode' : 'Dark Mode',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: ctrl.logout,
                  child: const Text('Keluar', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sidebarLeaf({
    required ThemeData theme,
    required String title,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.primary.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: selected
                  ? AppTheme.primary
                  : theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? AppTheme.primary : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
