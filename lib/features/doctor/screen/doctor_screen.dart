import 'package:clinic_erp_system_v3/features/clinic/model/clinic_model.dart';
import 'package:clinic_erp_system_v3/features/clinic/repo/clinic_repo.dart';
import 'package:clinic_erp_system_v3/features/doctor/model/doctor_model.dart';
import 'package:clinic_erp_system_v3/features/doctor/repo/doctor_repo.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class DoctorPage extends StatefulWidget {
  final String role;
  const DoctorPage({super.key, required this.role});

  @override
  State<DoctorPage> createState() => _DoctorPageState();
}

class _DoctorPageState extends State<DoctorPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _clinicPercentController =
      TextEditingController();
  final TextEditingController _doctorPercentController =
      TextEditingController();

  List<ClinicModel> clinics = [];
  ClinicModel? selectedClinic;
  List<DoctorModel> doctors = [];
  bool _isLoading = false;
  DoctorModel? _editingDoctor;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    selectedClinic = null;
    _editingDoctor = null;
    _nameController.clear();
    _clinicPercentController.clear();
    _doctorPercentController.clear();
    _priceController.clear();
    setState(() => _isLoading = true);
    await Future.wait([_loadClinics(), _loadDoctors()]);
    setState(() => _isLoading = false);
  }

  Future<void> _loadClinics() async {
    final list = await ClinicRepo.instance.getAllClinics();
    setState(() => clinics = list);
  }

  Future<void> _loadDoctors() async {
    final list = await DoctorRepo.instance.getAllDoctors();
    setState(() => doctors = list);
  }

  void _editDoctor(DoctorModel doctor) {
    setState(() {
      _editingDoctor = doctor;
      _nameController.text = doctor.name;
      _priceController.text = doctor.price.toString();
      _clinicPercentController.text = doctor.clinicPercent.toString();
      _doctorPercentController.text = doctor.doctorPercent.toString();
      selectedClinic = clinics.firstWhere(
        (c) => c.id == doctor.clinicId,
        orElse: () => clinics.first,
      );
    });
  }

  void _cancelEdit() {
    setState(() {
      _editingDoctor = null;
      selectedClinic = null;
    });
    _nameController.clear();
    _priceController.clear();
    _clinicPercentController.clear();
    _doctorPercentController.clear();
  }

  Future<void> _addOrUpdateDoctor() async {
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0;
    final clinicPct = double.tryParse(_clinicPercentController.text) ?? 0;
    final doctorPct = double.tryParse(_doctorPercentController.text) ?? 0;

    if (name.isEmpty || selectedClinic == null || price <= 0) {
      _showSnack('يرجى ملء جميع الحقول المطلوبة', isError: true);
      return;
    }
    if (clinicPct + doctorPct != 100) {
      _showSnack('نسبة العيادة + نسبة الطبيب يجب أن تساوي 100', isError: true);
      return;
    }

    if (_editingDoctor != null) {
      await DoctorRepo.instance.updateDoctor(
        DoctorModel(
          id: _editingDoctor!.id,
          name: name,
          clinicId: selectedClinic!.id,
          price: price,
          clinicPercent: clinicPct,
          doctorPercent: doctorPct,
          isActive: 1,
        ),
      );
      _showSnack('تم تعديل بيانات الطبيب بنجاح');
    } else {
      await DoctorRepo.instance.createDoctor(
        DoctorModel(
          id: const Uuid().v4(),
          name: name,
          clinicId: selectedClinic!.id,
          price: price,
          clinicPercent: clinicPct,
          doctorPercent: doctorPct,
          isActive: 1,
        ),
      );
      _showSnack('تم إضافة الطبيب بنجاح');
    }

    _cancelEdit();
    await _loadDoctors();
  }

  Future<void> _deleteDoctor(String id, String name) async {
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
          content: Text('هل تريد حذف الدكتور "$name"؟'),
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
      await DoctorRepo.instance.deleteDoctor(id);
      await _loadDoctors();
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
            Expanded(child: _buildDoctorList()),
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    final isEditing = _editingDoctor != null;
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
                      : const Color(0xFFF0FFF4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isEditing ? Icons.edit_rounded : Icons.person_add_rounded,
                  color: isEditing
                      ? const Color(0xFF2B6CB0)
                      : const Color(0xFF276749),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                isEditing ? 'تعديل بيانات الطبيب' : 'إضافة طبيب جديد',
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
                label: 'اسم الطبيب',
                icon: Icons.person_outline,
                width: 240,
              ),
              _formField(
                controller: _priceController,
                label: 'سعر الخدمة',
                icon: Icons.attach_money_rounded,
                width: 180,
                isNumber: true,
              ),
              _dropdownField(),
              _formField(
                controller: _clinicPercentController,
                label: 'نسبة العيادة %',
                icon: Icons.percent_rounded,
                width: 160,
                isNumber: true,
              ),
              _formField(
                controller: _doctorPercentController,
                label: 'نسبة الطبيب %',
                icon: Icons.percent_rounded,
                width: 160,
                isNumber: true,
              ),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _addOrUpdateDoctor,
                  icon: Icon(
                    isEditing ? Icons.save_rounded : Icons.add_rounded,
                    size: 20,
                  ),
                  label: Text(
                    isEditing ? 'حفظ التعديلات' : 'إضافة الطبيب',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEditing
                        ? const Color(0xFF2B6CB0)
                        : const Color(0xFF276749),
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
          prefixIcon: Icon(icon, color: const Color(0xFF2B6CB0), size: 18),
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
            borderSide: const BorderSide(color: Color(0xFF2B6CB0), width: 1.8),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _dropdownField() {
    return SizedBox(
      width: 240,
      child: DropdownButtonFormField<ClinicModel>(
        value: selectedClinic,
        items: clinics
            .map(
              (c) => DropdownMenuItem<ClinicModel>(
                value: c,
                child: Text(c.name, style: const TextStyle(fontSize: 14)),
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => selectedClinic = v),
        decoration: InputDecoration(
          labelText: 'اختر العيادة',
          labelStyle: const TextStyle(color: Color(0xFF718096), fontSize: 13),
          prefixIcon: const Icon(
            Icons.local_hospital_outlined,
            color: Color(0xFF2B6CB0),
            size: 18,
          ),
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
            borderSide: const BorderSide(color: Color(0xFF2B6CB0), width: 1.8),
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
          'قائمة الأطباء',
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
            color: const Color(0xFFF0FFF4),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${doctors.length}',
            style: const TextStyle(
              color: Color(0xFF276749),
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

  Widget _buildDoctorList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF2B6CB0)),
      );
    }
    if (doctors.isEmpty) {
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
              'لا يوجد أطباء مضافون',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      itemCount: doctors.length,
      itemBuilder: (context, index) {
        final doctor = doctors[index];
        final clinic = clinics.firstWhere(
          (c) => c.id == doctor.clinicId,
          orElse: () => ClinicModel(id: '', name: 'غير معروف', isActive: 0),
        );
        return _buildDoctorCard(doctor, clinic, index);
      },
    );
  }

  Widget _buildDoctorCard(DoctorModel doctor, ClinicModel clinic, int index) {
    final isBeingEdited = _editingDoctor?.id == doctor.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: isBeingEdited
            ? Border.all(color: const Color(0xFF2B6CB0), width: 1.5)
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
                gradient: LinearGradient(
                  colors: isBeingEdited
                      ? [const Color(0xFF2B6CB0), const Color(0xFF3182CE)]
                      : [const Color(0xFF2B6CB0), const Color(0xFF3182CE)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  doctor.name.isNotEmpty ? doctor.name[0] : 'د',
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
                    'د. ${doctor.name}',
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
                        Icons.local_hospital_rounded,
                        clinic.name,
                        const Color(0xFF2B6CB0),
                      ),
                      _tag(
                        Icons.attach_money_rounded,
                        '${doctor.price} ج.م',
                        const Color(0xFF276749),
                      ),
                      if (widget.role == 'ADMIN') ...[
                        _tag(
                          Icons.business_rounded,
                          'عيادة: ${doctor.clinicPercent} %',
                          const Color(0xFFB7791F),
                        ),
                        _tag(
                          Icons.person_rounded,
                          'طبيب: ${doctor.doctorPercent} %',
                          const Color(0xFF6B46C1),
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
                onPressed: () => _editDoctor(doctor),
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
                onPressed: () => _deleteDoctor(doctor.id, doctor.name),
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
    _clinicPercentController.dispose();
    _doctorPercentController.dispose();
    selectedClinic = null;
    super.dispose();
  }
}
