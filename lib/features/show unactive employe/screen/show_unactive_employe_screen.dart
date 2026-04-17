import 'package:clinic_erp_system_v3/core/database/database_helper.dart';
import 'package:clinic_erp_system_v3/features/show%20unactive%20employe/repo/show_unactive_employe.dart';
import 'package:flutter/material.dart';

// ── Entity type enum ───────────────────────────────────────────────────────────
enum InactiveEntityType {
  doctor,
  clinic,
  nurse,
  service,
  sessionType,
  medicalExamination,
  lab,
}

extension InactiveEntityTypeX on InactiveEntityType {
  String get label {
    switch (this) {
      case InactiveEntityType.doctor:
        return 'أطباء';
      case InactiveEntityType.clinic:
        return 'عيادات';
      case InactiveEntityType.nurse:
        return 'ممرضون';
      case InactiveEntityType.service:
        return 'خدمات';
      case InactiveEntityType.sessionType:
        return 'أنواع الجلسات';
      case InactiveEntityType.medicalExamination:
        return 'الفحوصات';
      case InactiveEntityType.lab:
        return 'المختبر';
    }
  }

  IconData get icon {
    switch (this) {
      case InactiveEntityType.doctor:
        return Icons.person_off_rounded;
      case InactiveEntityType.clinic:
        return Icons.local_hospital_outlined;
      case InactiveEntityType.nurse:
        return Icons.medical_information_outlined;
      case InactiveEntityType.service:
        return Icons.miscellaneous_services_rounded;
      case InactiveEntityType.sessionType:
        return Icons.event_note_rounded;
      case InactiveEntityType.medicalExamination:
        return Icons.biotech_rounded;
      case InactiveEntityType.lab:
        return Icons.science_rounded;
    }
  }

  Color get color {
    switch (this) {
      case InactiveEntityType.doctor:
        return const Color(0xFF2B6CB0);
      case InactiveEntityType.clinic:
        return const Color(0xFF2C7A7B);
      case InactiveEntityType.nurse:
        return const Color(0xFF6B46C1);
      case InactiveEntityType.service:
        return const Color(0xFFB7791F);
      case InactiveEntityType.sessionType:
        return const Color(0xFF276749);
      case InactiveEntityType.medicalExamination:
        return const Color(0xFFC05621);
      case InactiveEntityType.lab:
        return const Color(0xFF97266D);
    }
  }

  Color get bgColor {
    switch (this) {
      case InactiveEntityType.doctor:
        return const Color(0xFFEBF8FF);
      case InactiveEntityType.clinic:
        return const Color(0xFFE6FFFA);
      case InactiveEntityType.nurse:
        return const Color(0xFFFAF5FF);
      case InactiveEntityType.service:
        return const Color(0xFFFEFCBF);
      case InactiveEntityType.sessionType:
        return const Color(0xFFF0FFF4);
      case InactiveEntityType.medicalExamination:
        return const Color(0xFFFFFAF0);
      case InactiveEntityType.lab:
        return const Color(0xFFFFF5F7);
    }
  }
}

// ── Simple data holder for one inactive row ────────────────────────────────────
class _InactiveItem {
  final String id;
  final String name;
  final InactiveEntityType type;
  _InactiveItem({required this.id, required this.name, required this.type});
}

// ══════════════════════════════════════════════════════════════════════════════
//  PAGE
// ══════════════════════════════════════════════════════════════════════════════
class ShowUnactiveEmployePage extends StatefulWidget {
  const ShowUnactiveEmployePage({super.key});

  @override
  State<ShowUnactiveEmployePage> createState() =>
      _ShowUnactiveEmployePageState();
}

