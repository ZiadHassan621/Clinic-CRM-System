import 'package:clinic_erp_system_v3/features/delete%20invoices/repo/delete_invoices_repo.dart';
import 'package:clinic_erp_system_v3/features/doctorInvoice/repo/doctor_invoice_repo.dart';
import 'package:clinic_erp_system_v3/features/down%20payment%20service%20invoices/repo/repo.dart';
import 'package:clinic_erp_system_v3/features/serviceInvoice/repo/service_invoice_repo.dart';
import 'package:flutter/material.dart';

class DeleteInvoicesPage extends StatefulWidget {
  const DeleteInvoicesPage({super.key});

  @override
  State<DeleteInvoicesPage> createState() => _DeleteInvoicesPageState();
}

class _DeleteInvoicesPageState extends State<DeleteInvoicesPage>
    with TickerProviderStateMixin {
  // ── filter state ───────────────────────────────────────────
  DateTime? selectedDate;
  DateTime? selectedMonth;
  int? selectedYear;

  bool _isDeletingService = false;
  bool _isDeletingDoctor = false;
  bool _isDeletingDownPayment = false;
  bool _isDeletingAll = false;

  // ── counts loaded async, stored as plain ints ──────────────
  int _serviceCount = 0;
  int _doctorCount = 0;
  int _downPaymentCount = 0;
  bool _isLoadingCounts = true;

  int get _totalCount => _serviceCount + _doctorCount + _downPaymentCount;

  // ── animation ──────────────────────────────────────────────
  late final AnimationController _pulseController;
  late final AnimationController _refreshController;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _refreshController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _loadCounts();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _refreshController.dispose();
    super.dispose();
  }

  // ── load counts from repos ─────────────────────────────────
  Future<void> _loadCounts() async {
    setState(() => _isLoadingCounts = true);
    final svc = await ServiceInvoiceRepo.instance.getAllServiceInvoices();
    final doc = await DoctorInvoiceRepo.instance.getAllDoctorInvoices();
    final dwn = await DownPaymentRepo.instance.getInvoices();
    setState(() {
      _serviceCount = svc.length;
      _doctorCount = doc.length;
      _downPaymentCount = dwn.length;
      _isLoadingCounts = false;
    });
  }

  Future<void> _refresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    _refreshController.repeat();
    final svc = await ServiceInvoiceRepo.instance.getAllServiceInvoices();
    final doc = await DoctorInvoiceRepo.instance.getAllDoctorInvoices();
    final dwn = await DownPaymentRepo.instance.getInvoices();
    setState(() {
      _serviceCount = svc.length;
      _doctorCount = doc.length;
      _downPaymentCount = dwn.length;
      _isRefreshing = false;
    });
    _refreshController.stop();
    _refreshController.reset();
  }

  // ── derive (startDate, endDate) from active filter ─────────
  // Returns ISO-8601 strings matching the 'created_at' format in SQLite.
  // e.g. ("2025-01-01 00:00:00", "2025-01-31 23:59:59") so BETWEEN works correctly.
  (String? start, String? end) get _dateRange {
    String pad(int n) => n.toString().padLeft(2, '0');

    if (selectedDate != null) {
      final d = selectedDate!;
      final s = "${d.year}-${pad(d.month)}-${pad(d.day)}";
      return ("$s 00:00:00", "$s 23:59:59");
    }
    if (selectedMonth != null) {
      final m = selectedMonth!;
      final lastDay = DateTime(m.year, m.month + 1, 0).day;
      return (
        "${m.year}-${pad(m.month)}-01 00:00:00",
        "${m.year}-${pad(m.month)}-${pad(lastDay)} 23:59:59",
      );
    }
    if (selectedYear != null) {
      final y = selectedYear!;
      return ("$y-01-01 00:00:00", "$y-12-31 23:59:59");
    }
    return (null, null);
  }

  // ── filter helpers ─────────────────────────────────────────
  String get _filterLabel {
    if (selectedDate != null) {
      return "${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}";
    }
    if (selectedMonth != null) {
      return "${selectedMonth!.year}-${selectedMonth!.month.toString().padLeft(2, '0')}";
    }
    if (selectedYear != null) return "$selectedYear";
    return 'الكل';
  }

  bool get _hasFilter =>
      selectedDate != null || selectedMonth != null || selectedYear != null;

  void _clearFilters() => setState(() {
    selectedDate = null;
    selectedMonth = null;
    selectedYear = null;
  });

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );
    if (date != null) {
      setState(() {
        selectedDate = date;
        selectedMonth = null;
        selectedYear = null;
      });
    }
  }

  Future<void> _pickMonth() async {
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
        selectedYear = null;
      });
    }
  }

  void _showYearPicker() {
    final years = List.generate(
      DateTime.now().year - 2023,
      (i) => DateTime.now().year - i,
    );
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
                    ? const Color(0xFFE53E3E)
                    : const Color(0xFF718096),
              ),
              title: const Text('جميع السنوات'),
              trailing: selectedYear == null
                  ? const Icon(Icons.check_rounded, color: Color(0xFFE53E3E))
                  : null,
              onTap: () {
                setState(() => selectedYear = null);
                Navigator.pop(context);
              },
            ),
            const Divider(height: 1),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.35,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: years.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final year = years[i];
                  final isSelected = selectedYear == year;
                  return ListTile(
                    leading: Icon(
                      Icons.event_rounded,
                      color: isSelected
                          ? const Color(0xFFE53E3E)
                          : const Color(0xFF718096),
                    ),
                    title: Text(
                      '$year',
                      style: TextStyle(
                        color: isSelected
                            ? const Color(0xFFE53E3E)
                            : const Color(0xFF1A202C),
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            Icons.check_rounded,
                            color: Color(0xFFE53E3E),
                          )
                        : null,
                    onTap: () {
                      setState(() {
                        selectedYear = year;
                        selectedDate = null;
                        selectedMonth = null;
                      });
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

  // ── confirm dialog ─────────────────────────────────────────
  Future<bool> _confirm({
    required String title,
    required String subtitle,
    required Color color,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding: const EdgeInsets.all(28),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: color,
                  size: 36,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A202C),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Color(0xFF718096)),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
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
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'تأكيد الحذف',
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
    return result ?? false;
  }

  // ── delete actions ─────────────────────────────────────────
  Future<void> _deleteServiceInvoices() async {
    final ok = await _confirm(
      title: 'حذف فواتير الخدمات',
      subtitle: _hasFilter
          ? 'سيتم حذف فواتير الخدمات للفترة: $_filterLabel\nهذا الإجراء لا يمكن التراجع عنه.'
          : 'سيتم حذف جميع فواتير الخدمات.\nهذا الإجراء لا يمكن التراجع عنه.',
      color: const Color(0xFF2C7A7B),
    );
    if (!ok) return;

    setState(() => _isDeletingService = true);
    try {
      final (start, end) = _dateRange;
      if (start != null && end != null) {
        await DeleteInvoicesRepo.instance.deleteServiceInvoicesBetweenDates(
          start,
          end,
        );
      } else {
        await DeleteInvoicesRepo.instance.deleteAllServiceInvoices();
      }
      await _loadCounts();
      _showSuccess('تم حذف فواتير الخدمات بنجاح');
    } catch (e) {
      _showError('حدث خطأ أثناء الحذف: $e');
    } finally {
      setState(() => _isDeletingService = false);
    }
  }

  Future<void> _deleteDoctorInvoices() async {
    final ok = await _confirm(
      title: 'حذف فواتير الأطباء',
      subtitle: _hasFilter
          ? 'سيتم حذف فواتير الأطباء للفترة: $_filterLabel\nهذا الإجراء لا يمكن التراجع عنه.'
          : 'سيتم حذف جميع فواتير الأطباء.\nهذا الإجراء لا يمكن التراجع عنه.',
      color: const Color(0xFF2B6CB0),
    );
    if (!ok) return;

    setState(() => _isDeletingDoctor = true);
    try {
      final (start, end) = _dateRange;
      if (start != null && end != null) {
        await DeleteInvoicesRepo.instance.deleteDoctorInvoicesBetweenDates(
          start,
          end,
        );
      } else {
        await DeleteInvoicesRepo.instance.deleteAllDoctorInvoices();
      }
      await _loadCounts();
      _showSuccess('تم حذف فواتير الأطباء بنجاح');
    } catch (e) {
      _showError('حدث خطأ أثناء الحذف: $e');
    } finally {
      setState(() => _isDeletingDoctor = false);
    }
  }

  Future<void> _deleteDownPaymentInvoices() async {
    final ok = await _confirm(
      title: 'حذف فواتير الدفعات المقدمة',
      subtitle: _hasFilter
          ? 'سيتم حذف فواتير الدفعات المقدمة للفترة: $_filterLabel\nهذا الإجراء لا يمكن التراجع عنه.'
          : 'سيتم حذف جميع فواتير الدفعات المقدمة.\nهذا الإجراء لا يمكن التراجع عنه.',
      color: const Color(0xFF2C7A7B),
    );
    if (!ok) return;

    setState(() => _isDeletingDownPayment = true);
    try {
      final (start, end) = _dateRange;
      if (start != null && end != null) {
        await DeleteInvoicesRepo.instance.deleteDownPaymentInvoicesBetweenDates(
          start,
          end,
        );
      } else {
        await DeleteInvoicesRepo.instance.deleteAllDownPaymentInvoices();
      }
      await _loadCounts();
      _showSuccess('تم حذف فواتير الدفعات المقدمة بنجاح');
    } catch (e) {
      _showError('حدث خطأ أثناء الحذف: $e');
    } finally {
      setState(() => _isDeletingDownPayment = false);
    }
  }

  Future<void> _deleteAllInvoices() async {
    final ok = await _confirm(
      title: 'حذف جميع الفواتير',
      subtitle: _hasFilter
          ? 'سيتم حذف جميع الفواتير للفترة: $_filterLabel\nهذا الإجراء لا يمكن التراجع عنه.'
          : 'سيتم حذف جميع فواتير الخدمات والأطباء والدفعات المقدمة.\nهذا الإجراء لا يمكن التراجع عنه.',
      color: const Color(0xFFE53E3E),
    );
    if (!ok) return;

    setState(() => _isDeletingAll = true);
    try {
      final (start, end) = _dateRange;
      if (start != null && end != null) {
        await DeleteInvoicesRepo.instance.deleteServiceInvoicesBetweenDates(
          start,
          end,
        );
        await DeleteInvoicesRepo.instance.deleteDoctorInvoicesBetweenDates(
          start,
          end,
        );
        await DeleteInvoicesRepo.instance.deleteDownPaymentInvoicesBetweenDates(
          start,
          end,
        );
      } else {
        await DeleteInvoicesRepo.instance.deleteAllServiceInvoices();
        await DeleteInvoicesRepo.instance.deleteAllDoctorInvoices();
        await DeleteInvoicesRepo.instance.deleteAllDownPaymentInvoices();
      }
      await _loadCounts();
      _showSuccess('تم حذف جميع الفواتير بنجاح');
    } catch (e) {
      _showError('حدث خطأ أثناء الحذف: $e');
    } finally {
      setState(() => _isDeletingAll = false);
    }
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ $message', textAlign: TextAlign.right),
        backgroundColor: const Color(0xFF276749),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ $message', textAlign: TextAlign.right),
        backgroundColor: const Color(0xFFE53E3E),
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
        backgroundColor: const Color(0xFFF0F4F8),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,

          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFC53030), Color(0xFFE53E3E)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.delete_sweep_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'حذف الفواتير',
                style: TextStyle(
                  color: Color(0xFF1A202C),
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          actions: [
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
                        ? const Color(0xFFE53E3E).withOpacity(0.1)
                        : const Color(0xFFF7FAFC),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.refresh_rounded,
                    color: _isRefreshing
                        ? const Color(0xFFE53E3E)
                        : const Color(0xFF718096),
                    size: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: _isLoadingCounts
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFFE53E3E)),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildWarningBanner(),
                    const SizedBox(height: 20),
                    _buildFilterSection(),
                    const SizedBox(height: 20),
                    const Text(
                      'حذف حسب النوع',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A202C),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildDeleteCard(
                      title: 'فواتير الخدمات',
                      subtitle: _hasFilter
                          ? 'حذف فواتير الخدمات للفترة: $_filterLabel'
                          : 'حذف جميع فواتير الخدمات',
                      icon: Icons.miscellaneous_services_rounded,
                      count: _serviceCount,
                      color: const Color(0xFF2C7A7B),
                      bgColor: const Color(0xFFE6FFFA),
                      isLoading: _isDeletingService,
                      onDelete: _deleteServiceInvoices,
                    ),
                    const SizedBox(height: 12),
                    _buildDeleteCard(
                      title: 'فواتير الأطباء',
                      subtitle: _hasFilter
                          ? 'حذف فواتير الأطباء للفترة: $_filterLabel'
                          : 'حذف جميع فواتير الأطباء',
                      icon: Icons.medical_services_rounded,
                      count: _doctorCount,
                      color: const Color(0xFF2B6CB0),
                      bgColor: const Color(0xFFEBF8FF),
                      isLoading: _isDeletingDoctor,
                      onDelete: _deleteDoctorInvoices,
                    ),
                    const SizedBox(height: 12),
                    _buildDeleteCard(
                      title: 'فواتير الدفعات المقدمة',
                      subtitle: _hasFilter
                          ? 'حذف فواتير الدفعات المقدمة للفترة: $_filterLabel'
                          : 'حذف جميع فواتير الدفعات المقدمة',
                      icon: Icons.payments_outlined,
                      count: _downPaymentCount,
                      color: const Color(0xFF2C7A7B),
                      bgColor: const Color(0xFFE6FFFA),
                      isLoading: _isDeletingDownPayment,
                      onDelete: _deleteDownPaymentInvoices,
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'حذف الكل دفعة واحدة',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A202C),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildDeleteAllCard(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }

  // ── warning banner ─────────────────────────────────────────
  Widget _buildWarningBanner() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (_, __) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Color.lerp(
            const Color(0xFFFFF5F5),
            const Color(0xFFFFEBEB),
            _pulseController.value,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Color.lerp(
              const Color(0xFFFEB2B2),
              const Color(0xFFFC8181),
              _pulseController.value,
            )!,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE53E3E).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFFE53E3E),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'تحذير: عملية لا يمكن التراجع عنها',
                    style: TextStyle(
                      color: Color(0xFFC53030),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'حذف الفواتير نهائي ولا يمكن استعادتها. يُنصح بتصدير نسخة احتياطية قبل المتابعة.',
                    style: TextStyle(
                      color: Color(0xFF9B2C2C),
                      fontSize: 12,
                      height: 1.5,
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

  // ── filter section ─────────────────────────────────────────
  Widget _buildFilterSection() {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.filter_alt_rounded,
                size: 16,
                color: Color(0xFF718096),
              ),
              const SizedBox(width: 6),
              const Text(
                'تصفية الفواتير المراد حذفها',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A202C),
                ),
              ),
              const Spacer(),
              if (_hasFilter)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53E3E).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'فلتر نشط',
                    style: TextStyle(
                      color: Color(0xFFE53E3E),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'اتركها فارغة للحذف الكامل، أو اختر نطاقاً زمنياً محدداً',
            style: TextStyle(fontSize: 12, color: Color(0xFF718096)),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _filterChip(
                icon: Icons.calendar_today_rounded,
                label: selectedDate == null
                    ? 'بالتاريخ'
                    : "${selectedDate!.year}-${selectedDate!.month.toString().padLeft(2, '0')}-${selectedDate!.day.toString().padLeft(2, '0')}",
                isActive: selectedDate != null,
                onTap: _pickDate,
              ),
              _filterChip(
                icon: Icons.date_range_rounded,
                label: selectedMonth == null
                    ? 'بالشهر'
                    : "${selectedMonth!.year}-${selectedMonth!.month.toString().padLeft(2, '0')}",
                isActive: selectedMonth != null,
                onTap: _pickMonth,
              ),
              _filterChip(
                icon: Icons.calendar_month_rounded,
                label: selectedYear == null ? 'بالسنة' : '$selectedYear',
                isActive: selectedYear != null,
                onTap: _showYearPicker,
              ),
              if (_hasFilter)
                TextButton.icon(
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.close_rounded, size: 14),
                  label: const Text('مسح', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFE53E3E),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                ),
            ],
          ),
          if (_hasFilter) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: Color(0xFF718096),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'سيتم الحذف للفترة: $_filterLabel فقط',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF4A5568),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _filterChip({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(
          color: isActive ? const Color(0xFFE53E3E) : const Color(0xFFE2E8F0),
        ),
        foregroundColor: isActive
            ? const Color(0xFFE53E3E)
            : const Color(0xFF4A5568),
      ),
    );
  }

  // ── delete card ────────────────────────────────────────────
  Widget _buildDeleteCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required int count,
    required Color color,
    required Color bgColor,
    required bool isLoading,
    required VoidCallback onDelete,
  }) {
    return Container(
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
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Color(0xFF1A202C),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: count > 0
                              ? color.withOpacity(0.1)
                              : const Color(0xFFF7FAFC),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$count فاتورة',
                          style: TextStyle(
                            color: count > 0 ? color : const Color(0xFFA0AEC0),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF718096),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: (isLoading || count == 0) ? null : onDelete,
              icon: isLoading
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.delete_outline_rounded, size: 16),
              label: Text(
                isLoading ? 'جارٍ...' : 'حذف',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: count == 0
                    ? const Color(0xFFEDF2F7)
                    : const Color(0xFFE53E3E),
                foregroundColor: count == 0
                    ? const Color(0xFFA0AEC0)
                    : Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── delete all card ────────────────────────────────────────
  Widget _buildDeleteAllCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF5F5), Color(0xFFFFEBEB)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFEB2B2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0AE53E3E),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53E3E).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.delete_forever_rounded,
                    color: Color(0xFFE53E3E),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'حذف جميع الفواتير',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF9B2C2C),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _hasFilter
                            ? 'فواتير الخدمات + الأطباء + الدفعات للفترة: $_filterLabel'
                            : 'فواتير الخدمات + الأطباء + الدفعات بالكامل',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFC53030),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _summaryPill(
                  Icons.miscellaneous_services_rounded,
                  'خدمات',
                  _serviceCount,
                  const Color(0xFF2C7A7B),
                ),
                const SizedBox(width: 8),
                _summaryPill(
                  Icons.medical_services_rounded,
                  'أطباء',
                  _doctorCount,
                  const Color(0xFF2B6CB0),
                ),
                const SizedBox(width: 8),
                _summaryPill(
                  Icons.payments_outlined,
                  'دفعات',
                  _downPaymentCount,
                  const Color(0xFF2C7A7B),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53E3E).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'الإجمالي: $_totalCount',
                    style: const TextStyle(
                      color: Color(0xFFE53E3E),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (_isDeletingAll || _totalCount == 0)
                    ? null
                    : _deleteAllInvoices,
                icon: _isDeletingAll
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.delete_forever_rounded, size: 18),
                label: Text(
                  _isDeletingAll ? 'جارٍ الحذف...' : 'حذف جميع الفواتير',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _totalCount == 0
                      ? const Color(0xFFEDF2F7)
                      : const Color(0xFFE53E3E),
                  foregroundColor: _totalCount == 0
                      ? const Color(0xFFA0AEC0)
                      : Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryPill(IconData icon, String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            '$label: $count',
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
