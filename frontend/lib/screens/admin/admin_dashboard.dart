import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/app_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/task_card.dart';
import '../shared/leaderboard_screen.dart';
import '../shared/stats_screen.dart';
import '../shared/profile_screen.dart';
import 'employees_screen.dart';
import 'task_management_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const _AdminHome(),
    const TaskManagementScreen(),
    const EmployeesScreen(),
    const StatsScreen(),
    const ProfileScreen(isAdmin: true),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.getBorder(context), width: 0.5)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.getBg(context),
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.getTextMuted(context),
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.assignment_rounded), label: 'Tasks'),
            BottomNavigationBarItem(icon: Icon(Icons.people_rounded), label: 'Team'),
            BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'Stats'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}

class _AdminHome extends StatefulWidget {
  const _AdminHome();

  @override
  State<_AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<_AdminHome> {
  bool _loading = true;
  int _totalTasks = 0;
  int _pendingTasks = 0;
  int _overdueTasks = 0;
  int _coinsDistributed = 0;
  double _onTimeRate = 0;
  List<LeaderboardEntry> _topPerformers = [];
  List<Activity> _activities = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      await context.read<AppProvider>().refreshUser();
      final stats = await ApiService.getStats(period: 'month');
      final leaderboard = await ApiService.getLeaderboard(period: 'month');
      final activity = await ApiService.getRecentActivity();
      
      if (mounted) {
        setState(() {
          _totalTasks = stats.totalTasks;
          _pendingTasks = stats.pendingTasks;
          _overdueTasks = stats.overdueTasks;
          _coinsDistributed = stats.totalCoins;
          _onTimeRate = stats.onTimeRate;
          _topPerformers = leaderboard.take(3).toList();
          _activities = activity;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppProvider>().user;

    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.getBg(context),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Welcome, ${user?.name.split(' ').first ?? 'Admin'} 👋',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          Text(DateFormat('EEEE, MMMM d').format(DateTime.now()),
            style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context), fontWeight: FontWeight.w400),
          ),
        ]),
        actions: [
          IconButton(
            icon: Icon(context.watch<AppProvider>().themeMode == ThemeMode.dark 
                ? Icons.light_mode_rounded 
                : Icons.dark_mode_rounded),
            onPressed: () => context.read<AppProvider>().toggleTheme(),
            tooltip: 'Toggle Theme',
          ),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load, tooltip: 'Refresh'),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.primary,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Overview stats ──────────────────────────────────────────────
            const SectionHeader(title: 'System Overview'),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.6,
              children: [
                StatTile(label: 'Total Tasks', value: '$_totalTasks', icon: Icons.assignment_rounded, color: AppColors.primary),
                StatTile(label: 'On-Time Rate', value: '${_onTimeRate.toStringAsFixed(1)}%', icon: Icons.speed_rounded, color: AppColors.secondary, progress: _onTimeRate/100),
                StatTile(label: 'Pending', value: '$_pendingTasks', icon: Icons.pending_actions_rounded, color: AppColors.warning),
                StatTile(label: 'Overdue', value: '$_overdueTasks', icon: Icons.priority_high_rounded, color: AppColors.error, active: _overdueTasks > 0),
              ],
            ),
            const SizedBox(height: 10),
            StatTile(
              label: 'Coins Distributed', 
              value: NumberFormat.compact().format(_coinsDistributed), 
              icon: Icons.toll_rounded, 
              color: AppColors.gold,
              sub: 'Across all employees this month',
            ),
            
            const SizedBox(height: 24),
            // ── Top Performers ─────────────────────────────────────────────
            SectionHeader(
              title: 'Top Performers',
              trailing: TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaderboardScreen())),
                child: const Text('View All'),
              ),
            ),
            const SizedBox(height: 8),
            if (_loading)
              const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
            else if (_topPerformers.isEmpty)
              const EmptyState(icon: Icons.leaderboard_rounded, title: 'No data yet')
            else
              ..._topPerformers.map((entry) => _PerformerTile(entry: entry)),

            const SizedBox(height: 24),
            // ── Recent Activity ────────────────────────────────────────────
            const SectionHeader(title: 'Recent Activity'),
            const SizedBox(height: 12),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_activities.isEmpty)
              const EmptyState(icon: Icons.history_rounded, title: 'No activity recorded yet')
            else
              GlassCard(
                padding: EdgeInsets.zero,
                child: Column(children: _activities.map((a) => _ActivityItem(
                  title: a.title, 
                  desc: a.description,
                  time: _formatTime(a.createdAt), 
                  type: a.type,
                )).toList()),
              ),
          ]),
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(time);
  }
}

class _PerformerTile extends StatelessWidget {
  final LeaderboardEntry entry;
  const _PerformerTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.getCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Row(children: [
        UserAvatar(initials: entry.initials, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(entry.name, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.getTextPrimary(context))),
            if (entry.department.isNotEmpty)
              Text(entry.department,
                  style: const TextStyle(color: AppColors.secondary, fontSize: 10)),
          ]),
        ),
        CoinBadge(coins: entry.totalCoins),
      ]),
    );
  }
}

class _ActivityItem extends StatelessWidget {
  final String title;
  final String desc;
  final String time;
  final String type;
  const _ActivityItem({required this.title, required this.desc, required this.time, required this.type});

  @override
  Widget build(BuildContext context) {
    Color color = AppColors.primary;
    if (type == 'success') color = AppColors.success;
    if (type == 'error') color = AppColors.error;
    if (type == 'warning') color = AppColors.warning;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.getBorder(context), width: 0.5)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          margin: const EdgeInsets.only(top: 4),
          width: 8, height: 8, 
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.getTextPrimary(context))),
            const SizedBox(height: 2),
            Text(desc, style: TextStyle(fontSize: 11, color: AppColors.getTextSecondary(context))),
          ],
        )),
        Text(time, style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context))),
      ]),
    );
  }
}
