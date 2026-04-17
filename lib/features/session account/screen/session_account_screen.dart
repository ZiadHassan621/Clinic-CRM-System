import 'dart:io';

import 'package:clinic_erp_system_v3/features/session%20account/model/session_account_model.dart';
import 'package:clinic_erp_system_v3/features/session%20account/repo/session_account_repo.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class SessionAccountPage extends StatefulWidget {
  const SessionAccountPage({super.key});

  @override
  State<SessionAccountPage> createState() => _SessionAccountPageState();
}

class _SessionAccountPageState extends State<SessionAccountPage> {
  // ── data ───────────────────────────────────────────────────────────────────
  List<SessionAccountModel> _all = [];
  List<SessionAccountModel> _filtered = [];

  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _isExporting = false;

  // ── filters ────────────────────────────────────────────────────────────────
  final TextEditingController _searchController = TextEditingController();
  DateTime? _selectedDate;
  DateTime? _selectedMonth;
  int? _selectedYear;

  // ── palette ────────────────────────────────────────────────────────────────
  static const Color _primary = Color(0xFFEA580C);
  static const Color _primaryDark = Color(0xFF7C2D12);
  static const Color _primaryLight = Color(0xFFFFF7ED);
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
    final list = await SessionAccountRepo.instance.getAllSessionAccounts();
    setState(() {
      _all = list;
      _filtered = List.from(list);
      _isLoading = false;
    });
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    final list = await SessionAccountRepo.instance.getAllSessionAccounts();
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
        final matchSearch =
            query.isEmpty ||
            r.invoiceNo.toLowerCase().contains(query) ||
            r.patientName.toLowerCase().contains(query) ||
            r.doctorName.toLowerCase().contains(query) ||
            r.sessionType.toLowerCase().contains(query);
        final matchDate =
            _selectedDate == null ||
            r.createdAt.startsWith(
              "${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}",
            );
        final matchMonth =
            _selectedMonth == null ||
            r.createdAt.startsWith(
              "${_selectedMonth!.year}-${_selectedMonth!.month.toString().padLeft(2, '0')}",
            );
        final matchYear =
            _selectedYear == null || r.createdAt.startsWith('$_selectedYear');
        return matchSearch && matchDate && matchMonth && matchYear;
      }).toList();
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _applyFilters();
    }
  }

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

  // ── totals ─────────────────────────────────────────────────────────────────
  double get _totalAmount => _filtered.fold(0, (s, r) => s + r.amount);

  // ── export ─────────────────────────────────────────────────────────────────
  Future<String?> _askFileName() async {
    final now = DateTime.now();
    final defaultName =
        "حساب_الجلسات_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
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
    final data = _filtered.isNotEmpty ? _filtered : _all;
    if (data.isEmpty) return;

    final fileName = await _askFileName();
    if (fileName == null) return;

    setState(() => _isExporting = true);
    try {
      final excel = Excel.createExcel();
      final Sheet sheet = excel['SessionAccounts'];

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
        'رقم الفاتورة',
        'المريض',
        'الطبيب',
        'نوع الجلسة',
        'المبلغ',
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
      for (final r in data) {
        sheet.appendRow([
          TextCellValue(r.invoiceNo),
          TextCellValue(r.patientName),
          TextCellValue(r.doctorName),
          TextCellValue(r.sessionType),
          DoubleCellValue(r.amount),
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

      sheet.appendRow([]);
      rowIndex++;

      void addTotal(String label, dynamic value, int col) {
        sheet.appendRow(List.filled(6, TextCellValue('')));
        sheet
            .cell(
              CellIndex.indexByColumnRow(
                columnIndex: col - 1,
                rowIndex: rowIndex,
              ),
            )
            .value = TextCellValue(
          label,
        );
        sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: col, rowIndex: rowIndex),
            )
            .value = value is double
            ? DoubleCellValue(value)
            : IntCellValue(value);
        for (int c = col - 1; c <= col; c++) {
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

      addTotal('إجمالي المبلغ', _totalAmount, 4);
      addTotal('عدد الباقات', data.length, 4);

      for (int i = 0; i < headers.length; i++) {
        sheet.setColumnAutoFit(i);
      }

      String desktopPath;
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
                  Icons.event_note_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'حساب الجلسات',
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
              Icons.event_note_rounded,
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
                  'إجمالي المبلغ',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Text(
                  '${_totalAmount.toStringAsFixed(2)} ج.م',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_filtered.length} باقة',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 12,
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
            width: 280,
            height: 44,
            child: TextField(
              controller: _searchController,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'بحث بالفاتورة / المريض / الطبيب / نوع الجلسة...',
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
                : "${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}",
            active: _selectedDate != null,
          ),
          _filterBtn(
            onTap: _pickMonth,
            icon: Icons.date_range_rounded,
            label: _selectedMonth == null
                ? 'تصفية بالشهر'
                : "${_selectedMonth!.year}-${_selectedMonth!.month.toString().padLeft(2, '0')}",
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
          'سجل حسابات الجلسات',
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
            Icon(Icons.event_note_outlined, size: 64, color: Colors.grey[300]),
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

  // ── session card ───────────────────────────────────────────────────────────
  Widget _buildCard(SessionAccountModel r) {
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
                color: _primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: _primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            // content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // invoice no + amount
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
                  // tags
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _tag(
                        Icons.person_outline_rounded,
                        r.patientName,
                        _primary,
                      ),
                      _tag(
                        Icons.medical_services_rounded,
                        r.doctorName,
                        _textMid,
                      ),
                      _tag(Icons.category_rounded, r.sessionType, _textLight),
                      _tag(
                        Icons.calendar_today_rounded,
                        r.createdAt,
                        _textLight,
                      ),
                    ],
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
