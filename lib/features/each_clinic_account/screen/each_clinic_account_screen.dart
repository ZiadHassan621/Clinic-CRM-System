import 'dart:io';

import 'package:clinic_erp_system_v3/features/each_clinic_account/model/each_clinic_account_model.dart';
import 'package:clinic_erp_system_v3/features/each_clinic_account/repo/each_clinic_account_repo.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class EachClinicAccountPage extends StatefulWidget {
  const EachClinicAccountPage({super.key});

  @override
  State<EachClinicAccountPage> createState() => _EachClinicAccountPageState();
}

class _EachClinicAccountPageState extends State<EachClinicAccountPage>
    with SingleTickerProviderStateMixin {
  // ── state ──────────────────────────────────────────────────
  List<EachClinicAccountModel> _clinics = [];
  List<EachClinicAccountModel> _filtered = [];
  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _isExporting = false;

  // filters
  DateTime? selectedDate;
  DateTime? selectedMonth;
  int? selectedYear;

  final TextEditingController _searchCtrl = TextEditingController();
  late final AnimationController _refreshCtrl;

  // ── theme ──────────────────────────────────────────────────
  static const List<Color> _gradient = [Color(0xFF134E4A), Color(0xFF0D9488)];
  static const Color _accent = Color(0xFF0D9488);
  static const Color _accentMid = Color(0xFF0F766E);
  static const Color _bg = Color(0xFFF0FDF9);
  static const Color _textDark = Color(0xFF134E4A);
  static const Color _textGrey = Color(0xFF718096);
  static const Color _border = Color(0xFFCCFBF1);

  // ── lifecycle ──────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _refreshCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _searchCtrl.addListener(_applyFilters);
    _load();
  }

  @override
  void dispose() {
    _refreshCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── data ───────────────────────────────────────────────────
  Future<void> _load() async {
    setState(() => _isLoading = true);
    _clinics = await EachClinicAccountRepo.instance.getAllEachClinicAccounts();
    _filtered = _clinics.toList();
    setState(() => _isLoading = false);
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    _refreshCtrl.repeat();
    _clinics = await EachClinicAccountRepo.instance.getAllEachClinicAccounts();
    _applyFilters();
    _refreshCtrl
      ..stop()
      ..reset();
    setState(() => _isRefreshing = false);
  }

  // ── filter logic ───────────────────────────────────────────
  void _applyFilters() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      _filtered = _clinics.where((c) {
        final matchName = q.isEmpty || c.name.toLowerCase().contains(q);
        final dateStr = c.createdAt;

        final matchDay =
            selectedDate == null ||
            dateStr.startsWith(
              '${selectedDate!.year}-'
              '${selectedDate!.month.toString().padLeft(2, '0')}-'
              '${selectedDate!.day.toString().padLeft(2, '0')}',
            );

        final matchMonth =
            selectedMonth == null ||
            dateStr.startsWith(
              '${selectedMonth!.year}-'
              '${selectedMonth!.month.toString().padLeft(2, '0')}',
            );

        final matchYear =
            selectedYear == null || dateStr.startsWith('$selectedYear');

        return matchName && matchDay && matchMonth && matchYear;
      }).toList();
    });
  }

  // ── date pickers ───────────────────────────────────────────
  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
      helpText: 'اختر اليوم',
      builder: (ctx, child) => _datepickerTheme(ctx, child),
    );
    if (picked != null) {
      setState(() {
        selectedDate = picked;
        selectedMonth = null;
        selectedYear = null;
      });
      _applyFilters();
    }
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedMonth ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
      helpText: 'اختر الشهر',
      fieldLabelText: 'الشهر / السنة',
      builder: (ctx, child) => _datepickerTheme(ctx, child),
    );
    if (picked != null) {
      setState(() {
        selectedMonth = DateTime(picked.year, picked.month);
        selectedDate = null;
        selectedYear = null;
      });
      _applyFilters();
    }
  }

  Widget _datepickerTheme(BuildContext ctx, Widget? child) {
    return Theme(
      data: ThemeData.light().copyWith(
        colorScheme: const ColorScheme.light(
          primary: _accent,
          onPrimary: Colors.white,
          surface: Colors.white,
        ),
        dialogBackgroundColor: Colors.white,
      ),
      child: child!,
    );
  }

  void _showYearPicker() {
    final years =
        _clinics
            .map((c) => int.tryParse(c.createdAt.substring(0, 4)))
            .whereType<int>()
            .toSet()
            .toList()
          ..sort((a, b) => b.compareTo(a));

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            _sheetHandle(),
            const SizedBox(height: 14),
            _sheetTitle('اختر السنة'),
            const Divider(height: 1),
            ListTile(
              leading: Icon(
                Icons.calendar_month_rounded,
                color: selectedYear == null ? _accent : _textGrey,
              ),
              title: const Text('جميع السنوات'),
              trailing: selectedYear == null
                  ? const Icon(Icons.check_circle_rounded, color: _accent)
                  : null,
              onTap: () {
                setState(() => selectedYear = null);
                _applyFilters();
                Navigator.pop(context);
              },
            ),
            const Divider(height: 1),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.4,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: years.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, indent: 16, endIndent: 16),
                itemBuilder: (_, i) {
                  final yr = years[i];
                  final sel = selectedYear == yr;
                  return ListTile(
                    leading: Icon(
                      Icons.event_rounded,
                      color: sel ? _accent : _textGrey,
                    ),
                    title: Text(
                      '$yr',
                      style: TextStyle(
                        color: sel ? _accent : const Color(0xFF1A202C),
                        fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    trailing: sel
                        ? const Icon(Icons.check_circle_rounded, color: _accent)
                        : null,
                    onTap: () {
                      setState(() {
                        selectedYear = yr;
                        selectedDate = null;
                        selectedMonth = null;
                      });
                      _applyFilters();
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // ── filter helpers ─────────────────────────────────────────
  bool get _hasActiveFilters =>
      selectedDate != null ||
      selectedMonth != null ||
      selectedYear != null ||
      _searchCtrl.text.isNotEmpty;

  void _resetFilters() {
    setState(() {
      selectedDate = null;
      selectedMonth = null;
      selectedYear = null;
    });
    _searchCtrl.clear();
    _applyFilters();
  }

  // ── totals ─────────────────────────────────────────────────
  double get _grandTotal => _filtered.fold(0.0, (s, c) => s + c.totalAmount);

  // ── export ─────────────────────────────────────────────────
  Future<String?> _askFileName() async {
    final now = DateTime.now();
    final defaultName =
        'حساب_العيادات_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final ctrl = TextEditingController(text: defaultName);

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _accent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.drive_file_rename_outline_rounded,
                      color: _accent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'اسم الملف',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _textDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                textAlign: TextAlign.right,
                autofocus: true,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'أدخل اسم الملف...',
                  hintStyle: const TextStyle(
                    color: Color(0xFFA0AEC0),
                    fontSize: 13,
                  ),
                  suffixText: '.xlsx',
                  suffixStyle: const TextStyle(
                    color: _accent,
                    fontWeight: FontWeight.bold,
                  ),
                  filled: true,
                  fillColor: _bg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _accent),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        side: const BorderSide(color: _border),
                        foregroundColor: const Color(0xFF4A5568),
                      ),
                      child: const Text(
                        'إلغاء',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final name = ctrl.text.trim();
                        if (name.isNotEmpty) Navigator.pop(ctx, name);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'تصدير',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    ctrl.dispose();
    return result;
  }

  Future<void> _export() async {
    final data = _filtered.isNotEmpty ? _filtered : _clinics;
    if (data.isEmpty) return;

    final fileName = await _askFileName();
    if (fileName == null) return;

    setState(() => _isExporting = true);
    try {
      var excel = Excel.createExcel();
      Sheet sheet = excel['ClinicAccounts'];

      final headerStyle = CellStyle(
        bold: true,
        fontSize: 12,
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final normalStyle = CellStyle(
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
      final totalStyle = CellStyle(
        bold: true,
        fontSize: 12,
        horizontalAlign: HorizontalAlign.Center,
      );

      final headers = [
        'رقم العيادة',
        'اسم العيادة',
        'إجمالي الفواتير',
        'التاريخ',
      ];
      sheet.appendRow(headers.map((e) => TextCellValue(e)).toList());
      for (int col = 0; col < headers.length; col++) {
        sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
                .cellStyle =
            headerStyle;
      }

      int rowIndex = 1;
      for (var c in data) {
        sheet.appendRow([
          TextCellValue(c.id),
          TextCellValue(c.name),
          DoubleCellValue(c.totalAmount),
          TextCellValue(c.createdAt),
        ]);
        for (int col = 0; col < headers.length; col++) {
          sheet
                  .cell(
                    CellIndex.indexByColumnRow(
                      columnIndex: col,
                      rowIndex: rowIndex,
                    ),
                  )
                  .cellStyle =
              normalStyle;
        }
        rowIndex++;
      }

      sheet.appendRow([]);
      rowIndex++;
      sheet.appendRow([
        TextCellValue(''),
        TextCellValue('الإجمالي'),
        DoubleCellValue(_grandTotal),
        TextCellValue(''),
      ]);
      for (int col = 1; col <= 2; col++) {
        sheet
                .cell(
                  CellIndex.indexByColumnRow(
                    columnIndex: col,
                    rowIndex: rowIndex,
                  ),
                )
                .cellStyle =
            totalStyle;
      }

      for (int i = 0; i < headers.length; i++) {
        sheet.setColumnAutoFit(i);
      }

      String desktopPath;
      if (Platform.isWindows) {
        desktopPath = '${Platform.environment['USERPROFILE']}\\Desktop';
      } else if (Platform.isLinux || Platform.isMacOS) {
        desktopPath = '${Platform.environment['HOME']}/Desktop';
      } else {
        final dir = await getApplicationDocumentsDirectory();
        desktopPath = dir.path;
      }

      final filePath = '$desktopPath/$fileName.xlsx';
      File(filePath)
        ..createSync(recursive: true)
        ..writeAsBytesSync(excel.encode()!);

      if (mounted) {
        _showSnack('✅ تم التصدير:\n$filePath', const Color(0xFF134E4A));
      }
    } catch (e) {
      if (mounted) {
        _showSnack('❌ خطأ: $e', const Color(0xFFE53E3E));
      }
    }
    setState(() => _isExporting = false);
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.right),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: _buildAppBar(),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: _accent))
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryCard(),
                    const SizedBox(height: 16),
                    _buildFilterPanel(),
                    const SizedBox(height: 12),
                    _buildListHeader(),
                    const SizedBox(height: 12),
                    Expanded(child: _buildClinicList()),
                  ],
                ),
              ),
      ),
    );
  }

  // ── app bar ────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: const Color(0xFFE2E8F0)),
      ),
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: _textDark,
          size: 18,
        ),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: _gradient),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.domain_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'حساب كل عيادة',
            style: TextStyle(
              color: _textDark,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ── summary card ───────────────────────────────────────────
  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: _gradient,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _accent.withOpacity(0.3),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.account_balance_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'إجمالي الفواتير - جميع العيادات',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_grandTotal.toStringAsFixed(2)} ج.م',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Text(
                  '${_filtered.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'عيادة',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── filter panel ───────────────────────────────────────────
  Widget _buildFilterPanel() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // ── search ──
          SizedBox(
            width: 220,
            height: 44,
            child: TextField(
              controller: _searchCtrl,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'بحث باسم العيادة...',
                hintStyle: const TextStyle(
                  color: Color(0xFFA0AEC0),
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _textGrey,
                  size: 18,
                ),
                filled: true,
                fillColor: _bg,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _accent),
                ),
              ),
            ),
          ),

          // ── filter by day ──
          _filterButton(
            icon: Icons.calendar_today_rounded,
            label: selectedDate == null
                ? 'تصفية باليوم'
                : '${selectedDate!.year}-'
                      '${selectedDate!.month.toString().padLeft(2, '0')}-'
                      '${selectedDate!.day.toString().padLeft(2, '0')}',
            active: selectedDate != null,
            onTap: _pickDay,
          ),

          // ── filter by month ──
          _filterButton(
            icon: Icons.date_range_rounded,
            label: selectedMonth == null
                ? 'تصفية بالشهر'
                : '${selectedMonth!.year}-'
                      '${selectedMonth!.month.toString().padLeft(2, '0')}',
            active: selectedMonth != null,
            onTap: _pickMonth,
          ),

          // ── filter by year ──
          _filterButton(
            icon: Icons.calendar_month_rounded,
            label: selectedYear == null ? 'تصفية بالسنة' : '$selectedYear',
            active: selectedYear != null,
            onTap: _showYearPicker,
          ),

          // ── clear filters ──
          if (_hasActiveFilters)
            TextButton.icon(
              onPressed: _resetFilters,
              icon: const Icon(Icons.close_rounded, size: 15),
              label: const Text('مسح الفلاتر', style: TextStyle(fontSize: 13)),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFE53E3E),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
              ),
            ),

          // ── export ──
          ElevatedButton.icon(
            onPressed: _isExporting ? null : _export,
            icon: _isExporting
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.file_download_rounded, size: 18),
            label: Text(
              _isExporting ? 'جاري التصدير...' : 'تصدير Excel',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _accent,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _accent.withOpacity(0.6),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── reusable filter button ─────────────────────────────────
  Widget _filterButton({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 15),
      label: Text(
        label,
        style: const TextStyle(fontSize: 13),
        overflow: TextOverflow.ellipsis,
      ),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: active ? _accent : const Color(0xFFE2E8F0)),
        foregroundColor: active ? _accent : const Color(0xFF4A5568),
        backgroundColor: active ? _accent.withOpacity(0.05) : null,
      ),
    );
  }

  // ── list header ────────────────────────────────────────────
  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'العيادات',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: _textDark,
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: _accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _filtered.length != _clinics.length
                ? '${_filtered.length} / ${_clinics.length}'
                : '${_filtered.length}',
            style: const TextStyle(
              color: _accent,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        const Spacer(),
        // animated refresh button
        AnimatedBuilder(
          animation: _refreshCtrl,
          builder: (_, child) => Transform.rotate(
            angle: _refreshCtrl.value * 2 * 3.14159,
            child: child,
          ),
          child: IconButton(
            onPressed: _isRefreshing ? null : _refresh,
            tooltip: 'تحديث',
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _isRefreshing ? _accent.withOpacity(0.1) : _bg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.refresh_rounded,
                color: _isRefreshing ? _accent : _textGrey,
                size: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── clinic list ────────────────────────────────────────────
  Widget _buildClinicList() {
    if (_filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.domain_outlined, size: 72, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              _hasActiveFilters
                  ? 'لا توجد نتائج للفلتر المحدد'
                  : 'لا توجد عيادات',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
            if (_hasActiveFilters) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(Icons.close_rounded, size: 16),
                label: const Text('مسح الفلاتر'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFE53E3E),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _filtered.length,
      itemBuilder: (context, index) =>
          _buildClinicCard(_filtered[index], index),
    );
  }

  // ── clinic card ────────────────────────────────────────────
  Widget _buildClinicCard(EachClinicAccountModel clinic, int index) {
    final isEven = index % 2 == 0;
    final cardAccent = isEven ? _accent : _accentMid;
    final bgTint = isEven ? const Color(0xFFCCFBF1) : const Color(0xFFB2F5EA);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {}, // hook up detail navigation here
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // ── icon + rank badge ──
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: bgTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.domain_rounded,
                        color: cardAccent,
                        size: 24,
                      ),
                    ),
                    Positioned(
                      top: -6,
                      right: -6,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: cardAccent,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),

                // ── name + id + date ──
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        clinic.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: _textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _tag(
                            Icons.tag_rounded,
                            'كود: ${clinic.id}',
                            _textGrey,
                          ),
                          _tag(
                            Icons.calendar_today_rounded,
                            clinic.createdAt,
                            _accent,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // ── total amount ──
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'إجمالي الفواتير',
                      style: TextStyle(fontSize: 11, color: _textGrey),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            cardAccent.withOpacity(0.15),
                            cardAccent.withOpacity(0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${clinic.totalAmount.toStringAsFixed(2)} ج.م',
                        style: TextStyle(
                          color: cardAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── tag helper ─────────────────────────────────────────────
  Widget _tag(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ── bottom sheet helpers ────────────────────────────────────
  Widget _sheetHandle() => Center(
    child: Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );

  Widget _sheetTitle(String text) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    child: Align(
      alignment: Alignment.centerRight,
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1A202C),
        ),
      ),
    ),
  );
}
