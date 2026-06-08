import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../models/models.dart';
import '../../providers/app_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/task_card.dart';
import '../shared/leaderboard_screen.dart';
import '../shared/stats_screen.dart';
import '../shared/profile_screen.dart';
import '../shared/task_detail_screen.dart';

class EmployeeDashboard extends StatefulWidget {
  const EmployeeDashboard({super.key});

  @override
  State<EmployeeDashboard> createState() => _EmployeeDashboardState();
}

class _EmployeeDashboardState extends State<EmployeeDashboard> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const _EmployeeHome(),
    const LeaderboardScreen(),
    const StatsScreen(),
    const ProfileScreen(isAdmin: false),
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
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.leaderboard_rounded), label: 'Ranks'),
            BottomNavigationBarItem(icon: Icon(Icons.insights_rounded), label: 'Stats'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}

class _EmployeeHome extends StatefulWidget {
  const _EmployeeHome();

  @override
  State<_EmployeeHome> createState() => _EmployeeHomeState();
}

class _EmployeeHomeState extends State<_EmployeeHome> {
  bool _loading = true;
  List<Task> _myTasks = [];
  List<CoinTransaction> _recentCoins = [];
  Attendance? _todayAttendance;
  bool _attendanceLoading = false;
  CoinConfig? _officeConfig;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final provider = context.read<AppProvider>();
      await provider.refreshUser();
      final user = provider.user;
      if (user != null) {
        final results = await Future.wait([
          ApiService.getTasks(assigneeId: user.id),
          ApiService.getCoinHistory(userId: user.id),
          ApiService.getTodayAttendance(),
          ApiService.getConfig(),
        ]);
        if (mounted) {
          setState(() {
            _myTasks = (results[0] as List<Task>).where((t) => !t.isCompleted).toList();
            _recentCoins = (results[1] as List<CoinTransaction>).take(5).toList();
            _todayAttendance = results[2] as Attendance?;
            _officeConfig = results[3] as CoinConfig;
            _loading = false;
          });
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<({String wifi, double lat, double lng})> _getLocationAndWifi() async {
    var status = await Permission.location.request();
    if (!status.isGranted) return (wifi: '', lat: 0.0, lng: 0.0);

    String wifi = '';
    double lat = 0.0;
    double lng = 0.0;

    try {
      final info = NetworkInfo();
      wifi = await info.getWifiName() ?? '';
      if (wifi.startsWith('"') && wifi.endsWith('"')) {
        wifi = wifi.substring(1, wifi.length - 1);
      }
    } catch (_) {}

    try {
      if (await Geolocator.isLocationServiceEnabled()) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
        );
        lat = pos.latitude;
        lng = pos.longitude;
      }
    } catch (_) {}

    return (wifi: wifi, lat: lat, lng: lng);
  }

  // Returns null if validation passes, or an error string if rejected.
  String? _validateOffice(CoinConfig config, String wifi, double lat, double lng) {
    if (!config.hasOfficeConfig) return null; // no restrictions configured

    final wifiMatch = config.officeWifi.isNotEmpty &&
        wifi.isNotEmpty &&
        wifi.toLowerCase() == config.officeWifi.toLowerCase();

    final locationMatch = config.officeLat != 0 &&
        config.officeLng != 0 &&
        (lat != 0 || lng != 0) &&
        Geolocator.distanceBetween(config.officeLat, config.officeLng, lat, lng) <=
            config.officeRadius;

    if (wifiMatch || locationMatch) return null;

    // Build a helpful error
    final parts = <String>[];
    if (config.officeWifi.isNotEmpty) {
      parts.add(wifi.isEmpty
          ? 'Not connected to office WiFi ("${config.officeWifi}")'
          : 'Wrong WiFi: "$wifi" (expected "${config.officeWifi}")');
    }
    if (config.officeLat != 0 && config.officeLng != 0) {
      if (lat == 0 && lng == 0) {
        parts.add('Location unavailable');
      } else {
        final dist = Geolocator.distanceBetween(config.officeLat, config.officeLng, lat, lng);
        parts.add('${dist.toInt()}m from office (limit ${config.officeRadius.toInt()}m)');
      }
    }
    return parts.join('\n');
  }

