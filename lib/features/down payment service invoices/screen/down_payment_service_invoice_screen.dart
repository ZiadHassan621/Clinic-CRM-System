import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/doctor/model/doctor_model.dart';
import 'package:clinic_erp_system_v3/features/doctor/repo/doctor_repo.dart';
import 'package:clinic_erp_system_v3/features/down%20payment%20service%20invoices/model/down_payment_service_model.dart';
import 'package:clinic_erp_system_v3/features/down%20payment%20service%20invoices/repo/repo.dart';
import 'package:clinic_erp_system_v3/features/service/model/service_model.dart';
import 'package:clinic_erp_system_v3/features/service/repo/service_repo.dart';
import 'package:clinic_erp_system_v3/helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';

class InvoicePage extends StatefulWidget {
  final String role;
  final String userName;

  const InvoicePage({super.key, required this.role, required this.userName});

  @override
  State<InvoicePage> createState() => _InvoicePageState();
}

class _InvoicePageState extends State<InvoicePage> {
  // ── Data ──────────────────────────────────────────────────────────────────────
  List<DoctorModel> doctors = [];
  List<ServiceModel> services = [];
  List<DownPaymentServiceModel> invoices = [];
  List<DownPaymentServiceModel> filteredInvoices = [];
  // invoiceId → its payment logs
  Map<String, List<DownPaymentLog>> _logsMap = {};

  // ── Form selections ───────────────────────────────────────────────────────────
  DoctorModel? selectedDoctor;
  ServiceModel? selectedService;
  final TextEditingController _paidController = TextEditingController();
  final TextEditingController _patientNameController = TextEditingController();
  final TextEditingController _patientPhoneController = TextEditingController();

  // ── Filter state ──────────────────────────────────────────────────────────────
  DoctorModel? filterDoctor;
  ServiceModel? filterService;
  String? filterDate;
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
  static const Color _orange = Color(0xFFDD6B20);
  static const Color _orangeLight = Color(0xFFFFFAF0);
  static const Color _textDark = Color(0xFF1A202C);
  static const Color _textLight = Color(0xFF718096);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _bg = Color(0xFFF7FAFC);
  static const Color _blue = Color(0xFF2B6CB0);

  @override
  void initState() {
    super.initState();
    _searchNameController.addListener(_applyFilters);
    _searchPhoneController.addListener(_applyFilters);
    _paidController.addListener(_onPaidChanged);
    _init();
  }

  @override
  void dispose() {
    _searchNameController.dispose();
    _searchPhoneController.dispose();
    _paidController.dispose();
    _patientNameController.dispose();
    _patientPhoneController.dispose();
    super.dispose();
  }

  void _onPaidChanged() => setState(() {});

  // ── Loaders ───────────────────────────────────────────────────────────────────
  Future<void> _init() async {
    setState(() => _loading = true);
    await Future.wait([_loadDoctors(), _loadServices(), _loadInvoices()]);
    await _loadAllLogs();
    _applyFilters();
    setState(() => _loading = false);
  }

  Future<void> _refresh() async {
    selectedDoctor = null;
    selectedService = null;
    _paidController.clear();
    _patientNameController.clear();
    _patientPhoneController.clear();
    setState(() => _isRefreshing = true);
    await Future.wait([_loadDoctors(), _loadServices(), _loadInvoices()]);
    await _loadAllLogs();
    _applyFilters();
    setState(() => _isRefreshing = false);
  }

  Future<void> _loadDoctors() async =>
      doctors = await DoctorRepo.instance.getAllDoctors();

  Future<void> _loadServices() async =>
      services = await ServiceRepo.instance.getDownpaymentService();

  Future<void> _loadInvoices() async =>
      invoices = await DownPaymentRepo.instance.getInvoices();

  Future<void> _loadAllLogs() async {
    final map = <String, List<DownPaymentLog>>{};
    for (final inv in invoices) {
      map[inv.id] = await DownPaymentRepo.instance.getPaymentLogs(inv.id);
    }
    setState(() => _logsMap = map);
  }

