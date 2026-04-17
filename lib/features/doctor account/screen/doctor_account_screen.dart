import 'dart:io';

import 'package:clinic_erp_system_v3/features/doctor%20account/model/doctor_account_model.dart';
import 'package:clinic_erp_system_v3/features/doctor%20account/repo/doctor_account_repo.dart';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class DoctorAccountPage extends StatefulWidget {
  const DoctorAccountPage({super.key});

  @override
  State<DoctorAccountPage> createState() => _DoctorAccountPageState();
}

class _DoctorAccountPageState extends State<DoctorAccountPage> {
  List<DoctorAccountModel> invoices = [];
  List<DoctorAccountModel> filteredInvoices = [];
  DateTime? selectedDate;
  DateTime? selectedMonth;
  int? selectedYear;
  String? selectedDoctorName;
  String? selectedClinicName;
  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _isExporting = false;

  final TextEditingController searchController = TextEditingController();

  // ── page meta ─────────────────────────────────────────────
  static const List<Color> _gradientColors = [
    Color(0xFF1A365D),
    Color(0xFF2B6CB0),
  ];

  Color get _themeColor => _gradientColors[1];

  /// Unique sorted doctor names derived from loaded data
  List<String> get _doctorNames {
    final names = invoices.map((e) => e.doctorName).toSet().toList();
    names.sort();
    return names;
  }

  /// Unique sorted clinic names derived from loaded data
  List<String> get _clinicNames {
    final names = invoices
        .map((e) => e.clinicName)
        .whereType<String>()
        .toSet()
        .toList();
    names.sort();
    return names;
  }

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

  // ── data ──────────────────────────────────────────────────
  Future<void> _loadInvoices() async {
    setState(() => _isLoading = true);
    invoices = await DoctorAccountRepo.instance.getAllDoctorAccounts();
    filteredInvoices = invoices.toList();
    setState(() => _isLoading = false);
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    invoices = await DoctorAccountRepo.instance.getAllDoctorAccounts();
    _applyCurrentFilters();
    setState(() => _isRefreshing = false);
  }

  void _applyCurrentFilters() {
    final query = searchController.text.toLowerCase();
    setState(() {
      filteredInvoices = invoices.where((inv) {
        final matchSearch =
            query.isEmpty || inv.invoiceNo.toLowerCase().contains(query);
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
            selectedYear == null || inv.createdAt.startsWith("$selectedYear");
        final matchDoctor =
            selectedDoctorName == null || inv.doctorName == selectedDoctorName;
        final matchClinic =
            selectedClinicName == null || inv.clinicName == selectedClinicName;
        return matchSearch &&
            matchDate &&
            matchMonth &&
            matchYear &&
            matchDoctor &&
            matchClinic;
      }).toList();
    });
  }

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
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedMonth ?? now,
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