  Future<void> _checkIn() async {
    setState(() => _attendanceLoading = true);
    try {
      final loc = await _getLocationAndWifi();
      if (_officeConfig != null) {
        final err = _validateOffice(_officeConfig!, loc.wifi, loc.lat, loc.lng);
        if (err != null) {
          if (mounted) _showOfficeError(err);
          return;
        }
      }
      final att = await ApiService.checkIn(
        wifiSsid: loc.wifi,
        latitude: loc.lat,
        longitude: loc.lng,
      );
      if (mounted) setState(() => _todayAttendance = att);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _attendanceLoading = false);
    }
  }

  Future<void> _checkOut() async {
    setState(() => _attendanceLoading = true);
    try {
      final loc = await _getLocationAndWifi();
      if (_officeConfig != null) {
        final err = _validateOffice(_officeConfig!, loc.wifi, loc.lat, loc.lng);
        if (err != null) {
          if (mounted) _showOfficeError(err);
          return;
        }
      }
      final att = await ApiService.checkOut(
        wifiSsid: loc.wifi,
        latitude: loc.lat,
        longitude: loc.lng,
      );
      if (mounted) setState(() => _todayAttendance = att);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _attendanceLoading = false);
    }
  }

  void _showOfficeError(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.getCard(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.error.withAlpha(20), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.location_off_rounded, color: AppColors.error, size: 20),
          ),
          const SizedBox(width: 10),
          const Text('Not at Office', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ]),
        content: Text(message, style: TextStyle(color: AppColors.getTextSecondary(context), height: 1.5)),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppProvider>().user;

    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.getBg(context),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Hey, ${user?.name.split(' ').first ?? 'User'} 👋',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          Text('My Workspace', style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context), fontWeight: FontWeight.w400)),
        ]),
        actions: [
          IconButton(
            icon: Icon(context.watch<AppProvider>().themeMode == ThemeMode.dark 
                ? Icons.light_mode_rounded 
                : Icons.dark_mode_rounded),
            onPressed: () => context.read<AppProvider>().toggleTheme(),
            tooltip: 'Toggle Theme',
          ),
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: CoinBadge(coins: user.totalCoins),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.primary,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Attendance Card ────────────────────────────────────────────
            _AttendanceCard(
              attendance: _todayAttendance,
              loading: _attendanceLoading,
              onCheckIn: _checkIn,
              onCheckOut: _checkOut,
            ),
            const SizedBox(height: 16),

            // ── Stats Row ──────────────────────────────────────────────────
            Row(children: [
              Expanded(child: StatTile(label: 'Total Earned', value: '${user?.totalCoins ?? 0}', icon: Icons.toll_rounded, color: AppColors.gold)),
              const SizedBox(width: 10),
              Expanded(child: StatTile(label: 'Pending Tasks', value: '${_myTasks.length}', icon: Icons.task_alt_rounded, color: AppColors.primary)),
            ]),
            
            const SizedBox(height: 24),
            // ── Tasks ───────────────────────────────────────────────────────
            const SectionHeader(title: 'Active Tasks'),
            const SizedBox(height: 12),
            if (_loading)
              const TaskSkeletonCard()
            else if (_myTasks.isEmpty)
              const EmptyState(icon: Icons.assignment_turned_in_rounded, title: 'All caught up!', subtitle: 'No active tasks assigned to you right now.')
            else
              ..._myTasks.map((t) => TaskCard(
                task: t,
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => TaskDetailScreen(taskId: t.id, onUpdated: _load)
                )),
              )),

            const SizedBox(height: 24),
            // ── Recent Coins ────────────────────────────────────────────────
            const SectionHeader(title: 'Recent Earnings'),
            const SizedBox(height: 12),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_recentCoins.isEmpty)
              const EmptyState(icon: Icons.toll_rounded, title: 'No earnings yet', subtitle: 'Coins will appear here after you complete tasks.')
            else
              ..._recentCoins.map((tx) => _CoinHistoryTile(tx: tx)),
          ]),
        ),
      ),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  final Attendance? attendance;
  final bool loading;
  final VoidCallback onCheckIn;
  final VoidCallback onCheckOut;

  const _AttendanceCard({
    required this.attendance,
    required this.loading,
    required this.onCheckIn,
    required this.onCheckOut,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateLabel = DateFormat('EEEE, MMM d').format(now);
    final att = attendance;
    final isCheckedIn = att?.isCheckedIn ?? false;
    final isCheckedOut = att?.isCheckedOut ?? false;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getCard(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.fingerprint_rounded, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Attendance', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.getTextPrimary(context))),
            Text(dateLabel, style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context))),
          ]),
          const Spacer(),
          if (isCheckedIn && !isCheckedOut)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.success.withAlpha(20),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Text('Active', style: TextStyle(color: AppColors.success, fontSize: 11, fontWeight: FontWeight.w600)),
              ]),
            )
          else if (isCheckedOut)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(20),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('Done', style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
        ]),
        const SizedBox(height: 14),

        // Time row
        Row(children: [
          _TimeChip(
            label: 'Check In',
            time: att?.checkInAt != null ? DateFormat('hh:mm a').format(att!.checkInAt!) : '--:--',
            icon: Icons.login_rounded,
            color: AppColors.success,
            wifi: att?.checkInWifi,
          ),
          const SizedBox(width: 10),
          _TimeChip(
            label: 'Check Out',
            time: att?.checkOutAt != null ? DateFormat('hh:mm a').format(att!.checkOutAt!) : '--:--',
            icon: Icons.logout_rounded,
            color: AppColors.error,
            wifi: att?.checkOutWifi,
          ),
          if (att?.workedDuration != null) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.gold.withAlpha(15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.gold.withAlpha(40)),
                ),
                child: Column(children: [
                  Text(att!.workedDurationText, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.gold, fontSize: 15)),
                  Text('Worked', style: TextStyle(fontSize: 10, color: AppColors.getTextMuted(context))),
                ]),
              ),
            ),
          ],
        ]),

        const SizedBox(height: 14),

        // Button
        if (!isCheckedOut)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: loading ? null : (isCheckedIn ? onCheckOut : onCheckIn),
              style: ElevatedButton.styleFrom(
                backgroundColor: isCheckedIn ? AppColors.error : AppColors.success,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              icon: loading
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Icon(isCheckedIn ? Icons.logout_rounded : Icons.login_rounded, size: 18),
              label: Text(
                loading ? 'Please wait…' : (isCheckedIn ? 'Check Out' : 'Check In'),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          )
        else
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 16),
            const SizedBox(width: 6),
            Text('Attendance recorded for today', style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 12, fontWeight: FontWeight.w500)),
          ]),
      ]),
    );
  }
}

