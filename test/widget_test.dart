import 'package:acaresto/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AcaResto renders Menu POS and updates cart on desktop width',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1360, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const AcaRestoApp());
    await tester.pumpAndSettle();

    expect(find.text('Katalog Menu & Kasir'), findsOneWidget);
    expect(find.text('Pesanan Aktif'), findsOneWidget);
    expect(find.text('Wagyu Rendang Donburi'), findsOneWidget);

    // Quick add first menu item
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();

    expect(find.text('1 item dipilih'), findsOneWidget);
  });

  testWidgets('AcaResto switches to responsive mobile layout',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const AcaRestoApp());
    await tester.pumpAndSettle();

    expect(find.text('AcaResto'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
