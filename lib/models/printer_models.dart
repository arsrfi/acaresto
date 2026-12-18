import 'dart:convert';

enum DocumentPrintType {
  notaKasir('nota_kasir', 'Nota Kasir'),
  laporanKasir('laporan_kasir', 'Laporan Kasir'),
  notaRetur('nota_retur', 'Nota Retur'),
  notaKas('nota_kas', 'Nota Kas Masuk/Keluar'),
  notaTukarTambah('nota_tukar_tambah', 'Nota Tukar Tambah'),
  invoicePembelian('invoice_pembelian', 'Invoice Pembelian'),
  invoicePenjualan('invoice_penjualan', 'Invoice Penjualan');

  const DocumentPrintType(this.key, this.label);
  final String key;
  final String label;
}

class MiniPrinterConfig {
  const MiniPrinterConfig({
    this.printerMode = 'Printer POS Bisa Disain',
    this.selectedPrinterName = 'Microsoft Print to PDF',
    this.paperSize = '40 Kolom (7mm)',
    this.receiptFormStyle = 'Standar Kasir',
    this.printerType = 'Windows Printer Driver',
    this.driverSetting = 'GDI Graphics',
    this.autoCutter = true,
    this.cashDrawer = false,
    this.cashDrawerType = 'RJ11 Kick (ESC p)',
    this.cashDrawerPort = 'USB001',
    this.openDrawerCashOnly = true,
    this.textFormat = 'UTF-8',
    this.colorFormat = 'Monokrom (1-bit)',
    this.logoEnabled = true,
    this.logoPath,
    this.logoRatio = 0.65,
    this.logoMonochrome = true,
    this.receiptNote = 'Terima kasih telah berbelanja!',
    this.detailLinesCount = 2,
    this.showCustomer = true,
    this.showItemCode = false,
    this.showStoreInfo = true,
    this.showCashierInfo = true,
    // Pengaturan 2
    this.fontSize = 'Normal (10pt)',
    this.boldHeader = true,
    this.boldTotal = true,
    this.textAlignment = 'Tengah',
    this.lineSpacing = 1.2,
    this.printMarginMm = 2,
    this.headerText = 'ACARESTO STORE',
    this.footerText = 'Barang yang sudah dibeli tidak dapat ditukar.',
    this.showSubtotal = true,
    this.showDiscount = true,
    this.showTax = true,
    this.showTotal = true,
    this.showPayment = true,
    this.showChange = true,
    this.showBarcodeOrQr = true,
    this.cutMode = 'Partial Cut',
    this.copies = 1,
    this.autoPrintOnSale = true,
    // Template Designer
    this.sectionOrder = const [
      'logo',
      'header',
      'meta',
      'items',
      'totals',
      'barcode',
      'footer',
    ],
    this.enabledSections = const {
      'logo': true,
      'header': true,
      'meta': true,
      'items': true,
      'totals': true,
      'barcode': true,
      'footer': true,
    },
    this.logoPosition = 'Tengah',
  });

  // Pengaturan 1
  final String printerMode;
  final String selectedPrinterName;
  final String paperSize;
  final String receiptFormStyle;
  final String printerType;
  final String driverSetting;
  final bool autoCutter;
  final bool cashDrawer;
  final String cashDrawerType;
  final String cashDrawerPort;
  final bool openDrawerCashOnly;
  final String textFormat;
  final String colorFormat;
  final bool logoEnabled;
  final String? logoPath;
  final double logoRatio;
  final bool logoMonochrome;
  final String receiptNote;
  final int detailLinesCount;
  final bool showCustomer;
  final bool showItemCode;
  final bool showStoreInfo;
  final bool showCashierInfo;

  // Pengaturan 2
  final String fontSize;
  final bool boldHeader;
  final bool boldTotal;
  final String textAlignment;
  final double lineSpacing;
  final int printMarginMm;
  final String headerText;
  final String footerText;
  final bool showSubtotal;
  final bool showDiscount;
  final bool showTax;
  final bool showTotal;
  final bool showPayment;
  final bool showChange;
  final bool showBarcodeOrQr;
  final String cutMode;
  final int copies;
  final bool autoPrintOnSale;

  // Template Designer
  final List<String> sectionOrder;
  final Map<String, bool> enabledSections;
  final String logoPosition;

  int get columnWidth {
    if (paperSize.startsWith('32')) return 32;
    if (paperSize.startsWith('48') || paperSize.contains('80mm')) return 48;
    return 40;
  }

