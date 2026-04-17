import 'package:clinic_erp_system_v3/features/nurse/model/nurse_model.dart';
import 'package:clinic_erp_system_v3/features/nurse/repo/nurse_repo.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class NursePage extends StatefulWidget {
  final String role;
  const NursePage({super.key, required this.role});

  @override
  State<NursePage> createState() => _NursePageState();
}

class _NursePageState extends State<NursePage> {
  final TextEditingController _nameController = TextEditingController();
  List<NurseModel> nurses = [];
  bool _isLoading = false;
  NurseModel? _editingNurse;

  @override
  void initState() {
    super.initState();
    _loadNurses();
  }

  Future<void> _loadNurses() async {
    setState(() => _isLoading = true);
    final nursesList = await NurseRepo.instance.getAllNurses();
    setState(() {
      nurses = nursesList;
      _isLoading = false;
    });
  }

  void _editNurse(NurseModel nurse) {
    setState(() {
      _editingNurse = nurse;
      _nameController.text = nurse.name;
    });
  }

  void _cancelEdit() {
    setState(() => _editingNurse = null);
    _nameController.clear();
  }

  Future<void> _addOrUpdateNurse() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    if (_editingNurse != null) {
      await NurseRepo.instance.updateNurse(
        NurseModel(id: _editingNurse!.id, name: name, isActive: 1),
      );
      _showSnack('تم تعديل بيانات الممرضة بنجاح');
    } else {
      await NurseRepo.instance.createNurse(
        NurseModel(id: const Uuid().v4(), name: name, isActive: 1),
      );
      _showSnack('تم إضافة الممرضة بنجاح');
    }

    _cancelEdit();
    await _loadNurses();
  }

  Future<void> _deleteNurse(String id, String name) async {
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
          content: Text('هل تريد حذف الممرضة "$name"؟'),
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
      await NurseRepo.instance.deleteNurse(id);
      await _loadNurses();
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.right),
        backgroundColor: isError
            ? const Color(0xFFE53E3E)
            : const Color(0xFFB83280),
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
            if (widget.role == "ADMIN") ...[
              _buildAddSection(),
              const SizedBox(height: 24),
            ],
            _buildListHeader(),
            const SizedBox(height: 12),
            Expanded(child: _buildNurseList()),
          ],
        ),
      ),
    );
  }

  Widget _buildAddSection() {
    final isEditing = _editingNurse != null;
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
                      : const Color(0xFFFFF5F7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isEditing ? Icons.edit_rounded : Icons.person_add_rounded,
                  color: isEditing
                      ? const Color(0xFF2B6CB0)
                      : const Color(0xFFB83280),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                isEditing ? 'تعديل بيانات الممرضة' : 'إضافة ممرضة جديدة',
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
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameController,
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontSize: 14),
                  onSubmitted: (_) => _addOrUpdateNurse(),
                  decoration: InputDecoration(
                    hintText: isEditing
                        ? 'عدّل اسم الممرضة'
                        : 'أدخل اسم الممرضة',
                    hintStyle: const TextStyle(color: Color(0xFFA0AEC0)),
                    prefixIcon: Icon(
                      Icons.person_outline_rounded,
                      color: isEditing
                          ? const Color(0xFF2B6CB0)
                          : const Color(0xFFB83280),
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
                      borderSide: BorderSide(
                        color: isEditing
                            ? const Color(0xFF2B6CB0)
                            : const Color(0xFFB83280),
                        width: 1.8,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _addOrUpdateNurse,
                  icon: Icon(
                    isEditing ? Icons.save_rounded : Icons.add_rounded,
                    size: 20,
                  ),
                  label: Text(
                    isEditing ? 'حفظ' : 'إضافة',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEditing
                        ? const Color(0xFF2B6CB0)
                        : const Color(0xFFB83280),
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
          'قائمة الممرضات',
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
            color: const Color(0xFFFFF5F7),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${nurses.length}',
            style: const TextStyle(
              color: Color(0xFFB83280),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        const Spacer(),
        AnimatedRotation(
          turns: _isLoading ? 1 : 0,
          duration: const Duration(milliseconds: 600),
          child: IconButton(
            onPressed: _isLoading ? null : _loadNurses,
            tooltip: 'تحديث',
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _isLoading
                    ? const Color(0xFFFFF5F7)
                    : const Color(0xFFF7FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Icon(
                Icons.refresh_rounded,
                color: _isLoading
                    ? const Color(0xFFB83280)
                    : const Color(0xFF718096),
                size: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNurseList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFB83280)),
      );
    }
    if (nurses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off_outlined, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'لا توجد ممرضات مضافات',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: nurses.length,
      itemBuilder: (context, index) {
        final nurse = nurses[index];
        final isBeingEdited = _editingNurse?.id == nurse.id;
        final colors = [
          const Color(0xFFB83280),
          const Color(0xFF6B46C1),
          const Color(0xFF2B6CB0),
          const Color(0xFF276749),
          const Color(0xFFB7791F),
        ];
        final color = colors[index % colors.length];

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
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 6,
            ),
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.2)),
              ),
              child: Center(
                child: Text(
                  nurse.name.isNotEmpty ? nurse.name[0] : 'م',
                  style: TextStyle(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            title: Text(
              nurse.name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Color(0xFF1A202C),
              ),
            ),
            subtitle: Text(
              'ممرضة رقم: ${nurse.id}',
              style: const TextStyle(color: Color(0xFF718096), fontSize: 12),
            ),
            trailing: widget.role != "ADMIN"
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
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
                        onPressed: () => _editNurse(nurse),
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
                        onPressed: () => _deleteNurse(nurse.id, nurse.name),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}
