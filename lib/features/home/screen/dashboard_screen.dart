import 'package:clinic_erp_system_v3/accounts_summary_screen.dart';
import 'package:clinic_erp_system_v3/backup_screen.dart';
import 'package:clinic_erp_system_v3/features/delete%20invoices/screen/delete_invoices_screen.dart';
import 'package:clinic_erp_system_v3/features/doctorInvoice/screen/doctor_invoice_screen.dart';
import 'package:clinic_erp_system_v3/features/down%20payment%20service%20invoices/screen/down_payment_service_invoice_screen.dart';
import 'package:clinic_erp_system_v3/features/lab%20expenses%20invoice/screen/lab_expenses_invoice_screen.dart';
import 'package:clinic_erp_system_v3/features/lab%20invoices/screen/lab_invoices_screen.dart';
import 'package:clinic_erp_system_v3/features/lab/screen/lab_tests_screen.dart';
import 'package:clinic_erp_system_v3/features/medical%20examination%20invoice/screen/medical_examination_invoice_screen.dart';
import 'package:clinic_erp_system_v3/features/medical%20examinations/screen/medical_examination_screen.dart';
import 'package:clinic_erp_system_v3/features/nurse/screen/nurse_screen.dart';
import 'package:clinic_erp_system_v3/features/service/screen/service_screen.dart';
import 'package:clinic_erp_system_v3/features/serviceInvoice/screen/service_invoice_screen.dart';
import 'package:clinic_erp_system_v3/features/session%20package/screen/session_package_screen.dart';
import 'package:clinic_erp_system_v3/features/session%20type/screen/session_type_screen.dart';
import 'package:clinic_erp_system_v3/features/show%20unactive%20employe/screen/show_unactive_employe_screen.dart';
import 'package:flutter/material.dart';
import 'package:clinic_erp_system_v3/features/login/screen/login_screen.dart';
import 'package:clinic_erp_system_v3/features/user/screen/user_screen.dart';
import 'package:clinic_erp_system_v3/features/clinic/screen/clinic_screen.dart';
import 'package:clinic_erp_system_v3/features/doctor/screen/doctor_screen.dart';

class DashboardPage extends StatefulWidget {
  final String username;
  final String role;

  const DashboardPage({super.key, required this.username, required this.role});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int selectedIndex = 0;

  late final List<_MenuItem> menuItems;

