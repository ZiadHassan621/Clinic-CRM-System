import 'package:clinic_erp_system_v3/features/lab%20expenses%20invoice/model/lab_expenses_invoice_model.dart';
import 'package:clinic_erp_system_v3/features/lab%20expenses%20invoice/repo/lab_expenses_invoice_repo.dart';
import 'package:clinic_erp_system_v3/features/lab/model/lab_model.dart';
import 'package:clinic_erp_system_v3/features/lab/repo/lab_repo.dart';
import 'package:clinic_erp_system_v3/helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';

class LabExpensesInvoicePage extends StatefulWidget {
  final String role;
  final String userName;
  const LabExpensesInvoicePage({
    super.key,
    required this.role,
    required this.userName,
  });

  @override
  State<LabExpensesInvoicePage> createState() => _LabExpensesInvoicePageState();
}

class _LabExpensesInvoicePageState extends State<LabExpensesInvoicePage> {
  // ── Controllers ───────────────────────────────────────────────────────────────
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _clinicPercentController =
      TextEditingController();
  final TextEditingController _labPercentController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _searchInvoiceController =
      TextEditingController();
  final TextEditingController _searchLabNameController =
      TextEditingController();

  // ── Lab dropdown state ────────────────────────────────────────────────────────
  List<LabModel> _labs = [];
  LabModel? _selectedLab; // replaces _labNameController

  // ── Data ──────────────────────────────────────────────────────────────────────
  List<LabExpensesInvoiceModel> invoices = [];
  List<LabExpensesInvoiceModel> filteredInvoices = [];
  DateTime? filterDate;
  bool _isRefreshing = false;

  // ── Palette ───────────────────────────────────────────────────────────────────
  static const Color _primary = Color(0xFFB7791F);
  static const Color _primaryLight = Color(0xFFFFFAEB);
  static const Color _green = Color(0xFF276749);
  static const Color _greenLight = Color(0xFFF0FFF4);
  static const Color _red = Color(0xFFE53E3E);
  static const Color _redLight = Color(0xFFFFF5F5);
  static const Color _textDark = Color(0xFF1A202C);
  static const Color _textLight = Color(0xFF718096);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _bg = Color(0xFFF7FAFC);
  static const Color _blue = Color(0xFF2B6CB0);
  static const Color _purple = Color(0xFF6B46C1);