  MiniPrinterConfig copyWith({
    String? printerMode,
    String? selectedPrinterName,
    String? paperSize,
    String? receiptFormStyle,
    String? printerType,
    String? driverSetting,
    bool? autoCutter,
    bool? cashDrawer,
    String? cashDrawerType,
    String? cashDrawerPort,
    bool? openDrawerCashOnly,
    String? textFormat,
    String? colorFormat,
    bool? logoEnabled,
    String? logoPath,
    bool clearLogoPath = false,
    double? logoRatio,
    bool? logoMonochrome,
    String? receiptNote,
    int? detailLinesCount,
    bool? showCustomer,
    bool? showItemCode,
    bool? showStoreInfo,
    bool? showCashierInfo,
    String? fontSize,
    bool? boldHeader,
    bool? boldTotal,
    String? textAlignment,
    double? lineSpacing,
    int? printMarginMm,
    String? headerText,
    String? footerText,
    bool? showSubtotal,
    bool? showDiscount,
    bool? showTax,
    bool? showTotal,
    bool? showPayment,
    bool? showChange,
    bool? showBarcodeOrQr,
    String? cutMode,
    int? copies,
    bool? autoPrintOnSale,
    List<String>? sectionOrder,
    Map<String, bool>? enabledSections,
    String? logoPosition,
  }) {
    return MiniPrinterConfig(
      printerMode: printerMode ?? this.printerMode,
      selectedPrinterName: selectedPrinterName ?? this.selectedPrinterName,
      paperSize: paperSize ?? this.paperSize,
      receiptFormStyle: receiptFormStyle ?? this.receiptFormStyle,
      printerType: printerType ?? this.printerType,
      driverSetting: driverSetting ?? this.driverSetting,
      autoCutter: autoCutter ?? this.autoCutter,
      cashDrawer: cashDrawer ?? this.cashDrawer,
      cashDrawerType: cashDrawerType ?? this.cashDrawerType,
      cashDrawerPort: cashDrawerPort ?? this.cashDrawerPort,
      openDrawerCashOnly: openDrawerCashOnly ?? this.openDrawerCashOnly,
      textFormat: textFormat ?? this.textFormat,
      colorFormat: colorFormat ?? this.colorFormat,
      logoEnabled: logoEnabled ?? this.logoEnabled,
      logoPath: clearLogoPath ? null : (logoPath ?? this.logoPath),
      logoRatio: logoRatio ?? this.logoRatio,
      logoMonochrome: logoMonochrome ?? this.logoMonochrome,
      receiptNote: receiptNote ?? this.receiptNote,
      detailLinesCount: detailLinesCount ?? this.detailLinesCount,
      showCustomer: showCustomer ?? this.showCustomer,
      showItemCode: showItemCode ?? this.showItemCode,
      showStoreInfo: showStoreInfo ?? this.showStoreInfo,
      showCashierInfo: showCashierInfo ?? this.showCashierInfo,
      fontSize: fontSize ?? this.fontSize,
      boldHeader: boldHeader ?? this.boldHeader,
      boldTotal: boldTotal ?? this.boldTotal,
      textAlignment: textAlignment ?? this.textAlignment,
      lineSpacing: lineSpacing ?? this.lineSpacing,
      printMarginMm: printMarginMm ?? this.printMarginMm,
      headerText: headerText ?? this.headerText,
      footerText: footerText ?? this.footerText,
      showSubtotal: showSubtotal ?? this.showSubtotal,
      showDiscount: showDiscount ?? this.showDiscount,
      showTax: showTax ?? this.showTax,
      showTotal: showTotal ?? this.showTotal,
      showPayment: showPayment ?? this.showPayment,
      showChange: showChange ?? this.showChange,
      showBarcodeOrQr: showBarcodeOrQr ?? this.showBarcodeOrQr,
      cutMode: cutMode ?? this.cutMode,
      copies: copies ?? this.copies,
      autoPrintOnSale: autoPrintOnSale ?? this.autoPrintOnSale,
      sectionOrder: sectionOrder ?? this.sectionOrder,
      enabledSections: enabledSections ?? this.enabledSections,
      logoPosition: logoPosition ?? this.logoPosition,
    );
  }

  Map<String, dynamic> toJson() => {
        'printerMode': printerMode,
        'selectedPrinterName': selectedPrinterName,
        'paperSize': paperSize,
        'receiptFormStyle': receiptFormStyle,
        'printerType': printerType,
        'driverSetting': driverSetting,
        'autoCutter': autoCutter,
        'cashDrawer': cashDrawer,
        'cashDrawerType': cashDrawerType,
        'cashDrawerPort': cashDrawerPort,
        'openDrawerCashOnly': openDrawerCashOnly,
        'textFormat': textFormat,
        'colorFormat': colorFormat,
        'logoEnabled': logoEnabled,
        'logoPath': logoPath,
        'logoRatio': logoRatio,
        'logoMonochrome': logoMonochrome,
        'receiptNote': receiptNote,
        'detailLinesCount': detailLinesCount,
        'showCustomer': showCustomer,
        'showItemCode': showItemCode,
        'showStoreInfo': showStoreInfo,
        'showCashierInfo': showCashierInfo,
        'fontSize': fontSize,
        'boldHeader': boldHeader,
        'boldTotal': boldTotal,
        'textAlignment': textAlignment,
        'lineSpacing': lineSpacing,
        'printMarginMm': printMarginMm,
        'headerText': headerText,
        'footerText': footerText,
        'showSubtotal': showSubtotal,
        'showDiscount': showDiscount,
        'showTax': showTax,
        'showTotal': showTotal,
        'showPayment': showPayment,
        'showChange': showChange,
        'showBarcodeOrQr': showBarcodeOrQr,
        'cutMode': cutMode,
        'copies': copies,
        'autoPrintOnSale': autoPrintOnSale,
        'sectionOrder': sectionOrder,
        'enabledSections': enabledSections,
        'logoPosition': logoPosition,
      };

