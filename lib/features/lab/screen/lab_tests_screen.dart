import 'package:clinic_erp_system_v3/features/lab/model/lab_model.dart';
import 'package:clinic_erp_system_v3/features/lab/repo/lab_repo.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class LabPage extends StatefulWidget {
  final String role;
  const LabPage({super.key, required this.role});

  @override
  State<LabPage> createState() => _LabPageState();
}

class _LabPageState extends State<LabPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _labPercentController = TextEditingController();
  final TextEditingController _clinicPercentController =
      TextEditingController();

  List<LabModel> labs = [];
  bool _isLoading = false;
  LabModel? _editingLab;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    _editingLab = null;
    _nameController.clear();
    _priceController.clear();
    _labPercentController.clear();
    _clinicPercentController.clear();
    setState(() => _isLoading = true);
    await _loadLabs();
    setState(() => _isLoading = false);
  }

  Future<void> _loadLabs() async {
    final list = await LabRepo.instance.getAllLab();
    setState(() => labs = list);
  }

  void _editLab(LabModel lab) {
    setState(() {
      _editingLab = lab;
      _nameController.text = lab.name;
      _priceController.text = lab.price.toString();
      _labPercentController.text = lab.labPercent.toString();
      _clinicPercentController.text = lab.clinicPercent.toString();
    });
  }

  void _cancelEdit() {
    setState(() => _editingLab = null);
    _nameController.clear();
    _priceController.clear();
    _labPercentController.clear();
    _clinicPercentController.clear();
  }

  Future<void> _addOrUpdateLab() async {
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0;
    final labPct = double.tryParse(_labPercentController.text) ?? 0;
    final clinicPct = double.tryParse(_clinicPercentController.text) ?? 0;

    if (name.isEmpty || price <= 0) {
      _showSnack('يرجى ملء جميع الحقول المطلوبة', isError: true);
      return;
    }
    if (labPct + clinicPct != 100) {
      _showSnack('نسبة المختبر + نسبة العيادة يجب أن تساوي 100', isError: true);
      return;
    }

    if (_editingLab != null) {
      await LabRepo.instance.updateLabtests(
        LabModel(
          id: _editingLab!.id,
          name: name,
          price: price,
          labPercent: labPct,
          clinicPercent: clinicPct,
          isActice: 1,
        ),
      );
      _showSnack('تم تعديل بيانات التحليل بنجاح');
    } else {
      await LabRepo.instance.createLabtests(
        LabModel(
          id: const Uuid().v4(),
          name: name,
          price: price,
          labPercent: labPct,
          clinicPercent: clinicPct,
          isActice: 1,
        ),
      );
      _showSnack('تم إضافة التحليل بنجاح');
    }

    _cancelEdit();
    await _loadLabs();
  }

  Future<void> _deleteLab(String id, String name) async {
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
          content: Text('هل تريد حذف التحليل "$name"؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'إلغاء',
                style: TextStyle(color: Color(0xFF718096)),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53E3E),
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
      await LabRepo.instance.deleteLabtests(id);
      await _loadLabs();
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.right),
        backgroundColor: isError
            ? const Color(0xFFE53E3E)
            : const Color(0xFF276749),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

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
            Expanded(child: _buildLabList()),
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    final isEditing = _editingLab != null;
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
                  color: isEditing
                      ? const Color(0xFFEBF8FF)
                      : const Color(0xFFFFF5F5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isEditing ? Icons.edit_rounded : Icons.biotech_rounded,
                  color: isEditing
                      ? const Color(0xFF2B6CB0)
                      : const Color(0xFFC05621),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                isEditing ? 'تعديل بيانات التحليل' : 'إضافة تحليل جديد',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A202C),
                ),
              ),
              const Spacer(),
              if (isEditing)
                TextButton.icon(
                  onPressed: _cancelEdit,
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('إلغاء'),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF718096),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              _formField(
                controller: _nameController,
                label: 'اسم التحليل',
                icon: Icons.science_outlined,
                width: 240,
              ),
              _formField(
                controller: _priceController,
                label: 'سعر التحليل',
                icon: Icons.attach_money_rounded,
                width: 180,
                isNumber: true,
              ),
              _formField(
                controller: _labPercentController,
                label: 'نسبة المختبر %',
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
                  onPressed: _addOrUpdateLab,
                  icon: Icon(
                    isEditing ? Icons.save_rounded : Icons.add_rounded,
                    size: 20,
                  ),
                  label: Text(
                    isEditing ? 'حفظ التعديلات' : 'إضافة التحليل',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEditing
                        ? const Color(0xFF2B6CB0)
                        : const Color(0xFFC05621),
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
          labelStyle: const TextStyle(color: Color(0xFF718096), fontSize: 13),
          prefixIcon: Icon(icon, color: const Color(0xFFC05621), size: 18),
          filled: true,
          fillColor: const Color(0xFFF7FAFC),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFC05621), width: 1.8),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'قائمة التحاليل',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A202C),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF5F5),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${labs.length}',
            style: const TextStyle(
              color: Color(0xFFC05621),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        const Spacer(),
        IconButton(
          onPressed: _loadAll,
          icon: const Icon(
            Icons.refresh_rounded,
            color: Color(0xFF718096),
            size: 20,
          ),
          tooltip: 'تحديث',
        ),
      ],
    );
  }

  Widget _buildLabList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFC05621)),
      );
    }
    if (labs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.biotech_outlined, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'لا يوجد تحاليل مضافة',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      itemCount: labs.length,
      itemBuilder: (context, index) {
        final lab = labs[index];
        return _buildLabCard(lab, index);
      },
    );
  }

  Widget _buildLabCard(LabModel lab, int index) {
    final isBeingEdited = _editingLab?.id == lab.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: isBeingEdited
            ? Border.all(color: const Color(0xFFC05621), width: 1.5)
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
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFC05621), Color(0xFFDD6B20)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  lab.name.isNotEmpty ? lab.name[0] : 'ت',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lab.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Color(0xFF1A202C),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _tag(
                        Icons.attach_money_rounded,
                        '${lab.price} ج.م',
                        const Color(0xFF276749),
                      ),
                      if (widget.role == 'ADMIN') ...[
                        _tag(
                          Icons.biotech_rounded,
                          'مختبر: ${lab.labPercent} %',
                          const Color(0xFFC05621),
                        ),
                        _tag(
                          Icons.local_hospital_rounded,
                          'عيادة: ${lab.clinicPercent} %',
                          const Color(0xFF2B6CB0),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (widget.role == 'ADMIN') ...[
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEBF8FF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF90CDF4)),
                  ),
                  child: const Icon(
                    Icons.edit_outlined,
                    color: Color(0xFF2B6CB0),
                    size: 18,
                  ),
                ),
                onPressed: () => _editLab(lab),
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
                    color: Color(0xFFE53E3E),
                    size: 18,
                  ),
                ),
                onPressed: () => _deleteLab(lab.id, lab.name),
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
    _labPercentController.dispose();
    _clinicPercentController.dispose();
    super.dispose();
  }
}
