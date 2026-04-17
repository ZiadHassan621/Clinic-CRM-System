import 'package:clinic_erp_system_v3/features/service/model/service_model.dart';
import 'package:clinic_erp_system_v3/features/service/repo/service_repo.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class ServicePage extends StatefulWidget {
  final String role;
  const ServicePage({super.key, required this.role});

  @override
  State<ServicePage> createState() => _ServicePageState();
}

class _ServicePageState extends State<ServicePage> {
  final serviceNameCtrl = TextEditingController();
  final servicePriceCtrl = TextEditingController();
  final clinicPercentCtrl = TextEditingController();
  final servicePercentCtrl = TextEditingController();

  bool _allowDownPayment = false; // new field

  List<ServiceModel> services = [];
  bool _isLoading = false;
  ServiceModel? _editingService;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices() async {
    setState(() => _isLoading = true);
    final list = await ServiceRepo.instance.getAllService();
    setState(() {
      services = list;
      _isLoading = false;
    });
  }

  void _editService(ServiceModel service) {
    setState(() {
      _editingService = service;
      serviceNameCtrl.text = service.name;
      servicePriceCtrl.text = service.price.toString();
      clinicPercentCtrl.text = service.clinicPercent.toString();
      servicePercentCtrl.text = service.servicePercent.toString();
      _allowDownPayment = service.allowDownPayment == true; // populate toggle
    });
  }

  void _cancelEdit() {
    setState(() {
      _editingService = null;
      _allowDownPayment = false;
    });
    serviceNameCtrl.clear();
    servicePriceCtrl.clear();
    clinicPercentCtrl.clear();
    servicePercentCtrl.clear();
  }

  Future<void> _addOrUpdateService() async {
    final name = serviceNameCtrl.text.trim();
    final price = double.tryParse(servicePriceCtrl.text) ?? 0;
    final clinicPct = double.tryParse(clinicPercentCtrl.text) ?? 0;
    final servicePct = double.tryParse(servicePercentCtrl.text) ?? 0;

    if (name.isEmpty) {
      _showSnack('يرجى إدخال اسم الخدمة', isError: true);
      return;
    }
    if (clinicPct + servicePct != 100) {
      _showSnack('نسبة العيادة + نسبة الخدمة يجب أن تساوي 100 ', isError: true);
      return;
    }

    if (_editingService != null) {
      await ServiceRepo.instance.updateService(
        ServiceModel(
          id: _editingService!.id,
          name: name,
          price: price,
          clinicPercent: clinicPct,
          servicePercent: servicePct,
          allowDownPayment: _allowDownPayment ? 1 : 0, // updated
          isActive: 1,
        ),
      );
      _showSnack('تم تعديل الخدمة بنجاح');
    } else {
      await ServiceRepo.instance.createService(
        ServiceModel(
          id: const Uuid().v4(),
          name: name,
          price: price,
          clinicPercent: clinicPct,
          servicePercent: servicePct,
          allowDownPayment: _allowDownPayment ? 1 : 0, // updated
          isActive: 1,
        ),
      );
      _showSnack('تم إضافة الخدمة بنجاح');
    }

    _cancelEdit();
    await _loadServices();
  }

