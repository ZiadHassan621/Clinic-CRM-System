import 'dart:io';

import 'package:clinic_erp_system_v3/features/clinic_account/model/clinic_account_model.dart';
import 'package:clinic_erp_system_v3/features/clinic_account/repo/clinic_account_repo.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class ClinicAccountPage extends StatefulWidget {
  const ClinicAccountPage({super.key});

  @override
  State<ClinicAccountPage> createState() => _ClinicAccountPageState();
}

class _ClinicAccountPageState extends State<ClinicAccountPage> {
  // ── data ───────────────────────────────────────────────────────────────────
  List<ClinicAccountModel> _all = [];
  List<ClinicAccountModel> _filtered = [];

  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _isExporting = false;

  // ── filters ────────────────────────────────────────────────────────────────
  final TextEditingController _searchController = TextEditingController();
  DateTime? _selectedDate;
  DateTime? _selectedMonth;
  int? _selectedYear;

  // ── palette ────────────────────────────────────────────────────────────────
  static const Color _primary = Color(0xFFB7791F);
  static const Color _primaryDark = Color(0xFF744210);
  static const Color _primaryLight = Color(0xFFFFF8E7);
  static const Color _green = Color(0xFF276749);
  static const Color _greenLight = Color(0xFFF0FFF4);
  static const Color _textDark = Color(0xFF1A202C);
  static const Color _textMid = Color(0xFF4A5568);
  static const Color _textLight = Color(0xFF718096);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _bg = Color(0xFFF7FAFC);
  static const Color _red = Color(0xFFE53E3E);

  // ── lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _searchController.addListener(_applyFilters);
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ── data ───────────────────────────────────────────────────────────────────
  Future<void> _load() async {
    setState(() => _isLoading = true);
    final list = await ClinicAccountRepo.instance.getAllClinicAccounts();
    setState(() {
      _all = list;
      _filtered = List.from(list);
      _isLoading = false;
    });
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    final list = await ClinicAccountRepo.instance.getAllClinicAccounts();
    setState(() {
      _all = list;
      _isRefreshing = false;
    });
    _applyFilters();
  }

