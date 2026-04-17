import 'package:clinic_erp_system_v3/features/Lab%20account/screen/lab_account_screen.dart';
import 'package:clinic_erp_system_v3/features/accounts/screen/accounts_screen.dart';
import 'package:clinic_erp_system_v3/features/clinic_account/screen/clinic_account_screen.dart';
import 'package:clinic_erp_system_v3/features/doctor%20account/screen/doctor_account_screen.dart';
import 'package:clinic_erp_system_v3/features/each_clinic_account/screen/each_clinic_account_screen.dart';
import 'package:clinic_erp_system_v3/features/lab%20expenses%20account/screen/lab_expenses_account_screen.dart';
import 'package:clinic_erp_system_v3/features/medical%20examination%20accounts/screen/medical_examination_account_screen.dart';
import 'package:clinic_erp_system_v3/features/nurse%20account/screen/nurse_account_screen.dart';
import 'package:clinic_erp_system_v3/features/session%20account/screen/session_account_screen.dart';
import 'package:flutter/material.dart';

class AccountsSummaryPage extends StatelessWidget {
  const AccountsSummaryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'الحسابات',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A202C),
              ),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 20,
              runSpacing: 20,
              children: [
                _buildCard(
                  context: context,
                  title: 'إجمالي حسابات المركز',
                  icon: Icons.account_balance_wallet_rounded,
                  gradientColors: const [Color(0xFF1A3A6B), Color(0xFF2B6CB0)],
                  accentColor: const Color(0xFF63B3ED),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AccountsPage()),
                  ),
                ),
                _buildCard(
                  context: context,
                  title: 'حساب المركز',
                  icon: Icons.local_hospital_rounded,
                  gradientColors: const [Color(0xFF744210), Color(0xFFB7791F)],
                  accentColor: const Color(0xFFF6E05E),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ClinicAccountPage()),
                  ),
                ),
                _buildCard(
                  context: context,
                  title: 'حساب العيادات',
                  icon: Icons.domain_rounded,
                  gradientColors: const [Color(0xFF134E4A), Color(0xFF0D9488)],
                  accentColor: const Color(0xFF5EEAD4),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const EachClinicAccountPage(),
                    ),
                  ),
                ),
                _buildCard(
                  context: context,
                  title: 'حساب الأطباء',
                  icon: Icons.medical_services_rounded,
                  gradientColors: const [Color(0xFF276749), Color(0xFF2F855A)],
                  accentColor: const Color(0xFF68D391),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => DoctorAccountPage()),
                  ),
                ),
                _buildCard(
                  context: context,
                  title: 'حساب الممرضات',
                  icon: Icons.person_rounded,
                  gradientColors: const [Color(0xFF702459), Color(0xFFB83280)],
                  accentColor: const Color(0xFFFBB6CE),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => NurseAccountPage()),
                  ),
                ),
                _buildCard(
                  context: context,
                  title: 'حساب المعمل',
                  icon: Icons.biotech_rounded,
                  gradientColors: const [Color(0xFF1A365D), Color(0xFF2B6CB0)],
                  accentColor: const Color(0xFF90CDF4),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => LabAccountPage()),
                  ),
                ),
                _buildCard(
                  context: context,
                  title: 'حساب الفحوصات الطبية',
                  icon: Icons.health_and_safety_rounded,
                  gradientColors: const [Color(0xFF44337A), Color(0xFF6B46C1)],
                  accentColor: const Color(0xFFD6BCFA),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MedicalExaminationAccountPage(),
                    ),
                  ),
                ),
                _buildCard(
                  context: context,
                  title: 'حساب الجلسات',
                  icon: Icons.event_note_rounded,
                  gradientColors: const [Color(0xFF7C2D12), Color(0xFFEA580C)],
                  accentColor: const Color(0xFFFED7AA),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => SessionAccountPage()),
                    );
                  },
                ),
                _buildCard(
                  context: context,
                  title: 'حساب مصروفات المعمل',
                  icon: Icons.money_rounded,
                  gradientColors: const [Color(0xFF7C2D12), Color(0xFFEA580C)],
                  accentColor: const Color(0xFFFED7AA),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LabExpensesAccountPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required List<Color> gradientColors,
    required Color accentColor,
    required Function() onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 220,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradientColors[1].withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(height: 20),
            // title
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            // arrow
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  height: 3,
                  width: 40,
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