  Future<void> _deleteService(String id, String name) async {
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
          content: Text('هل تريد حذف خدمة "$name"؟'),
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
      await ServiceRepo.instance.deleteService(id);
      await _loadServices();
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.right),
        backgroundColor: isError
            ? const Color(0xFFE53E3E)
            : const Color(0xFF2C7A7B),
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
            Expanded(child: _buildServiceList()),
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    final isEditing = _editingService != null;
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
                      : const Color(0xFFE6FFFA),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isEditing
                      ? Icons.edit_rounded
                      : Icons.medical_information_rounded,
                  color: isEditing
                      ? const Color(0xFF2B6CB0)
                      : const Color(0xFF2C7A7B),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                isEditing ? 'تعديل بيانات الخدمة' : 'إضافة خدمة جديدة',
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
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _formField(
                controller: serviceNameCtrl,
                label: 'اسم الخدمة',
                icon: Icons.miscellaneous_services_rounded,
                width: 260,
                isEditing: isEditing,
              ),
              _formField(
                controller: servicePriceCtrl,
                label: 'سعر الخدمة',
                icon: Icons.attach_money_rounded,
                width: 180,
                isNumber: true,
                suffix: 'ج.م',
                isEditing: isEditing,
              ),
              _formField(
                controller: clinicPercentCtrl,
                label: 'نسبة العيادة %',
                icon: Icons.local_hospital_rounded,
                width: 165,
                isNumber: true,
                suffix: '%',
                isEditing: isEditing,
              ),
              _formField(
                controller: servicePercentCtrl,
                label: 'نسبة الخدمة %',
                icon: Icons.percent_rounded,
                width: 165,
                isNumber: true,
                suffix: '%',
                isEditing: isEditing,
              ),
              // ── Allow Down Payment toggle ──────────────────────────────
              _buildDownPaymentToggle(isEditing),
              // ── Submit button ──────────────────────────────────────────
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _addOrUpdateService,
                  icon: Icon(
                    isEditing ? Icons.save_rounded : Icons.add_rounded,
                    size: 20,
                  ),
                  label: Text(
                    isEditing ? 'حفظ التعديلات' : 'إضافة الخدمة',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEditing
                        ? const Color(0xFF2B6CB0)
                        : const Color(0xFF2C7A7B),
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

  /// Toggle widget for allowDownPayment
  Widget _buildDownPaymentToggle(bool isEditing) {
    final activeColor = isEditing
        ? const Color(0xFF2B6CB0)
        : const Color(0xFF2C7A7B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.payment_rounded, color: activeColor, size: 18),
          const SizedBox(width: 8),
          const Text(
            'السماح بالدفعة المقدمة',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF4A5568),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: _allowDownPayment,
            onChanged: (val) => setState(() => _allowDownPayment = val),
            activeColor: activeColor,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
    String? suffix,
    bool isEditing = false,
  }) {
    final activeColor = isEditing
        ? const Color(0xFF2B6CB0)
        : const Color(0xFF2C7A7B);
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
          prefixIcon: Icon(icon, color: activeColor, size: 18),
          suffixText: suffix,
          suffixStyle: const TextStyle(
            color: Color(0xFF718096),
            fontWeight: FontWeight.bold,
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
            borderSide: BorderSide(color: activeColor, width: 1.8),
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
          'قائمة الخدمات',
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
            color: const Color(0xFFE6FFFA),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${services.length}',
            style: const TextStyle(
              color: Color(0xFF2C7A7B),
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
            onPressed: _isLoading ? null : _loadServices,
            tooltip: 'تحديث',
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _isLoading
                    ? const Color(0xFFE6FFFA)
                    : const Color(0xFFF7FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Icon(
                Icons.refresh_rounded,
                color: _isLoading
                    ? const Color(0xFF2C7A7B)
                    : const Color(0xFF718096),
                size: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildServiceList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF2C7A7B)),
      );
    }
    if (services.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.medical_information_outlined,
              size: 64,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'لا توجد خدمات مضافة',
              style: TextStyle(color: Colors.grey[500], fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: services.length,
      itemBuilder: (context, index) {
        final service = services[index];
        return _buildServiceCard(service, index);
      },
    );
  }

  Widget _buildServiceCard(ServiceModel service, int index) {
    final isBeingEdited = _editingService?.id == service.id;
    final colors = [
      const Color(0xFF2C7A7B),
      const Color(0xFF2B6CB0),
      const Color(0xFF6B46C1),
      const Color(0xFFB7791F),
      const Color(0xFF276749),
    ];
    final color = colors[index % colors.length];
    final hasDownPayment = service.allowDownPayment == 1;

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
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.2)),
              ),
              child: Icon(
                Icons.medical_services_rounded,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Color(0xFF1A202C),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _tag(
                        Icons.attach_money_rounded,
                        '${service.price} ج.م',
                        const Color(0xFF276749),
                      ),
                      if (widget.role == "ADMIN") ...[
                        _tag(
                          Icons.local_hospital_rounded,
                          'عيادة: ${service.clinicPercent} %',
                          const Color(0xFF2B6CB0),
                        ),
                        _tag(
                          Icons.miscellaneous_services_rounded,
                          'خدمة: ${service.servicePercent} %',
                          const Color(0xFF6B46C1),
                        ),
                      ],
                      // ── Down payment badge ─────────────────────────
                      _tag(
                        hasDownPayment
                            ? Icons.payment_rounded
                            : Icons.money_off_rounded,
                        hasDownPayment ? 'دفعة مقدمة' : 'بدون دفعة مقدمة',
                        hasDownPayment
                            ? const Color(0xFF276749)
                            : const Color(0xFF718096),
                      ),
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
                onPressed: () => _editService(service),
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
                onPressed: () => _deleteService(service.id, service.name),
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
    serviceNameCtrl.dispose();
    servicePriceCtrl.dispose();
    clinicPercentCtrl.dispose();
    servicePercentCtrl.dispose();
    super.dispose();
  }
}