  factory MiniPrinterConfig.fromJson(Map<String, dynamic> json) {
    final rawSections = json['enabledSections'] as Map<String, dynamic>?;
    return MiniPrinterConfig(
      printerMode: json['printerMode'] as String? ?? 'Printer POS Bisa Disain',
      selectedPrinterName:
          json['selectedPrinterName'] as String? ?? 'Microsoft Print to PDF',
      paperSize: json['paperSize'] as String? ?? '40 Kolom (7mm)',
      receiptFormStyle: json['receiptFormStyle'] as String? ?? 'Standar Kasir',
      printerType: json['printerType'] as String? ?? 'Windows Printer Driver',
      driverSetting: json['driverSetting'] as String? ?? 'GDI Graphics',
      autoCutter: json['autoCutter'] as bool? ?? true,
      cashDrawer: json['cashDrawer'] as bool? ?? false,
      cashDrawerType: json['cashDrawerType'] as String? ?? 'RJ11 Kick (ESC p)',
      cashDrawerPort: json['cashDrawerPort'] as String? ?? 'USB001',
      openDrawerCashOnly: json['openDrawerCashOnly'] as bool? ?? true,
      textFormat: json['textFormat'] as String? ?? 'UTF-8',
      colorFormat: json['colorFormat'] as String? ?? 'Monokrom (1-bit)',
      logoEnabled: json['logoEnabled'] as bool? ?? true,
      logoPath: json['logoPath'] as String?,
      logoRatio: (json['logoRatio'] as num?)?.toDouble() ?? 0.65,
      logoMonochrome: json['logoMonochrome'] as bool? ?? true,
      receiptNote:
          json['receiptNote'] as String? ?? 'Terima kasih telah berbelanja!',
      detailLinesCount: json['detailLinesCount'] as int? ?? 2,
      showCustomer: json['showCustomer'] as bool? ?? true,
      showItemCode: json['showItemCode'] as bool? ?? false,
      showStoreInfo: json['showStoreInfo'] as bool? ?? true,
      showCashierInfo: json['showCashierInfo'] as bool? ?? true,
      fontSize: json['fontSize'] as String? ?? 'Normal (10pt)',
      boldHeader: json['boldHeader'] as bool? ?? true,
      boldTotal: json['boldTotal'] as bool? ?? true,
      textAlignment: json['textAlignment'] as String? ?? 'Tengah',
      lineSpacing: (json['lineSpacing'] as num?)?.toDouble() ?? 1.2,
      printMarginMm: json['printMarginMm'] as int? ?? 2,
      headerText: json['headerText'] as String? ?? 'ACARESTO STORE',
      footerText: json['footerText'] as String? ??
          'Barang yang sudah dibeli tidak dapat ditukar.',
      showSubtotal: json['showSubtotal'] as bool? ?? true,
      showDiscount: json['showDiscount'] as bool? ?? true,
      showTax: json['showTax'] as bool? ?? true,
      showTotal: json['showTotal'] as bool? ?? true,
      showPayment: json['showPayment'] as bool? ?? true,
      showChange: json['showChange'] as bool? ?? true,
      showBarcodeOrQr: json['showBarcodeOrQr'] as bool? ?? true,
      cutMode: json['cutMode'] as String? ?? 'Partial Cut',
      copies: json['copies'] as int? ?? 1,
      autoPrintOnSale: json['autoPrintOnSale'] as bool? ?? true,
      sectionOrder: (json['sectionOrder'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [
            'logo',
            'header',
            'meta',
            'items',
            'totals',
            'barcode',
            'footer',
          ],
      enabledSections: rawSections?.map(
            (k, v) => MapEntry(k, v as bool? ?? true),
          ) ??
          const {
            'logo': true,
            'header': true,
            'meta': true,
            'items': true,
            'totals': true,
            'barcode': true,
            'footer': true,
          },
      logoPosition: json['logoPosition'] as String? ?? 'Tengah',
    );
  }

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());
}

class PrintQueueItem {
  const PrintQueueItem({
    required this.id,
    required this.docType,
    required this.referenceNumber,
    required this.contentText,
    required this.status, // queued, printed
    required this.createdAt,
    this.errorMessage = '',
  });

  final String id;
  final String docType;
  final String referenceNumber;
  final String contentText;
  final String status;
  final DateTime createdAt;
  final String errorMessage;
}

