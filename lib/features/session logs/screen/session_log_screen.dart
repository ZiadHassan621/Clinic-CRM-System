import 'package:clinic_erp_system_v3/features/session%20logs/model/session_log_model.dart';
import 'package:clinic_erp_system_v3/features/session%20logs/repo/session_log_repo.dart';
import 'package:clinic_erp_system_v3/features/session%20package/model/session_package_model.dart';
import 'package:clinic_erp_system_v3/features/session%20package/repo/session_package_repo.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class SessionLogPage extends StatefulWidget {
  final SessionPackageModel package;
  final String role;

  const SessionLogPage({super.key, required this.package, required this.role});

  @override
  State<SessionLogPage> createState() => _SessionLogPageState();
}

class _SessionLogPageState extends State<SessionLogPage> {
  // ── Controllers ───────────────────────────────────────────────────────────────
  final _notesCtrl = TextEditingController();

  // ── Data ──────────────────────────────────────────────────────────────────────
  List<SessionLogModel> _logs = [];
  late SessionPackageModel _package;

  // ── UI state ──────────────────────────────────────────────────────────────────
  bool _loading = true;
  bool _isSaving = false;
  bool _isRefreshing = false;
  DateTime _selectedDate = DateTime.now();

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
    _package = widget.package;
    _loadLogs();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  // ── Loaders ───────────────────────────────────────────────────────────────────
  Future<void> _loadLogs() async {
    setState(() => _loading = true);
    final logs = await SessionLogRepo.instance.getLogsByPackage(_package.id);
    setState(() {
      _logs = logs;
      _loading = false;
    });
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    // reload the package to get fresh usedSessions / remainingSessions
    final updated = await SessionPackageRepo.instance.getPackageById(
      _package.id,
    );
    if (updated != null) setState(() => _package = updated);

    final logs = await SessionLogRepo.instance.getLogsByPackage(_package.id);
    setState(() {
      _logs = logs;
      _isRefreshing = false;
    });
  }

  // ── Date picker ───────────────────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  String _formatDate(DateTime d) =>
      "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";

  // ── Save log + incrementUsedSession ──────────────────────────────────────────
  Future<void> _saveLog() async {
    if (_package.remainingSessions <= 0 || _isSaving) return;
    setState(() => _isSaving = true);

    // 1. atomically decrement remaining / increment used on the package row
    await SessionPackageRepo.instance.incrementUsedSession(_package.id);

    // 2. create the log entry
    await SessionLogRepo.instance.createSessionLog(
      SessionLogModel(
        id: const Uuid().v4(),
        packageId: _package.id,
        sessionDate: _formatDate(_selectedDate),
        notes: _notesCtrl.text.trim(),
      ),
    );

    _notesCtrl.clear();
    setState(() {
      _selectedDate = DateTime.now();
      _isSaving = false;
    });

    await _refresh();

    if (!mounted) return;
    _showSnack('تم تسجيل الجلسة بنجاح', success: true);
  }

