import 'package:clinic_erp_system_v3/features/session%20type/model/session_type_model.dart';
import 'package:clinic_erp_system_v3/features/session%20type/repo/session_type_repo.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class SessionTypePage extends StatefulWidget {
  final String role;
  const SessionTypePage({super.key, required this.role});

  @override
  State<SessionTypePage> createState() => _SessionTypePageState();
}

class _SessionTypePageState extends State<SessionTypePage> {
  // ── Controllers ──────────────────────────────────────────────────────────────
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();

  // ── Data ─────────────────────────────────────────────────────────────────────
  List<SessionTypeModel> _all = [];
  List<SessionTypeModel> _filtered = [];

  // ── Edit state ────────────────────────────────────────────────────────────────
  SessionTypeModel? _editingModel;
  bool _isEditing = false;

  // ── UI state ──────────────────────────────────────────────────────────────────
  bool _isRefreshing = false;

  // ── Palette ───────────────────────────────────────────────────────────────────
  static const Color _primary = Color(0xFF2C7A7B);
  static const Color _primaryLight = Color(0xFFE6FFFA);
  static const Color _primaryBorder = Color(0xFF81E6D9);
  static const Color _editBlue = Color(0xFF2B6CB0);
  static const Color _editBlueLight = Color(0xFFEBF8FF);
  static const Color _editBlueBorder = Color(0xFF90CDF4);
  static const Color _green = Color(0xFF276749);
  static const Color _red = Color(0xFFE53E3E);
  static const Color _textDark = Color(0xFF1A202C);
  static const Color _textLight = Color(0xFF718096);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _bg = Color(0xFFF7FAFC);

