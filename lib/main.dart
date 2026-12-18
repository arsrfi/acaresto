import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/restaurant_controller.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const AcaRestoApp());
}

class AcaRestoApp extends StatefulWidget {
  const AcaRestoApp({super.key, this.controller});

  final RestaurantController? controller;

  @override
  State<AcaRestoApp> createState() => _AcaRestoAppState();
}

class _AcaRestoAppState extends State<AcaRestoApp> {
  late final RestaurantController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? RestaurantController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        Widget home;
        if (_controller.isLoading) {
          home = const Scaffold(
            key: ValueKey('loading'),
            body: Center(child: CircularProgressIndicator()),
          );
        } else if (!_controller.isAuthenticated) {
          home = LoginScreen(
            key: const ValueKey('login'),
            controller: _controller,
          );
        } else {
          home = HomeShell(
            key: ValueKey('home_${_controller.activeDatabase}'),
            controller: _controller,
          );
        }

        return MaterialApp(
          title: '${_controller.companyProfile.name} — Restaurant POS',
          debugShowCheckedModeBanner: false,
          themeMode: _controller.themeMode,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: home,
          ),
        );
      },
    );
  }
}
