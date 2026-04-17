import 'package:clinic_erp_system_v3/features/medical%20examination%20invoice/model/medical_examination_invoice_item_model.dart';
import 'package:clinic_erp_system_v3/features/medical%20examination%20invoice/model/medical_examination_invoice_model.dart';
import 'package:clinic_erp_system_v3/features/medical%20examination%20invoice/repo/medical_examination_invoice_repo.dart';
import 'package:clinic_erp_system_v3/features/medical%20examinations/model/medical_examination_model.dart';
import 'package:clinic_erp_system_v3/features/medical%20examinations/repo/medical_examination_repo.dart';
import 'package:clinic_erp_system_v3/helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';

class MedicalExaminationInvoicePage extends StatefulWidget {
  final String role;
  final String userName;

  const MedicalExaminationInvoicePage({
    super.key,
    required this.role,
    required this.userName,
  });

  @override
  State<MedicalExaminationInvoicePage> createState() =>
      _MedicalExaminationInvoicePageState();
}

class _MedicalExaminationInvoicePageState
    extends State<MedicalExaminationInvoicePage> {
  // ── Controllers ──────────────────────────────────────────────────────────────
  final TextEditingController _patientController = TextEditingController();
  final TextEditingController _patientPhoneController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _searchPhoneController = TextEditingController();
  final TextEditingController _searchInvoiceController =
      TextEditingController();

  // ── Data ─────────────────────────────────────────────────────────────────────
  List<MedicalExaminationModel> allExaminations = [];
  List<MedicalExaminationModel> selectedExaminations = [];
  List<MedicalExaminationInvoiceModel> invoices = [];
  List<MedicalExaminationInvoiceModel> filteredInvoices = [];
  final Map<String, List<MedicalExaminationInvoiceItemModel>> _itemsCache = {};

  // ── Filters ───────────────────────────────────────────────────────────────────
  DateTime? filterDate;
  bool _isRefreshing = false;
  String? _expandedInvoiceId;

  // ── Palette ───────────────────────────────────────────────────────────────────
  static const Color _primary = Color(0xFF6B46C1);
  static const Color _primaryLight = Color(0xFFFAF5FF);
  static const Color _primaryBorder = Color(0xFFD6BCFA);
  static const Color _amber = Color(0xFFB7791F);
  static const Color _green = Color(0xFF276749);
  static const Color _greenLight = Color(0xFFF0FFF4);
  static const Color _red = Color(0xFFE53E3E);
  static const Color _textDark = Color(0xFF1A202C);
  static const Color _textMid = Color(0xFF4A5568);
  static const Color _textLight = Color(0xFF718096);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _bg = Color(0xFFF7FAFC);

  @override
  void initState() {
    super.initState();
    _loadAll();
    _searchController.addListener(_applyFilters);
    _searchPhoneController.addListener(_applyFilters);
    _searchInvoiceController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _patientController.dispose();
    _patientPhoneController.dispose();
    _searchController.dispose();
    _searchPhoneController.dispose();
    _searchInvoiceController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadExaminations(), _loadInvoices()]);
  }

  Future<void> _refreshAll() async {
    setState(() => _isRefreshing = true);
    await _loadAll();
    _applyFilters();
    setState(() => _isRefreshing = false);
  }

  Future<void> _loadExaminations() async {
    final list = await MedicalExaminationRepo.instance.getActiveExaminations();
    setState(() => allExaminations = list);
  }

  Future<void> _loadInvoices() async {
    final list = await MedicalExaminationInvoiceRepo.instance.getAllInvoices();
    setState(() {
      invoices = list;
      filteredInvoices = list;
    });
  }

  Future<List<MedicalExaminationInvoiceItemModel>> _getItems(
    String invoiceId,
  ) async {
    if (!_itemsCache.containsKey(invoiceId)) {
      _itemsCache[invoiceId] = await MedicalExaminationInvoiceRepo.instance
          .getInvoiceItems(invoiceId);
    }
    return _itemsCache[invoiceId]!;
  }

  String _formatDate(DateTime date) =>
      "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

  double get _totalAmount =>
      selectedExaminations.fold(0, (sum, e) => sum + e.price);

  bool _canSave() =>
      selectedExaminations.isNotEmpty &&
      _patientController.text.trim().isNotEmpty;

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    final phoneQuery = _searchPhoneController.text.toLowerCase();
    final invoiceQuery = _searchInvoiceController.text.toLowerCase();
    setState(() {
      filteredInvoices = invoices
          .where(
            (inv) =>
                inv.patientName.toLowerCase().contains(query) &&
                (inv.patientPhone ?? '').toLowerCase().contains(phoneQuery) &&
                inv.invoiceNo.toLowerCase().contains(invoiceQuery) &&
                (filterDate == null ||
                    inv.createdAt == _formatDate(filterDate!)),
          )
          .toList();
    });
  }

  Future<void> _pickFilterDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => filterDate = picked);
      _applyFilters();
    }
  }

  Future<void> _saveInvoice() async {
    final now = DateTime.now();
    final counter = await getNextInvoiceNumber('medical');
    final date = _formatDate(now);
    final invoiceNumber =
        "INV-MED-${date.replaceAll('-', '')}-${counter.toString().padLeft(3, '0')}";
    final invoiceId = const Uuid().v4();

    final invoice = MedicalExaminationInvoiceModel(
      id: invoiceId,
      invoiceNo: invoiceNumber,
      patientName: _patientController.text.trim(),
      patientPhone: _patientPhoneController.text.trim().isEmpty
          ? null
          : _patientPhoneController.text.trim(),
      systemUser: widget.userName,
      amount: _totalAmount,
      createdAt: date,
    );

    final items = selectedExaminations
        .map(
          (e) => MedicalExaminationInvoiceItemModel(
            id: const Uuid().v4(),
            invoiceId: invoiceId,
            testId: e.id,
            testName: e.name,
            price: e.price,
            clinicPercent: e.clinicPercent,
            medicalExaminationPercent: e.medicalExaminationPercent,
          ),
        )
        .toList();

    await MedicalExaminationInvoiceRepo.instance.createInvoiceWithItems(
      invoice: invoice,
      items: items,
    );

    await _loadInvoices();
    setState(() => selectedExaminations.clear());
    _patientController.clear();
    _patientPhoneController.clear();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'تم حفظ الفاتورة بنجاح',
          textAlign: TextAlign.right,
        ),
        backgroundColor: _green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _deleteInvoice(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'تأكيد الحذف',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text('هل تريد حذف هذه الفاتورة؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء', style: TextStyle(color: _textLight)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _red,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      _itemsCache.remove(id);
      await MedicalExaminationInvoiceRepo.instance.deleteInvoice(id);
      await _loadInvoices();
      _applyFilters();
    }
  }

  Future<void> _printInvoice(
    MedicalExaminationInvoiceModel invoice,
    List<MedicalExaminationInvoiceItemModel> items,
  ) async {
    final pdf = pw.Document();
    final font = pw.Font.ttf(
      await rootBundle.load("assets/fonts/Cairo-regular-font.ttf"),
    );
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          80 * PdfPageFormat.mm,
          double.infinity,
          marginAll: 5,
        ),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: font, bold: font),
        build: (context) => pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  "فاتورة فحوصات طبية",
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Divider(),
              pw.Text("رقم الفاتورة: ${invoice.invoiceNo}"),
              pw.Text("التاريخ: ${invoice.createdAt}"),
              pw.Text("اسم المريض: ${invoice.patientName}"),
              if (invoice.patientPhone != null)
                pw.Text("الهاتف: ${invoice.patientPhone}"),
              pw.SizedBox(height: 8),
              pw.Divider(),
              pw.Text(
                "الفحوصات:",
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              ...items.map(
                (item) => pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(item.testName),
                    pw.Text("${item.price} جنيه"),
                  ],
                ),
              ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    "الإجمالي",
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    "${invoice.amount} جنيه",
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    "الاستقبال",
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    invoice.systemUser,
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              pw.SizedBox(height: 15),
              pw.Center(child: pw.Text("شكراً لزيارتكم")),
            ],
          ),
        ),
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  // ════════════════════════════════════════════════════════════════════════════
  // BUILD — CustomScrollView so everything scrolls together
  // ════════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 24)),

          // form card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildFormCard(),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          // preview card (conditional)
          if (_canSave()) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildPreviewCard(),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],

          // filter row
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildFilterRow(),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // list header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildListHeader(),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // invoice list
          if (filteredInvoices.isEmpty)
            SliverToBoxAdapter(child: _buildEmptyState())
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) =>
                      _buildInvoiceCard(filteredInvoices[index]),
                  childCount: filteredInvoices.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Form Card ─────────────────────────────────────────────────────────────────
  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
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
                  Icons.medical_services_rounded,
                  color: _primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'إصدار فاتورة فحوصات طبية جديدة',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              _formField(
                controller: _patientController,
                label: 'اسم المريض',
                icon: Icons.person_outline_rounded,
                width: 240,
                onChanged: (_) => setState(() {}),
              ),
              _formField(
                controller: _patientPhoneController,
                label: 'هاتف المريض',
                icon: Icons.phone_outlined,
                width: 260,
                onChanged: (_) => setState(() {}),
              ),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _canSave() ? _saveInvoice : null,
                  icon: const Icon(Icons.save_rounded, size: 20),
                  label: const Text(
                    'حفظ الفاتورة',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _border,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _buildExaminationsSelector(),
        ],
      ),
    );
  }

  Widget _buildExaminationsSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.medical_services_outlined,
              color: _primary,
              size: 16,
            ),
            const SizedBox(width: 6),
            const Text(
              'اختر الفحوصات',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
            const SizedBox(width: 8),
            if (selectedExaminations.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _primaryLight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _primaryBorder),
                ),
                child: Text(
                  '${selectedExaminations.length} محدد',
                  style: const TextStyle(
                    color: _primary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (allExaminations.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            alignment: Alignment.center,
            child: const Text(
              'لا توجد فحوصات متاحة',
              style: TextStyle(color: _textLight, fontSize: 13),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: allExaminations.map((exam) {
              final isSelected = selectedExaminations.any(
                (e) => e.id == exam.id,
              );
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      selectedExaminations.removeWhere((e) => e.id == exam.id);
                    } else {
                      selectedExaminations.add(exam);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? _primary : _bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected ? _primary : _border,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSelected
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        size: 14,
                        color: isSelected ? Colors.white : _textLight,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        exam.name,
                        style: TextStyle(
                          fontSize: 13,
                          color: isSelected ? Colors.white : _textMid,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${exam.price} ج',
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected
                              ? Colors.white.withOpacity(0.8)
                              : _textLight,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        if (selectedExaminations.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _primaryLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _primaryBorder),
            ),
            child: Column(
              children: [
                ...selectedExaminations.map(
                  (e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_rounded,
                          size: 13,
                          color: _primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            e.name,
                            style: const TextStyle(
                              fontSize: 12,
                              color: _textMid,
                            ),
                          ),
                        ),
                        Text(
                          '${e.price} ج.م',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () =>
                              setState(() => selectedExaminations.remove(e)),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: _red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'الإجمالي',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _textDark,
                      ),
                    ),
                    Text(
                      '$_totalAmount ج.م',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: _primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ── Preview Card ──────────────────────────────────────────────────────────────
  Widget _buildPreviewCard() {
    final date = _formatDate(DateTime.now());
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6B46C1), Color(0xFF805AD5)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.medical_services_rounded,
            color: Colors.white,
            size: 32,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _patientController.text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _patientPhoneController.text.isNotEmpty
                      ? _patientPhoneController.text
                      : 'لا يوجد هاتف',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 13,
                  ),
                ),
                Text(
                  'التاريخ: $date • ${selectedExaminations.length} فحص',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$_totalAmount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'جنيه',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Filter Row ────────────────────────────────────────────────────────────────
  Widget _buildFilterRow() {
    final hasFilters =
        filterDate != null ||
        _searchController.text.isNotEmpty ||
        _searchPhoneController.text.isNotEmpty ||
        _searchInvoiceController.text.isNotEmpty;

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
          _filterTextField(
            controller: _searchController,
            hint: 'بحث باسم المريض...',
            icon: Icons.search_rounded,
            width: 200,
          ),
          _filterTextField(
            controller: _searchPhoneController,
            hint: 'بحث برقم الهاتف...',
            icon: Icons.phone_outlined,
            width: 190,
          ),
          _filterTextField(
            controller: _searchInvoiceController,
            hint: 'بحث برقم الفاتورة...',
            icon: Icons.receipt_long_outlined,
            width: 210,
          ),
          OutlinedButton.icon(
            onPressed: _pickFilterDate,
            icon: const Icon(Icons.calendar_today_rounded, size: 16),
            label: Text(
              filterDate == null ? 'تصفية بالتاريخ' : _formatDate(filterDate!),
              style: const TextStyle(fontSize: 13),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              side: const BorderSide(color: _border),
              foregroundColor: _textMid,
            ),
          ),
          if (hasFilters)
            TextButton.icon(
              onPressed: () {
                setState(() {
                  filterDate = null;
                  _searchController.clear();
                  _searchPhoneController.clear();
                  _searchInvoiceController.clear();
                  filteredInvoices = invoices;
                });
              },
              icon: const Icon(Icons.close_rounded, size: 16),
              label: const Text('مسح الفلاتر', style: TextStyle(fontSize: 13)),
              style: TextButton.styleFrom(foregroundColor: _red),
            ),
        ],
      ),
    );
  }

  Widget _filterTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required double width,
  }) {
    return SizedBox(
      width: width,
      height: 44,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.right,
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFFA0AEC0), fontSize: 13),
          prefixIcon: Icon(icon, color: _textLight, size: 18),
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
    );
  }

  // ── List Header ───────────────────────────────────────────────────────────────
  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'سجل فواتير الفحوصات الطبية',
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
            '${filteredInvoices.length}',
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
            onPressed: _isRefreshing ? null : _refreshAll,
            tooltip: 'تحديث',
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _isRefreshing ? _primaryLight : _bg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _border),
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

  // ── Empty State ───────────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.medical_services_outlined,
            size: 64,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            'لا توجد فواتير',
            style: TextStyle(color: Colors.grey[500], fontSize: 16),
          ),
        ],
      ),
    );
  }

  // ── Invoice Card ──────────────────────────────────────────────────────────────
  Widget _buildInvoiceCard(MedicalExaminationInvoiceModel invoice) {
    final isExpanded = _expandedInvoiceId == invoice.id;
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
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _primaryLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _primaryBorder),
                  ),
                  child: const Icon(
                    Icons.medical_services_rounded,
                    color: _primary,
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
                          Text(
                            invoice.invoiceNo,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: _textDark,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _greenLight,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFF9AE6B4),
                              ),
                            ),
                            child: Text(
                              '${invoice.amount} ج.م',
                              style: const TextStyle(
                                color: _green,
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
                          _infoTag(
                            Icons.person_outline_rounded,
                            invoice.patientName,
                            _primary,
                          ),
                          if (invoice.patientPhone != null &&
                              invoice.patientPhone!.isNotEmpty)
                            _infoTag(
                              Icons.phone_outlined,
                              invoice.patientPhone!,
                              _textMid,
                            ),
                          _infoTag(
                            Icons.calendar_today_rounded,
                            invoice.createdAt,
                            _amber,
                          ),
                          _infoTag(
                            Icons.person_rounded,
                            invoice.systemUser,
                            _textLight,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  children: [
                    IconButton(
                      tooltip: isExpanded ? 'إخفاء الفحوصات' : 'عرض الفحوصات',
                      icon: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isExpanded ? _primaryLight : _bg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isExpanded ? _primaryBorder : _border,
                          ),
                        ),
                        child: Icon(
                          isExpanded
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          color: isExpanded ? _primary : _textLight,
                          size: 18,
                        ),
                      ),
                      onPressed: () async {
                        if (!isExpanded) await _getItems(invoice.id);
                        setState(() {
                          _expandedInvoiceId = isExpanded ? null : invoice.id;
                        });
                      },
                    ),
                    IconButton(
                      tooltip: 'طباعة الفاتورة',
                      icon: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _primaryLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _primaryBorder),
                        ),
                        child: const Icon(
                          Icons.print_rounded,
                          color: _primary,
                          size: 18,
                        ),
                      ),
                      onPressed: () async {
                        final items = await _getItems(invoice.id);
                        await _printInvoice(invoice, items);
                      },
                    ),
                    if (widget.role == "ADMIN")
                      IconButton(
                        tooltip: 'حذف الفاتورة',
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF5F5),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFEB2B2)),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: _red,
                            size: 18,
                          ),
                        ),
                        onPressed: () => _deleteInvoice(invoice.id),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (isExpanded)
            FutureBuilder<List<MedicalExaminationInvoiceItemModel>>(
              future: _getItems(invoice.id),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(
                      child: SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }
                final items = snapshot.data ?? [];
                return Container(
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: _border)),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(14),
                      bottomRight: Radius.circular(14),
                    ),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.medical_services_outlined,
                            size: 14,
                            color: _primary,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'الفحوصات',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: _textDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.chevron_left_rounded,
                                size: 14,
                                color: _primary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  item.testName,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: _textMid,
                                  ),
                                ),
                              ),
                              Text(
                                '${item.price} ج.م',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: _primary,
                                  fontWeight: FontWeight.w600,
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
            ),
        ],
      ),
    );
  }

  // ── Shared helpers ────────────────────────────────────────────────────────────
  Widget _formField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required double width,
    void Function(String)? onChanged,
  }) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.right,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: _textLight, fontSize: 13),
          prefixIcon: Icon(icon, color: _primary, size: 18),
          filled: true,
          fillColor: _bg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _primary, width: 1.8),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _infoTag(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.15)),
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
