import 'package:clinic_erp_system_v3/features/medical%20examinations/model/medical_examination_model.dart';
import 'package:clinic_erp_system_v3/features/medical%20examinations/repo/medical_examination_repo.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class MedicalExaminationPage extends StatefulWidget {
  final String role;
  const MedicalExaminationPage({super.key, required this.role});

  @override
  State<MedicalExaminationPage> createState() => _MedicalExaminationPageState();
}

class _MedicalExaminationPageState extends State<MedicalExaminationPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _examinationPercentController =
      TextEditingController();
  final TextEditingController _clinicPercentController =
      TextEditingController();

  List<MedicalExaminationModel> examinations = [];
  bool _isLoading = false;
  MedicalExaminationModel? _editingExamination;

  // ── Colour palette (mirrors LabPage) ─────────────────────────────────────────
  static const Color _primary = Color(0xFF6B46C1); // purple accent
  static const Color _primaryLight = Color(0xFFFAF5FF);
  static const Color _primaryBorder = Color(0xFFD6BCFA);
  static const Color _green = Color(0xFF276749);
  static const Color _blue = Color(0xFF2B6CB0);
  static const Color _blueLight = Color(0xFFEBF8FF);
  static const Color _blueBorder = Color(0xFF90CDF4);
  static const Color _red = Color(0xFFE53E3E);
  static const Color _textDark = Color(0xFF1A202C);
  static const Color _textLight = Color(0xFF718096);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _bg = Color(0xFFF7FAFC);

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    _editingExamination = null;
    _nameController.clear();
    _priceController.clear();
    _examinationPercentController.clear();
    _clinicPercentController.clear();
    setState(() => _isLoading = true);
    await _loadExaminations();
    setState(() => _isLoading = false);
  }

  Future<void> _loadExaminations() async {
    final list = await MedicalExaminationRepo.instance.getAllExaminations();
    setState(() => examinations = list);
  }

  void _editExamination(MedicalExaminationModel exam) {
    setState(() {
      _editingExamination = exam;
      _nameController.text = exam.name;
      _priceController.text = exam.price.toString();
      _examinationPercentController.text = exam.medicalExaminationPercent
          .toString();
      _clinicPercentController.text = exam.clinicPercent.toString();
    });
  }

  void _cancelEdit() {
    setState(() => _editingExamination = null);
    _nameController.clear();
    _priceController.clear();
    _examinationPercentController.clear();
    _clinicPercentController.clear();
  }

  Future<void> _addOrUpdateExamination() async {
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0;
    final examPct = double.tryParse(_examinationPercentController.text) ?? 0;
    final clinicPct = double.tryParse(_clinicPercentController.text) ?? 0;

    if (name.isEmpty || price <= 0) {
      _showSnack('يرجى ملء جميع الحقول المطلوبة', isError: true);
      return;
    }
    if (examPct + clinicPct != 100) {
      _showSnack('نسبة الفحص + نسبة العيادة يجب أن تساوي 100', isError: true);
      return;
    }

    if (_editingExamination != null) {
      await MedicalExaminationRepo.instance.updateExamination(
        MedicalExaminationModel(
          id: _editingExamination!.id,
          name: name,
          price: price,
          medicalExaminationPercent: examPct,
          clinicPercent: clinicPct,
          isActive: 1,
        ),
      );
      _showSnack('تم تعديل بيانات الفحص بنجاح');
    } else {
      await MedicalExaminationRepo.instance.createExamination(
        MedicalExaminationModel(
          id: const Uuid().v4(),
          name: name,
          price: price,
          medicalExaminationPercent: examPct,
          clinicPercent: clinicPct,
          isActive: 1,
        ),
      );
      _showSnack('تم إضافة الفحص بنجاح');
    }

    _cancelEdit();
    await _loadExaminations();
  }

  Future<void> _deleteExamination(String id, String name) async {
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
          content: Text('هل تريد حذف الفحص "$name"؟'),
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
      await MedicalExaminationRepo.instance.deleteExamination(id);
      await _loadExaminations();
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.right),
        backgroundColor: isError ? _red : _green,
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
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.role == 'ADMIN') ...[
              _buildFormCard(),
              const SizedBox(height: 24),
            ],
            _buildListHeader(),
            const SizedBox(height: 12),
            Expanded(child: _buildExaminationList()),
          ],
        ),
      ),
    );
  }

  // ── Form Card ────────────────────────────────────────────────────────────────
  Widget _buildFormCard() {
    final isEditing = _editingExamination != null;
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
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isEditing ? _blueLight : _primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isEditing
                      ? Icons.edit_rounded
                      : Icons.medical_services_rounded,
                  color: isEditing ? _blue : _primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                isEditing ? 'تعديل بيانات الفحص' : 'إضافة فحص طبي جديد',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const Spacer(),
              if (isEditing)
                TextButton.icon(
                  onPressed: _cancelEdit,
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('إلغاء'),
                  style: TextButton.styleFrom(foregroundColor: _textLight),
                ),
            ],
          ),
          const SizedBox(height: 20),
          // Fields + button
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              _formField(
                controller: _nameController,
                label: 'اسم الفحص',
                icon: Icons.medical_services_outlined,
                width: 240,
              ),
              _formField(
                controller: _priceController,
                label: 'سعر الفحص',
                icon: Icons.attach_money_rounded,
                width: 180,
                isNumber: true,
              ),
              _formField(
                controller: _examinationPercentController,
                label: 'نسبة الفحص %',
                icon: Icons.percent_rounded,
                width: 160,
                isNumber: true,
              ),
              _formField(
                controller: _clinicPercentController,
                label: 'نسبة العيادة %',
                icon: Icons.percent_rounded,
                width: 160,
                isNumber: true,
              ),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _addOrUpdateExamination,
                  icon: Icon(
                    isEditing ? Icons.save_rounded : Icons.add_rounded,
                    size: 20,
                  ),
                  label: Text(
                    isEditing ? 'حفظ التعديلات' : 'إضافة الفحص',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEditing ? _blue : _primary,
                    foregroundColor: Colors.white,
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
    bool isNumber = false,
  }) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.right,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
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

  // ── List Header ──────────────────────────────────────────────────────────────
  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'قائمة الفحوصات الطبية',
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
            '${examinations.length}',
            style: const TextStyle(
              color: _primary,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        const Spacer(),
        IconButton(
          onPressed: _loadAll,
          icon: const Icon(Icons.refresh_rounded, color: _textLight, size: 20),
          tooltip: 'تحديث',
        ),
      ],
    );
  }

  // ── List ─────────────────────────────────────────────────────────────────────
  Widget _buildExaminationList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _primary));
    }
    if (examinations.isEmpty) {
      return Center(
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
              'لا يوجد فحوصات مضافة',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      itemCount: examinations.length,
      itemBuilder: (context, index) =>
          _buildExaminationCard(examinations[index]),
    );
  }

  Widget _buildExaminationCard(MedicalExaminationModel exam) {
    final isBeingEdited = _editingExamination?.id == exam.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: isBeingEdited ? Border.all(color: _primary, width: 1.5) : null,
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
            // Avatar
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6B46C1), Color(0xFF805AD5)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  exam.name.isNotEmpty ? exam.name[0] : 'ف',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exam.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _tag(
                        Icons.attach_money_rounded,
                        '${exam.price} ج.م',
                        _green,
                      ),
                      if (widget.role == 'ADMIN') ...[
                        _tag(
                          Icons.medical_services_rounded,
                          'فحص: ${exam.medicalExaminationPercent} %',
                          _primary,
                        ),
                        _tag(
                          Icons.local_hospital_rounded,
                          'عيادة: ${exam.clinicPercent} %',
                          _blue,
                        ),
                      ],
                      if (exam.isActive == 1)
                        _tag(
                          Icons.check_circle_rounded,
                          'نشط',
                          const Color(0xFF276749),
                        )
                      else
                        _tag(Icons.cancel_rounded, 'غير نشط', _red),
                    ],
                  ),
                ],
              ),
            ),
            // Actions (ADMIN only)
            if (widget.role == 'ADMIN') ...[
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _blueLight,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _blueBorder),
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    color: _blue,
                    size: 18,
                  ),
                ),
                onPressed: () => _editExamination(exam),
              ),
              IconButton(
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
                onPressed: () => _deleteExamination(exam.id, exam.name),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tag(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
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

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _examinationPercentController.dispose();
    _clinicPercentController.dispose();
    super.dispose();
  }
}
