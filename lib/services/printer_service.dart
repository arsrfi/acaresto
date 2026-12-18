import 'dart:io';

import '../models/company_profile.dart';
import '../models/printer_models.dart';
import '../models/store_models.dart';
import '../theme/app_theme.dart';

class PrinterConnectionResult {
  const PrinterConnectionResult({
    required this.ok,
    required this.message,
  });

  final bool ok;
  final String message;
}

class PrinterService {
  const PrinterService();

  Future<List<String>> detectPrinters() async {
    if (!Platform.isWindows) {
      return const ['Microsoft Print to PDF', 'POS-58 Thermal', 'EPSON TM-T82'];
    }
    try {
      final res = await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        'Get-Printer | Select-Object -ExpandProperty Name',
      ]);
      if (res.exitCode == 0) {
        final lines = res.stdout
            .toString()
            .split(RegExp(r'\r?\n'))
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (lines.isNotEmpty) return lines;
      }
    } catch (_) {}
    return const ['Microsoft Print to PDF'];
  }

  Future<PrinterConnectionResult> testConnection(String printerName) async {
    if (!Platform.isWindows) {
      return PrinterConnectionResult(
        ok: true,
        message: 'Simulasi koneksi ke "$printerName" berhasil.',
      );
    }
    try {
      final safeName = printerName.replaceAll("'", "''");
      final res = await Process.run('powershell', [
        '-NoProfile',
        '-Command',
        "Get-Printer -Name '$safeName' | Select-Object -ExpandProperty PrinterStatus",
      ]);
      if (res.exitCode != 0) {
        return PrinterConnectionResult(
          ok: false,
          message: 'Printer "$printerName" tidak ditemukan / offline.',
        );
      }
      final status = res.stdout.toString().trim();
      final isOffline = status.toLowerCase().contains('offline') ||
          status.toLowerCase().contains('error');
      return PrinterConnectionResult(
        ok: !isOffline,
        message: isOffline
            ? 'Printer "$printerName" sedang Offline ($status).'
            : 'Koneksi ke "$printerName" terhubung (Status: $status).',
      );
    } catch (e) {
      return PrinterConnectionResult(
        ok: false,
        message: 'Gagal memeriksa printer: $e',
      );
    }
  }

  Future<PrinterConnectionResult> printTextDocument({
    required MiniPrinterConfig config,
    required String content,
  }) async {
    final conn = await testConnection(config.selectedPrinterName);
    if (!conn.ok) {
      return conn;
    }

    if (!Platform.isWindows) {
      return PrinterConnectionResult(
        ok: true,
        message: 'Simulasi cetak ke ${config.selectedPrinterName} berhasil.',
      );
    }

    try {
      final tempFile = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}acaresto_print_${DateTime.now().microsecondsSinceEpoch}.txt',
      );
      await tempFile.writeAsString(content);
      final safePrinter = config.selectedPrinterName.replaceAll("'", "''");
      final safePath = tempFile.path.replaceAll("'", "''");

      for (int i = 0; i < config.copies; i++) {
        final res = await Process.run('powershell', [
          '-NoProfile',
          '-Command',
          "Get-Content -Path '$safePath' -Raw | Out-Printer -Name '$safePrinter'",
        ]);
        if (res.exitCode != 0) {
          try {
            tempFile.deleteSync();
          } catch (_) {}
          return PrinterConnectionResult(
            ok: false,
            message: 'Gagal mencetak: ${res.stderr}',
          );
        }
      }

      try {
        tempFile.deleteSync();
      } catch (_) {}

      return PrinterConnectionResult(
        ok: true,
        message:
            'Berhasil mengirim ${config.copies} salinan ke "${config.selectedPrinterName}".',
      );
    } catch (e) {
      return PrinterConnectionResult(
        ok: false,
        message: 'Error cetak: $e',
      );
    }
  }

  String formatSaleReceipt({
    required MiniPrinterConfig config,
    required CompanyProfile company,
    required SaleTransaction sale,
  }) {
    final w = config.columnWidth;
    final line = '-' * w;
    final buf = StringBuffer();

    String center(String s) {
      if (s.length >= w) return s.substring(0, w);
      final pad = ((w - s.length) / 2).floor();
      return '${' ' * pad}$s';
    }

    String lr(String left, String right) {
      final space = (w - left.length - right.length).clamp(1, w);
      return '$left${' ' * space}$right';
    }

    for (final section in config.sectionOrder) {
      if (config.enabledSections[section] == false) continue;
      switch (section) {
        case 'logo':
          if (config.logoEnabled) {
            buf.writeln(center('[LOGO: ${company.name.toUpperCase()}]'));
          }
        case 'header':
          buf.writeln(center(config.headerText.isNotEmpty
              ? config.headerText
              : company.name));
          if (config.showStoreInfo) {
            buf.writeln(center(company.address));
            buf.writeln(center(company.phone));
          }
          buf.writeln(line);
        case 'meta':
          buf.writeln(lr('No:', sale.invoiceNumber));
          if (config.showCashierInfo) {
            buf.writeln(lr('Kasir:', sale.cashierUsername));
          }
          if (config.showCustomer) {
            buf.writeln(lr('Pelanggan:', sale.customerName));
          }
          buf.writeln(line);
        case 'items':
          for (final item in sale.items) {
            final nameLine = config.showItemCode
                ? '[${item.barcode}] ${item.productName}'
                : item.productName;
            buf.writeln(nameLine);
            if (config.detailLinesCount >= 2) {
              buf.writeln(lr(
                '  ${item.quantity} x ${formatIdr(item.sellPrice)}',
                formatIdr(item.subtotal),
              ));
            }
          }
          buf.writeln(line);
        case 'totals':
          if (config.showSubtotal) {
            buf.writeln(lr('Subtotal', formatIdr(sale.subtotal)));
          }
          if (config.showDiscount && sale.discountAmount > 0) {
            buf.writeln(lr('Diskon', '-${formatIdr(sale.discountAmount)}'));
          }
          if (config.showTax && sale.taxAmount > 0) {
            buf.writeln(lr('Pajak', formatIdr(sale.taxAmount)));
          }
          if (config.showTotal) {
            buf.writeln(lr('TOTAL', formatIdr(sale.totalAmount)));
          }
          if (config.showPayment) {
            buf.writeln(lr('Bayar (${sale.paymentType})',
                formatIdr(sale.cashPaid + sale.nonCashPaid)));
          }
          if (config.showChange && sale.changeAmount > 0) {
            buf.writeln(lr('Kembalian', formatIdr(sale.changeAmount)));
          }
          buf.writeln(line);
        case 'barcode':
          if (config.showBarcodeOrQr) {
            buf.writeln(center('*${sale.invoiceNumber}*'));
          }
        case 'footer':
          if (config.receiptNote.isNotEmpty) {
            buf.writeln(center(config.receiptNote));
          }
          if (config.footerText.isNotEmpty) {
            buf.writeln(center(config.footerText));
          }
      }
    }
    return buf.toString();
  }

  String formatSampleTestReceipt({
    required MiniPrinterConfig config,
    required CompanyProfile company,
    required DocumentPrintType docType,
  }) {
    final sampleSale = SaleTransaction(
      id: 'test',
      invoiceNumber: 'TEST-2026-0001',
      createdAt: DateTime.now(),
      customerName: 'Pelanggan Umum',
      cashierUsername: 'admin',
      items: const [
        SaleItemRecord(
          productId: 'p1',
          productName: 'Wagyu Rendang Donburi',
          barcode: '8991001001',
          quantity: 1,
          buyPrice: 68000,
          sellPrice: 128000,
        ),
        SaleItemRecord(
          productId: 'p5',
          productName: 'Es Kopi Susu Gula Aren',
          barcode: '8991002001',
          quantity: 2,
          buyPrice: 14000,
          sellPrice: 34000,
        ),
      ],
      subtotal: 196000,
      discountAmount: 10000,
      taxAmount: 18600,
      totalAmount: 204600,
      cashPaid: 210000,
      nonCashPaid: 0,
      nonCashMethod: '-',
      changeAmount: 5400,
      paymentType: 'Tunai',
      status: 'completed',
    );
    return '[TEST PRINT: ${docType.label.toUpperCase()}]\n'
        '${formatSaleReceipt(config: config, company: company, sale: sampleSale)}';
  }
}