  @override
  void initState() {
    super.initState();
    if (widget.role == "ADMIN") {
      menuItems = [
        _MenuItem("العيادات", Icons.local_hospital_rounded),
        _MenuItem("الأطباء", Icons.medical_services_rounded),
        _MenuItem("الممرضين", Icons.health_and_safety_rounded),
        _MenuItem("الخدمات", Icons.design_services),
        _MenuItem("المعمل", Icons.science),
        _MenuItem("الأشعه و الفحوصات", Icons.radar),
        _MenuItem("الجلسات", Icons.self_improvement_rounded),

        _MenuItem("فواتير الأطباء", Icons.receipt_long_rounded),
        _MenuItem("فواتير الخدمات", Icons.recent_actors_rounded),
        _MenuItem("فواتير خدمات الدفعات المقدمة", Icons.recent_actors_rounded),

        _MenuItem("فواتير المعمل", Icons.recent_actors_rounded),
        _MenuItem("فواتير الاشعه و الفحوصات", Icons.radio_sharp),
        _MenuItem("باقات الجلسات", Icons.radio_sharp),
        _MenuItem("فواتير مصروفات المعمل", Icons.money_sharp),

        _MenuItem("الحسابات", Icons.account_balance_outlined),
        _MenuItem("المستخدمون", Icons.people_rounded),
        _MenuItem("العناصر غير نشطه", Icons.person_off_rounded),
        _MenuItem("حذف الفواتير", Icons.delete_forever_rounded),
        _MenuItem("الإعدادات", Icons.settings_rounded),
      ];
    } else {
      menuItems = [
        _MenuItem("العيادات", Icons.local_hospital_rounded),
        _MenuItem("الأطباء", Icons.medical_services_rounded),
        _MenuItem("الممرضين", Icons.health_and_safety_rounded),
        _MenuItem("الخدمات", Icons.design_services),
        _MenuItem("المعمل", Icons.science),
        _MenuItem("الأشعه و الفحوصات", Icons.radar),
        _MenuItem("الجلسات", Icons.self_improvement_rounded),
        _MenuItem("فواتير الأطباء", Icons.receipt_long_rounded),
        _MenuItem("فواتير الخدمات", Icons.recent_actors_rounded),
        _MenuItem("فواتير المعمل", Icons.recent_actors_rounded),
        _MenuItem("فواتير الاشعه و الفحوصات", Icons.radio_sharp),
        _MenuItem("باقات الجلسات", Icons.radio_sharp),
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Row(
          children: [
            _buildSidebar(),
            Expanded(
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: Container(
                      color: const Color(0xFFF0F4F8),
                      child: IndexedStack(
                        index: selectedIndex,
                        children: _buildPages(),
                      ),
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

  Widget _buildSidebar() {
    return Container(
      width: 260,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0F2544), Color(0xFF1A3A6B)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 12,
            offset: Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // Profile section
          Container(
            padding: const EdgeInsets.fromLTRB(20, 36, 20, 24),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Colors.white.withOpacity(0.1),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2B6CB0), Color(0xFF3182CE)],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      widget.username.isNotEmpty
                          ? widget.username[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.username,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: widget.role == 'ADMIN'
                              ? const Color(0xFFD69E2E).withOpacity(0.25)
                              : Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: widget.role == 'ADMIN'
                                ? const Color(0xFFD69E2E).withOpacity(0.5)
                                : Colors.white.withOpacity(0.2),
                          ),
                        ),
                        child: Text(
                          widget.role == 'ADMIN' ? 'مدير النظام' : 'موظف',
                          style: TextStyle(
                            color: widget.role == 'ADMIN'
                                ? const Color(0xFFECC94B)
                                : Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // App branding
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.local_hospital_rounded,
                    color: Color(0xFF63B3ED),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'نظام إدارة العيادات',
                  style: TextStyle(
                    color: Color(0xFF90CDF4),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'القائمة الرئيسية',
              style: TextStyle(
                color: Colors.white.withOpacity(0.35),
                fontSize: 11,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Menu items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: menuItems.length,
              itemBuilder: (context, index) {
                final item = menuItems[index];
                final isSelected = selectedIndex == index;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 4),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withOpacity(0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    border: isSelected
                        ? Border.all(color: Colors.white.withOpacity(0.15))
                        : null,
                  ),
                  child: ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF3182CE).withOpacity(0.3)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        item.icon,
                        color: isSelected
                            ? const Color(0xFF63B3ED)
                            : Colors.white54,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white70,
                        fontSize: 14,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    trailing: isSelected
                        ? Container(
                            width: 4,
                            height: 4,
                            decoration: const BoxDecoration(
                              color: Color(0xFF63B3ED),
                              shape: BoxShape.circle,
                            ),
                          )
                        : null,
                    onTap: () => setState(() => selectedIndex = index),
                  ),
                );
              },
            ),
          ),

          // Divider + Logout
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            height: 1,
            color: Colors.white.withOpacity(0.08),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 2,
              ),
              leading: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFFE53E3E).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: Color(0xFFFC8181),
                  size: 20,
                ),
              ),
              title: const Text(
                'تسجيل الخروج',
                style: TextStyle(
                  color: Color(0xFFFC8181),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 26,
            margin: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF2B6CB0),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Text(
            menuItems[selectedIndex].title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A202C),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4F8),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 14,
                  color: Color(0xFF718096),
                ),
                const SizedBox(width: 6),
                Text(
                  _todayArabic(),
                  style: const TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _todayArabic() {
    final now = DateTime.now();
    return '${now.day}/${now.month}/${now.year}';
  }

  List<Widget> _buildPages() {
    final pages = <Widget>[
      ClinicPage(role: widget.role), // index 0
      DoctorPage(role: widget.role), // index 1
      NursePage(role: widget.role), // index 2
      ServicePage(role: widget.role), // index 3
      LabPage(role: widget.role),
      MedicalExaminationPage(role: widget.role),
      SessionTypePage(role: widget.role),
      DoctorInvoicePage(
        role: widget.role,
        userName: widget.username,
      ), // index 4
      ServiceInvoicePage(
        role: widget.role,
        userName: widget.username,
      ), // index 5
      InvoicePage(role: widget.role, userName: widget.username),
      LabInvoicePage(role: widget.role, userName: widget.username),
      MedicalExaminationInvoicePage(
        role: widget.role,
        userName: widget.username,
      ),
      SessionPackagePage(role: widget.role, userName: widget.username),
    ];

    if (widget.role == "ADMIN") {
      pages.add(
        LabExpensesInvoicePage(role: widget.role, userName: widget.username),
      );
      pages.add(AccountsSummaryPage()); // index 6
      pages.add(const UserPage()); // index 7
      pages.add(ShowUnactiveEmployePage()); // index 8
      pages.add(DeleteInvoicesPage());
      pages.add(BackupPage());
    }

    // // Settings — index 6 for non-ADMIN, index 9 for ADMIN
    // pages.add(
    //   Center(
    //     child: Column(
    //       mainAxisAlignment: MainAxisAlignment.center,
    //       children: [
    //         Icon(Icons.settings_rounded, size: 64, color: Colors.grey[300]),
    //         const SizedBox(height: 16),
    //         Text(
    //           'الإعدادات',
    //           style: TextStyle(
    //             fontSize: 22,
    //             color: Colors.grey[500],
    //             fontWeight: FontWeight.bold,
    //           ),
    //         ),
    //       ],
    //     ),
    //   ),
    // );

    return pages;
  }
}

class _MenuItem {
  final String title;
  final IconData icon;
  _MenuItem(this.title, this.icon);
}
