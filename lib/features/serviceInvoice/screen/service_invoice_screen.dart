import 'package:clinic_erp_system_v3/features/doctor/model/doctor_model.dart';
import 'package:clinic_erp_system_v3/features/doctor/repo/doctor_repo.dart';
import 'package:clinic_erp_system_v3/features/nurse/model/nurse_model.dart';
import 'package:clinic_erp_system_v3/features/nurse/repo/nurse_repo.dart';
import 'package:clinic_erp_system_v3/features/service/model/service_model.dart';
import 'package:clinic_erp_system_v3/features/service/repo/service_repo.dart';
import 'package:clinic_erp_system_v3/features/serviceInvoice/model/service_invoice_model.dart';
import 'package:clinic_erp_system_v3/features/serviceInvoice/repo/service_invoice_repo.dart';
import 'package:clinic_erp_system_v3/helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';

class ServiceInvoicePage extends StatefulWidget {
  final String role;
  final String userName;
  const ServiceInvoicePage({
    super.key,
    required this.role,
    required this.userName,
  });

  @override
  State<ServiceInvoicePage> createState() => _ServiceInvoicePageState();
}

class _ServiceInvoicePageState extends State<ServiceInvoicePage> {
  // ── Data ──────────────────────────────────────────────────────────────────────
  List<NurseModel> nurses = [];
  List<DoctorModel> doctors = [];
  List<ServiceModel> services = [];
  List<ServiceInvoiceModel> serviceInvoices = [];
  List<ServiceInvoiceModel> filteredInvoices = [];

  // ── Form selections ───────────────────────────────────────────────────────────
  NurseModel? selectedNurse;
  DoctorModel? selectedDoctor;
  ServiceModel? selectedService;
  final TextEditingController _patientNameController = TextEditingController();
  final TextEditingController _patientPhoneController = TextEditingController();

  // ── Filter state ──────────────────────────────────────────────────────────────
  NurseModel? filterNurse;
  DoctorModel? filterDoctor;
  ServiceModel? filterService;
  DateTime? filterDate;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _searchNameController = TextEditingController();
  final TextEditingController _searchPhoneController = TextEditingController();

  // ── UI state ──────────────────────────────────────────────────────────────────
  bool _loading = true;
  bool _isRefreshing = false;

