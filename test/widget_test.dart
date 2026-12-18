import 'dart:io';

import 'package:acaresto/main.dart';
import 'package:acaresto/models/company_profile.dart';
import 'package:acaresto/services/database_service.dart';
import 'package:acaresto/state/restaurant_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Multi-database SQLite isolates users and company profiles', () async {
    final tempDir = await Directory.systemTemp.createTemp('acaresto_db_test_');
    addTearDown(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    final dbService = DatabaseService(customDirectoryPath: tempDir.path);
    final dbs = await dbService.listDatabases();
    expect(dbs, contains('database1.db'));

    expect(
      await dbService.authenticate('database1.db', 'admin', 'admin'),
      isTrue,
    );

    await dbService.createDatabase(
      'cabang_bali',
      const CompanyProfile(
        name: 'Bali Bistro',
        tagline: 'Oceanfront Dining',
        address: 'Jl. Seminyak No. 10',
        email: 'halo@balibistro.id',
        phone: '0811-2233-4455',
        logoIndex: 1,
      ),
    );

    await dbService.updateCredentials(
      dbName: 'database1.db',
      currentUsername: 'admin',
      newUsername: 'kasir1',
      newPassword: 'secret',
    );

    expect(
      await dbService.authenticate('database1.db', 'admin', 'admin'),
      isFalse,
    );
    expect(
      await dbService.authenticate('database1.db', 'kasir1', 'secret'),
      isTrue,
    );
    expect(
      await dbService.authenticate('cabang_bali.db', 'admin', 'admin'),
      isTrue,
    );
    final profile2 = await dbService.loadCompanyProfile('cabang_bali.db');
    expect(profile2.name, 'Bali Bistro');
  });

  testWidgets('AcaResto login, desktop POS, and cart flow',
      (WidgetTester tester) async {
    final tempDir = Directory.systemTemp.createTempSync('acaresto_ui_test_');
    addTearDown(() {
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    tester.view.physicalSize = const Size(1360, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final controller = RestaurantController(
      databaseService: DatabaseService(customDirectoryPath: tempDir.path),
      skipInitialLoad: true,
    );
    await tester.runAsync(() => controller.initialize());

    await tester.pumpWidget(AcaRestoApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Masuk ke Aplikasi'), findsOneWidget);
    final loggedIn = await tester.runAsync(
      () => controller.login(
        dbName: 'database1.db',
        username: 'admin',
        password: 'admin',
      ),
    );
    expect(loggedIn, isTrue);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Katalog Menu & Kasir'), findsOneWidget);
    expect(find.text('Pesanan Aktif'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('1 item dipilih'), findsOneWidget);
  });

  testWidgets('AcaResto responsive mobile layout after login',
      (WidgetTester tester) async {
    final tempDir = Directory.systemTemp.createTempSync('acaresto_mob_test_');
    addTearDown(() {
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    tester.view.physicalSize = const Size(420, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final controller = RestaurantController(
      databaseService: DatabaseService(customDirectoryPath: tempDir.path),
      skipInitialLoad: true,
    );
    await tester.runAsync(() async {
      await controller.initialize();
      await controller.login(
        dbName: 'database1.db',
        username: 'admin',
        password: 'admin',
      );
    });

    await tester.pumpWidget(AcaRestoApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
