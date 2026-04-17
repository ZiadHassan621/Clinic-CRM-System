import 'package:clinic_erp_system_v3/features/clinic/model/clinic_model.dart';
import 'package:clinic_erp_system_v3/features/clinic/repo/clinic_repo.dart';
import 'package:clinic_erp_system_v3/features/doctor/model/doctor_model.dart';
import 'package:clinic_erp_system_v3/features/doctor/repo/doctor_repo.dart';
import 'package:clinic_erp_system_v3/features/session%20logs/screen/session_log_screen.dart';
import 'package:clinic_erp_system_v3/features/session%20package/model/session_package_model.dart';
import 'package:clinic_erp_system_v3/features/session%20package/repo/session_package_repo.dart';
import 'package:clinic_erp_system_v3/features/session%20type/model/session_type_model.dart';
import 'package:clinic_erp_system_v3/features/session%20type/repo/session_type_repo.dart';
import 'package:clinic_erp_system_v3/helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';

class SessionPackagePage extends StatefulWidget {
  final String role;
  final String userName;
  const SessionPackagePage({
    super.key,
    required this.role,
    required this.userName,
  });

  @override
  State<SessionPackagePage> createState() => _SessionPackagePageState();
}

class _SessionPackagePageState extends State<SessionPackagePage> {
  // ── Controllers ───────────────────────────────────────────────────────────────
  final _patientNameCtrl = TextEditingController();
  final _patientPhoneCtrl = TextEditingController();
  final _totalSessionsCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _searchNameCtrl = TextEditingController();
  final _searchPhoneCtrl = TextEditingController();

  // ── Data ──────────────────────────────────────────────────────────────────────
  List<ClinicModel> _clinics = [];
  List<DoctorModel> _allDoctors = []; // full list loaded once
  List<DoctorModel> _filteredDoctors = []; // filtered by selected clinic
  List<SessionTypeModel> _sessionTypes = [];
  List<SessionPackageModel> _all = [];
  List<SessionPackageModel> _filtered = [];

  // ── Form selections ───────────────────────────────────────────────────────────
  ClinicModel? _selectedClinic;
  DoctorModel? _selectedDoctor;
  SessionTypeModel? _selectedSessionType;

  // ── Filter state ──────────────────────────────────────────────────────────────
  ClinicModel? _filterClinic;
  DoctorModel? _filterDoctor;
  SessionTypeModel? _filterSessionType;
  DateTime? _filterDate;

  // ── UI state ──────────────────────────────────────────────────────────────────
  bool _loading = true;
  bool _isRefreshing = false;