  // ── Palette ───────────────────────────────────────────────────────────────────
  static const Color _primary = Color(0xFF2C7A7B);
  static const Color _primaryLight = Color(0xFFE6FFFA);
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
    _searchController.addListener(_applyFilters);
    _searchNameController.addListener(_applyFilters);
    _searchPhoneController.addListener(_applyFilters);
    _init();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchNameController.dispose();
    _searchPhoneController.dispose();
    _patientNameController.dispose();
    _patientPhoneController.dispose();
    super.dispose();
  }

  // ── Loaders ───────────────────────────────────────────────────────────────────
  Future<void> _init() async {
    setState(() => _loading = true);
    await Future.wait([
      _loadServices(),
      _loadNurses(),
      _loadDoctors(),
      _loadServiceInvoices(),
    ]);
    _applyFilters();
    setState(() => _loading = false);
  }

  Future<void> _refresh() async {
    selectedDoctor = null;
    selectedNurse = null;
    selectedService = null;
    _patientNameController.clear();
    _patientPhoneController.clear();
    setState(() => _isRefreshing = true);
    await Future.wait([
      _loadServices(),
      _loadNurses(),
      _loadDoctors(),
      _loadServiceInvoices(),
    ]);
    _applyFilters();
    setState(() => _isRefreshing = false);
  }

  Future<void> _loadServices() async =>
      services = await ServiceRepo.instance.getUnDownpaymentService();
  Future<void> _loadNurses() async =>
      nurses = await NurseRepo.instance.getAllNurses();
  Future<void> _loadDoctors() async =>
      doctors = await DoctorRepo.instance.getAllDoctors();
  Future<void> _loadServiceInvoices() async => serviceInvoices =
      await ServiceInvoiceRepo.instance.getAllServiceInvoices();

  // ── Filters ───────────────────────────────────────────────────────────────────
  void _applyFilters() {
    final invoiceQuery = _searchController.text.toLowerCase();
    final nameQuery = _searchNameController.text.toLowerCase();
    final phoneQuery = _searchPhoneController.text.toLowerCase();
    setState(() {
      filteredInvoices = serviceInvoices.reversed.where((inv) {
        return inv.invoiceNo.toLowerCase().contains(invoiceQuery) &&
            (inv.patientName ?? '').toLowerCase().contains(nameQuery) &&
            (inv.patientPhone ?? '').toLowerCase().contains(phoneQuery) &&
            (filterNurse == null || inv.nurseId == filterNurse!.id) &&
            (filterDoctor == null || inv.doctorId == filterDoctor!.id) &&
            (filterService == null || inv.serviceId == filterService!.id) &&
            (filterDate == null || inv.createdAt == _formatDate(filterDate!));
      }).toList();
    });
  }

  bool get _hasActiveFilters =>
      filterNurse != null ||
      filterDoctor != null ||
      filterService != null ||
      filterDate != null ||
      _searchController.text.isNotEmpty ||
      _searchNameController.text.isNotEmpty ||
      _searchPhoneController.text.isNotEmpty;

  void _clearFilters() {
    filterNurse = null;
    filterDoctor = null;
    filterService = null;
    filterDate = null;
    _searchController.clear();
    _searchNameController.clear();
    _searchPhoneController.clear();
    _applyFilters();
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

  // ── Helpers ───────────────────────────────────────────────────────────────────
  String _formatDate(DateTime d) =>
      "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  String _nurseNameById(String id) =>
      nurses.where((e) => e.id == id).map((e) => e.name).firstOrNull ?? '-';
  String _doctorNameById(String id) =>
      doctors.where((e) => e.id == id).map((e) => e.name).firstOrNull ?? '-';
  String _serviceNameById(String id) =>
      services.where((e) => e.id == id).map((e) => e.name).firstOrNull ?? '-';

  bool _canPreview() =>
      selectedService != null &&
      (selectedNurse != null || selectedDoctor != null);

  // ── Save ──────────────────────────────────────────────────────────────────────
  Future<void> _saveServiceInvoice() async {
    if (selectedService == null) return;
    if (selectedNurse == null && selectedDoctor == null) return;

    final now = DateTime.now();
    final counter = await getNextInvoiceNumber('service');
    final date = _formatDate(now);
    final invoiceNumber =
        "INV-SRV-${date.replaceAll('-', '')}-${counter.toString().padLeft(3, '0')}";

    await ServiceInvoiceRepo.instance.createServiceInvoice(
      ServiceInvoiceModel(
        id: const Uuid().v4(),
        invoiceNo: invoiceNumber,
        systemUser: widget.userName,
        servicePrice: selectedService!.price,
        amountPaid: selectedService!.price,
        servicePercent: selectedService!.servicePercent,
        clinicPercent: selectedService!.clinicPercent,
        serviceId: selectedService!.id,
        doctorId: selectedDoctor?.id,
        nurseId: selectedNurse?.id,
        patientName: _patientNameController.text.trim().isEmpty
            ? null
            : _patientNameController.text.trim(),
        patientPhone: _patientPhoneController.text.trim().isEmpty
            ? null
            : _patientPhoneController.text.trim(),
        createdAt: date,
      ),
    );

    setState(() {
      selectedDoctor = null;
      selectedNurse = null;
      selectedService = null;
    });
    _patientNameController.clear();
    _patientPhoneController.clear();
    await _loadServiceInvoices();
    _applyFilters();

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
      await ServiceInvoiceRepo.instance.deleteServiceInvoice(id);
      await _loadServiceInvoices();
      _applyFilters();
    }
  }

  Future<void> _printInvoice(ServiceInvoiceModel inv) async {
    final nurseName = _nurseNameById(inv.nurseId ?? '');
    final doctorName = _doctorNameById(inv.doctorId ?? '');
    final serviceName = _serviceNameById(inv.serviceId);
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
              pw.Text("رقم الفاتورة: ${inv.invoiceNo}"),
              pw.Text("التاريخ: ${inv.createdAt}"),
              pw.Text("الخدمة: $serviceName"),
              if ((inv.patientName ?? '').isNotEmpty)
                pw.Text("المريض: ${inv.patientName}"),
              if ((inv.patientPhone ?? '').isNotEmpty)
                pw.Text("الهاتف: ${inv.patientPhone}"),
              if ((inv.doctorId ?? '').isNotEmpty)
                pw.Text("الطبيب: $doctorName"),
              if ((inv.nurseId ?? '').isNotEmpty)
                pw.Text("الممرضة: $nurseName"),
              pw.Text("الاستقبال: ${inv.systemUser}"),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("خدمة"),
                  pw.Text("${inv.servicePrice} جنيه"),
                ],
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
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _primary));
    }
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

          if (_canPreview()) ...[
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
                'إصدار فاتورة خدمة جديدة',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              // ── nurse ────────────────────────────────────────────────────
              _formDropdown<NurseModel?>(
                value: selectedNurse,
                label: 'اسم الممرضة',
                icon: Icons.person_outline_rounded,
                items: nurses,
                itemLabel: (n) => n!.name,
                onChanged: (v) => setState(() => selectedNurse = v),
                width: 220,
              ),
              // ── doctor ───────────────────────────────────────────────────
              _formDropdown<DoctorModel?>(
                value: selectedDoctor,
                label: 'اسم الطبيب',
                icon: Icons.medical_services_outlined,
                items: doctors,
                itemLabel: (d) => d!.name,
                onChanged: (v) => setState(() => selectedDoctor = v),
                width: 250,
              ),
              // ── service ──────────────────────────────────────────────────
              _formDropdown<ServiceModel?>(
                value: selectedService,
                label: 'اسم الخدمة',
                icon: Icons.miscellaneous_services_rounded,
                items: services,
                itemLabel: (s) => s!.name,
                onChanged: (v) => setState(() => selectedService = v),
                width: 220,
              ),
              // ── patient name ──────────────────────────────────────────────
              _formField(
                controller: _patientNameController,
                label: 'اسم المريض',
                icon: Icons.person_outline_rounded,
                width: 220,
                onChanged: (_) => setState(() {}),
              ),
              // ── patient phone ─────────────────────────────────────────────
              SizedBox(
                width: 200,
                child: TextField(
                  controller: _patientPhoneController,
                  textAlign: TextAlign.right,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(fontSize: 14, color: _textDark),
                  decoration: InputDecoration(
                    labelText: 'رقم هاتف المريض',
                    labelStyle: const TextStyle(
                      color: _textLight,
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.phone_rounded,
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
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              // ── service price (read-only) ─────────────────────────────────
              SizedBox(
                width: 180,
                child: TextField(
                  readOnly: true,
                  controller: TextEditingController(
                    text: selectedService != null
                        ? '${selectedService!.price}'
                        : '-',
                  ),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _green,
                  ),
                  decoration: InputDecoration(
                    labelText: 'سعر الخدمة',
                    labelStyle: const TextStyle(
                      color: _textLight,
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.attach_money_rounded,
                      color: _green,
                      size: 18,
                    ),
                    suffixText: 'ج.م',
                    suffixStyle: const TextStyle(
                      color: _green,
                      fontWeight: FontWeight.bold,
                    ),
                    filled: true,
                    fillColor: _greenLight,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF9AE6B4)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF9AE6B4)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _green, width: 1.8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              // ── save button ───────────────────────────────────────────────
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _canPreview() ? _saveServiceInvoice : null,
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

  Widget _formDropdown<T>({
    required T? value,
    required String label,
    required IconData icon,
    required List<T> items,
    required String Function(T) itemLabel,
    required void Function(T?) onChanged,
    required double width,
  }) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T>(
        value: value,
        items: items
            .map(
              (item) => DropdownMenuItem<T>(
                value: item,
                child: Text(
                  itemLabel(item),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            )
            .toList(),
        onChanged: onChanged,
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
    final price = selectedService!.price;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2C7A7B), Color(0xFF285E61)],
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
                  selectedService!.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  children: [
                    if (_patientNameController.text.isNotEmpty)
                      _previewChip(
                        Icons.person_rounded,
                        _patientNameController.text,
                      ),
                    if (selectedNurse != null)
                      _previewChip(
                        Icons.person_outline_rounded,
                        selectedNurse!.name,
                      ),
                    if (selectedDoctor != null)
                      _previewChip(
                        Icons.medical_services_rounded,
                        'د. ${selectedDoctor!.name}',
                      ),
                    _previewChip(
                      Icons.manage_accounts_rounded,
                      widget.userName,
                    ),
                    if (_patientPhoneController.text.isNotEmpty)
                      _previewChip(
                        Icons.phone_rounded,
                        _patientPhoneController.text,
                      ),
                  ],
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
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'ج.م',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _previewChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.white70),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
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
          // search by invoice no
          _filterTextField(
            controller: _searchController,
            hint: 'بحث برقم الفاتورة...',
            icon: Icons.receipt_long_outlined,
            width: 200,
          ),
          // search by patient name
          _filterTextField(
            controller: _searchNameController,
            hint: 'بحث باسم المريض...',
            icon: Icons.search_rounded,
            width: 200,
          ),
          // search by patient phone
          _filterTextField(
            controller: _searchPhoneController,
            hint: 'بحث برقم الهاتف...',
            icon: Icons.phone_outlined,
            width: 190,
          ),
          _filterDropdown<NurseModel>(
            value: filterNurse,
            hint: 'كل الممرضات',
            items: nurses,
            label: (n) => n.name,
            onChanged: (v) {
              setState(() => filterNurse = v);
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
          _filterDropdown<ServiceModel>(
            value: filterService,
            hint: 'كل الخدمات',
            items: services,
            label: (s) => s.name,
            onChanged: (v) {
              setState(() => filterService = v);
              _applyFilters();
            },
          ),
          OutlinedButton.icon(
            onPressed: _pickFilterDate,
            icon: const Icon(Icons.calendar_today_rounded, size: 15),
            label: Text(
              filterDate == null ? 'تصفية بالتاريخ' : _formatDate(filterDate!),
              style: const TextStyle(fontSize: 13),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              side: BorderSide(color: filterDate != null ? _primary : _border),
              foregroundColor: filterDate != null
                  ? _primary
                  : const Color(0xFF4A5568),
            ),
          ),
          if (_hasActiveFilters)
            TextButton.icon(
              onPressed: _clearFilters,
              icon: const Icon(Icons.close_rounded, size: 15),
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
        color: value != null ? _primaryLight : _bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: value != null ? const Color(0xFF81E6D9) : _border,
        ),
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
          style: TextStyle(
            color: value != null ? _primary : const Color(0xFF4A5568),
            fontSize: 13,
          ),
          isDense: true,
          iconEnabledColor: value != null ? _primary : _textLight,
        ),
      ),
    );
  }

  // ── List Header ───────────────────────────────────────────────────────────────
  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'سجل فواتير الخدمات',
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
            filteredInvoices.length != serviceInvoices.length
                ? '${filteredInvoices.length} / ${serviceInvoices.length}'
                : '${filteredInvoices.length}',
            style: const TextStyle(
              color: _primary,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        const Spacer(),

        // ── Refresh ───────────────────────────────────────────────────────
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
            _hasActiveFilters
                ? 'لا توجد نتائج للفلتر المحدد'
                : 'لا توجد فواتير',
            style: TextStyle(color: Colors.grey[500], fontSize: 16),
          ),
        ],
      ),
    );
  }

  // ── Invoice Card ──────────────────────────────────────────────────────────────
  Widget _buildInvoiceCard(ServiceInvoiceModel inv) {
    final nurseName = _nurseNameById(inv.nurseId ?? '');
    final doctorName = _doctorNameById(inv.doctorId ?? '');
    final serviceName = _serviceNameById(inv.serviceId);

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
                border: Border.all(color: const Color(0xFF81E6D9)),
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
                  // invoice no + amount
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          inv.invoiceNo,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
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
                          border: Border.all(color: const Color(0xFF9AE6B4)),
                        ),
                        child: Text(
                          '${inv.servicePrice} ج.م',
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
                      _tag(
                        Icons.miscellaneous_services_rounded,
                        serviceName,
                        _primary,
                      ),
                      // patient name
                      if ((inv.patientName ?? '').isNotEmpty)
                        _tag(
                          Icons.person_outline_rounded,
                          inv.patientName!,
                          _blue,
                        ),
                      // patient phone
                      if ((inv.patientPhone ?? '').isNotEmpty)
                        _tag(
                          Icons.phone_outlined,
                          inv.patientPhone!,
                          const Color(0xFF4A5568),
                        ),
                      if ((inv.doctorId ?? '').isNotEmpty)
                        _tag(
                          Icons.medical_services_outlined,
                          'د. $doctorName',
                          _blue,
                        ),
                      if ((inv.nurseId ?? '').isNotEmpty)
                        _tag(
                          Icons.person_outline_rounded,
                          nurseName,
                          const Color(0xFFB83280),
                        ),
                      _tag(
                        Icons.manage_accounts_rounded,
                        inv.systemUser,
                        const Color(0xFF4A5568),
                      ),
                      if (widget.role == 'ADMIN') ...[
                        _tag(
                          Icons.local_hospital_rounded,
                          'عيادة: ${inv.clinicPercent}%',
                          const Color(0xFFB7791F),
                        ),
                        _tag(
                          Icons.percent_rounded,
                          'خدمة: ${inv.servicePercent}%',
                          const Color(0xFF6B46C1),
                        ),
                      ],
                      _tag(
                        Icons.calendar_today_rounded,
                        inv.createdAt,
                        const Color(0xFF718096),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // actions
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
                  onPressed: () => _printInvoice(inv),
                ),
                if (widget.role == 'ADMIN')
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
                    onPressed: () => _deleteInvoice(inv.id),
                  ),
              ],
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
        border: Border.all(color: color.withOpacity(0.18)),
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

extension _FirstOrNullExt<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
