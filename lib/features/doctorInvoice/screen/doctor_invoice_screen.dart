import 'package:clinic_erp_system_v3/features/clinic/model/clinic_model.dart';
import 'package:clinic_erp_system_v3/features/clinic/repo/clinic_repo.dart';
import 'package:clinic_erp_system_v3/features/doctor/model/doctor_model.dart';
import 'package:clinic_erp_system_v3/features/doctor/repo/doctor_repo.dart';
import 'package:clinic_erp_system_v3/features/doctorInvoice/model/doctor_invoice_model.dart';
import 'package:clinic_erp_system_v3/features/doctorInvoice/repo/doctor_invoice_repo.dart';
import 'package:clinic_erp_system_v3/helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';

class DoctorInvoicePage extends StatefulWidget {
  final String role;
  final String userName;
  const DoctorInvoicePage({
    super.key,
    required this.role,
    required this.userName,
  });

  @override
  State<DoctorInvoicePage> createState() => _DoctorInvoicePageState();
}

class _DoctorInvoicePageState extends State<DoctorInvoicePage> {
  // ── Controllers ──────────────────────────────────────────────────────────────
  final TextEditingController _patientController = TextEditingController();
  final TextEditingController _patientPhoneController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _searchPhoneController = TextEditingController();
  final TextEditingController _searchInvoiceController =
      TextEditingController();

  // ── Data ─────────────────────────────────────────────────────────────────────
  List<ClinicModel> clinics = [];
  List<DoctorModel> doctors = [];
  ClinicModel? filterClinic;
  DoctorModel? filterDoctor;
  ClinicModel? selectedClinic;
  DoctorModel? selectedDoctor;
  List<DoctorInvoiceModel> invoices = [];
  List<DoctorInvoiceModel> filterdInvoices = [];
  DateTime? filterDate;
  bool _isRefreshing = false;