class _TimeChip extends StatelessWidget {
  final String label;
  final String time;
  final IconData icon;
  final Color color;
  final String? wifi;

  const _TimeChip({
    required this.label,
    required this.time,
    required this.icon,
    required this.color,
    this.wifi,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withAlpha(15),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(40)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 3),
          Text(time, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.getTextPrimary(context))),
          if (wifi != null && wifi!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Row(children: [
              Icon(Icons.wifi_rounded, size: 10, color: AppColors.getTextMuted(context)),
              const SizedBox(width: 3),
              Expanded(child: Text(wifi!, style: TextStyle(fontSize: 10, color: AppColors.getTextMuted(context)), overflow: TextOverflow.ellipsis)),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _CoinHistoryTile extends StatelessWidget {
  final CoinTransaction tx;
  const _CoinHistoryTile({required this.tx});

  @override
  Widget build(BuildContext context) {
    final isPos = tx.amount >= 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.getCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (isPos ? AppColors.success : AppColors.error).withAlpha(20),
            shape: BoxShape.circle,
          ),
          child: Icon(isPos ? Icons.add_rounded : Icons.remove_rounded, color: isPos ? AppColors.success : AppColors.error, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tx.description, style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.getTextPrimary(context), fontSize: 13)),
          Text(DateFormat('MMM d, h:mm a').format(tx.createdAt), style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11)),
        ])),
        Text('${isPos ? '+' : ''}${tx.amount}',
          style: TextStyle(
            color: isPos ? AppColors.gold : AppColors.error,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
      ]),
    );
  }
}
