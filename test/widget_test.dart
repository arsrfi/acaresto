import 'dart:io';

import 'package:acaresto/main.dart';
import 'package:acaresto/models/company_profile.dart';
import 'package:acaresto/models/printer_models.dart';
import 'package:acaresto/services/database_service.dart';
import 'package:acaresto/state/restaurant_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Multi-database SQLite, transactional POS checkout, stock guard & void',
      () async {
    final tempDir = Directory.systemTemp.createTempSync('acaresto_pos_test_');
    addTearDown(() {
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      } catch (_) {}
    });

    final dbService = DatabaseService(customDirectoryPath: tempDir.path);
    final dbs = await dbService.listDatabases();
    expect(dbs, contains('database1.db'));

    final adminUser =
        await dbService.authenticate('database1.db', 'admin', 'admin');
    expect(adminUser, isNotNull);
    expect(adminUser!.permissions.canVoid, isTrue);

    // Create second isolated database
    await dbService.createDatabase(
      'cabang_bali',
      const CompanyProfile(
        name: 'Bali Bistro',
        tagline: 'Oceanfront Dining',
        address: 'Jl. Seminyak No. 10',
        email: 'halo@balibistro.id',
        phone: '0811-2233-4455',
      ),
    );

    final ctrl = RestaurantController(
      databaseService: dbService,
      skipInitialLoad: true,
    );
    await ctrl.initialize();
    expect(await ctrl.login(dbName: 'database1.db', username: 'admin', password: 'admin'), isTrue);

    // Scan barcode & checkout
    final firstProd = ctrl.products.first;
    final initialStock = firstProd.stock;
    expect(ctrl.scanBarcodeAndAdd(firstProd.barcode), isNull);
    expect(ctrl.posTotalItems, 1);

    // Prevent negative stock
    expect(ctrl.updatePosCartQty(firstProd.id, initialStock + 5), isNotNull);

    final sale = await ctrl.checkoutPos(
      cashPaid: ctrl.posGrandTotal,
      nonCashPaid: 0,
      nonCashMethod: 'QRIS',
      paymentType: 'Tunai',
    );
    expect(sale.invoiceNumber, startsWith('INV-'));

    final updatedProd = ctrl.products.firstWhere((p) => p.id == firstProd.id);
    expect(updatedProd.stock, initialStock - 1);

    // Void restores stock
    await ctrl.voidSaleTransaction(sale: sale, reason: 'Test void');
    final restoredProd = ctrl.products.firstWhere((p) => p.id == firstProd.id);
    expect(restoredProd.stock, initialStock);

    // Second database remains completely untouched
    final baliSales = await dbService.loadSales('cabang_bali.db');
    expect(baliSales, isEmpty);

    // Per-database Mini Printer configuration isolation
    await ctrl.savePrinterConfig(
      DocumentPrintType.notaKasir,
      const MiniPrinterConfig(
        paperSize: '48 Kolom (8.5mm)',
        headerText: 'TOKO DATABASE 1',
        copies: 2,
      ),
    );
    expect(
      ctrl.getPrinterConfig(DocumentPrintType.notaKasir).headerText,
      'TOKO DATABASE 1',
    );
    final baliConfigs = await dbService.loadPrinterConfigs('cabang_bali.db');
    expect(
      baliConfigs[DocumentPrintType.notaKasir]?.headerText,
      'ACARESTO STORE',
    );
  });

  testWidgets('AcaResto desktop login, dashboard, and POS barcode flow',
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
    final ok = await tester.runAsync(
      () => controller.login(
        dbName: 'database1.db',
        username: 'admin',
        password: 'admin',
      ),
    );
    expect(ok, isTrue);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Buka Kasir POS'), findsOneWidget);
    await tester.tap(find.text('Buka Kasir POS'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Keranjang POS (0)'), findsOneWidget);
  });

  testWidgets('AcaResto mobile layout renders cleanly',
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