  // ── Palette ───────────────────────────────────────────────────────────────────
  static const Color _primary = Color(0xFFB7791F);
  static const Color _primaryLight = Color(0xFFFFFAEB);
  static const Color _green = Color(0xFF276749);
  static const Color _greenLight = Color(0xFFF0FFF4);
  static const Color _red = Color(0xFFE53E3E);
  static const Color _textDark = Color(0xFF1A202C);
  static const Color _textLight = Color(0xFF718096);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _bg = Color(0xFFF7FAFC);
  static const Color _blue = Color(0xFF2B6CB0);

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
    await Future.wait([_loadClinics(), _loadDoctors(), _loadDoctorInvoices()]);
  }

  Future<void> _refreshAll() async {
    setState(() => _isRefreshing = true);
    selectedClinic = null;
    selectedDoctor = null;
    _patientController.clear();
    _patientPhoneController.clear();
    await _loadAll();
    _applyFilters();
    setState(() => _isRefreshing = false);
  }

  Future<void> _loadDoctors() async {
    final list = await DoctorRepo.instance.getAllDoctors();
    setState(() => doctors = list);
  }

  Future<void> _loadClinics() async {
    final list = await ClinicRepo.instance.getAllClinics();
    setState(() => clinics = list);
  }

  Future<void> _loadDoctorInvoices() async {
    final list = await DoctorInvoiceRepo.instance.getAllDoctorInvoices();
    setState(() {
      invoices = list;
      filterdInvoices = list.reversed.toList();
    });
  }

  String _formatDate(DateTime date) =>
      "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

  String _getDoctorName(String doctorId) => doctors
      .firstWhere(
        (d) => d.id == doctorId,
        orElse: () => DoctorModel(
          id: '',
          name: 'غير معروف',
          price: 0,
          clinicId: '',
          clinicPercent: 0,
          doctorPercent: 0,
          isActive: 0,
        ),
      )
      .name;

  String _getClinicName(String clinicId) => clinics
      .firstWhere(
        (c) => c.id == clinicId,
        orElse: () => ClinicModel(id: '', name: 'غير معروف', isActive: 0),
      )
      .name;

  void _applyFilters() {
    final query = _searchController.text.toLowerCase();
    final phoneQuery = _searchPhoneController.text.toLowerCase();
    final invoiceQuery = _searchInvoiceController.text.toLowerCase();
    setState(() {
      filterdInvoices = invoices
          .where((invoice) {
            return invoice.patientName.toLowerCase().contains(query) &&
                invoice.parientPhone.toLowerCase().contains(phoneQuery) &&
                invoice.invoiceNo.toLowerCase().contains(invoiceQuery) &&
                (filterClinic == null ||
                    invoice.clinicId == filterClinic!.id) &&
                (filterDoctor == null ||
                    invoice.doctorId == filterDoctor!.id) &&
                (filterDate == null ||
                    invoice.createdAt == _formatDate(filterDate!));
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

  bool _canShowInvoice() =>
      selectedDoctor != null &&
      selectedClinic != null &&
      _patientController.text.isNotEmpty;

  Future<void> _saveDoctorInvoice() async {
    final now = DateTime.now();
    final counter = await getNextInvoiceNumber('doctor');
    final date = _formatDate(now);
    final invoiceNumber =
        "INV-DOC-${date.replaceAll('-', '')}-${counter.toString().padLeft(3, '0')}";

    await DoctorInvoiceRepo.instance.createDoctorInvoice(
      DoctorInvoiceModel(
        id: const Uuid().v4(),
        invoiceNo: invoiceNumber,
        patientName: _patientController.text,
        parientPhone: _patientPhoneController.text,
        doctorId: selectedDoctor!.id,
        clinicId: selectedClinic!.id,
        clinicPercent: selectedDoctor!.clinicPercent,
        doctorPercent: selectedDoctor!.doctorPercent,
        systemUser: widget.userName,
        amount: selectedDoctor!.price,
        createdAt: date,
      ),
    );
    await _loadDoctorInvoices();
    setState(() {
      selectedClinic = null;
      selectedDoctor = null;
    });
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
      await DoctorInvoiceRepo.instance.deleteDoctorInvoice(id);
      await _loadDoctorInvoices();
      _applyFilters();
    }
  }

  Future<void> generateInvoice(
    String invoiceNumber,
    String date,
    String patientName,
    String patientPhone,
    String clinicName,
    String doctorName,
    String userName,
    double price,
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
                  "عيادة",
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Divider(),
              pw.Text("رقم الفاتورة: $invoiceNumber"),
              pw.Text("التاريخ: $date"),
              pw.Text("اسم المريض: $patientName"),
              pw.Text("الهاتف: $patientPhone"),
              pw.Text("الطبيب: $doctorName"),
              pw.Text("العيادة: $clinicName"),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [pw.Text("كشف"), pw.Text("$price جنيه")],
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
                    userName,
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
          if (_canShowInvoice()) ...[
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
          if (filterdInvoices.isEmpty)
            SliverToBoxAdapter(child: _buildEmptyState())
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildInvoiceCard(filterdInvoices[index]),
                  childCount: filterdInvoices.length,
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
                  Icons.receipt_long_rounded,
                  color: _primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'إصدار فاتورة جديدة',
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
              _clinicDropdown(),
              _doctorDropdown(),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _canShowInvoice() ? _saveDoctorInvoice : null,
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

  Widget _clinicDropdown() {
    return SizedBox(
      width: 220,
      child: DropdownButtonFormField<ClinicModel>(
        value: selectedClinic,
        items: clinics
            .map(
              (c) => DropdownMenuItem(
                value: c,
                child: Text(c.name, style: const TextStyle(fontSize: 14)),
              ),
            )
            .toList(),
        onChanged: (v) => setState(() {
          selectedClinic = v;
          selectedDoctor = null;
        }),
        decoration: InputDecoration(
          labelText: 'اختر العيادة',
          labelStyle: const TextStyle(color: _textLight, fontSize: 13),
          prefixIcon: const Icon(
            Icons.local_hospital_outlined,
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
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _doctorDropdown() {
    return SizedBox(
      width: 240,
      child: DropdownButtonFormField<DoctorModel>(
        value: selectedDoctor,
        items: doctors
            .where(
              (d) => selectedClinic != null && d.clinicId == selectedClinic!.id,
            )
            .map(
              (d) => DropdownMenuItem(
                value: d,
                child: Text(d.name, style: const TextStyle(fontSize: 14)),
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => selectedDoctor = v),
        decoration: InputDecoration(
          labelText: 'اختر الطبيب',
          labelStyle: const TextStyle(color: _textLight, fontSize: 13),
          prefixIcon: const Icon(
            Icons.medical_services_outlined,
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF276749), Color(0xFF2F855A)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 32),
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
                  '${_patientPhoneController.text} • د. ${selectedDoctor?.name ?? ''} • ${selectedClinic?.name ?? ''}',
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
                '${selectedDoctor?.price ?? 0}',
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
        filterClinic != null ||
        filterDoctor != null ||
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
          _filterDropdown<ClinicModel>(
            value: filterClinic,
            hint: 'كل العيادات',
            items: clinics,
            label: (c) => c.name,
            onChanged: (v) {
              setState(() => filterClinic = v);
              _applyFilters();
            },
          ),
          _filterDropdown<DoctorModel>(
            value: filterDoctor,
            hint: 'كل الأطباء',
            items: doctors,
            label: (d) => d.name,
            onChanged: (v) {
              setState(() => filterDoctor = v);
              _applyFilters();
            },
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
          if (hasFilters)
            TextButton.icon(
              onPressed: () {
                setState(() {
                  filterClinic = null;
                  filterDoctor = null;
                  filterDate = null;
                  _searchController.clear();
                  _searchPhoneController.clear();
                  _searchInvoiceController.clear();
                  filterdInvoices = invoices;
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

  Widget _filterDropdown<T>({
    required T? value,
    required String hint,
    required List<T> items,
    required String Function(T) label,
    required void Function(T?) onChanged,
  }) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Text(
            hint,
            style: const TextStyle(color: Color(0xFFA0AEC0), fontSize: 13),
          ),
          items: [
            DropdownMenuItem<T>(
              value: null,
              child: Text(hint, style: const TextStyle(fontSize: 13)),
            ),
            ...items.map(
              (item) => DropdownMenuItem<T>(
                value: item,
                child: Text(label(item), style: const TextStyle(fontSize: 13)),
              ),
            ),
          ],
          onChanged: onChanged,
          style: const TextStyle(color: Color(0xFF4A5568), fontSize: 13),
          isDense: true,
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
            '${filterdInvoices.length}',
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
          Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey[300]),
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
  Widget _buildInvoiceCard(DoctorInvoiceModel invoice) {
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
                color: _primaryLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFBD38D)),
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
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
                          border: Border.all(color: const Color(0xFF9AE6B4)),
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
                        _blue,
                      ),
                      _infoTag(
                        Icons.phone_outlined,
                        invoice.parientPhone,
                        const Color(0xFF4A5568),
                      ),
                      _infoTag(
                        Icons.local_hospital_rounded,
                        _getClinicName(invoice.clinicId),
                        const Color(0xFF6B46C1),
                      ),
                      _infoTag(
                        Icons.medical_services_outlined,
                        _getDoctorName(invoice.doctorId),
                        _green,
                      ),
                      _infoTag(
                        Icons.calendar_today_rounded,
                        invoice.createdAt,
                        _primary,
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
                  onPressed: () => generateInvoice(
                    invoice.invoiceNo,
                    invoice.createdAt,
                    invoice.patientName,
                    invoice.parientPhone,
                    _getClinicName(invoice.clinicId),
                    _getDoctorName(invoice.doctorId),
                    invoice.systemUser,
                    invoice.amount,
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