  void _showDoctorPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Directionality(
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
                    'اختر الدكتور',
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
                  Icons.people_rounded,
                  color: selectedDoctorName == null
                      ? _themeColor
                      : const Color(0xFF718096),
                ),
                title: const Text('جميع الأطباء'),
                trailing: selectedDoctorName == null
                    ? Icon(Icons.check_rounded, color: _themeColor)
                    : null,
                onTap: () {
                  setState(() => selectedDoctorName = null);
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
                  itemCount: _doctorNames.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final name = _doctorNames[i];
                    final isSelected = selectedDoctorName == name;
                    return ListTile(
                      leading: Icon(
                        Icons.person_rounded,
                        color: isSelected
                            ? _themeColor
                            : const Color(0xFF718096),
                      ),
                      title: Text(
                        name,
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
                        setState(() => selectedDoctorName = name);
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
        );
      },
    );
  }

  void _showClinicPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Directionality(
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
                    'اختر العيادة',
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
                  Icons.local_hospital_rounded,
                  color: selectedClinicName == null
                      ? _themeColor
                      : const Color(0xFF718096),
                ),
                title: const Text('جميع العيادات'),
                trailing: selectedClinicName == null
                    ? Icon(Icons.check_rounded, color: _themeColor)
                    : null,
                onTap: () {
                  setState(() => selectedClinicName = null);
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
                  itemCount: _clinicNames.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final name = _clinicNames[i];
                    final isSelected = selectedClinicName == name;
                    return ListTile(
                      leading: Icon(
                        Icons.local_hospital_rounded,
                        color: isSelected
                            ? _themeColor
                            : const Color(0xFF718096),
                      ),
                      title: Text(
                        name,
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
                        setState(() => selectedClinicName = name);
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
        );
      },
    );
  }

  void resetFilter() {
    selectedDate = null;
    selectedMonth = null;
    selectedYear = null;
    selectedDoctorName = null;
    selectedClinicName = null;
    searchController.clear();
    _applyCurrentFilters();
  }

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
      builder: (_) {
        return Directionality(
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
                        color: isSelected
                            ? _themeColor
                            : const Color(0xFF718096),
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
        );
      },
    );
  }

  bool get _hasActiveFilters =>
      selectedDate != null ||
      selectedMonth != null ||
      selectedYear != null ||
      selectedDoctorName != null ||
      selectedClinicName != null ||
      searchController.text.isNotEmpty;

  // ── totals ────────────────────────────────────────────────
  double get _totalDoctorShare =>
      filteredInvoices.fold(0, (s, i) => s + i.doctorShare);

  // ── file name dialog ──────────────────────────────────────
  Future<String?> _askFileName() async {
    final now = DateTime.now();
    final defaultName =
        "حساب_الدكتور_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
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

  // ── export ────────────────────────────────────────────────
  Future<void> exportExcel() async {
    final data = filteredInvoices.isNotEmpty ? filteredInvoices : invoices;
    if (data.isEmpty) return;

    final fileName = await _askFileName();
    if (fileName == null) return;

    setState(() => _isExporting = true);

    try {
      var excel = Excel.createExcel();
      Sheet sheet = excel['DoctorAccounts'];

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

      // Updated headers to include clinic and service
      final headers = [
        "فاتورة رقم",
        "اسم الدكتور",
        "العيادة",
        "الخدمة",
        "إجمالي الفاتورة",
        "نصيب الدكتور",
        "التاريخ",
      ];
      sheet.appendRow(headers.map((e) => TextCellValue(e)).toList());
      for (int col = 0; col < headers.length; col++) {
        sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0))
                .cellStyle =
            headerStyle;
      }

      int rowIndex = 1;
      for (var inv in data) {
        sheet.appendRow([
          TextCellValue(inv.invoiceNo),
          TextCellValue(inv.doctorName),
          TextCellValue(inv.clinicName ?? ''),
          TextCellValue(inv.serviceName ?? ''),
          DoubleCellValue(inv.amount),
          DoubleCellValue(inv.doctorShare),
          TextCellValue(inv.createdAt),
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
        TextCellValue(""),
        TextCellValue("الإجمالي"),
        TextCellValue(""),
        TextCellValue(""),
        TextCellValue(""),
        DoubleCellValue(_totalDoctorShare),
        TextCellValue(""),
      ]);
      for (int col = 1; col <= 5; col++) {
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

      String? desktopPath;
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

  // ── build ─────────────────────────────────────────────────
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
                  gradient: const LinearGradient(colors: _gradientColors),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.medical_services_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'حساب الدكتور',
                style: TextStyle(
                  color: Color(0xFF1A202C),
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF2B6CB0)),
              )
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

  // ── total card ────────────────────────────────────────────
  Widget _buildTotalCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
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
            child: const Icon(
              Icons.medical_services_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selectedDoctorName != null
                      ? 'إجمالي نصيب د. $selectedDoctorName'
                      : selectedClinicName != null
                      ? 'إجمالي نصيب أطباء عيادة $selectedClinicName'
                      : 'إجمالي نصيب الأطباء',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Text(
                  '${_totalDoctorShare.toStringAsFixed(2)} ج.م',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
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

  // ── filter row ────────────────────────────────────────────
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
          // search by invoice no
          SizedBox(
            width: 220,
            height: 44,
            child: TextField(
              controller: searchController,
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
          // filter by doctor name
          OutlinedButton.icon(
            onPressed: _showDoctorPicker,
            icon: const Icon(Icons.person_search_rounded, size: 15),
            label: Text(
              selectedDoctorName ?? 'تصفية بالدكتور',
              style: const TextStyle(fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              side: BorderSide(
                color: selectedDoctorName != null
                    ? _themeColor
                    : const Color(0xFFE2E8F0),
              ),
              foregroundColor: selectedDoctorName != null
                  ? _themeColor
                  : const Color(0xFF4A5568),
            ),
          ),
          // filter by clinic name
          if (_clinicNames.isNotEmpty)
            OutlinedButton.icon(
              onPressed: _showClinicPicker,
              icon: const Icon(Icons.local_hospital_rounded, size: 15),
              label: Text(
                selectedClinicName ?? 'تصفية بالعيادة',
                style: const TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                side: BorderSide(
                  color: selectedClinicName != null
                      ? _themeColor
                      : const Color(0xFFE2E8F0),
                ),
                foregroundColor: selectedClinicName != null
                    ? _themeColor
                    : const Color(0xFF4A5568),
              ),
            ),
          // filter by date
          OutlinedButton.icon(
            onPressed: pickDate,
            icon: const Icon(Icons.calendar_today_rounded, size: 15),
            label: Text(
              selectedDate == null
                  ? 'تصفية بالتاريخ'
                  : "${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}",
              style: const TextStyle(fontSize: 13),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              side: BorderSide(
                color: selectedDate != null
                    ? _themeColor
                    : const Color(0xFFE2E8F0),
              ),
              foregroundColor: selectedDate != null
                  ? _themeColor
                  : const Color(0xFF4A5568),
            ),
          ),
          // filter by month
          OutlinedButton.icon(
            onPressed: pickMonth,
            icon: const Icon(Icons.date_range_rounded, size: 15),
            label: Text(
              selectedMonth == null
                  ? 'تصفية بالشهر'
                  : "${selectedMonth!.year}-${selectedMonth!.month.toString().padLeft(2, '0')}",
              style: const TextStyle(fontSize: 13),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              side: BorderSide(
                color: selectedMonth != null
                    ? _themeColor
                    : const Color(0xFFE2E8F0),
              ),
              foregroundColor: selectedMonth != null
                  ? _themeColor
                  : const Color(0xFF4A5568),
            ),
          ),
          // filter by year
          OutlinedButton.icon(
            onPressed: _showYearPicker,
            icon: const Icon(Icons.calendar_month_rounded, size: 15),
            label: Text(
              selectedYear == null ? 'تصفية بالسنة' : '$selectedYear',
              style: const TextStyle(fontSize: 13),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              side: BorderSide(
                color: selectedYear != null
                    ? _themeColor
                    : const Color(0xFFE2E8F0),
              ),
              foregroundColor: selectedYear != null
                  ? _themeColor
                  : const Color(0xFF4A5568),
            ),
          ),
          // clear all filters
          if (_hasActiveFilters)
            TextButton.icon(
              onPressed: resetFilter,
              icon: const Icon(Icons.close_rounded, size: 15),
              label: const Text('مسح الفلاتر', style: TextStyle(fontSize: 13)),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFE53E3E),
              ),
            ),
          // export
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

  // ── list header ───────────────────────────────────────────
  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'سجل حسابات الدكتور',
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

  // ── invoice list ──────────────────────────────────────────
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
      itemBuilder: (context, index) =>
          _buildInvoiceCard(filteredInvoices[index]),
    );
  }

  Widget _buildInvoiceCard(DoctorAccountModel invoice) {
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
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEBF8FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.medical_services_rounded,
                color: Color(0xFF2B6CB0),
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              invoice.invoiceNo,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: Color(0xFF1A202C),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(
                                  Icons.person_rounded,
                                  size: 12,
                                  color: Color(0xFF2B6CB0),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  invoice.doctorName,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF2B6CB0),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Total invoice amount badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FFF4),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${invoice.amount.toStringAsFixed(2)} ج.م',
                          style: const TextStyle(
                            color: Color(0xFF276749),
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
                      _tag(
                        Icons.account_balance_wallet_rounded,
                        'نصيب الدكتور: ${invoice.doctorShare.toStringAsFixed(2)} ج.م',
                        const Color(0xFF2B6CB0),
                      ),
                      if (invoice.clinicName != null &&
                          invoice.clinicName!.isNotEmpty)
                        _tag(
                          Icons.local_hospital_rounded,
                          invoice.clinicName!,
                          const Color(0xFF6B46C1),
                        ),
                      if (invoice.serviceName != null &&
                          invoice.serviceName!.isNotEmpty)
                        _tag(
                          Icons.medical_information_rounded,
                          invoice.serviceName!,
                          const Color(0xFF0694A2),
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
          ],
        ),
      ),
    );
  }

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