  // ── Filters ───────────────────────────────────────────────────────────────────
  void _applyFilters() {
    final nameQuery = _searchNameController.text.toLowerCase();
    final phoneQuery = _searchPhoneController.text.toLowerCase();

    setState(() {
      filteredInvoices = invoices.reversed.where((inv) {
        return inv.patientName.toLowerCase().contains(nameQuery) &&
            inv.patientPhone.toLowerCase().contains(phoneQuery) &&
            (filterDoctor == null || inv.doctorId == filterDoctor!.id) &&
            (filterService == null || inv.serviceId == filterService!.id) &&
            (filterDate == null || inv.createdAt == filterDate);
      }).toList();
    });
  }

  bool get _hasActiveFilters =>
      filterDoctor != null ||
      filterService != null ||
      filterDate != null ||
      _searchNameController.text.isNotEmpty ||
      _searchPhoneController.text.isNotEmpty;

  void _clearFilters() {
    filterDoctor = null;
    filterService = null;
    filterDate = null;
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
      setState(() => filterDate = _formatDate(picked));
      _applyFilters();
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────
  String _formatDate(DateTime d) =>
      "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  String _todayString() => _formatDate(DateTime.now());

  String _doctorNameById(String id) =>
      doctors.where((e) => e.id == id).map((e) => e.name).firstOrNull ?? '-';

  String _serviceNameById(String id) =>
      services.where((e) => e.id == id).map((e) => e.name).firstOrNull ?? '-';

  bool _canSave() =>
      selectedService != null &&
      selectedDoctor != null &&
      _patientNameController.text.trim().isNotEmpty &&
      _patientPhoneController.text.trim().isNotEmpty;

  bool _canPreview() => selectedService != null && selectedDoctor != null;

  double _remainingOf(DownPaymentServiceModel inv) =>
      inv.remainingAmount ?? (inv.totalAmount - inv.paidAmount);

  // ── Save ──────────────────────────────────────────────────────────────────────
  Future<void> _saveInvoice() async {
    if (!_canSave()) return;

    final isDownPayment = selectedService!.allowDownPayment == 1;
    final paid = isDownPayment
        ? (double.tryParse(_paidController.text) ?? 0)
        : selectedService!.price;

    final now = DateTime.now();
    final today = _todayString();
    final date = _formatDate(now);
    final counter = await getNextInvoiceNumber('service');

    final invoiceNo =
        "INV-SER-${date.replaceAll('-', '')}-${counter.toString().padLeft(3, '0')}";

    final invoiceId = const Uuid().v4();

    final invoice = DownPaymentServiceModel(
      id: invoiceId,
      patientName: _patientNameController.text.trim(),
      patientPhone: _patientPhoneController.text.trim(),
      invoiceNo: invoiceNo,
      doctorId: selectedDoctor!.id,
      serviceId: selectedService!.id,
      clinicPercent: selectedService!.clinicPercent,
      servicePercent: selectedService!.servicePercent,
      totalAmount: selectedService!.price,
      paidAmount: paid,
      remainingAmount: selectedService!.price - paid,
      createdAt: today,
    );

    await DownPaymentRepo.instance.addInvoice(invoice);

    // Record initial payment as first log entry if paid > 0
    if (paid > 0) {
      final counterDownPayment = await getNextInvoiceNumber('down_payment');
      final downPaymentInvoiceNo =
          "INV-DOWNPAYMENT-${date.replaceAll('-', '')}-${counterDownPayment.toString().padLeft(3, '0')}";

      await DownPaymentRepo.instance.addPaymentLog(
        DownPaymentLog(
          id: const Uuid().v4(),
          invoiceId: invoiceId,
          invoiceNo: downPaymentInvoiceNo,
          clinicPercent: selectedService!.clinicPercent,
          servicePercent: selectedService!.servicePercent,
          amount: paid,
          paymentDate: today,
        ),
      );
    }

    setState(() {
      selectedDoctor = null;
      selectedService = null;
    });
    _paidController.clear();
    _patientNameController.clear();
    _patientPhoneController.clear();

    await _loadInvoices();
    await _loadAllLogs();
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

  // ── Delete Payment ────────────────────────────────────────────────────────────
  Future<void> _deletePayment(
    DownPaymentServiceModel inv,
    DownPaymentLog log,
  ) async {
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
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('هل تريد حذف هذه الدفعة؟'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _orangeLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFBD38D)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 16,
                          color: _orange,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'تفاصيل الدفعة:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _orange,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'المبلغ: ${log.amount.toStringAsFixed(2)} ج.م',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      'التاريخ: ${log.paymentDate}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      'رقم الإيصال: ${log.invoiceNo}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء', style: TextStyle(color: _textLight)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      // Delete the payment log from database
      final db = await DatabaseHelper.instance.database;

      await db.delete(
        'down_payment_payments',
        where: 'id = ?',
        whereArgs: [log.id],
      );

      // Update the invoice amounts by subtracting the deleted payment
      final rows = await db.query(
        'down_payment_invoices',
        where: 'id = ?',
        whereArgs: [inv.id],
      );

      if (rows.isNotEmpty) {
        final updatedInvoice = DownPaymentServiceModel.fromMap(rows.first);
        final newPaidAmount = (updatedInvoice.paidAmount - log.amount).clamp(
          0.0,
          updatedInvoice.totalAmount,
        );
        final newRemainingAmount = updatedInvoice.totalAmount - newPaidAmount;

        await db.update(
          'down_payment_invoices',
          {
            'paid_amount': newPaidAmount,
            'remaining_amount': newRemainingAmount,
          },
          where: 'id = ?',
          whereArgs: [inv.id],
        );
      }

      await _loadInvoices();
      await _loadAllLogs();
      _applyFilters();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'تم حذف الدفعة بنجاح',
            textAlign: TextAlign.right,
          ),
          backgroundColor: _green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  // ── Add Payment ───────────────────────────────────────────────────────────────
  Future<void> _addPayment(DownPaymentServiceModel inv) async {
    final remaining = _remainingOf(inv);
    final controller = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'إضافة دفعة',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _orangeLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFBD38D)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.hourglass_bottom_rounded,
                      color: _orange,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'المتبقي: ${remaining.toStringAsFixed(2)} ج.م',
                      style: const TextStyle(
                        color: _orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                ],
                textAlign: TextAlign.right,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'مبلغ الدفعة',
                  labelStyle: const TextStyle(color: _textLight, fontSize: 13),
                  prefixIcon: const Icon(
                    Icons.payments_outlined,
                    color: _primary,
                    size: 18,
                  ),
                  suffixText: 'ج.م',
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
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء', style: TextStyle(color: _textLight)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('تأكيد'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final amount = double.tryParse(controller.text) ?? 0;
      if (amount <= 0 || amount > remaining) return;

      final today = _todayString();
      final now = DateTime.now();
      final date = _formatDate(now);

      // Update invoice totals
      await DownPaymentRepo.instance.updateInvoicePayment(inv.id, amount);

      final counter = await getNextInvoiceNumber('down_payment');
      final invoiceNo =
          "INV-DOWNPAYMENT-${date.replaceAll('-', '')}-${counter.toString().padLeft(3, '0')}";

      await DownPaymentRepo.instance.addPaymentLog(
        DownPaymentLog(
          id: const Uuid().v4(),
          invoiceId: inv.id,
          invoiceNo: invoiceNo,
          clinicPercent: inv.clinicPercent,
          servicePercent: inv.servicePercent,
          amount: amount,
          paymentDate: today,
        ),
      );

      await _loadInvoices();
      await _loadAllLogs();
      _applyFilters();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'تمت إضافة الدفعة بنجاح',
            textAlign: TextAlign.right,
          ),
          backgroundColor: _green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  // ── Invoice Details Dialog ────────────────────────────────────────────────────
  Future<void> _showInvoiceDetails(DownPaymentServiceModel inv) async {
    final doctorName = _doctorNameById(inv.doctorId);
    final serviceName = _serviceNameById(inv.serviceId);
    final remaining = _remainingOf(inv);
    final isPaid = remaining <= 0;
    final logs = _logsMap[inv.id] ?? [];

    await showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: SingleChildScrollView(
          child: Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 500),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          color: _primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'تفاصيل الفاتورة',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: _textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEBF8FF),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: const Color(0xFF90CDF4),
                                ),
                              ),
                              child: Text(
                                inv.invoiceNo,
                                style: const TextStyle(
                                  color: _blue,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Patient Info
                  _detailRow('المريض', inv.patientName, Icons.person_rounded),
                  _detailRow('الهاتف', inv.patientPhone, Icons.phone_rounded),
                  _detailRow(
                    'الطبيب',
                    'د. $doctorName',
                    Icons.medical_services_outlined,
                  ),
                  _detailRow(
                    'الخدمة',
                    serviceName,
                    Icons.miscellaneous_services_rounded,
                  ),
                  _detailRow(
                    'التاريخ',
                    inv.createdAt,
                    Icons.calendar_today_rounded,
                  ),

                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),

                  // Financial Summary
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _border),
                    ),
                    child: Column(
                      children: [
                        _financialRow('الإجمالي', inv.totalAmount, _textDark),
                        const SizedBox(height: 8),
                        _financialRow('المدفوع', inv.paidAmount, _green),
                        const SizedBox(height: 8),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        _financialRow(
                          'المتبقي',
                          remaining,
                          isPaid ? _green : _orange,
                        ),
                      ],
                    ),
                  ),

                  // Payment Logs
                  if (logs.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Icon(
                          Icons.history_rounded,
                          size: 18,
                          color: _primary,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'سجل الدفعات',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _textDark,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _primaryLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${logs.length} دفعة',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      constraints: const BoxConstraints(maxHeight: 250),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: logs.length,
                        itemBuilder: (context, index) {
                          final log = logs[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _border),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: _primaryLight,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${index + 1}',
                                    style: const TextStyle(
                                      color: _primary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        log.paymentDate,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: _textDark,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        log.invoiceNo,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: _textLight,
                                          fontFamily: 'monospace',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _greenLight,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFF9AE6B4),
                                    ),
                                  ),
                                  child: Text(
                                    '${log.amount.toStringAsFixed(0)} ج.م',
                                    style: const TextStyle(
                                      color: _green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                if (widget.role == 'ADMIN') ...[
                                  const SizedBox(width: 8),
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    icon: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFF5F5),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: const Color(0xFFFEB2B2),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: _red,
                                        size: 16,
                                      ),
                                    ),
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _deletePayment(inv, log);
                                    },
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),
                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _printInvoice(inv);
                          },
                          icon: const Icon(Icons.print_rounded, size: 18),
                          label: const Text('طباعة'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                      if (!isPaid) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              _addPayment(inv);
                            },
                            icon: const Icon(Icons.add_card_rounded, size: 18),
                            label: const Text('إضافة دفعة'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: _textLight),
          const SizedBox(width: 8),
          Text(
            '$label:',
            style: const TextStyle(
              fontSize: 13,
              color: _textLight,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                color: _textDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _financialRow(String label, double amount, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          '${amount.toStringAsFixed(2)} ج.م',
          style: TextStyle(
            fontSize: 16,
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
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
      await DownPaymentRepo.instance.deleteInvoice(id);
      await _loadInvoices();
      await _loadAllLogs();
      _applyFilters();
    }
  }

  // ── Print ─────────────────────────────────────────────────────────────────────
  Future<void> _printInvoice(DownPaymentServiceModel inv) async {
    final doctorName = _doctorNameById(inv.doctorId);
    final serviceName = _serviceNameById(inv.serviceId);
    final remaining = _remainingOf(inv);
    final logs = _logsMap[inv.id] ?? [];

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
              pw.Text("المريض: ${inv.patientName}"),
              pw.Text("الهاتف: ${inv.patientPhone}"),
              pw.Text("الطبيب: $doctorName"),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("الإجمالي"),
                  pw.Text("${inv.totalAmount} جنيه"),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("المدفوع"),
                  pw.Text("${inv.paidAmount} جنيه"),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [pw.Text("المتبقي"), pw.Text("$remaining جنيه")],
              ),
              if (logs.isNotEmpty) ...[
                pw.SizedBox(height: 8),
                pw.Divider(),
                pw.Text(
                  "سجل الدفعات:",
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 4),
                ...logs.asMap().entries.map(
                  (e) => pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text("دفعة ${e.key + 1}  (${e.value.paymentDate})"),
                      pw.Text("${e.value.amount} جنيه"),
                    ],
                  ),
                ),
              ],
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
    final isDownPayment = selectedService?.allowDownPayment == 1;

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
                'إصدار فاتورة دفعة مقدمة جديدة',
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
              _formDropdown<DoctorModel?>(
                value: selectedDoctor,
                label: 'اسم الطبيب',
                icon: Icons.medical_services_outlined,
                items: doctors,
                itemLabel: (d) => d!.name,
                onChanged: (v) => setState(() => selectedDoctor = v),
                width: 250,
              ),
              _formDropdown<ServiceModel?>(
                value: selectedService,
                label: 'اسم الخدمة',
                icon: Icons.miscellaneous_services_rounded,
                items: services,
                itemLabel: (s) => s!.name,
                onChanged: (v) {
                  setState(() {
                    selectedService = v;
                    _paidController.text = v?.allowDownPayment == 1
                        ? '0'
                        : '${v?.price ?? ''}';
                  });
                },
                width: 220,
              ),
              _formField(
                controller: _patientNameController,
                label: 'اسم المريض',
                icon: Icons.person_outline_rounded,
                width: 220,
                onChanged: (_) => setState(() {}),
              ),
              SizedBox(
                width: 200,
                child: TextField(
                  controller: _patientPhoneController,
                  textAlign: TextAlign.right,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 14, color: _textDark),
                  decoration: _inputDecoration(
                    label: 'رقم هاتف المريض',
                    icon: Icons.phone_rounded,
                    iconColor: _primary,
                  ),
                ),
              ),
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
                  decoration: _inputDecoration(
                    label: 'سعر الخدمة',
                    icon: Icons.attach_money_rounded,
                    iconColor: _green,
                    suffixText: 'ج.م',
                    fillColor: _greenLight,
                    borderColor: const Color(0xFF9AE6B4),
                  ),
                ),
              ),
              if (isDownPayment)
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: _paidController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}'),
                      ),
                    ],
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 14, color: _textDark),
                    decoration: _inputDecoration(
                      label: 'المبلغ المدفوع',
                      icon: Icons.payments_outlined,
                      iconColor: _orange,
                      suffixText: 'ج.م',
                      fillColor: _orangeLight,
                      borderColor: const Color(0xFFFBD38D),
                    ),
                  ),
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
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    required Color iconColor,
    String? suffixText,
    Color? fillColor,
    Color? borderColor,
  }) {
    final fill = fillColor ?? _bg;
    final bc = borderColor ?? _border;
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _textLight, fontSize: 13),
      prefixIcon: Icon(icon, color: iconColor, size: 18),
      suffixText: suffixText,
      suffixStyle: TextStyle(color: iconColor, fontWeight: FontWeight.bold),
      filled: true,
      fillColor: fill,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: bc),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: bc),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: iconColor, width: 1.8),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
        decoration: _inputDecoration(
          label: label,
          icon: icon,
          iconColor: _primary,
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
        decoration: _inputDecoration(
          label: label,
          icon: icon,
          iconColor: _primary,
        ),
      ),
    );
  }

  // ── Preview Card ──────────────────────────────────────────────────────────────
  Widget _buildPreviewCard() {
    final price = selectedService!.price;
    final isDownPayment = selectedService!.allowDownPayment == 1;
    final paid = isDownPayment
        ? (double.tryParse(_paidController.text) ?? 0)
        : price;
    final remaining = (price - paid).clamp(0.0, price.toDouble());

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
                  runSpacing: 4,
                  children: [
                    if (_patientNameController.text.isNotEmpty)
                      _previewChip(
                        Icons.person_rounded,
                        _patientNameController.text,
                      ),
                    if (selectedDoctor != null)
                      _previewChip(
                        Icons.medical_services_rounded,
                        'د. ${selectedDoctor!.name}',
                      ),
                    if (_patientPhoneController.text.isNotEmpty)
                      _previewChip(
                        Icons.phone_rounded,
                        _patientPhoneController.text,
                      ),
                  ],
                ),
                if (isDownPayment) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _previewBadge(
                        'مدفوع: ${paid.toStringAsFixed(0)} ج.م',
                        const Color(0xFF48BB78),
                      ),
                      const SizedBox(width: 8),
                      _previewBadge(
                        'متبقي: ${remaining.toStringAsFixed(0)} ج.م',
                        const Color(0xFFF6AD55),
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

  Widget _previewChip(IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: Colors.white70),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
    ],
  );

  Widget _previewBadge(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.2),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(0.5)),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
    ),
  );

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
            controller: _searchNameController,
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
              filterDate == null ? 'تصفية بالتاريخ' : filterDate!,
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
          'سجل فواتير الدفعات المقدمة',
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
            filteredInvoices.length != invoices.length
                ? '${filteredInvoices.length} / ${invoices.length}'
                : '${filteredInvoices.length}',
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
  Widget _buildInvoiceCard(DownPaymentServiceModel inv) {
    final doctorName = _doctorNameById(inv.doctorId);
    final serviceName = _serviceNameById(inv.serviceId);
    final remaining = _remainingOf(inv);
    final isPaid = remaining <= 0;
    final logs = _logsMap[inv.id] ?? [];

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Main row ────────────────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  inv.patientName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: _textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEBF8FF),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: const Color(0xFF90CDF4),
                                    ),
                                  ),
                                  child: Text(
                                    inv.invoiceNo,
                                    style: const TextStyle(
                                      color: _blue,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ),
                              ],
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
                              border: Border.all(
                                color: const Color(0xFF9AE6B4),
                              ),
                            ),
                            child: Text(
                              '${inv.totalAmount} ج.م',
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
                          _tag(
                            Icons.medical_services_outlined,
                            'د. $doctorName',
                            _blue,
                          ),
                          _tag(
                            Icons.phone_outlined,
                            inv.patientPhone,
                            const Color(0xFF4A5568),
                          ),
                          _tag(
                            Icons.payments_outlined,
                            'مدفوع: ${inv.paidAmount.toStringAsFixed(0)} ج.م',
                            _green,
                          ),
                          _tag(
                            Icons.hourglass_bottom_rounded,
                            'متبقي: ${remaining.toStringAsFixed(0)} ج.م',
                            isPaid ? _green : _orange,
                          ),
                          // Status badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isPaid
                                  ? _green.withOpacity(0.1)
                                  : _orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isPaid
                                    ? _green.withOpacity(0.3)
                                    : _orange.withOpacity(0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isPaid
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.pending_outlined,
                                  size: 11,
                                  color: isPaid ? _green : _orange,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isPaid ? 'مسدد بالكامل' : 'دفعة مقدمة',
                                  style: TextStyle(
                                    color: isPaid ? _green : _orange,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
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
                // Actions column
                Column(
                  children: [
                    IconButton(
                      tooltip: 'تفاصيل الفاتورة',
                      icon: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: _primaryLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF81E6D9)),
                        ),
                        child: const Icon(
                          Icons.info_outline_rounded,
                          color: _primary,
                          size: 18,
                        ),
                      ),
                      onPressed: () => _showInvoiceDetails(inv),
                    ),
                    if (!isPaid)
                      IconButton(
                        tooltip: 'إضافة دفعة',
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: _orangeLight,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFBD38D)),
                          ),
                          child: const Icon(
                            Icons.add_card_rounded,
                            color: _orange,
                            size: 18,
                          ),
                        ),
                        onPressed: () => _addPayment(inv),
                      ),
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

            // ── Payment logs ─────────────────────────────────────────────
            if (logs.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row
                    Row(
                      children: [
                        const Icon(
                          Icons.history_rounded,
                          size: 14,
                          color: _textLight,
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'سجل الدفعات',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _textLight,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${logs.length} دفعة',
                          style: const TextStyle(
                            fontSize: 11,
                            color: _textLight,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Timeline entries
                    ...logs.asMap().entries.map(
                      (e) => _buildLogEntry(
                        index: e.key,
                        log: e.value,
                        isLast: e.key == logs.length - 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ── Single log entry with timeline line ──────────────────────────────────────
  Widget _buildLogEntry({
    required int index,
    required DownPaymentLog log,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline dot + line
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: _primary.withOpacity(0.3),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      color: const Color(0xFFCBD5E0),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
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
                              'دفعة ${index + 1}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _textDark,
                              ),
                            ),
                            Text(
                              log.paymentDate,
                              style: const TextStyle(
                                fontSize: 11,
                                color: _textLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _greenLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF9AE6B4)),
                        ),
                        child: Text(
                          '${log.amount.toStringAsFixed(0)} ج.م',
                          style: const TextStyle(
                            fontSize: 12,
                            color: _green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (log.invoiceNo.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7FAFC),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        log.invoiceNo,
                        style: const TextStyle(
                          color: _textLight,
                          fontSize: 9,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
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
}

extension _FirstOrNullExt<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