  // ── Delete log ────────────────────────────────────────────────────────────────
  Future<void> _deleteLog(SessionLogModel log) async {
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
          content: const Text('هل تريد حذف هذا السجل؟'),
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
      await SessionLogRepo.instance.deleteSessionLog(log.id);
      await _refresh();
    }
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF0F4F8),
        appBar: _buildAppBar(),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: _accent))
            : CustomScrollView(
                slivers: [
                  const SliverToBoxAdapter(child: SizedBox(height: 20)),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _buildPackageSummary(),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  if (_package.remainingSessions > 0) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: _buildNewSessionForm(),
                      ),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  ],
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _buildListHeader(),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  if (_logs.isEmpty)
                    SliverToBoxAdapter(child: _buildEmptyState())
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) => _buildLogCard(_logs[i], i + 1),
                          childCount: _logs.length,
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  // ── AppBar ────────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: _textDark,
          size: 20,
        ),
        onPressed: () => Navigator.pop(context),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'سجل جلسات ${_package.patientName ?? ''}',
            style: const TextStyle(
              color: _textDark,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          Text(
            _package.invoiceNo,
            style: const TextStyle(color: _textLight, fontSize: 12),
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
        const SizedBox(width: 8),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: _border),
      ),
    );
  }

  // ── Package Summary Card ──────────────────────────────────────────────────────
  Widget _buildPackageSummary() {
    final isFinished = _package.remainingSessions <= 0;
    final progress = _package.totalSessions > 0
        ? _package.usedSessions / _package.totalSessions
        : 1.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isFinished
              ? [const Color(0xFF4A5568), const Color(0xFF2D3748)]
              : [const Color(0xFF553C9A), const Color(0xFF6B46C1)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // top row
          Row(
            children: [
              const Icon(
                Icons.card_membership_rounded,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _package.patientName ?? '-',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      _package.sessionType,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (isFinished)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: const Text(
                    'انتهت الجلسات',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // session counters
          Row(
            children: [
              _summaryCounter(
                'الإجمالي',
                '${_package.totalSessions}',
                Colors.white70,
              ),
              const SizedBox(width: 20),
              _summaryCounter(
                'المستخدمة',
                '${_package.usedSessions}',
                const Color(0xFFFFD27F),
              ),
              const SizedBox(width: 20),
              _summaryCounter(
                'المتبقية',
                '${_package.remainingSessions}',
                isFinished ? const Color(0xFFFC8181) : const Color(0xFF9AE6B4),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                isFinished ? const Color(0xFFFC8181) : const Color(0xFF9AE6B4),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // phone + total
          Row(
            children: [
              const Icon(Icons.phone_outlined, color: Colors.white60, size: 14),
              const SizedBox(width: 4),
              Text(
                _package.patientPhone ?? '-',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
              const Spacer(),
              Text(
                '${_package.totalAmount.toStringAsFixed(0)} ج.م',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryCounter(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    );
  }

  // ── New Session Form ──────────────────────────────────────────────────────────
  Widget _buildNewSessionForm() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primaryBorder),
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
                  Icons.add_circle_outline_rounded,
                  color: _accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'تسجيل جلسة جديدة',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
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
                  'متبقي: ${_package.remainingSessions} جلسة',
                  style: const TextStyle(
                    color: _green,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Wrap(
            spacing: 14,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // date picker
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  width: 200,
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        color: _accent,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'تاريخ الجلسة',
                            style: TextStyle(color: _textLight, fontSize: 11),
                          ),
                          Text(
                            _formatDate(_selectedDate),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: _textDark,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // notes field
              SizedBox(
                width: 340,
                child: TextField(
                  controller: _notesCtrl,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    labelText: 'ملاحظات (اختياري)',
                    labelStyle: const TextStyle(
                      color: _textLight,
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.notes_rounded,
                      color: _accent,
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
                      borderSide: const BorderSide(color: _accent, width: 1.8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                  ),
                ),
              ),

              // save button
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveLog,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.check_circle_rounded, size: 20),
                  label: Text(
                    _isSaving ? 'جارٍ الحفظ...' : 'تسجيل جلسة',
                    style: const TextStyle(fontWeight: FontWeight.bold),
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

  // ── List Header ───────────────────────────────────────────────────────────────
  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'سجل الجلسات',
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
            '${_logs.length}',
            style: const TextStyle(
              color: _accent,
              fontWeight: FontWeight.bold,
              fontSize: 13,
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
          Icon(Icons.history_rounded, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'لا توجد جلسات مسجلة بعد',
            style: TextStyle(color: Colors.grey[500], fontSize: 16),
          ),
        ],
      ),
    );
  }

  // ── Log Card ──────────────────────────────────────────────────────────────────
  Widget _buildLogCard(SessionLogModel log, int sessionNumber) {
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
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // session number circle
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF553C9A), Color(0xFF6B46C1)],
                ),
                borderRadius: BorderRadius.circular(21),
              ),
              child: Center(
                child: Text(
                  '$sessionNumber',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),

            // info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 13,
                        color: _accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        log.sessionDate,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: _textDark,
                        ),
                      ),
                    ],
                  ),
                  if (log.notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.notes_rounded,
                            size: 12,
                            color: _textLight,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              log.notes,
                              style: const TextStyle(
                                color: _textLight,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 4),
                    const Text(
                      'لا توجد ملاحظات',
                      style: TextStyle(color: _textLight, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),

            // delete (ADMIN only)
            if (widget.role == 'ADMIN')
              IconButton(
                tooltip: 'حذف السجل',
                icon: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF5F5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFEB2B2)),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: _red,
                    size: 17,
                  ),
                ),
                onPressed: () => _deleteLog(log),
              ),
          ],
        ),
      ),
    );
  }
}