  // ── Palette ───────────────────────────────────────────────────────────────────
  static const Color _primary = Color(0xFF553C9A);
  static const Color _primaryLight = Color(0xFFFAF5FF);
  static const Color _primaryBorder = Color(0xFFD6BCFA);
  static const Color _accent = Color(0xFF6B46C1);
  static const Color _green = Color(0xFF276749);
  static const Color _greenLight = Color(0xFFF0FFF4);
  static const Color _orange = Color(0xFFB7791F);
  static const Color _orangeLight = Color(0xFFFFFAEB);
  static const Color _red = Color(0xFFE53E3E);
  static const Color _blue = Color(0xFF2B6CB0);
  static const Color _blueLight = Color(0xFFEBF8FF);
  static const Color _textDark = Color(0xFF1A202C);
  static const Color _textLight = Color(0xFF718096);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _bg = Color(0xFFF7FAFC);

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_applyFilters);
    _searchNameCtrl.addListener(_applyFilters);
    _searchPhoneCtrl.addListener(_applyFilters);
    _totalSessionsCtrl.addListener(() => setState(() {}));
    _init();
  }

  @override
  void dispose() {
    _patientNameCtrl.dispose();
    _patientPhoneCtrl.dispose();
    _totalSessionsCtrl.dispose();
    _searchCtrl.dispose();
    _searchNameCtrl.dispose();
    _searchPhoneCtrl.dispose();
    super.dispose();
  }

  // ── Loaders ───────────────────────────────────────────────────────────────────
  Future<void> _init() async {
    setState(() => _loading = true);
    await Future.wait([
      _loadClinics(),
      _loadAllDoctors(),
      _loadSessionTypes(),
      _loadPackages(),
    ]);
    _applyFilters();
    setState(() => _loading = false);
  }

  Future<void> _refresh() async {
    _selectedClinic = null;
    _selectedDoctor = null;
    _selectedSessionType = null;
    setState(() => _isRefreshing = true);
    await Future.wait([
      _loadClinics(),
      _loadAllDoctors(),
      _loadSessionTypes(),
      _loadPackages(),
    ]);
    _applyFilters();
    setState(() => _isRefreshing = false);
  }

  Future<void> _loadClinics() async {
    _clinics = await ClinicRepo.instance.getAllClinics();
  }

  Future<void> _loadAllDoctors() async {
    _allDoctors = await DoctorRepo.instance.getAllDoctors();
    // re-apply clinic filter if one is already selected
    _updateDoctorList();
  }

  Future<void> _loadSessionTypes() async =>
      _sessionTypes = await SessionTypeRepo.instance.getAllSessionTypes();

  Future<void> _loadPackages() async =>
      _all = await SessionPackageRepo.instance.getAllPackages();

  // ── Clinic → Doctor cascade ───────────────────────────────────────────────────
  void _onClinicSelected(ClinicModel? clinic) {
    setState(() {
      _selectedClinic = clinic;
      _selectedDoctor = null; // reset doctor when clinic changes
      _updateDoctorList();
    });
  }

  void _updateDoctorList() {
    if (_selectedClinic == null) {
      _filteredDoctors = [];
    } else {
      _filteredDoctors = _allDoctors
          .where((d) => d.clinicId == _selectedClinic!.id)
          .toList();
    }
  }

  // ── Computed values ───────────────────────────────────────────────────────────
  // total = sessions × doctor.price
  double get _totalAmount {
    if (_selectedDoctor == null) return 0;
    final sessions = int.tryParse(_totalSessionsCtrl.text.trim()) ?? 0;
    return sessions * _selectedDoctor!.price;
  }

  double get _doctorShare => _selectedDoctor == null
      ? 0
      : _totalAmount * _selectedDoctor!.doctorPercent / 100;

  double get _clinicShare => _selectedDoctor == null
      ? 0
      : _totalAmount * _selectedDoctor!.clinicPercent / 100;

  // ── Filters ───────────────────────────────────────────────────────────────────
  void _applyFilters() {
    final invQ = _searchCtrl.text.toLowerCase();
    final nameQ = _searchNameCtrl.text.toLowerCase();
    final phoneQ = _searchPhoneCtrl.text.toLowerCase();
    setState(() {
      _filtered = _all.where((p) {
        return p.invoiceNo.toLowerCase().contains(invQ) &&
            (p.patientName?.toLowerCase().contains(nameQ) ?? true) &&
            (p.patientPhone?.toLowerCase().contains(phoneQ) ?? true) &&
            (_filterClinic == null || p.clinicId == _filterClinic!.id) &&
            (_filterDoctor == null || p.doctorId == _filterDoctor!.id) &&
            (_filterSessionType == null ||
                p.sessionType == _filterSessionType!.name) &&
            (_filterDate == null || p.createdAt == _formatDate(_filterDate!));
      }).toList();
    });
  }

  bool get _hasActiveFilters =>
      _filterClinic != null ||
      _filterDoctor != null ||
      _filterSessionType != null ||
      _filterDate != null ||
      _searchCtrl.text.isNotEmpty ||
      _searchNameCtrl.text.isNotEmpty ||
      _searchPhoneCtrl.text.isNotEmpty;

  void _clearFilters() {
    _filterClinic = null;
    _filterDoctor = null;
    _filterSessionType = null;
    _filterDate = null;
    _searchCtrl.clear();
    _searchNameCtrl.clear();
    _searchPhoneCtrl.clear();
    _applyFilters();
  }

  // ── Filter clinic → doctor cascade ────────────────────────────────────────────
  List<DoctorModel> _filterDoctorsForClinic(ClinicModel? clinic) {
    if (clinic == null) return _allDoctors;
    return _allDoctors.where((d) => d.clinicId == clinic.id).toList();
  }

  Future<void> _pickFilterDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _filterDate = picked);
      _applyFilters();
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────
  String _formatDate(DateTime d) =>
      "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  String _doctorName(String id) =>
      _allDoctors.where((d) => d.id == id).map((d) => d.name).firstOrNull ??
      '-';

  String _clinicName(String id) =>
      _clinics.where((c) => c.id == id).map((c) => c.name).firstOrNull ?? '-';

  bool _canSave() =>
      _patientNameCtrl.text.trim().isNotEmpty &&
      _patientPhoneCtrl.text.trim().isNotEmpty &&
      _selectedClinic != null &&
      _selectedDoctor != null &&
      _selectedSessionType != null &&
      (int.tryParse(_totalSessionsCtrl.text.trim()) ?? 0) > 0;

  // ── Save ──────────────────────────────────────────────────────────────────────
  Future<void> _save() async {
    if (!_canSave()) return;
    final now = DateTime.now();
    final counter = await getNextInvoiceNumber('session_package');
    final date = _formatDate(now);
    final invoiceNo =
        "INV-SES-${date.replaceAll('-', '')}-${counter.toString().padLeft(3, '0')}";
    final sessions = int.parse(_totalSessionsCtrl.text.trim());

    await SessionPackageRepo.instance.createPackage(
      SessionPackageModel(
        id: const Uuid().v4(),
        invoiceNo: invoiceNo,
        clinicId: _selectedClinic!.id,
        doctorId: _selectedDoctor!.id,
        patientName: _patientNameCtrl.text.trim(),
        patientPhone: _patientPhoneCtrl.text.trim(),
        sessionType: _selectedSessionType!.name,
        totalSessions: sessions,
        usedSessions: 0,
        remainingSessions: sessions,
        totalAmount: _totalAmount,
        doctorShare: _doctorShare,
        clinicShare: _clinicShare,
        createdAt: date,
      ),
    );

    setState(() {
      _selectedClinic = null;
      _selectedDoctor = null;
      _selectedSessionType = null;
      _filteredDoctors = [];
    });
    _patientNameCtrl.clear();
    _patientPhoneCtrl.clear();
    _totalSessionsCtrl.clear();
    await _loadPackages();
    _applyFilters();

    if (!mounted) return;
    _showSnack('تم حفظ الباقة بنجاح', success: true);
  }

  // ── Open logs ─────────────────────────────────────────────────────────────────
  Future<void> _openLogs(SessionPackageModel pkg) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SessionLogPage(package: pkg, role: widget.role),
      ),
    );
    await _loadPackages();
    _applyFilters();
  }

  // ── Delete ────────────────────────────────────────────────────────────────────
  Future<void> _delete(String id) async {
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
          content: const Text('هل تريد حذف هذه الباقة؟'),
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
      await SessionPackageRepo.instance.deletePackage(id);
      await _loadPackages();
      _applyFilters();
    }
  }

  // ── Print ─────────────────────────────────────────────────────────────────────
  Future<void> _print(SessionPackageModel pkg) async {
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
        build: (ctx) => pw.Directionality(
          textDirection: pw.TextDirection.rtl,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Text(
                  _clinicName(pkg.clinicId),
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Divider(),
              pw.Text("رقم الباقة: ${pkg.invoiceNo}"),
              pw.Text("التاريخ: ${pkg.createdAt}"),
              pw.Text("المريض: ${pkg.patientName ?? '-'}"),
              pw.Text("الهاتف: ${pkg.patientPhone ?? '-'}"),
              pw.Text("الطبيب: ${_doctorName(pkg.doctorId)}"),
              pw.Text("نوع الجلسة: ${pkg.sessionType}"),
              pw.SizedBox(height: 8),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("إجمالي الجلسات"),
                  pw.Text("${pkg.totalSessions}"),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("المستخدمة"),
                  pw.Text("${pkg.usedSessions}"),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("المتبقية"),
                  pw.Text("${pkg.remainingSessions}"),
                ],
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
                    "${pkg.totalAmount} جنيه",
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
    await Printing.layoutPdf(onLayout: (f) async => pdf.save());
  }

  void _showSnack(String msg, {required bool success}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.right),
        backgroundColor: success ? _green : _red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _accent));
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
          if (_canSave()) ...[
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
          if (_filtered.isEmpty)
            SliverToBoxAdapter(child: _buildEmptyState())
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _buildPackageCard(_filtered[i]),
                  childCount: _filtered.length,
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
          // header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.card_membership_rounded,
                  color: _accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'إنشاء باقة جلسات جديدة',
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
              // patient name
              _formField(
                controller: _patientNameCtrl,
                label: 'اسم المريض',
                icon: Icons.person_outline_rounded,
                width: 230,
                onChanged: (_) => setState(() {}),
              ),
              // patient phone
              _formField(
                controller: _patientPhoneCtrl,
                label: 'هاتف المريض',
                icon: Icons.phone_outlined,
                width: 200,
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
              ),
              // ── clinic (first) ──
              _formDropdown<ClinicModel>(
                value: _selectedClinic,
                label: 'العيادة',
                icon: Icons.local_hospital_outlined,
                items: _clinics,
                itemLabel: (c) => c.name,
                onChanged: _onClinicSelected,
                width: 220,
              ),
              // ── doctor (second — disabled until clinic chosen) ──
              _formDropdown<DoctorModel>(
                value: _selectedDoctor,
                label: 'الطبيب',
                icon: Icons.medical_services_outlined,
                items: _filteredDoctors,
                itemLabel: (d) => d.name,
                onChanged: _selectedClinic == null
                    ? null
                    : (v) => setState(() => _selectedDoctor = v),
                width: 240,
                hint: _selectedClinic == null
                    ? 'اختر العيادة أولاً'
                    : 'اختر الطبيب',
              ),
              // session type
              _formDropdown<SessionTypeModel>(
                value: _selectedSessionType,
                label: 'نوع الجلسة',
                icon: Icons.self_improvement_rounded,
                items: _sessionTypes,
                itemLabel: (s) => s.name,
                onChanged: (v) => setState(() => _selectedSessionType = v),
                width: 220,
              ),
              // total sessions
              _formField(
                controller: _totalSessionsCtrl,
                label: 'عدد الجلسات',
                icon: Icons.format_list_numbered_rounded,
                width: 160,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
              ),
              // price per session (read-only from doctor)
              _readonlyField(
                label: 'سعر الجلسة',
                value: _selectedDoctor != null
                    ? '${_selectedDoctor!.price.toStringAsFixed(0)} ج.م'
                    : '-',
                icon: Icons.attach_money_rounded,
                color: _green,
                bgColor: _greenLight,
                width: 160,
              ),
              // total amount (read-only computed)
              _readonlyField(
                label: 'الإجمالي',
                value: _canSave()
                    ? '${_totalAmount.toStringAsFixed(0)} ج.م'
                    : '-',
                icon: Icons.account_balance_wallet_rounded,
                color: _accent,
                bgColor: _primaryLight,
                width: 160,
              ),
              // save button
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _canSave() ? _save : null,
                  icon: const Icon(Icons.save_rounded, size: 20),
                  label: const Text(
                    'حفظ الباقة',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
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

  // ── Preview Card ──────────────────────────────────────────────────────────────
  Widget _buildPreviewCard() {
    final sessions = int.tryParse(_totalSessionsCtrl.text.trim()) ?? 0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF553C9A), Color(0xFF6B46C1)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.card_membership_rounded,
            color: Colors.white,
            size: 36,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _patientNameCtrl.text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 14,
                  children: [
                    _previewChip(Icons.phone_rounded, _patientPhoneCtrl.text),
                    _previewChip(
                      Icons.local_hospital_rounded,
                      _selectedClinic?.name ?? '',
                    ),
                    _previewChip(
                      Icons.medical_services_rounded,
                      'د. ${_selectedDoctor?.name ?? ''}',
                    ),
                    _previewChip(
                      Icons.self_improvement_rounded,
                      _selectedSessionType?.name ?? '',
                    ),
                    _previewChip(Icons.repeat_rounded, '$sessions جلسة'),
                  ],
                ),
                if (_selectedDoctor != null) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 14,
                    children: [
                      _previewChip(
                        Icons.local_hospital_rounded,
                        'عيادة: ${_clinicShare.toStringAsFixed(0)} ج.م',
                      ),
                      _previewChip(
                        Icons.person_rounded,
                        'طبيب: ${_doctorShare.toStringAsFixed(0)} ج.م',
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _totalAmount.toStringAsFixed(0),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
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

  Widget _previewChip(IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12, color: Colors.white70),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
    ],
  );

  // ── Filter Row ────────────────────────────────────────────────────────────────
  Widget _buildFilterRow() {
    final filterDoctorList = _filterDoctorsForClinic(_filterClinic);
    // reset _filterDoctor if it no longer belongs to the selected filter clinic
    if (_filterDoctor != null &&
        !filterDoctorList.any((d) => d.id == _filterDoctor!.id)) {
      _filterDoctor = null;
    }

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
            _searchCtrl,
            'بحث برقم الباقة...',
            Icons.receipt_long_outlined,
            200,
          ),
          _filterTextField(
            _searchNameCtrl,
            'بحث باسم المريض...',
            Icons.search_rounded,
            200,
          ),
          _filterTextField(
            _searchPhoneCtrl,
            'بحث برقم الهاتف...',
            Icons.phone_outlined,
            190,
          ),
          // filter: clinic
          _filterDropdownWidget<ClinicModel>(
            value: _filterClinic,
            hint: 'كل العيادات',
            items: _clinics,
            label: (c) => c.name,
            onChanged: (v) {
              setState(() {
                _filterClinic = v;
                _filterDoctor = null; // reset doctor filter on clinic change
              });
              _applyFilters();
            },
          ),
          // filter: doctor (scoped to filter clinic)
          _filterDropdownWidget<DoctorModel>(
            value: _filterDoctor,
            hint: 'كل الأطباء',
            items: filterDoctorList,
            label: (d) => d.name,
            onChanged: (v) {
              setState(() => _filterDoctor = v);
              _applyFilters();
            },
          ),
          _filterDropdownWidget<SessionTypeModel>(
            value: _filterSessionType,
            hint: 'كل الأنواع',
            items: _sessionTypes,
            label: (s) => s.name,
            onChanged: (v) {
              setState(() => _filterSessionType = v);
              _applyFilters();
            },
          ),
          OutlinedButton.icon(
            onPressed: _pickFilterDate,
            icon: const Icon(Icons.calendar_today_rounded, size: 15),
            label: Text(
              _filterDate == null
                  ? 'تصفية بالتاريخ'
                  : _formatDate(_filterDate!),
              style: const TextStyle(fontSize: 13),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              side: BorderSide(color: _filterDate != null ? _accent : _border),
              foregroundColor: _filterDate != null
                  ? _accent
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

  Widget _filterTextField(
    TextEditingController ctrl,
    String hint,
    IconData icon,
    double width,
  ) {
    return SizedBox(
      width: width,
      height: 44,
      child: TextField(
        controller: ctrl,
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
            borderSide: const BorderSide(color: _accent),
          ),
        ),
      ),
    );
  }

  Widget _filterDropdownWidget<T>({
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
        border: Border.all(color: value != null ? _primaryBorder : _border),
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
            color: value != null ? _accent : const Color(0xFF4A5568),
            fontSize: 13,
          ),
          isDense: true,
          iconEnabledColor: value != null ? _accent : _textLight,
        ),
      ),
    );
  }

  // ── List Header ───────────────────────────────────────────────────────────────
  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'باقات الجلسات',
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
                : '${_all.length}',
            style: const TextStyle(
              color: _accent,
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
                border: Border.all(color: _border),
              ),
              child: Icon(
                Icons.refresh_rounded,
                color: _isRefreshing ? _accent : _textLight,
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
            Icons.card_membership_outlined,
            size: 64,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 16),
          Text(
            _hasActiveFilters
                ? 'لا توجد نتائج للفلتر المحدد'
                : 'لا توجد باقات جلسات',
            style: TextStyle(color: Colors.grey[500], fontSize: 16),
          ),
        ],
      ),
    );
  }

  // ── Package Card ──────────────────────────────────────────────────────────────
  Widget _buildPackageCard(SessionPackageModel pkg) {
    final isFinished = pkg.remainingSessions <= 0;
    final progress = pkg.totalSessions > 0
        ? pkg.usedSessions / pkg.totalSessions
        : 1.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isFinished
            ? Border.all(color: const Color(0xFFE2E8F0), width: 1)
            : null,
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // top row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isFinished
                          ? [Colors.grey[400]!, Colors.grey[500]!]
                          : [const Color(0xFF553C9A), const Color(0xFF6B46C1)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      (pkg.patientName?.isNotEmpty ?? false)
                          ? pkg.patientName![0]
                          : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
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
                            pkg.patientName ?? '-',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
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
                              '${pkg.totalAmount.toStringAsFixed(0)} ج.م',
                              style: const TextStyle(
                                color: _green,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _tag(
                            Icons.phone_outlined,
                            pkg.patientPhone ?? '-',
                            const Color(0xFF4A5568),
                          ),
                          _tag(
                            Icons.local_hospital_outlined,
                            _clinicName(pkg.clinicId),
                            _primary,
                          ),
                          _tag(
                            Icons.medical_services_outlined,
                            'د. ${_doctorName(pkg.doctorId)}',
                            _blue,
                          ),
                          _tag(
                            Icons.self_improvement_rounded,
                            pkg.sessionType,
                            _accent,
                          ),
                          _tag(
                            Icons.calendar_today_rounded,
                            pkg.createdAt,
                            _textLight,
                          ),
                          _tag(
                            Icons.receipt_long_outlined,
                            pkg.invoiceNo,
                            const Color(0xFF4A5568),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // progress bar
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'تقدم الجلسات',
                      style: TextStyle(
                        fontSize: 12,
                        color: _textLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Row(
                      children: [
                        _sessionBadge(
                          'الإجمالي',
                          pkg.totalSessions,
                          const Color(0xFF4A5568),
                          const Color(0xFFF7FAFC),
                        ),
                        const SizedBox(width: 6),
                        _sessionBadge(
                          'المستخدم',
                          pkg.usedSessions,
                          _orange,
                          _orangeLight,
                        ),
                        const SizedBox(width: 6),
                        _sessionBadge(
                          'المتبقي',
                          pkg.remainingSessions,
                          isFinished ? _red : _green,
                          isFinished ? const Color(0xFFFFF5F5) : _greenLight,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: const Color(0xFFE2E8F0),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isFinished ? _red : _accent,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // shares (ADMIN only)
            if (widget.role == 'ADMIN') ...[
              Row(
                children: [
                  _shareChip(
                    Icons.local_hospital_rounded,
                    'نصيب العيادة',
                    '${pkg.clinicShare.toStringAsFixed(0)} ج.م',
                    _orange,
                    _orangeLight,
                  ),
                  const SizedBox(width: 10),
                  _shareChip(
                    Icons.medical_services_rounded,
                    'نصيب الطبيب',
                    '${pkg.doctorShare.toStringAsFixed(0)} ج.م',
                    _blue,
                    _blueLight,
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],

            // action buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openLogs(pkg),
                    icon: Icon(
                      isFinished
                          ? Icons.history_rounded
                          : Icons.play_circle_rounded,
                      size: 18,
                    ),
                    label: Text(
                      isFinished
                          ? 'انتهت الجلسات  •  عرض السجل'
                          : 'تسجيل جلسة (${pkg.remainingSessions} متبقي)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isFinished
                          ? const Color(0xFF4A5568)
                          : _accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'طباعة',
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _blueLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF90CDF4)),
                    ),
                    child: const Icon(
                      Icons.print_rounded,
                      color: _blue,
                      size: 18,
                    ),
                  ),
                  onPressed: () => _print(pkg),
                ),
                if (widget.role == 'ADMIN')
                  IconButton(
                    tooltip: 'حذف',
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF5F5),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFEB2B2)),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: _red,
                        size: 18,
                      ),
                    ),
                    onPressed: () => _delete(pkg.id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Small helpers ─────────────────────────────────────────────────────────────
  Widget _sessionBadge(String label, int count, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _shareChip(
    IconData icon,
    String label,
    String value,
    Color color,
    Color bg,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 10, color: color.withOpacity(0.7)),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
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

  Widget _formField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required double width,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    void Function(String)? onChanged,
  }) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.right,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: _textLight, fontSize: 13),
          prefixIcon: Icon(icon, color: _accent, size: 18),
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
            borderSide: const BorderSide(color: _accent, width: 1.8),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _readonlyField({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
    required double width,
  }) {
    return SizedBox(
      width: width,
      child: TextField(
        readOnly: true,
        controller: TextEditingController(text: value),
        textAlign: TextAlign.right,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: color,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: _textLight, fontSize: 13),
          prefixIcon: Icon(icon, color: color, size: 18),
          filled: true,
          fillColor: bgColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: color.withOpacity(0.3)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: color.withOpacity(0.3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: color, width: 1.8),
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
    required void Function(T?)? onChanged,
    required double width,
    String? hint,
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
        hint: hint != null
            ? Text(
                hint,
                style: const TextStyle(color: _textLight, fontSize: 13),
              )
            : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: _textLight, fontSize: 13),
          prefixIcon: Icon(
            icon,
            color: onChanged == null ? _textLight : _accent,
            size: 18,
          ),
          filled: true,
          fillColor: onChanged == null ? const Color(0xFFF0F0F0) : _bg,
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
            borderSide: const BorderSide(color: _accent, width: 1.8),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
        ),
      ),
    );
  }
}

extension _FirstOrNullExt<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