  // ── Lifecycle ─────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _loadAll();
    _searchController.addListener(_applyFilters);
    _searchInvoiceController.addListener(_applyFilters);
    _searchLabNameController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    _priceController.dispose();
    _clinicPercentController.dispose();
    _labPercentController.dispose();
    _searchController.dispose();
    _searchInvoiceController.dispose();
    _searchLabNameController.dispose();
    super.dispose();
  }

  // ── Data helpers ──────────────────────────────────────────────────────────────
  Future<void> _loadAll() async {
    final labs = await LabRepo.instance.getAllLab();
    setState(() => _labs = labs);
    await _loadLabExpensesInvoices();
  }

  Future<void> _refreshAll() async {
    setState(() => _isRefreshing = true);
    _nameController.clear();
    _noteController.clear();
    _priceController.clear();
    _clinicPercentController.clear();
    _labPercentController.clear();
    setState(() => _selectedLab = null);
    await _loadAll();
    _applyFilters();
    setState(() => _isRefreshing = false);
  }

  Future<void> _loadLabExpensesInvoices() async {
    final list = await LabExpensesInvoiceRepo.instance
        .getAllLabExpensesInvoices();
    setState(() {
      invoices = list;
      filteredInvoices = list.reversed.toList();
    });
  }

  String _formatDate(DateTime date) =>
      "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

  // ── Filters ───────────────────────────────────────────────────────────────────
  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    final invoiceQuery = _searchInvoiceController.text.toLowerCase();
    // Search-by-exception: exclude rows whose labName contains this term.
    final excludeLab = _searchLabNameController.text.toLowerCase().trim();

    setState(() {
      filteredInvoices = invoices
          .where((invoice) {
            final matchName = invoice.name.toLowerCase().contains(query);
            final matchInvoice = invoice.invoiceNo.toLowerCase().contains(
              invoiceQuery,
            );
            final matchDate =
                filterDate == null ||
                invoice.createdAt == _formatDate(filterDate!);
            // Exclude rows whose labName contains the exclusion term.
            final notExcluded =
                excludeLab.isEmpty ||
                !invoice.labName.toLowerCase().contains(excludeLab);
            return matchName && matchInvoice && matchDate && notExcluded;
          })
          .toList()
          .reversed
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

  bool get _hasFilters =>
      filterDate != null ||
      _searchController.text.isNotEmpty ||
      _searchInvoiceController.text.isNotEmpty ||
      _searchLabNameController.text.isNotEmpty;

  // ── Form validation ───────────────────────────────────────────────────────────
  // Added labName to required fields — model requires it.
  bool _canShowInvoice() =>
      _nameController.text.isNotEmpty &&
      _selectedLab != null &&
      _priceController.text.isNotEmpty &&
      _clinicPercentController.text.isNotEmpty &&
      _labPercentController.text.isNotEmpty;

  // ── Save ──────────────────────────────────────────────────────────────────────
  Future<void> _saveLabExpensesInvoice() async {
    final now = DateTime.now();
    final counter = await getNextInvoiceNumber('lab_expenses');
    final date = _formatDate(now);
    final invoiceNumber =
        "INV-LAB-EXP-${date.replaceAll('-', '')}-${counter.toString().padLeft(3, '0')}";

    final price = double.tryParse(_priceController.text) ?? 0.0;
    final clinicPercent = double.tryParse(_clinicPercentController.text) ?? 0.0;
    final labPercent = double.tryParse(_labPercentController.text) ?? 0.0;

    await LabExpensesInvoiceRepo.instance.createLabExpensesInvoice(
      LabExpensesInvoiceModel(
        id: const Uuid().v4(),
        invoiceNo: invoiceNumber,
        name: _nameController.text,
        // labName comes from the selected LabModel, not a free-text field.
        labName: _selectedLab?.name ?? '',
        note: _noteController.text.isEmpty ? null : _noteController.text,
        clinicPercent: clinicPercent,
        labPercent: labPercent,
        price: price,
        createdAt: date,
      ),
    );

    await _loadLabExpensesInvoices();
    _nameController.clear();
    _noteController.clear();
    _priceController.clear();
    _clinicPercentController.clear();
    _labPercentController.clear();
    setState(() => _selectedLab = null);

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

  // ── Delete ────────────────────────────────────────────────────────────────────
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
      await LabExpensesInvoiceRepo.instance.deleteLabExpensesInvoice(id);
      await _loadLabExpensesInvoices();
      _applyFilters();
    }
  }

  // ── PDF ───────────────────────────────────────────────────────────────────────
  // Added labName parameter — displayed on the receipt.
  Future<void> generateInvoice(
    String invoiceNumber,
    String date,
    String name,
    String labName,
    String? note,
    double price,
    double clinicPercent,
    double labPercent,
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
                  "عيادة - مصروفات المعمل",
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Divider(),
              pw.Text("رقم الفاتورة: $invoiceNumber"),
              pw.Text("التاريخ: $date"),
              pw.Text("الاسم: $name"),
              // Added: lab name line on receipt.
              if (labName.isNotEmpty) pw.Text("اسم المختبر: $labName"),
              if (note != null && note.isNotEmpty) pw.Text("ملاحظة: $note"),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [pw.Text("السعر"), pw.Text("$price جنيه")],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [pw.Text("نسبة العيادة"), pw.Text("$clinicPercent%")],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [pw.Text("نسبة المعمل"), pw.Text("$labPercent%")],
              ),
              pw.Divider(),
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
  // BUILD
  // ════════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 24)),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildFormCard(),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          if (_canShowInvoice()) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildPreviewCard(),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildFilterRow(),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildListHeader(),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),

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

  // ── Lab selection helper ──────────────────────────────────────────────────────
  // When a lab is picked, auto-fill price, clinicPercent, labPercent from LabModel.
  void _onLabSelected(LabModel? lab) {
    setState(() {
      _selectedLab = lab;
      if (lab != null) {
        _priceController.text = lab.price.toString();
        _clinicPercentController.text = lab.clinicPercent.toString();
        _labPercentController.text = lab.labPercent.toString();
      } else {
        _priceController.clear();
        _clinicPercentController.clear();
        _labPercentController.clear();
      }
    });
  }

  Widget _buildLabDropdown() {
    return SizedBox(
      width: 260,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'اسم المختبر',
          labelStyle: const TextStyle(color: _textLight, fontSize: 13),
          prefixIcon: const Icon(
            Icons.science_rounded,
            color: _primary,
            size: 18,
          ),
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
            vertical: 4,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<LabModel>(
            value: _selectedLab,
            isExpanded: true,
            hint: const Text(
              'اختر المختبر',
              style: TextStyle(color: Color(0xFFA0AEC0), fontSize: 13),
            ),
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: _textLight,
              size: 20,
            ),
            style: const TextStyle(fontSize: 13, color: _textDark),
            items: _labs.map((lab) {
              return DropdownMenuItem<LabModel>(
                value: lab,
                child: Text(lab.name, overflow: TextOverflow.ellipsis),
              );
            }).toList(),
            onChanged: _onLabSelected,
          ),
        ),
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
                  Icons.science_outlined,
                  color: _primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'إصدار فاتورة مصروفات معمل',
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
                controller: _nameController,
                label: 'الاسم',
                icon: Icons.label_outline,
                width: 280,
                onChanged: (_) => setState(() {}),
              ),
              // ── Lab dropdown ─────────────────────────────────────────────
              _buildLabDropdown(),
              _formField(
                controller: _priceController,
                label: 'السعر (جنيه)',
                icon: Icons.attach_money_rounded,
                width: 200,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
              _formField(
                controller: _clinicPercentController,
                label: 'نسبة العيادة (%)',
                icon: Icons.percent_rounded,
                width: 200,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
              _formField(
                controller: _labPercentController,
                label: 'نسبة المعمل (%)',
                icon: Icons.percent_rounded,
                width: 200,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
              _formField(
                controller: _noteController,
                label: 'ملاحظة (اختياري)',
                icon: Icons.note_outlined,
                width: 300,
                onChanged: (_) => setState(() {}),
              ),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _canShowInvoice() ? _saveLabExpensesInvoice : null,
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
        ],
      ),
    );
  }

  Widget _formField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required double width,
    TextInputType? keyboardType,
    void Function(String)? onChanged,
  }) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.right,
        keyboardType: keyboardType,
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

  // ── Preview Card ──────────────────────────────────────────────────────────────
  Widget _buildPreviewCard() {
    final date = _formatDate(DateTime.now());
    final price = double.tryParse(_priceController.text) ?? 0.0;
    final clinicPercent = double.tryParse(_clinicPercentController.text) ?? 0.0;
    final labPercent = double.tryParse(_labPercentController.text) ?? 0.0;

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
          const Icon(Icons.science_rounded, color: Colors.white, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _nameController.text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                // show lab name from selected LabModel
                if (_selectedLab != null)
                  Text(
                    'المختبر: ${_selectedLab!.name}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 12,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  'عيادة: $clinicPercent% • معمل: $labPercent%',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 13,
                  ),
                ),
                Text(
                  'التاريخ: $date',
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
                '$price',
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
            hint: 'بحث بالاسم...',
            icon: Icons.search_rounded,
            width: 200,
          ),
          _filterTextField(
            controller: _searchInvoiceController,
            hint: 'بحث برقم الفاتورة...',
            icon: Icons.receipt_long_outlined,
            width: 210,
          ),
          // Added: exclude by lab name field
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchLabNameController,
            builder: (_, val, __) => SizedBox(
              width: 220,
              height: 44,
              child: TextField(
                controller: _searchLabNameController,
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'استثناء باسم المختبر...',
                  hintStyle: const TextStyle(
                    color: Color(0xFFA0AEC0),
                    fontSize: 13,
                  ),
                  prefixIcon: Stack(
                    alignment: Alignment.center,
                    children: const [
                      Icon(Icons.science_rounded, color: _textLight, size: 16),
                      Positioned(
                        bottom: 6,
                        right: 6,
                        child: Icon(Icons.block_rounded, color: _red, size: 11),
                      ),
                    ],
                  ),
                  suffixIcon: val.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: _textLight,
                          ),
                          onPressed: () => _searchLabNameController.clear(),
                        )
                      : null,
                  filled: true,
                  fillColor: val.text.isNotEmpty ? _redLight : _bg,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: val.text.isNotEmpty ? _red : _border,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: _red),
                  ),
                ),
              ),
            ),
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
              foregroundColor: const Color(0xFF4A5568),
            ),
          ),
          if (_hasFilters)
            TextButton.icon(
              onPressed: () {
                setState(() {
                  filterDate = null;
                  _searchController.clear();
                  _searchInvoiceController.clear();
                  _searchLabNameController.clear();
                  filteredInvoices = invoices.reversed.toList();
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
            borderSide: const BorderSide(color: _blue),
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
          'سجل الفواتير',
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
          Icon(Icons.science_outlined, size: 64, color: Colors.grey[300]),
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
  Widget _buildInvoiceCard(LabExpensesInvoiceModel invoice) {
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
                color: const Color(0xFFFAF5FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD6BCFA)),
              ),
              child: const Icon(
                Icons.science_outlined,
                color: _purple,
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
                          border: Border.all(color: const Color(0xFF9AE6B4)),
                        ),
                        child: Text(
                          '${invoice.price} ج.م',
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
                      _infoTag(Icons.label_outline, invoice.name, _purple),
                      // Added: show labName tag if non-empty
                      if (invoice.labName.isNotEmpty)
                        _infoTag(Icons.science_rounded, invoice.labName, _blue),
                      _infoTag(
                        Icons.business_outlined,
                        'عيادة: ${invoice.clinicPercent}%',
                        _blue,
                      ),
                      _infoTag(
                        Icons.science_outlined,
                        'معمل: ${invoice.labPercent}%',
                        _green,
                      ),
                      _infoTag(
                        Icons.calendar_today_rounded,
                        invoice.createdAt,
                        _primary,
                      ),
                      if (invoice.note != null && invoice.note!.isNotEmpty)
                        _infoTag(
                          Icons.note_outlined,
                          invoice.note!,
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
                  tooltip: 'طباعة الفاتورة',
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBF8FF),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF90CDF4)),
                    ),
                    child: const Icon(
                      Icons.print_rounded,
                      color: _blue,
                      size: 18,
                    ),
                  ),
                  // Added: pass labName to generateInvoice
                  onPressed: () => generateInvoice(
                    invoice.invoiceNo,
                    invoice.createdAt,
                    invoice.name,
                    invoice.labName,
                    invoice.note,
                    invoice.price,
                    invoice.clinicPercent,
                    invoice.labPercent,
                  ),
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
