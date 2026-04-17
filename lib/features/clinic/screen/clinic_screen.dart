import 'package:clinic_erp_system_v3/features/clinic/model/clinic_model.dart';
import 'package:clinic_erp_system_v3/features/clinic/repo/clinic_repo.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class ClinicPage extends StatefulWidget {
  final String role;
  const ClinicPage({super.key, required this.role});

  @override
  State<ClinicPage> createState() => _ClinicPageState();
}

class _ClinicPageState extends State<ClinicPage> {
  final TextEditingController _clinicController = TextEditingController();
  List<ClinicModel> clinics = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadClinics();
  }

  Future<void> _loadClinics() async {
    setState(() => _isLoading = true);
    final allClinics = await ClinicRepo.instance.getAllClinics();
    setState(() {
      clinics = allClinics;
      _isLoading = false;
    });
  }

  Future<void> _addClinic() async {
    final clinicName = _clinicController.text.trim();
    if (clinicName.isEmpty) return;
    await ClinicRepo.instance.createClinic(
      ClinicModel(id: const Uuid().v4(), name: clinicName, isActive: 1),
    );
    _clinicController.clear();
    await _loadClinics();
  }

  Future<void> _deleteClinic(String id, String name) async {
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
          content: Text('هل تريد حذف عيادة "$name"؟'),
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
      await ClinicRepo.instance.deleteClinic(id);
      await _loadClinics();
    }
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
            if (widget.role == "ADMIN") ...[
              _buildAddSection(),
              const SizedBox(height: 28),
            ],
            _buildListHeader(),
            const SizedBox(height: 12),
            Expanded(child: _buildClinicList()),
          ],
        ),
      ),
    );
  }

  Widget _buildAddSection() {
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
                  color: const Color(0xFFEBF8FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.add_business_rounded,
                  color: Color(0xFF2B6CB0),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'إضافة عيادة جديدة',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A202C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _clinicController,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'أدخل اسم العيادة',
                    hintStyle: const TextStyle(color: Color(0xFFA0AEC0)),
                    prefixIcon: const Icon(
                      Icons.local_hospital_outlined,
                      color: Color(0xFF2B6CB0),
                      size: 20,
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
                      borderSide: const BorderSide(
                        color: Color(0xFF2B6CB0),
                        width: 1.8,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                  onSubmitted: (_) => _addClinic(),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _addClinic,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text(
                    'إضافة',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A3A6B),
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

  Widget _buildListHeader() {
    return Row(
      children: [
        const Text(
          'قائمة العيادات',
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
            color: const Color(0xFFEBF8FF),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${clinics.length}',
            style: const TextStyle(
              color: Color(0xFF2B6CB0),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        const Spacer(),
        IconButton(
          onPressed: _loadClinics,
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

  Widget _buildClinicList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF2B6CB0)),
      );
    }
    if (clinics.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.local_hospital_outlined,
              size: 64,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'لا توجد عيادات مضافة',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      itemCount: clinics.length,
      itemBuilder: (context, index) {
        final clinic = clinics[index];
        return _buildClinicCard(clinic, index);
      },
    );
  }

  Widget _buildClinicCard(ClinicModel clinic, int index) {
    final colors = [
      const Color(0xFF2B6CB0),
      const Color(0xFF2C7A7B),
      const Color(0xFF6B46C1),
      const Color(0xFFB7791F),
      const Color(0xFF276749),
    ];
    final color = colors[index % colors.length];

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
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Icon(Icons.local_hospital_rounded, color: color, size: 22),
        ),
        title: Text(
          clinic.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: Color(0xFF1A202C),
          ),
        ),
        subtitle: Text(
          'عيادة رقم : ${clinic.id}',
          style: const TextStyle(color: Color(0xFF718096), fontSize: 12),
        ),
        trailing: widget.role != 'ADMIN'
            ? null
            : IconButton(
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
                onPressed: () => _deleteClinic(clinic.id, clinic.name),
              ),
      ),
    );
  }

  @override
  void dispose() {
    _clinicController.dispose();
    super.dispose();
  }
}
