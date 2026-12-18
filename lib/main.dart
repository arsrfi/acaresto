import 'package:material_ui/material_ui.dart';
import 'screens/home_shell.dart';
import 'state/restaurant_controller.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const AcaRestoApp());
}

class AcaRestoApp extends StatefulWidget {
  const AcaRestoApp({super.key});

  @override
  State<AcaRestoApp> createState() => _AcaRestoAppState();
}

class _AcaRestoAppState extends State<AcaRestoApp> {
  final RestaurantController _controller = RestaurantController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'AcaResto — Restaurant POS & Management',
          debugShowCheckedModeBanner: false,
          themeMode: _controller.themeMode,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          home: HomeShell(controller: _controller),
        );
      },
    );
  }
}
