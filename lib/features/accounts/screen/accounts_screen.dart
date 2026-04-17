import 'dart:io';

import 'package:clinic_erp_system_v3/features/accounts/model/accounts_model.dart';
import 'package:clinic_erp_system_v3/features/accounts/repo/accounts_repo.dart';
import 'package:clinic_erp_system_v3/features/lab%20invoices/model/lab_invoice_item_model.dart';
import 'package:clinic_erp_system_v3/features/lab%20invoices/repo/lab_invoices_repo.dart';
import 'package:clinic_erp_system_v3/features/medical%20examination%20invoice/model/medical_examination_invoice_item_model.dart';
import 'package:clinic_erp_system_v3/features/medical%20examination%20invoice/repo/medical_examination_invoice_repo.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class AccountsPage extends StatefulWidget {
  /// 'all' | 'doctor' | 'nurse' | 'clinic' | 'down_payment' | 'lab' | 'medical_examination' | 'session_package' | 'lab_expense'
  final String filterType;

  const AccountsPage({super.key, this.filterType = 'all'});

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  List<AccountsModel> invoices = [];
  List<AccountsModel> filteredInvoices = [];
  DateTime? selectedDate;
  DateTime? selectedMonth;
  int? selectedYear;
  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _isExporting = false;

  final TextEditingController searchController = TextEditingController();

  // ── expanded invoice id ────────────────────────────────────────────────────
  String? _expandedInvoiceId;

  // ── item caches (keyed by invoice.id) ─────────────────────────────────────
  final Map<String, List<LabInvoiceItemModel>> _labItemsCache = {};
  final Map<String, List<MedicalExaminationInvoiceItemModel>> _medItemsCache =
      {};

  // ── page meta ──────────────────────────────────────────────────────────────
  String get _pageTitle {
    switch (widget.filterType) {
      case 'doctor':
        return 'حساب الأطباء';
      case 'nurse':
        return 'حساب الممرضات';
      case 'clinic':
        return 'حساب العيادة';
      case 'down_payment':
        return 'حساب الدفعات المقدمة';
      case 'lab':
        return 'حساب المختبر';
      case 'medical_examination':
        return 'حساب الفحوصات الطبية';
      case 'session_package':
        return 'حساب باقات الجلسات';
      case 'lab_expense':
        return 'مصروفات المعمل';
      default:
        return 'إجمالي الحسابات';
    }
  }

  List<Color> get _gradientColors {
    switch (widget.filterType) {
      case 'doctor':
        return const [Color(0xFF276749), Color(0xFF2F855A)];
      case 'nurse':
        return const [Color(0xFF702459), Color(0xFFB83280)];
      case 'clinic':
        return const [Color(0xFF744210), Color(0xFFB7791F)];
      case 'down_payment':
        return const [Color(0xFF2C7A7B), Color(0xFF319795)];
      case 'lab':
        return const [Color(0xFF1A365D), Color(0xFF2B6CB0)];
      case 'medical_examination':
        return const [Color(0xFF44337A), Color(0xFF6B46C1)];
      case 'session_package':
        return const [Color(0xFF234E52), Color(0xFF285E61)];
      case 'lab_expense':
        return const [Color(0xFFE53E3E), Color(0xFFC53030)];
      default:
        return const [Color(0xFF276749), Color(0xFF2F855A)];
    }
  }

  IconData get _pageIcon {
    switch (widget.filterType) {
      case 'doctor':
        return Icons.medical_services_rounded;
      case 'nurse':
        return Icons.person_rounded;
      case 'clinic':
        return Icons.local_hospital_rounded;
      case 'down_payment':
        return Icons.payments_outlined;
      case 'lab':
        return Icons.biotech_rounded;
      case 'medical_examination':
        return Icons.health_and_safety_rounded;
      case 'session_package':
        return Icons.calendar_view_week_rounded;
      case 'lab_expense':
        return Icons.remove_circle_outline_rounded;
      default:
        return Icons.account_balance_wallet_rounded;
    }
  }

  Color get _themeColor => _gradientColors[1];

  // ── type helpers ───────────────────────────────────────────────────────────
  Color _typeColor(String type) {
    switch (type) {
      case 'doctor':
        return const Color(0xFF2B6CB0);
      case 'service':
        return const Color(0xFF2C7A7B);
      case 'down_payment':
        return const Color(0xFF2C7A7B);
      case 'lab':
        return const Color(0xFF2B6CB0);
      case 'medical_examination':
        return const Color(0xFF6B46C1);
      case 'session_package':
        return const Color(0xFF285E61);
      case 'lab_expense':
        return const Color(0xFFE53E3E);
      default:
        return const Color(0xFF4A5568);
    }
  }

  Color _typeBg(String type) {
    switch (type) {
      case 'doctor':
        return const Color(0xFFEBF8FF);
      case 'service':
        return const Color(0xFFE6FFFA);
      case 'down_payment':
        return const Color(0xFFE6FFFA);
      case 'lab':
        return const Color(0xFFEBF8FF);
      case 'medical_examination':
        return const Color(0xFFFAF5FF);
      case 'session_package':
        return const Color(0xFFE6FFFA);
      case 'lab_expense':
        return const Color(0xFFFFF5F5);
      default:
        return const Color(0xFFF7FAFC);
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'doctor':
        return Icons.medical_services_rounded;
      case 'service':
        return Icons.miscellaneous_services_rounded;
      case 'down_payment':
        return Icons.payments_outlined;
      case 'lab':
        return Icons.biotech_rounded;
      case 'medical_examination':
        return Icons.health_and_safety_rounded;
      case 'session_package':
        return Icons.calendar_view_week_rounded;
      case 'lab_expense':
        return Icons.remove_circle_outline_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'doctor':
        return 'طبيب';
      case 'service':
        return 'خدمة';
      case 'down_payment':
        return 'دفعة مقدمة';
      case 'lab':
        return 'مختبر';
      case 'medical_examination':
        return 'فحص طبي';
      case 'session_package':
        return 'باقة جلسات';
      case 'lab_expense':
        return 'مصروف معمل';
      default:
        return type;
    }
  }

  bool _hasExpandableItems(String type) =>
      type == 'lab' || type == 'medical_examination';

  // ── item loaders ───────────────────────────────────────────────────────────
  Future<List<LabInvoiceItemModel>> _getLabItems(String invoiceId) async {
    if (!_labItemsCache.containsKey(invoiceId)) {
      _labItemsCache[invoiceId] = await LabInvoiceRepo.instance.getInvoiceItems(
        invoiceId,
      );
    }
    return _labItemsCache[invoiceId]!;
  }

  Future<List<MedicalExaminationInvoiceItemModel>> _getMedItems(
    String invoiceId,
  ) async {
    if (!_medItemsCache.containsKey(invoiceId)) {
      _medItemsCache[invoiceId] = await MedicalExaminationInvoiceRepo.instance
          .getInvoiceItems(invoiceId);
    }
    return _medItemsCache[invoiceId]!;
  }

  // ── lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    searchController.addListener(_applyCurrentFilters);
    _loadInvoices();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ── data ───────────────────────────────────────────────────────────────────
  Future<void> _loadInvoices() async {
    setState(() => _isLoading = true);
    final all = await AccountsRepo.instance.getAllAccounts();
    invoices = _applyTypeFilter(all);
    filteredInvoices = List.from(invoices);
    setState(() => _isLoading = false);
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    final all = await AccountsRepo.instance.getAllAccounts();
    invoices = _applyTypeFilter(all);
    _applyCurrentFilters();
    setState(() => _isRefreshing = false);
  }

  List<AccountsModel> _applyTypeFilter(List<AccountsModel> all) {
    switch (widget.filterType) {
      case 'doctor':
        return all.where((i) => i.type == 'doctor').toList();
      case 'nurse':
        return all.where((i) => i.type == 'service').toList();
      case 'down_payment':
        return all.where((i) => i.type == 'down_payment').toList();
      case 'lab':
        return all.where((i) => i.type == 'lab').toList();
      case 'medical_examination':
        return all.where((i) => i.type == 'medical_examination').toList();
      case 'session_package':
        return all.where((i) => i.type == 'session_package').toList();
      case 'lab_expense':
        return all.where((i) => i.type == 'lab_expense').toList();
      default:
        return all;
    }
  }

  void _applyCurrentFilters() {
    final query = searchController.text.toLowerCase();
    setState(() {
      filteredInvoices = invoices.where((inv) {
        final matchSearch =
            query.isEmpty ||
            inv.invoiceNo.toLowerCase().contains(query) ||
            inv.patientName.toLowerCase().contains(query) ||
            inv.doctorName.toLowerCase().contains(query) ||
            inv.serviceName.toLowerCase().contains(query);
        final matchDate =
            selectedDate == null ||
            inv.createdAt.startsWith(
              "${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}",
            );
        final matchMonth =
            selectedMonth == null ||
            inv.createdAt.startsWith(
              "${selectedMonth!.year}-${selectedMonth!.month.toString().padLeft(2, '0')}",
            );
        final matchYear =
            selectedYear == null || inv.createdAt.startsWith('$selectedYear');
        return matchSearch && matchDate && matchMonth && matchYear;
      }).toList();
    });
  }

  // ── date pickers ───────────────────────────────────────────────────────────
  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );
    if (date != null) {
      setState(() => selectedDate = date);
      _applyCurrentFilters();
    }
  }

  Future<void> pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedMonth ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
      helpText: 'اختر الشهر',
      fieldLabelText: 'الشهر',
    );
    if (picked != null) {
      setState(() {
        selectedMonth = DateTime(picked.year, picked.month);
        selectedDate = null;
      });
      _applyCurrentFilters();
    }
  }

  void resetFilter() {
    selectedDate = null;
    selectedMonth = null;
    selectedYear = null;
    searchController.clear();
    _applyCurrentFilters();
  }

  bool get _hasActiveFilters =>
      selectedDate != null ||
      selectedMonth != null ||
      selectedYear != null ||
      searchController.text.isNotEmpty;

  List<int> get _availableYears {
    final years = invoices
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
                color: const Color(0xFFE2E8F0),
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
                    color: Color(0xFF1A202C),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            ListTile(
              leading: Icon(
                Icons.calendar_month_rounded,
                color: selectedYear == null
                    ? _themeColor
                    : const Color(0xFF718096),
              ),
              title: const Text('جميع السنوات'),
              trailing: selectedYear == null
                  ? Icon(Icons.check_rounded, color: _themeColor)
                  : null,
              onTap: () {
                setState(() => selectedYear = null);
                _applyCurrentFilters();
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
                  final isSelected = selectedYear == year;
                  return ListTile(
                    leading: Icon(
                      Icons.event_rounded,
                      color: isSelected ? _themeColor : const Color(0xFF718096),
                    ),
                    title: Text(
                      '$year',
                      style: TextStyle(
                        color: isSelected
                            ? _themeColor
                            : const Color(0xFF1A202C),
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_rounded, color: _themeColor)
                        : null,
                    onTap: () {
                      setState(() {
                        selectedYear = year;
                        selectedDate = null;
                        selectedMonth = null;
                      });
                      _applyCurrentFilters();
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
  double getTotal() => filteredInvoices.fold(0, (s, i) => s + i.amount);
  double _sumByType(String type) => filteredInvoices
      .where((i) => i.type == type)
      .fold(0, (s, i) => s + i.amount);

  double get _doctorTotal => _sumByType('doctor');
  double get _serviceTotal => _sumByType('service');
  double get _labTotal => _sumByType('lab');
  double get _medicalExamTotal => _sumByType('medical_examination');
  double get _sessionPackageTotal => _sumByType('session_package');
  double get _downPaymentTotal => _sumByType('down_payment');
  double get _labExpenseTotal => _sumByType('lab_expense');

  // ── file name dialog ───────────────────────────────────────────────────────
  Future<String?> _askFileName() async {
    final now = DateTime.now();
    final defaultName =
        "${_pageTitle}_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final controller = TextEditingController(text: defaultName);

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
                      color: _themeColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.drive_file_rename_outline_rounded,
                      color: _themeColor,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'اسم الملف',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A202C),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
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
                  suffixStyle: TextStyle(
                    color: _themeColor,
                    fontWeight: FontWeight.bold,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF7FAFC),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: _themeColor),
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
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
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
                        final name = controller.text.trim();
                        if (name.isNotEmpty) Navigator.pop(ctx, name);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _themeColor,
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
    controller.dispose();
    return result;
  }

  // ── export ─────────────────────────────────────────────────────────────────
  Future<void> exportExcel() async {
    final data = filteredInvoices.isNotEmpty ? filteredInvoices : invoices;
    if (data.isEmpty) return;

    final fileName = await _askFileName();
    if (fileName == null) return;

    setState(() => _isExporting = true);
    try {
      final excel = Excel.createExcel();
      final Sheet sheet = excel['Accounts'];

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
        'فاتوره رقم',
        'المريض',
        'الدكتور',
        'العياده',
        'الممرض',
        'الخدمة',
        'المبلغ',
        'التاريخ',
        'النوع',
      ];
      sheet.appendRow(headers.map((e) => TextCellValue(e)).toList());
      for (int col = 0; col < headers.length; col++) {
        sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
                .cellStyle =
            headerStyle;
      }

      int rowIndex = 1;
      for (final inv in data) {
        sheet.appendRow([
          TextCellValue(inv.invoiceNo),
          TextCellValue(inv.patientName),
          TextCellValue(inv.doctorName),
          TextCellValue(inv.clinicName),
          TextCellValue(inv.nurseName),
          TextCellValue(inv.serviceName),
          DoubleCellValue(inv.amount),
          TextCellValue(inv.createdAt),
          TextCellValue(_typeLabel(inv.type)),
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

      void addTotalRow(String label, double amount) {
        sheet.appendRow([
          TextCellValue(''),
          TextCellValue(''),
          TextCellValue(''),
          TextCellValue(''),
          TextCellValue(''),
          TextCellValue(''),
          TextCellValue(label),
          DoubleCellValue(amount),
          TextCellValue(''),
        ]);
        for (int col = 6; col <= 7; col++) {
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
        rowIndex++;
      }

      addTotalRow('إجمالي الأطباء', _doctorTotal);
      addTotalRow('إجمالي الخدمات', _serviceTotal);
      addTotalRow('إجمالي المختبر', _labTotal);
      addTotalRow('إجمالي الفحوصات', _medicalExamTotal);
      addTotalRow('إجمالي باقات الجلسات', _sessionPackageTotal);
      addTotalRow('إجمالي الدفعات المقدمة', _downPaymentTotal);
      addTotalRow('إجمالي مصروفات المعمل', _labExpenseTotal);
      addTotalRow('الإجمالي الكلي', getTotal());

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
          backgroundColor: const Color(0xFF276749),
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
          backgroundColor: const Color(0xFFE53E3E),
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
              color: Color(0xFF1A202C),
              size: 18,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: _gradientColors),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_pageIcon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                _pageTitle,
                style: const TextStyle(
                  color: Color(0xFF1A202C),
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        body: _isLoading
            ? Center(child: CircularProgressIndicator(color: _themeColor))
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTotalCard(),
                    const SizedBox(height: 16),
                    _buildFilterRow(),
                    const SizedBox(height: 12),
                    _buildListHeader(),
                    const SizedBox(height: 12),
                    Expanded(child: _buildInvoiceList()),
                  ],
                ),
              ),
      ),
    );
  }

  // ── total card ─────────────────────────────────────────────────────────────
  Widget _buildTotalCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _gradientColors,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _themeColor.withOpacity(0.25),
            blurRadius: 12,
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
            child: Icon(_pageIcon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.filterType == 'lab_expense'
                      ? 'إجمالي المصروفات'
                      : 'إجمالي الإيرادات',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Text(
                  '${getTotal().toStringAsFixed(2)} ج.م',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (widget.filterType == 'all')
            Wrap(
              direction: Axis.vertical,
              spacing: 6,
              children: [
                _chip(Icons.medical_services_rounded, 'أطباء', _doctorTotal),
                _chip(
                  Icons.miscellaneous_services_rounded,
                  'خدمات',
                  _serviceTotal,
                ),
                _chip(Icons.biotech_rounded, 'مختبر', _labTotal),
                _chip(
                  Icons.health_and_safety_rounded,
                  'فحوصات',
                  _medicalExamTotal,
                ),
                _chip(
                  Icons.calendar_view_week_rounded,
                  'جلسات',
                  _sessionPackageTotal,
                ),
                _chip(
                  Icons.payments_outlined,
                  'دفعات مقدمة',
                  _downPaymentTotal,
                ),
                _chip(
                  Icons.remove_circle_outline_rounded,
                  'مصروفات',
                  _labExpenseTotal,
                ),
              ],
            )
          else
            _chip(
              _typeIcon(widget.filterType),
              _typeLabel(widget.filterType),
              getTotal(),
            ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label, double amount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white70),
          const SizedBox(width: 5),
          Text(
            '$label: ${amount.toStringAsFixed(0)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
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
              controller: searchController,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'بحث بالفاتورة / المريض / الطبيب / الخدمة...',
                hintStyle: const TextStyle(
                  color: Color(0xFFA0AEC0),
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF718096),
                  size: 18,
                ),
                filled: true,
                fillColor: const Color(0xFFF7FAFC),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: _themeColor),
                ),
              ),
            ),
          ),
          _filterButton(
            onTap: pickDate,
            icon: Icons.calendar_today_rounded,
            label: selectedDate == null
                ? 'تصفية بالتاريخ'
                : "${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}",
            active: selectedDate != null,
          ),
          _filterButton(
            onTap: pickMonth,
            icon: Icons.date_range_rounded,
            label: selectedMonth == null
                ? 'تصفية بالشهر'
                : "${selectedMonth!.year}-${selectedMonth!.month.toString().padLeft(2, '0')}",
            active: selectedMonth != null,
          ),
          _filterButton(
            onTap: _showYearPicker,
            icon: Icons.calendar_month_rounded,
            label: selectedYear == null ? 'تصفية بالسنة' : '$selectedYear',
            active: selectedYear != null,
          ),
          if (_hasActiveFilters)
            TextButton.icon(
              onPressed: resetFilter,
              icon: const Icon(Icons.close_rounded, size: 15),
              label: const Text('مسح الفلاتر', style: TextStyle(fontSize: 13)),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFE53E3E),
              ),
            ),
          ElevatedButton.icon(
            onPressed: _isExporting ? null : exportExcel,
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
              backgroundColor: _themeColor,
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

  Widget _filterButton({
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
        side: BorderSide(color: active ? _themeColor : const Color(0xFFE2E8F0)),
        foregroundColor: active ? _themeColor : const Color(0xFF4A5568),
      ),
    );
  }

  // ── list header ────────────────────────────────────────────────────────────
  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'سجل الحسابات',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A202C),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: _themeColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            filteredInvoices.length != invoices.length
                ? '${filteredInvoices.length} / ${invoices.length}'
                : '${filteredInvoices.length}',
            style: TextStyle(
              color: _themeColor,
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
                color: _isRefreshing
                    ? _themeColor.withOpacity(0.1)
                    : const Color(0xFFF7FAFC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.refresh_rounded,
                color: _isRefreshing ? _themeColor : const Color(0xFF718096),
                size: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── invoice list ───────────────────────────────────────────────────────────
  Widget _buildInvoiceList() {
    if (filteredInvoices.isEmpty) {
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
              _hasActiveFilters
                  ? 'لا توجد نتائج للفلتر المحدد'
                  : 'لا توجد فواتير',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      itemCount: filteredInvoices.length,
      itemBuilder: (_, index) => _buildInvoiceCard(filteredInvoices[index]),
    );
  }

  // ── invoice card ───────────────────────────────────────────────────────────
  Widget _buildInvoiceCard(AccountsModel invoice) {
    final color = _typeColor(invoice.type);
    final bg = _typeBg(invoice.type);
    final icon = _typeIcon(invoice.type);
    final label = _typeLabel(invoice.type);
    final canExpand = _hasExpandableItems(invoice.type);
    final isExpanded = _expandedInvoiceId == invoice.id;
    final isExpense = invoice.type == 'lab_expense';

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
      child: Column(
        children: [
          // ── header row ────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              invoice.invoiceNo,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Color(0xFF1A202C),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isExpense
                                  ? const Color(0xFFFFF5F5)
                                  : const Color(0xFFF0FFF4),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${invoice.amount.toStringAsFixed(2)} ج.م',
                              style: TextStyle(
                                color: isExpense
                                    ? const Color(0xFFE53E3E)
                                    : const Color(0xFF276749),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _tag(icon, label, color),
                          if (invoice.patientName.isNotEmpty)
                            _tag(
                              Icons.person_outline_rounded,
                              invoice.patientName,
                              const Color(0xFF4A5568),
                            ),
                          if (invoice.doctorName.isNotEmpty)
                            _tag(
                              Icons.medical_services_outlined,
                              'د. ${invoice.doctorName}',
                              const Color(0xFF2B6CB0),
                            ),
                          if (invoice.clinicName.isNotEmpty)
                            _tag(
                              Icons.local_hospital_rounded,
                              invoice.clinicName,
                              const Color(0xFFB7791F),
                            ),
                          if (invoice.serviceName.isNotEmpty)
                            _tag(
                              Icons.miscellaneous_services_rounded,
                              invoice.serviceName,
                              const Color(0xFF2C7A7B),
                            ),
                          if (invoice.nurseName.isNotEmpty)
                            _tag(
                              Icons.person_outline_rounded,
                              invoice.nurseName,
                              const Color(0xFFB83280),
                            ),
                          _tag(
                            Icons.calendar_today_rounded,
                            invoice.createdAt,
                            const Color(0xFF718096),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // expand button — lab & medical_examination only
                if (canExpand) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: isExpanded ? 'إخفاء التفاصيل' : 'عرض التفاصيل',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isExpanded
                            ? color.withOpacity(0.12)
                            : const Color(0xFFF7FAFC),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isExpanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color: isExpanded ? color : const Color(0xFF718096),
                        size: 18,
                      ),
                    ),
                    onPressed: () async {
                      // pre-load before opening
                      if (!isExpanded) {
                        if (invoice.type == 'lab') {
                          await _getLabItems(invoice.id);
                        } else {
                          await _getMedItems(invoice.id);
                        }
                      }
                      setState(() {
                        _expandedInvoiceId = isExpanded ? null : invoice.id;
                      });
                    },
                  ),
                ],
              ],
            ),
          ),

          // ── expandable items panel ─────────────────────────────────────────
          if (canExpand && isExpanded) _buildItemsPanel(invoice),
        ],
      ),
    );
  }

  // ── items panel ────────────────────────────────────────────────────────────
  Widget _buildItemsPanel(AccountsModel invoice) {
    final color = _typeColor(invoice.type);
    final isLab = invoice.type == 'lab';
    final itemIcon = isLab
        ? Icons.science_outlined
        : Icons.health_and_safety_outlined;
    final itemLabel = isLab ? 'التحاليل' : 'الفحوصات';

    return FutureBuilder(
      future: isLab ? _getLabItems(invoice.id) : _getMedItems(invoice.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: color),
              ),
            ),
          );
        }

        // normalise both types to (name, price) records
        final List<(String, double)> items;
        if (isLab) {
          final raw = (snapshot.data as List<LabInvoiceItemModel>?) ?? [];
          items = raw.map((e) => (e.testName, e.price)).toList();
        } else {
          final raw =
              (snapshot.data as List<MedicalExaminationInvoiceItemModel>?) ??
              [];
          items = raw.map((e) => (e.testName, e.price)).toList();
        }

        if (items.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(itemIcon, size: 14, color: color),
                const SizedBox(width: 6),
                Text(
                  'لا توجد $itemLabel',
                  style: TextStyle(fontSize: 13, color: color.withOpacity(0.7)),
                ),
              ],
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: color.withOpacity(0.03),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(14),
              bottomRight: Radius.circular(14),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // sub-header
              Row(
                children: [
                  Icon(itemIcon, size: 14, color: color),
                  const SizedBox(width: 6),
                  Text(
                    itemLabel,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${items.length} عنصر',
                      style: TextStyle(
                        fontSize: 11,
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // item rows
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(Icons.chevron_left_rounded, size: 14, color: color),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          item.$1,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF4A5568),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FFF4),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${item.$2} ج.م',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF276749),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