  // ── filters ────────────────────────────────────────────────────────────────
  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filtered = _all.where((r) {
        // r.createdAt comes from the DB as a string e.g. "2024-03-15 10:30:00"
        // We normalise to just the date portion for matching.
        final dateStr = r.createdAt.length >= 10
            ? r.createdAt.substring(0, 10)
            : r.createdAt;

        final matchSearch =
            query.isEmpty || r.invoiceNo.toLowerCase().contains(query);

        final matchDate =
            _selectedDate == null ||
            dateStr ==
                "${_selectedDate!.year}-"
                    "${_selectedDate!.month.toString().padLeft(2, '0')}-"
                    "${_selectedDate!.day.toString().padLeft(2, '0')}";

        final matchMonth =
            _selectedMonth == null ||
            dateStr.startsWith(
              "${_selectedMonth!.year}-"
              "${_selectedMonth!.month.toString().padLeft(2, '0')}",
            );

        final matchYear =
            _selectedYear == null || dateStr.startsWith('$_selectedYear');

        return matchSearch && matchDate && matchMonth && matchYear;
      }).toList();
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _selectedMonth = null;
        _selectedYear = null;
      });
      _applyFilters();
    }
  }

  /// Shows a date-picker and uses only the year+month part (day is ignored).
  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
      helpText: 'اختر الشهر',
      fieldLabelText: 'الشهر',
    );
    if (picked != null) {
      setState(() {
        _selectedMonth = DateTime(picked.year, picked.month);
        _selectedDate = null;
        _selectedYear = null;
      });
      _applyFilters();
    }
  }

  void _resetFilters() {
    setState(() {
      _selectedDate = null;
      _selectedMonth = null;
      _selectedYear = null;
    });
    _searchController.clear();
    // _applyFilters is triggered by the listener on _searchController.clear()
    // but we also call it directly to handle the date/month/year reset.
    _applyFilters();
  }

  bool get _hasFilters =>
      _selectedDate != null ||
      _selectedMonth != null ||
      _selectedYear != null ||
      _searchController.text.isNotEmpty;

  List<int> get _availableYears {
    final years = _all
        .map((e) => int.tryParse(e.createdAt.substring(0, 4)))
        .whereType<int>()
        .toSet()
        .toList();
    years.sort((a, b) => b.compareTo(a));
    return years;
  }

  void _showYearPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'اختر السنة',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            ListTile(
              leading: Icon(
                Icons.calendar_month_rounded,
                color: _selectedYear == null ? _primary : _textLight,
              ),
              title: const Text('جميع السنوات'),
              trailing: _selectedYear == null
                  ? const Icon(Icons.check_rounded, color: _primary)
                  : null,
              onTap: () {
                setState(() => _selectedYear = null);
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
                itemCount: _availableYears.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final year = _availableYears[i];
                  final sel = _selectedYear == year;
                  return ListTile(
                    leading: Icon(
                      Icons.event_rounded,
                      color: sel ? _primary : _textLight,
                    ),
                    title: Text(
                      '$year',
                      style: TextStyle(
                        color: sel ? _primary : _textDark,
                        fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    trailing: sel
                        ? const Icon(Icons.check_rounded, color: _primary)
                        : null,
                    onTap: () {
                      setState(() {
                        _selectedYear = year;
                        _selectedDate = null;
                        _selectedMonth = null;
                      });
                      _applyFilters();
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ── totals — computed from the currently visible (_filtered) list ──────────
  //
  // clinicShare can be negative for lab-expense rows (repo returns a negative
  // value intentionally), so we sum them as-is to get the correct net figure.
  double get _totalAmount => _filtered.fold(0.0, (s, r) => s + r.amount);
  double get _totalShare => _filtered.fold(0.0, (s, r) => s + r.clinicShare);

  // ── export ─────────────────────────────────────────────────────────────────
  Future<String?> _askFileName() async {
    final now = DateTime.now();
    final defaultName =
        "حساب_العيادة_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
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
                      color: _primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.drive_file_rename_outline_rounded,
                      color: _primary,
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
                    color: _primary,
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
                    borderSide: const BorderSide(color: _primary),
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
                        foregroundColor: _textMid,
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
                        backgroundColor: _primary,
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

  Future<void> _exportExcel() async {
    // Export whatever is currently shown (filtered). Fall back to all if empty.
    final data = _filtered.isNotEmpty ? _filtered : _all;
    if (data.isEmpty) return;

    final fileName = await _askFileName();
    if (fileName == null) return;

    setState(() => _isExporting = true);
    try {
      final excel = Excel.createExcel();
      final Sheet sheet = excel['ClinicAccounts'];

      // ── styles ──────────────────────────────────────────────────────────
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

      // ── headers (row 0) ─────────────────────────────────────────────────
      final headers = [
        'رقم الفاتورة',
        'إجمالي الفاتورة',
        'نصيب العيادة',
        'التاريخ',
      ];

      sheet.appendRow(headers.map((e) => TextCellValue(e)).toList());
      for (int col = 0; col < headers.length; col++) {
        sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
                .cellStyle =
            headerStyle;
      }

      // ── data rows ────────────────────────────────────────────────────────
      // rowIndex tracks the next row to write into.
      int rowIndex = 1;

      for (final r in data) {
        sheet.appendRow([
          TextCellValue(r.invoiceNo),
          DoubleCellValue(r.amount),
          DoubleCellValue(r.clinicShare),
          TextCellValue(r.createdAt),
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

      // ── blank separator row ──────────────────────────────────────────────
      sheet.appendRow([]);
      rowIndex++;

      // ── totals ───────────────────────────────────────────────────────────
      // Fixed helper: writes label in (col-1) and value in (col), then
      // increments rowIndex AFTER writing (not before).
      void addTotal(String label, double value, int valueCol) {
        final labelCol = valueCol - 1;

        // Ensure the row exists by appending it first.
        sheet.appendRow(List.filled(headers.length, TextCellValue('')));

        sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: labelCol,
                rowIndex: rowIndex,
              ),
            )
            .value = TextCellValue(
          label,
        );

        sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: valueCol,
                rowIndex: rowIndex,
              ),
            )
            .value = DoubleCellValue(
          value,
        );

        // Apply style to both cells.
        for (final c in [labelCol, valueCol]) {
          sheet
                  .cell(
                    CellIndex.indexByColumnRow(
                      columnIndex: c,
                      rowIndex: rowIndex,
                    ),
                  )
                  .cellStyle =
              totalStyle;
        }

        rowIndex++;
      }

      // Column indices match the headers:
      //  0 = invoice_no | 1 = amount | 2 = clinic_share | 3 = created_at
      addTotal('إجمالي الفواتير', _totalAmount, 1);
      addTotal('إجمالي نصيب العيادة', _totalShare, 2);

      // ── column widths (manual — setColumnAutoFit is unreliable) ──────────
      // Set a fixed width per column (unit = 1/256th of a character width in
      // the excel package's CustomWidth; here we just use pixel-like values).
      sheet.setColumnWidth(0, 30); // رقم الفاتورة
      sheet.setColumnWidth(1, 20); // إجمالي الفاتورة
      sheet.setColumnWidth(2, 22); // نصيب العيادة
      sheet.setColumnWidth(3, 24); // التاريخ

      // ── resolve output path ───────────────────────────────────────────────
      final String desktopPath;
      if (Platform.isWindows) {
        desktopPath = "${Platform.environment['USERPROFILE']}\\Desktop";
      } else if (Platform.isLinux || Platform.isMacOS) {
        desktopPath = "${Platform.environment['HOME']}/Desktop";
      } else {
        final dir = await getApplicationDocumentsDirectory();
        desktopPath = dir.path;
      }

      final filePath = "$desktopPath/$fileName.xlsx";
      File(filePath)
        ..createSync(recursive: true)
        ..writeAsBytesSync(excel.encode()!);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ تم التصدير:\n$filePath', textAlign: TextAlign.right),
          backgroundColor: _green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ خطأ: $e', textAlign: TextAlign.right),
          backgroundColor: _red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
    setState(() => _isExporting = false);
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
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
                  gradient: const LinearGradient(
                    colors: [_primaryDark, _primary],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.local_hospital_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'حساب العيادة',
                style: TextStyle(
                  color: _textDark,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: _primary))
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryCard(),
                    const SizedBox(height: 16),
                    _buildFilterRow(),
                    const SizedBox(height: 12),
                    _buildListHeader(),
                    const SizedBox(height: 12),
                    Expanded(child: _buildList()),
                  ],
                ),
              ),
      ),
    );
  }

  // ── summary card ───────────────────────────────────────────────────────────
  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_primaryDark, _primary],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _primary.withOpacity(0.3),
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
              Icons.local_hospital_rounded,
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
                  'إجمالي نصيب العيادة',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Text(
                  '${_totalShare.toStringAsFixed(2)} ج.م',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_filtered.length} فاتورة',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'إجمالي الفواتير',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_totalAmount.toStringAsFixed(2)} ج.م',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── filter row ─────────────────────────────────────────────────────────────
  Widget _buildFilterRow() {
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
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 260,
            height: 44,
            child: TextField(
              controller: _searchController,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'بحث برقم الفاتورة...',
                hintStyle: const TextStyle(
                  color: Color(0xFFA0AEC0),
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _textLight,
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
                  borderSide: const BorderSide(color: _primary),
                ),
              ),
            ),
          ),
          _filterBtn(
            onTap: _pickDate,
            icon: Icons.calendar_today_rounded,
            label: _selectedDate == null
                ? 'تصفية بالتاريخ'
                : "${_selectedDate!.year}-"
                      "${_selectedDate!.month.toString().padLeft(2, '0')}-"
                      "${_selectedDate!.day.toString().padLeft(2, '0')}",
            active: _selectedDate != null,
          ),
          _filterBtn(
            onTap: _pickMonth,
            icon: Icons.date_range_rounded,
            label: _selectedMonth == null
                ? 'تصفية بالشهر'
                : "${_selectedMonth!.year}-"
                      "${_selectedMonth!.month.toString().padLeft(2, '0')}",
            active: _selectedMonth != null,
          ),
          _filterBtn(
            onTap: _showYearPicker,
            icon: Icons.calendar_month_rounded,
            label: _selectedYear == null ? 'تصفية بالسنة' : '$_selectedYear',
            active: _selectedYear != null,
          ),
          if (_hasFilters)
            TextButton.icon(
              onPressed: _resetFilters,
              icon: const Icon(Icons.close_rounded, size: 15),
              label: const Text('مسح الفلاتر', style: TextStyle(fontSize: 13)),
              style: TextButton.styleFrom(foregroundColor: _red),
            ),
          ElevatedButton.icon(
            onPressed: _isExporting ? null : _exportExcel,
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
              backgroundColor: _primary,
              foregroundColor: Colors.white,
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

  Widget _filterBtn({
    required VoidCallback onTap,
    required IconData icon,
    required String label,
    required bool active,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 15),
      label: Text(label, style: const TextStyle(fontSize: 13)),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: active ? _primary : _border),
        foregroundColor: active ? _primary : _textMid,
      ),
    );
  }

  // ── list header ────────────────────────────────────────────────────────────
  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'سجل حسابات العيادة',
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
            color: _primaryLight,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _filtered.length != _all.length
                ? '${_filtered.length} / ${_all.length}'
                : '${_filtered.length}',
            style: const TextStyle(
              color: _primary,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        const Spacer(),
        AnimatedRotation(
          turns: _isRefreshing ? 1 : 0,
          duration: const Duration(milliseconds: 600),
          child: IconButton(
            onPressed: _isRefreshing ? null : _refresh,
            tooltip: 'تحديث',
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _isRefreshing ? _primaryLight : _bg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.refresh_rounded,
                color: _isRefreshing ? _primary : _textLight,
                size: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── list ───────────────────────────────────────────────────────────────────
  Widget _buildList() {
    if (_filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              _hasFilters ? 'لا توجد نتائج للفلتر المحدد' : 'لا توجد بيانات',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      itemCount: _filtered.length,
      itemBuilder: (_, i) => _buildCard(_filtered[i]),
    );
  }

  // ── invoice card ───────────────────────────────────────────────────────────
  Widget _buildCard(ClinicAccountModel r) {
    // Lab-expense rows have a negative clinicShare — highlight differently.
    final isExpense = r.clinicShare < 0;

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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // icon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isExpense ? const Color(0xFFFFF5F5) : _primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isExpense
                    ? Icons.remove_circle_outline_rounded
                    : Icons.local_hospital_rounded,
                color: isExpense ? _red : _primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            // content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // invoice no + total amount
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.invoiceNo,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: _textDark,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _greenLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${r.amount.toStringAsFixed(2)} ج.م',
                          style: const TextStyle(
                            color: _green,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // date tag
                  _tag(Icons.calendar_today_rounded, r.createdAt, _textLight),
                  const SizedBox(height: 10),
                  // clinic share row
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isExpense
                          ? const Color(0xFFFFF5F5)
                          : _primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isExpense
                              ? Icons.trending_down_rounded
                              : Icons.account_balance_rounded,
                          size: 14,
                          color: isExpense ? _red : _primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isExpense ? 'مصروف العيادة:' : 'نصيب العيادة:',
                          style: TextStyle(
                            fontSize: 12,
                            color: isExpense ? _red : _primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${r.clinicShare.toStringAsFixed(2)} ج.م',
                          style: TextStyle(
                            fontSize: 14,
                            color: isExpense ? _red : _primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── shared helpers ─────────────────────────────────────────────────────────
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
}
