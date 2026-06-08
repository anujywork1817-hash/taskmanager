import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/app_widgets.dart';

class ProfileScreen extends StatelessWidget {
  final bool isAdmin;
  const ProfileScreen({super.key, this.isAdmin = false});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppProvider>().user;
    if (user == null) return const Scaffold();

    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.getBg(context),
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: Icon(context.watch<AppProvider>().themeMode == ThemeMode.dark 
                ? Icons.light_mode_rounded 
                : Icons.dark_mode_rounded),
            onPressed: () => context.read<AppProvider>().toggleTheme(),
            tooltip: 'Toggle Theme',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // ── Avatar & Name ───────────────────────────────────────────
            Center(
              child: Column(children: [
                UserAvatar(initials: user.initials, size: 100),
                const SizedBox(height: 20),
                Text(
                  user.name,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.getTextPrimary(context),
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: (isAdmin ? AppColors.primary : AppColors.secondary).withAlpha(22),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: (isAdmin ? AppColors.primary : AppColors.secondary).withAlpha(60)),
                  ),
                  child: Text(
                    isAdmin ? 'ADMINISTRATOR' : 'TEAM MEMBER',
                    style: TextStyle(
                      color: isAdmin ? AppColors.primary : AppColors.secondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 40),

            // ── Info Cards ──────────────────────────────────────────────
            _ProfileInfoTile(
              icon: Icons.alternate_email_rounded,
              label: 'Email Address',
              value: user.email,
              color: AppColors.info,
            ),
            if (user.department.isNotEmpty)
              _ProfileInfoTile(
                icon: Icons.business_rounded,
                label: 'Department',
                value: user.department,
                color: AppColors.primary,
              ),
            _ProfileInfoTile(
              icon: Icons.toll_rounded,
              label: 'Total Coins Balance',
              value: '${user.totalCoins} Coins',
              color: AppColors.gold,
            ),
            
            const SizedBox(height: 32),

            // ── Logout Button ───────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: () => _confirmLogout(context),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign Out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error.withAlpha(20),
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error, width: 1.5),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'App Version 1.0.0 (Premium)',
              style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.getCard(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Sign Out', style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w700)),
        content: Text('Are you sure you want to sign out?', style: TextStyle(color: AppColors.getTextSecondary(context))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: AppColors.getTextMuted(context))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      context.read<AppProvider>().logout();
    }
  }
}

class _ProfileInfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _ProfileInfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withAlpha(18),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                color: AppColors.getTextPrimary(context),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