  @override
  void initState() {
    super.initState();
    _load();
    _searchController.addListener(_applySearch);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ── Loaders ───────────────────────────────────────────────────────────────────
  Future<void> _load() async {
    final list = await SessionTypeRepo.instance.getAllSessionTypes();
    setState(() {
      _all = list;
      _filtered = list;
    });
    _applySearch();
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    await _load();
    setState(() => _isRefreshing = false);
  }

  // ── Search ────────────────────────────────────────────────────────────────────
  void _applySearch() {
    final q = _searchController.text.toLowerCase();
    setState(() {
      _filtered = _all.where((e) => e.name.toLowerCase().contains(q)).toList();
    });
  }

  // ── Validation ────────────────────────────────────────────────────────────────
  bool _canSave() => _nameController.text.trim().isNotEmpty;

  // ── Save (create) ─────────────────────────────────────────────────────────────
  Future<void> _save() async {
    if (!_canSave()) return;
    await SessionTypeRepo.instance.createSessionType(
      SessionTypeModel(
        id: const Uuid().v4(),
        name: _nameController.text.trim(),
        isActive: 1,
      ),
    );
    _clearForm();
    await _load();
    if (!mounted) return;
    _showSnack('تم إضافة نوع الجلسة بنجاح', success: true);
  }

  // ── Edit helpers ──────────────────────────────────────────────────────────────
  void _startEdit(SessionTypeModel model) {
    setState(() {
      _editingModel = model;
      _isEditing = true;
      _nameController.text = model.name;
    });
  }

  void _cancelEdit() => _clearForm();

  // ── Update ────────────────────────────────────────────────────────────────────
  Future<void> _update() async {
    if (!_canSave() || _editingModel == null) return;
    await SessionTypeRepo.instance.deleteSessionType(_editingModel!.id);
    await SessionTypeRepo.instance.createSessionType(
      SessionTypeModel(
        id: _editingModel!.id,
        name: _nameController.text.trim(),
        isActive: 1,
      ),
    );
    _clearForm();
    await _load();
    if (!mounted) return;
    _showSnack('تم تحديث نوع الجلسة بنجاح', success: true);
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
          content: const Text('هل تريد حذف نوع الجلسة هذا؟'),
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
      await SessionTypeRepo.instance.deleteSessionType(id);
      await _load();
      if (!mounted) return;
      _showSnack('تم حذف نوع الجلسة', success: false);
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────
  void _clearForm() {
    setState(() {
      _isEditing = false;
      _editingModel = null;
    });
    _nameController.clear();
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
    final accentColor = _isEditing ? _editBlue : _primary;
    final accentLight = _isEditing ? _editBlueLight : _primaryLight;
    final accentBorder = _isEditing ? _editBlueBorder : _primaryBorder;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.role == "ADMIN") ...[
              _buildFormCard(accentColor, accentLight, accentBorder),
              const SizedBox(height: 16),
            ],
            _buildSearchBar(),
            const SizedBox(height: 12),
            _buildListHeader(),
            const SizedBox(height: 12),
            Expanded(child: _buildList(accentColor, accentLight, accentBorder)),
          ],
        ),
      ),
    );
  }

  // ── Form Card ─────────────────────────────────────────────────────────────────
  Widget _buildFormCard(Color accent, Color accentLight, Color accentBorder) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: _isEditing
            ? Border.all(color: _editBlueBorder, width: 1.5)
            : null,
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
          // ── Header ──
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _isEditing
                      ? Icons.edit_rounded
                      : Icons.add_circle_outline_rounded,
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _isEditing ? 'تعديل نوع الجلسة' : 'إضافة نوع جلسة جديد',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _isEditing ? _editBlue : _textDark,
                ),
              ),
              if (_isEditing) ...[
                const Spacer(),
                TextButton.icon(
                  onPressed: _cancelEdit,
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('إلغاء', style: TextStyle(fontSize: 13)),
                  style: TextButton.styleFrom(foregroundColor: _textLight),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          // ── Fields + button ──
          Wrap(
            spacing: 14,
            runSpacing: 14,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // name field
              _formField(
                controller: _nameController,
                label: 'اسم نوع الجلسة',
                icon: Icons.self_improvement_rounded,
                accent: accent,
                width: 280,
                onChanged: (_) => setState(() {}),
              ),
              // save / update button
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _canSave() ? (_isEditing ? _update : _save) : null,
                  icon: Icon(
                    _isEditing ? Icons.check_rounded : Icons.save_rounded,
                    size: 20,
                  ),
                  label: Text(
                    _isEditing ? 'حفظ التعديل' : 'إضافة',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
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

  // ── Search Bar ────────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
      child: SizedBox(
        height: 44,
        child: TextField(
          controller: _searchController,
          textAlign: TextAlign.right,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: 'بحث باسم نوع الجلسة...',
            hintStyle: const TextStyle(color: Color(0xFFA0AEC0), fontSize: 13),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: _textLight,
              size: 18,
            ),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: _textLight,
                    ),
                    onPressed: () {
                      _searchController.clear();
                      _applySearch();
                    },
                  )
                : null,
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
      ),
    );
  }

  // ── List Header ───────────────────────────────────────────────────────────────
  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'أنواع الجلسات',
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

  // ── List ──────────────────────────────────────────────────────────────────────
  Widget _buildList(Color accent, Color accentLight, Color accentBorder) {
    if (_filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.self_improvement_outlined,
              size: 64,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              _searchController.text.isNotEmpty
                  ? 'لا توجد نتائج للبحث'
                  : 'لا توجد أنواع جلسات',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _filtered.length,
      itemBuilder: (context, index) =>
          _buildCard(_filtered[index], accent, accentLight, accentBorder),
    );
  }

  // ── Session Type Card ─────────────────────────────────────────────────────────
  Widget _buildCard(
    SessionTypeModel model,
    Color accent,
    Color accentLight,
    Color accentBorder,
  ) {
    final isCurrentlyEditing = _isEditing && _editingModel?.id == model.id;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: isCurrentlyEditing
            ? Border.all(color: _editBlueBorder, width: 1.5)
            : null,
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
            // avatar
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isCurrentlyEditing
                      ? [_editBlue, const Color(0xFF3182CE)]
                      : [_primary, const Color(0xFF285E61)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  model.name.isNotEmpty ? model.name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // name
            Expanded(
              child: Text(
                model.name,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: isCurrentlyEditing ? _editBlue : _textDark,
                ),
              ),
            ),
            // actions (ADMIN only)
            if (widget.role == "ADMIN")
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'تعديل',
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _editBlueLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: _editBlueBorder),
                      ),
                      child: const Icon(
                        Icons.edit_rounded,
                        color: _editBlue,
                        size: 17,
                      ),
                    ),
                    onPressed: () => _startEdit(model),
                  ),
                  IconButton(
                    tooltip: 'حذف',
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
                        size: 17,
                      ),
                    ),
                    onPressed: () => _delete(model.id),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // ── Shared helpers ────────────────────────────────────────────────────────────
  Widget _formField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color accent,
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
          prefixIcon: Icon(icon, color: accent, size: 18),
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
            borderSide: BorderSide(color: accent, width: 1.8),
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
