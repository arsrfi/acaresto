import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/printer_models.dart';
import '../state/restaurant_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/acaresto_logo.dart';

class MiniPrinterScreen extends StatefulWidget {
  const MiniPrinterScreen({super.key, required this.controller});

  final RestaurantController controller;

  @override
  State<MiniPrinterScreen> createState() => _MiniPrinterScreenState();
}

class _MiniPrinterScreenState extends State<MiniPrinterScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  DocumentPrintType _selectedDocType = DocumentPrintType.notaKasir;
  late MiniPrinterConfig _cfg;

  List<String> _detectedPrinters = ['Microsoft Print to PDF'];
  bool _detecting = false;
  bool _printing = false;
  String? _statusMessage;
  bool _statusOk = true;

  late TextEditingController _noteCtrl;
  late TextEditingController _headerCtrl;
  late TextEditingController _footerCtrl;
  late TextEditingController _logoPathCtrl;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _cfg = widget.controller.getPrinterConfig(_selectedDocType);
    _noteCtrl = TextEditingController(text: _cfg.receiptNote);
    _headerCtrl = TextEditingController(text: _cfg.headerText);
    _footerCtrl = TextEditingController(text: _cfg.footerText);
    _logoPathCtrl = TextEditingController(text: _cfg.logoPath ?? '');
    _detectPrinters();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _noteCtrl.dispose();
    _headerCtrl.dispose();
    _footerCtrl.dispose();
    _logoPathCtrl.dispose();
    super.dispose();
  }

  void _loadDocType(DocumentPrintType type) {
    setState(() {
      _selectedDocType = type;
      _cfg = widget.controller.getPrinterConfig(type);
      _noteCtrl.text = _cfg.receiptNote;
      _headerCtrl.text = _cfg.headerText;
      _footerCtrl.text = _cfg.footerText;
      _logoPathCtrl.text = _cfg.logoPath ?? '';
    });
  }

  Future<void> _detectPrinters() async {
    setState(() => _detecting = true);
    final list = await widget.controller.printerService.detectPrinters();
    if (mounted) {
      setState(() {
        _detectedPrinters = list;
        if (!_detectedPrinters.contains(_cfg.selectedPrinterName) &&
            _detectedPrinters.isNotEmpty) {
          _cfg = _cfg.copyWith(selectedPrinterName: _detectedPrinters.first);
        }
        _detecting = false;
      });
    }
  }

  Future<void> _testConnection() async {
    final res = await widget.controller.printerService
        .testConnection(_cfg.selectedPrinterName);
    if (mounted) {
      setState(() {
        _statusMessage = res.message;
        _statusOk = res.ok;
      });
    }
  }

  Future<void> _testPrint() async {
    setState(() => _printing = true);
    final text = widget.controller.printerService.formatSampleTestReceipt(
      config: _cfg,
      company: widget.controller.companyProfile,
      docType: _selectedDocType,
    );
    final res = await widget.controller.printerService.printTextDocument(
      config: _cfg,
      content: text,
    );
    if (mounted) {
      setState(() {
        _printing = false;
        _statusMessage = res.message;
        _statusOk = res.ok;
      });
    }
  }

  Future<void> _downloadDesign() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'AcaResto', 'printer_templates'));
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final file = File(p.join(dir.path, '${_selectedDocType.key}_template.json'));
    await file.writeAsString(_cfg.toPrettyJson());
    if (mounted) {
      setState(() {
        _statusMessage = 'Desain disimpan ke ${file.path}';
        _statusOk = true;
      });
    }
  }

  Future<void> _uploadDesign() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'AcaResto', 'printer_templates'));
    final file = File(p.join(dir.path, '${_selectedDocType.key}_template.json'));
    if (!file.existsSync()) {
      setState(() {
        _statusMessage =
            'Template ${p.basename(file.path)} belum ada. Gunakan Download Desain terlebih dahulu.';
        _statusOk = false;
      });
      return;
    }
    final raw = await file.readAsString();
    final parsed =
        MiniPrinterConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    setState(() {
      _cfg = parsed;
      _noteCtrl.text = _cfg.receiptNote;
      _headerCtrl.text = _cfg.headerText;
      _footerCtrl.text = _cfg.footerText;
      _logoPathCtrl.text = _cfg.logoPath ?? '';
      _statusMessage = 'Desain berhasil dimuat dari ${p.basename(file.path)}';
      _statusOk = true;
    });
  }

  Future<void> _saveConfig() async {
    final updated = _cfg.copyWith(
      receiptNote: _noteCtrl.text.trim(),
      headerText: _headerCtrl.text.trim(),
      footerText: _footerCtrl.text.trim(),
      logoPath: _logoPathCtrl.text.trim().isEmpty
          ? null
          : _logoPathCtrl.text.trim(),
      clearLogoPath: _logoPathCtrl.text.trim().isEmpty,
    );
    await widget.controller.savePrinterConfig(_selectedDocType, updated);
    if (mounted) {
      setState(() {
        _cfg = updated;
        _statusMessage =
            'Pengaturan ${_selectedDocType.label} disimpan ke ${widget.controller.activeDatabase}.';
        _statusOk = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ctrl = widget.controller;
    final isWide = MediaQuery.sizeOf(context).width >= 1080;

    return Column(
      children: [
        // Top Header + Operational Buttons
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 14),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
            border: Border(bottom: BorderSide(color: theme.dividerColor)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pengaturan  ›  Perangkat  ›  Mini Printer',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Mini Printer POS',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 18),
                      SizedBox(
                        width: 230,
                        child: DropdownButtonFormField<DocumentPrintType>(
                          initialValue: _selectedDocType,
                          isDense: true,
                          decoration: const InputDecoration(
                            labelText: 'Jenis Nota / Dokumen',
                          ),
                          items: DocumentPrintType.values
                              .map((t) => DropdownMenuItem(
                                    value: t,
                                    child: Text(t.label),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) _loadDocType(v);
                          },
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _testConnection,
                        child: const Text('Test Connection'),
                      ),
                      OutlinedButton(
                        onPressed: _printing ? null : _testPrint,
                        child: Text(_printing ? 'Mencetak...' : 'Test Print'),
                      ),
                      OutlinedButton(
                        onPressed: _downloadDesign,
                        child: const Text('Download Desain'),
                      ),
                      OutlinedButton(
                        onPressed: _uploadDesign,
                        child: const Text('Upload Desain'),
                      ),
                      FilledButton(
                        onPressed: _saveConfig,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Simpan'),
                      ),
                      OutlinedButton(
                        onPressed: () => ctrl.selectMenu('dashboard'),
                        child: const Text('Tutup'),
                      ),
                    ],
                  ),
                ],
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: (_statusOk ? AppTheme.secondary : AppTheme.danger)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _statusMessage!,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: _statusOk ? AppTheme.secondary : AppTheme.danger,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: const [
                  Tab(text: 'Pengaturan 1'),
                  Tab(text: 'Pengaturan 2 & Template Designer'),
                ],
              ),
            ],
          ),
        ),

        // Main Two-Column Body
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left: Settings Tabs
              Expanded(
                flex: 3,
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildTab1(theme, isDark),
                    _buildTab2(theme, isDark),
                  ],
                ),
              ),

              // Right: Live Preview + Print Queue
              if (isWide)
                SizedBox(
                  width: 390,
                  child: _buildPreviewColumn(theme, isDark, ctrl),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTab1(ThemeData theme, bool isDark) {
    final printerList = _detectedPrinters.contains(_cfg.selectedPrinterName)
        ? _detectedPrinters
        : [_cfg.selectedPrinterName, ..._detectedPrinters];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section(
            theme,
            isDark,
            '1. Konfigurasi Printer',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _cfg.printerMode,
                  decoration: const InputDecoration(labelText: 'Mode Printer'),
                  items: const [
                    'Printer POS Bisa Disain',
                    'Printer POS Umum',
                    'Backoffice Printer',
                  ]
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _cfg = _cfg.copyWith(printerMode: v));
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _cfg.selectedPrinterName,
                        isExpanded: true,
                        decoration:
                            const InputDecoration(labelText: 'Perangkat Printer'),
                        items: printerList
                            .map((p) =>
                                DropdownMenuItem(value: p, child: Text(p)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() =>
                                _cfg = _cfg.copyWith(selectedPrinterName: v));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: _detecting ? null : _detectPrinters,
                      child: Text(_detecting ? 'Deteksi...' : 'Refresh Printer'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _cfg.paperSize,
                        decoration:
                            const InputDecoration(labelText: 'Ukuran Kertas'),
                        items: const [
                          '32 Kolom (5.5mm)',
                          '40 Kolom (7mm)',
                          '48 Kolom (8.5mm)',
                          'Thermal 58mm',
                          'Thermal 80mm',
                        ]
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _cfg = _cfg.copyWith(paperSize: v));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _cfg.receiptFormStyle,
                        decoration: const InputDecoration(
                            labelText: 'Bentuk Nota Kasir'),
                        items: const [
                          'Standar Kasir',
                          'Ringkas',
                          'Detail Lengkap',
                        ]
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(
                                () => _cfg = _cfg.copyWith(receiptFormStyle: v));
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _cfg.printerType,
                        decoration:
                            const InputDecoration(labelText: 'Tipe Printer'),
                        items: const [
                          'Generic ESC/POS',
                          'Windows Printer Driver',
                          'Driver Khusus Thermal',
                        ]
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(
                                () => _cfg = _cfg.copyWith(printerType: v));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _cfg.driverSetting,
                        decoration: const InputDecoration(
                            labelText: 'Pengaturan Driver'),
                        items: const [
                          'RAW / Text Only',
                          'GDI Graphics',
                          'ESC/POS Direct',
                        ]
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(
                                () => _cfg = _cfg.copyWith(driverSetting: v));
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _section(
            theme,
            isDark,
            '2. Pengaturan Perangkat (Cutter & Cash Drawer)',
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Auto Cutter'),
                        value: _cfg.autoCutter,
                        onChanged: (v) =>
                            setState(() => _cfg = _cfg.copyWith(autoCutter: v)),
                      ),
                    ),
                    Expanded(
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Cash Drawer'),
                        value: _cfg.cashDrawer,
                        onChanged: (v) =>
                            setState(() => _cfg = _cfg.copyWith(cashDrawer: v)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _cfg.cashDrawerType,
                        decoration: const InputDecoration(
                            labelText: 'Tipe Cash Drawer'),
                        items: const [
                          'RJ11 Kick (ESC p)',
                          'USB Trigger',
                          'Serial COM',
                        ]
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(
                                () => _cfg = _cfg.copyWith(cashDrawerType: v));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _cfg.cashDrawerPort,
                        decoration: const InputDecoration(
                            labelText: 'Cash Drawer Port'),
                        items: const ['COM1', 'COM2', 'USB001', 'LPT1']
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(
                                () => _cfg = _cfg.copyWith(cashDrawerPort: v));
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                      'Otomatis buka Cash Drawer hanya saat pembayaran tunai'),
                  value: _cfg.openDrawerCashOnly,
                  onChanged: (v) => setState(
                      () => _cfg = _cfg.copyWith(openDrawerCashOnly: v ?? true)),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _cfg.textFormat,
                        decoration:
                            const InputDecoration(labelText: 'Format Teks'),
                        items: const ['ASCII / Normal', 'UTF-8', 'Codepage 850']
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _cfg = _cfg.copyWith(textFormat: v));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _cfg.colorFormat,
                        decoration:
                            const InputDecoration(labelText: 'Format Warna'),
                        items: const [
                          'Monokrom (1-bit)',
                          'Grayscale',
                          'Thermal Hitam-Putih',
                        ]
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(
                                () => _cfg = _cfg.copyWith(colorFormat: v));
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _section(
            theme,
            isDark,
            '3. Identitas dan Logo Mini Printer POS',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aktifkan Logo Mini Printer POS'),
                  value: _cfg.logoEnabled,
                  onChanged: (v) =>
                      setState(() => _cfg = _cfg.copyWith(logoEnabled: v)),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                      'Konversi logo menjadi bitmap hitam putih (Thermal)'),
                  value: _cfg.logoMonochrome,
                  onChanged: (v) => setState(
                      () => _cfg = _cfg.copyWith(logoMonochrome: v ?? true)),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _logoPathCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Path File Logo (Kosongkan = Logo Acaresto)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: () {
                        _logoPathCtrl.clear();
                        setState(() => _cfg = _cfg.copyWith(clearLogoPath: true));
                      },
                      child: const Text('Hapus Logo'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Rasio Ukuran Logo: ${(_cfg.logoRatio * 100).round()}%'),
                Slider(
                  value: _cfg.logoRatio,
                  min: 0.3,
                  max: 1.0,
                  divisions: 7,
                  onChanged: (v) =>
                      setState(() => _cfg = _cfg.copyWith(logoRatio: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _section(
            theme,
            isDark,
            '4. Pengaturan Nota Kasir',
            Column(
              children: [
                TextField(
                  controller: _noteCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Keterangan Nota'),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: _cfg.detailLinesCount,
                  decoration: const InputDecoration(
                      labelText: 'Jumlah Baris Detail Item Barang'),
                  items: const [1, 2, 3]
                      .map((n) => DropdownMenuItem(
                            value: n,
                            child: Text('$n Baris per Item'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(
                          () => _cfg = _cfg.copyWith(detailLinesCount: v));
                    }
                  },
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilkan Pelanggan'),
                  value: _cfg.showCustomer,
                  onChanged: (v) => setState(
                      () => _cfg = _cfg.copyWith(showCustomer: v ?? true)),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilkan Nomor / Kode Barang'),
                  value: _cfg.showItemCode,
                  onChanged: (v) => setState(
                      () => _cfg = _cfg.copyWith(showItemCode: v ?? false)),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilkan Informasi Toko'),
                  value: _cfg.showStoreInfo,
                  onChanged: (v) => setState(
                      () => _cfg = _cfg.copyWith(showStoreInfo: v ?? true)),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilkan Informasi Kasir'),
                  value: _cfg.showCashierInfo,
                  onChanged: (v) => setState(
                      () => _cfg = _cfg.copyWith(showCashierInfo: v ?? true)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab2(ThemeData theme, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section(
            theme,
            isDark,
            'Pengaturan Lanjutan & Format Cetak',
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _cfg.fontSize,
                        decoration:
                            const InputDecoration(labelText: 'Ukuran Font'),
                        items: const [
                          'Kecil (8pt)',
                          'Normal (10pt)',
                          'Besar (12pt)',
                        ]
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _cfg = _cfg.copyWith(fontSize: v));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _cfg.textAlignment,
                        decoration:
                            const InputDecoration(labelText: 'Alignment Teks'),
                        items: const ['Kiri', 'Tengah', 'Kanan']
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(
                                () => _cfg = _cfg.copyWith(textAlignment: v));
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<double>(
                        initialValue: _cfg.lineSpacing,
                        decoration: const InputDecoration(
                            labelText: 'Jarak Antarbaris'),
                        items: const [1.0, 1.2, 1.4, 1.6]
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text('${s}x')))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(
                                () => _cfg = _cfg.copyWith(lineSpacing: v));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _cfg.printMarginMm,
                        decoration:
                            const InputDecoration(labelText: 'Margin Cetak'),
                        items: const [0, 2, 4, 6, 8]
                            .map((m) => DropdownMenuItem(
                                value: m, child: Text('$m mm')))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(
                                () => _cfg = _cfg.copyWith(printMarginMm: v));
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _cfg.copies,
                        decoration:
                            const InputDecoration(labelText: 'Jumlah Salinan'),
                        items: const [1, 2, 3, 4, 5]
                            .map((c) => DropdownMenuItem(
                                value: c, child: Text('$c Salinan')))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() => _cfg = _cfg.copyWith(copies: v));
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _cfg.cutMode,
                  decoration: const InputDecoration(
                      labelText: 'Pengaturan Pemotongan Kertas'),
                  items: const ['Full Cut', 'Partial Cut', 'No Cut']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _cfg = _cfg.copyWith(cutMode: v));
                    }
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                    controller: _headerCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Header Nota')),
                const SizedBox(height: 14),
                TextField(
                    controller: _footerCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Footer Nota')),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cetak Otomatis Setelah Transaksi Kasir'),
                  value: _cfg.autoPrintOnSale,
                  onChanged: (v) =>
                      setState(() => _cfg = _cfg.copyWith(autoPrintOnSale: v)),
                ),
                Wrap(
                  spacing: 12,
                  children: [
                    _check('Bold Header', _cfg.boldHeader,
                        (v) => _cfg = _cfg.copyWith(boldHeader: v)),
                    _check('Bold Total', _cfg.boldTotal,
                        (v) => _cfg = _cfg.copyWith(boldTotal: v)),
                    _check('Subtotal', _cfg.showSubtotal,
                        (v) => _cfg = _cfg.copyWith(showSubtotal: v)),
                    _check('Diskon', _cfg.showDiscount,
                        (v) => _cfg = _cfg.copyWith(showDiscount: v)),
                    _check('Pajak', _cfg.showTax,
                        (v) => _cfg = _cfg.copyWith(showTax: v)),
                    _check('Total', _cfg.showTotal,
                        (v) => _cfg = _cfg.copyWith(showTotal: v)),
                    _check('Pembayaran', _cfg.showPayment,
                        (v) => _cfg = _cfg.copyWith(showPayment: v)),
                    _check('Kembalian', _cfg.showChange,
                        (v) => _cfg = _cfg.copyWith(showChange: v)),
                    _check('Barcode / QR', _cfg.showBarcodeOrQr,
                        (v) => _cfg = _cfg.copyWith(showBarcodeOrQr: v)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _section(
            theme,
            isDark,
            'Template Designer (Urutan & Visibilitas Elemen)',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _cfg.logoPosition,
                  decoration: const InputDecoration(labelText: 'Posisi Logo'),
                  items: const ['Kiri', 'Tengah', 'Kanan']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _cfg = _cfg.copyWith(logoPosition: v));
                    }
                  },
                ),
                const SizedBox(height: 12),
                ...List.generate(_cfg.sectionOrder.length, (idx) {
                  final key = _cfg.sectionOrder[idx];
                  final enabled = _cfg.enabledSections[key] ?? true;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Checkbox(
                      value: enabled,
                      onChanged: (v) {
                        final map = Map<String, bool>.from(_cfg.enabledSections);
                        map[key] = v ?? true;
                        setState(
                            () => _cfg = _cfg.copyWith(enabledSections: map));
                      },
                    ),
                    title: Text(key.toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: idx == 0
                              ? null
                              : () => _moveSection(idx, idx - 1),
                          child: const Text('Naik'),
                        ),
                        TextButton(
                          onPressed: idx == _cfg.sectionOrder.length - 1
                              ? null
                              : () => _moveSection(idx, idx + 1),
                          child: const Text('Turun'),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _moveSection(int from, int to) {
    final list = List<String>.from(_cfg.sectionOrder);
    final item = list.removeAt(from);
    list.insert(to, item);
    setState(() => _cfg = _cfg.copyWith(sectionOrder: list));
  }

  Widget _check(String label, bool val, MiniPrinterConfig Function(bool) updater) {
    return FilterChip(
      label: Text(label),
      selected: val,
      onSelected: (v) => setState(() => _cfg = updater(v)),
    );
  }

  Widget _buildPreviewColumn(
    ThemeData theme,
    bool isDark,
    RestaurantController ctrl,
  ) {
    final previewText = ctrl.printerService.formatSampleTestReceipt(
      config: _cfg.copyWith(
        receiptNote: _noteCtrl.text,
        headerText: _headerCtrl.text,
        footerText: _footerCtrl.text,
      ),
      company: ctrl.companyProfile,
      docType: _selectedDocType,
    );

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        border: Border(left: BorderSide(color: theme.dividerColor)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Preview Nota (${_cfg.paperSize})',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(14 + _cfg.printMarginMm.toDouble()),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black12),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_cfg.logoEnabled)
                      Align(
                        alignment: _cfg.logoPosition == 'Kiri'
                            ? Alignment.centerLeft
                            : (_cfg.logoPosition == 'Kanan'
                                ? Alignment.centerRight
                                : Alignment.center),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ColorFiltered(
                            colorFilter: _cfg.logoMonochrome
                                ? const ColorFilter.mode(
                                    Colors.grey, BlendMode.saturation)
                                : const ColorFilter.mode(
                                    Colors.transparent, BlendMode.dst),
                            child: AcarestoLogo(height: 36 * _cfg.logoRatio),
                          ),
                        ),
                      ),
                    Text(
                      previewText,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: Colors.black87,
                        height: _cfg.lineSpacing,
                        fontWeight: FontWeight.w400,
                        fontSize: _cfg.fontSize.startsWith('Kecil')
                            ? 10.5
                            : (_cfg.fontSize.startsWith('Besar') ? 13 : 11.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (ctrl.pendingPrintQueue.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'Antrean Cetak Offline (${ctrl.pendingPrintQueue.length})',
              style: const TextStyle(
                  fontWeight: FontWeight.w800, color: AppTheme.accentGold),
            ),
            const SizedBox(height: 6),
            ...ctrl.pendingPrintQueue.take(3).map((q) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(q.referenceNumber),
                  trailing: TextButton(
                    onPressed: () => ctrl.retryPrintQueueItem(q),
                    child: const Text('Cetak Ulang'),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _section(
    ThemeData theme,
    bool isDark,
    String title,
    Widget child,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