class _ShowUnactiveEmployePageState extends State<ShowUnactiveEmployePage>
    with TickerProviderStateMixin {
  // ── filter ─────────────────────────────────────────────────────────────────
  InactiveEntityType? _selectedType;

  // ── data ───────────────────────────────────────────────────────────────────
  List<_InactiveItem> _allItems = [];
  bool _isLoading = true;

  // ── per-item reactivation loading set ─────────────────────────────────────
  final Set<String> _reactivating = {};

  // ── animation ──────────────────────────────────────────────────────────────
  late final AnimationController _pulseController;
  bool _isRefreshing = false;

  // ── counts per type ────────────────────────────────────────────────────────
  Map<InactiveEntityType, int> get _counts {
    final m = <InactiveEntityType, int>{};
    for (final t in InactiveEntityType.values) {
      m[t] = _allItems.where((i) => i.type == t).length;
    }
    return m;
  }

  List<_InactiveItem> get _filtered {
    if (_selectedType == null) return _allItems;
    return _allItems.where((i) => i.type == _selectedType).toList();
  }

  // ── init ───────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _loadAll();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // ── load all inactive items from every repo ────────────────────────────────
  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    final db = await DatabaseHelper.instance.database;

    Future<List<_InactiveItem>> query(
      String table,
      InactiveEntityType type,
      String nameCol,
    ) async {
      final rows = await db.query(
        table,
        where: 'is_active = ?',
        whereArgs: [0],
      );
      return rows
          .map(
            (r) => _InactiveItem(
              id: r['id'].toString(),
              name: r[nameCol]?.toString() ?? '—',
              type: type,
            ),
          )
          .toList();
    }

    final results = await Future.wait([
      query('doctors', InactiveEntityType.doctor, 'name'),
      query('clinics', InactiveEntityType.clinic, 'name'),
      query('nurses', InactiveEntityType.nurse, 'name'),
      query('services', InactiveEntityType.service, 'name'),
      query('session_types', InactiveEntityType.sessionType, 'name'),
      query(
        'medicalexaminations',
        InactiveEntityType.medicalExamination,
        'name',
      ),
      query('labtests', InactiveEntityType.lab, 'name'),
    ]);

    setState(() {
      _allItems = results.expand((l) => l).toList();
      _isLoading = false;
    });
  }

  Future<void> _refresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    await _loadAll();
    setState(() => _isRefreshing = false);
  }

  // ── reactivate single item ─────────────────────────────────────────────────
  Future<void> _reactivate(_InactiveItem item) async {
    final ok = await _confirm(
      title: 'إعادة تفعيل',
      subtitle: 'سيتم إعادة تفعيل "${item.name}".',
      color: item.type.color,
    );
    if (!ok) return;

    setState(() => _reactivating.add(item.id));
    try {
      final repo = ShowUnactiveEmploye.instance;
      switch (item.type) {
        case InactiveEntityType.doctor:
          await repo.reactivateDoctor(item.id);
          break;
        case InactiveEntityType.clinic:
          await repo.reactivateClinic(item.id);
          break;
        case InactiveEntityType.nurse:
          await repo.reactivateNurse(item.id);
          break;
        case InactiveEntityType.service:
          await repo.reactivateService(item.id);
          break;
        case InactiveEntityType.sessionType:
          await repo.reactivateSessionType(item.id);
          break;
        case InactiveEntityType.medicalExamination:
          await repo.reactivateMedicalExamination(item.id);
          break;
        case InactiveEntityType.lab:
          await repo.reactivateLab(item.id);
          break;
      }
      setState(
        () => _allItems.removeWhere(
          (i) => i.id == item.id && i.type == item.type,
        ),
      );
      _showSuccess('تم إعادة تفعيل "${item.name}" بنجاح');
    } catch (e) {
      _showError('حدث خطأ أثناء التفعيل: $e');
    } finally {
      setState(() => _reactivating.remove(item.id));
    }
  }

  // ── reactivate ALL of a type ───────────────────────────────────────────────
  Future<void> _reactivateAllOfType(InactiveEntityType type) async {
    final items = _allItems.where((i) => i.type == type).toList();
    if (items.isEmpty) return;

    final ok = await _confirm(
      title: 'إعادة تفعيل ${type.label}',
      subtitle: 'سيتم إعادة تفعيل جميع ${type.label} (${items.length} عنصر).',
      color: type.color,
    );
    if (!ok) return;

    for (final item in items) {
      setState(() => _reactivating.add(item.id));
    }

    try {
      final repo = ShowUnactiveEmploye.instance;
      for (final item in items) {
        switch (item.type) {
          case InactiveEntityType.doctor:
            await repo.reactivateDoctor(item.id);
            break;
          case InactiveEntityType.clinic:
            await repo.reactivateClinic(item.id);
            break;
          case InactiveEntityType.nurse:
            await repo.reactivateNurse(item.id);
            break;
          case InactiveEntityType.service:
            await repo.reactivateService(item.id);
            break;
          case InactiveEntityType.sessionType:
            await repo.reactivateSessionType(item.id);
            break;
          case InactiveEntityType.medicalExamination:
            await repo.reactivateMedicalExamination(item.id);
            break;
          case InactiveEntityType.lab:
            await repo.reactivateLab(item.id);
            break;
        }
      }
      setState(() => _allItems.removeWhere((i) => i.type == type));
      _showSuccess('تم إعادة تفعيل جميع ${type.label} بنجاح');
    } catch (e) {
      _showError('حدث خطأ أثناء التفعيل: $e');
    } finally {
      for (final item in items) {
        setState(() => _reactivating.remove(item.id));
      }
    }
  }

  // ── confirm dialog ─────────────────────────────────────────────────────────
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
                child: Icon(Icons.refresh_rounded, color: color, size: 36),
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
                        'تأكيد التفعيل',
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

  // ══════════════════════════════════════════════════════════════════════════
  //  BUILD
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
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2B6CB0), Color(0xFF3182CE)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.person_search_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'العناصر غير النشطة',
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
                        ? const Color(0xFF3182CE).withOpacity(0.1)
                        : const Color(0xFFF7FAFC),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.refresh_rounded,
                    color: _isRefreshing
                        ? const Color(0xFF3182CE)
                        : const Color(0xFF718096),
                    size: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF3182CE)),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSummaryBanner(),
                    const SizedBox(height: 20),
                    _buildFilterChips(),
                    const SizedBox(height: 20),
                    if (_filtered.isEmpty)
                      _buildEmptyState()
                    else ...[
                      // ── group items by type ────────────────────────────────
                      for (final type in InactiveEntityType.values) ...[
                        if (_filtered.any((i) => i.type == type)) ...[
                          _buildTypeHeader(type),
                          const SizedBox(height: 8),
                          ..._filtered
                              .where((i) => i.type == type)
                              .map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _buildItemCard(item),
                                ),
                              ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }

  // ── summary banner (mirrors warning banner style) ──────────────────────────
  Widget _buildSummaryBanner() {
    final total = _allItems.length;
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (_, __) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Color.lerp(
            const Color(0xFFEBF8FF),
            const Color(0xFFDCEFFD),
            _pulseController.value,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Color.lerp(
              const Color(0xFF90CDF4),
              const Color(0xFF63B3ED),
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
                color: const Color(0xFF3182CE).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.info_outline_rounded,
                color: Color(0xFF3182CE),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'إجمالي العناصر غير النشطة: $total عنصر',
                    style: const TextStyle(
                      color: Color(0xFF2B6CB0),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'يمكنك إعادة تفعيل أي عنصر لظهوره في القوائم مرة أخرى.',
                    style: TextStyle(
                      color: Color(0xFF2C5282),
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

  // ── category filter chips ──────────────────────────────────────────────────
  Widget _buildFilterChips() {
    final counts = _counts;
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
                'تصفية حسب النوع',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A202C),
                ),
              ),
              const Spacer(),
              if (_selectedType != null)
                TextButton.icon(
                  onPressed: () => setState(() => _selectedType = null),
                  icon: const Icon(Icons.close_rounded, size: 14),
                  label: const Text('الكل', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF3182CE),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: InactiveEntityType.values.map((type) {
              final isActive = _selectedType == type;
              final count = counts[type] ?? 0;
              return GestureDetector(
                onTap: () =>
                    setState(() => _selectedType = isActive ? null : type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? type.color.withOpacity(0.12)
                        : const Color(0xFFF7FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isActive ? type.color : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        type.icon,
                        size: 13,
                        color: isActive ? type.color : const Color(0xFF718096),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        type.label,
                        style: TextStyle(
                          fontSize: 12,
                          color: isActive
                              ? type.color
                              : const Color(0xFF4A5568),
                          fontWeight: isActive
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      if (count > 0) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: isActive
                                ? type.color
                                : const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 10,
                              color: isActive
                                  ? Colors.white
                                  : const Color(0xFF4A5568),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── type group header with "reactivate all" ────────────────────────────────
  Widget _buildTypeHeader(InactiveEntityType type) {
    final count = _filtered.where((i) => i.type == type).length;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: type.bgColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(type.icon, size: 14, color: type.color),
        ),
        const SizedBox(width: 8),
        Text(
          type.label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: type.color,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: type.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 11,
              color: type.color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const Spacer(),
        if (count > 1)
          TextButton.icon(
            onPressed: () => _reactivateAllOfType(type),
            icon: const Icon(Icons.done_all_rounded, size: 14),
            label: const Text('تفعيل الكل', style: TextStyle(fontSize: 12)),
            style: TextButton.styleFrom(
              foregroundColor: type.color,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            ),
          ),
      ],
    );
  }

  // ── single item card ───────────────────────────────────────────────────────
  Widget _buildItemCard(_InactiveItem item) {
    final isReactivating = _reactivating.contains(item.id);
    final type = item.type;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: type.bgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(type.icon, color: type.color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Color(0xFF1A202C),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    type.label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF718096),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton.icon(
              onPressed: isReactivating ? null : () => _reactivate(item),
              icon: isReactivating
                  ? const SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded, size: 15),
              label: Text(
                isReactivating ? 'جارٍ...' : 'تفعيل',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: type.color,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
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

  // ── empty state ────────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FAFC),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                size: 48,
                color: Color(0xFF276749),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'لا توجد عناصر غير نشطة',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A202C),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'جميع العناصر نشطة حالياً',
              style: TextStyle(fontSize: 13, color: Color(0xFF718096)),
            ),
          ],
        ),
      ),
    );
  }
}
