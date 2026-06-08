import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/app_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/app_widgets.dart';

class ConfigScreen extends StatefulWidget {
  const ConfigScreen({super.key});

  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  CoinConfig? _config;
  bool _loading = true;
  bool _saving = false;
  bool _fetchingLocation = false;

  final _wifiCtrl = TextEditingController();
  final _latCtrl  = TextEditingController();
  final _lngCtrl  = TextEditingController();
  final _radCtrl  = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _wifiCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    _radCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _config = await ApiService.getConfig();
      if (_config != null) {
        _wifiCtrl.text = _config!.officeWifi;
        _latCtrl.text  = _config!.officeLat == 0 ? '' : _config!.officeLat.toStringAsFixed(6);
        _lngCtrl.text  = _config!.officeLng == 0 ? '' : _config!.officeLng.toStringAsFixed(6);
        _radCtrl.text  = _config!.officeRadius.toStringAsFixed(0);
      }
    } catch (_) {}
    setState(() => _loading = false);
  }

  Future<void> _useCurrentLocation() async {
    var status = await Permission.location.request();
    if (!status.isGranted) return;
    setState(() => _fetchingLocation = true);
    try {
      if (await Geolocator.isLocationServiceEnabled()) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
        );
        _latCtrl.text = pos.latitude.toStringAsFixed(6);
        _lngCtrl.text = pos.longitude.toStringAsFixed(6);
      }
    } catch (_) {}
    if (mounted) setState(() => _fetchingLocation = false);
  }

  void _applyOfficeControllers() {
    if (_config == null) return;
    _config!.officeWifi   = _wifiCtrl.text.trim();
    _config!.officeLat    = double.tryParse(_latCtrl.text) ?? 0;
    _config!.officeLng    = double.tryParse(_lngCtrl.text) ?? 0;
    _config!.officeRadius = double.tryParse(_radCtrl.text) ?? 100;
  }

  Future<void> _save() async {
    if (_config == null) return;
    _applyOfficeControllers();
    setState(() => _saving = true);
    try {
      _config = await ApiService.updateConfig(_config!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              SizedBox(width: 10),
              Text('Configuration saved!', style: TextStyle(fontWeight: FontWeight.w600)),
            ]),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.getBg(context),
        title: const Text('Configuration'),
        actions: [
          if (!_loading && _config != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _saving
                  ? Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2)))
                  : TextButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: const Text('Save'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        textStyle: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _config == null
              ? const EmptyState(icon: Icons.settings_rounded, title: 'Failed to load config', subtitle: 'Pull to refresh')
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.primary,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      _InfoBanner(),
                      const SizedBox(height: 20),
                      const SectionHeader(title: 'Base Rewards'),
                      const SizedBox(height: 10),
                      _ConfigSlider(
                        label: 'Base Coins Per Task',
                        value: _config!.baseCoinsPerTask,
                        min: 1, max: 50,
                        color: AppColors.primary,
                        icon: Icons.monetization_on_rounded,
                        description: 'Coins awarded for completing a medium priority task on time',
                        onChanged: (v) => setState(() => _config!.baseCoinsPerTask = v),
                      ),
                      _ConfigSlider(
                        label: 'Early Completion Bonus',
                        value: _config!.earlyCompletionBonus,
                        min: 0, max: 20,
                        color: AppColors.gold,
                        icon: Icons.star_rounded,
                        description: 'Extra coins for completing 24+ hours before deadline',
                        onChanged: (v) => setState(() => _config!.earlyCompletionBonus = v),
                      ),
                      const SizedBox(height: 8),
                      const SectionHeader(title: 'Late Penalty'),
                      const SizedBox(height: 10),
                      _ConfigSlider(
                        label: 'Late Deduction Per Day',
                        value: _config!.lateDeductionPerDay,
                        min: 0, max: 10,
                        color: AppColors.error,
                        icon: Icons.remove_circle_rounded,
                        description: 'Coins deducted for each day past deadline',
                        onChanged: (v) => setState(() => _config!.lateDeductionPerDay = v),
                      ),
                      _ConfigSlider(
                        label: 'Max Deduction %',
                        value: _config!.maxDeductionPercent,
                        min: 0, max: 100,
                        color: AppColors.warning,
                        icon: Icons.percent_rounded,
                        description: 'Maximum % of base coins that can be deducted for late completion',
                        onChanged: (v) => setState(() => _config!.maxDeductionPercent = v),
                      ),
                      const SizedBox(height: 8),
                      const SectionHeader(title: 'Priority Multipliers'),
                      const SizedBox(height: 10),
                      _ConfigSlider(
                        label: 'Urgent Task Multiplier',
                        value: _config!.urgentTaskMultiplier,
                        min: 1, max: 5,
                        color: AppColors.priorityUrgent,
                        icon: Icons.local_fire_department_rounded,
                        description: 'Base coins × this value for urgent tasks',
                        onChanged: (v) => setState(() => _config!.urgentTaskMultiplier = v),
                      ),
                      _ConfigSlider(
                        label: 'High Priority Multiplier',
                        value: _config!.highTaskMultiplier,
                        min: 1, max: 4,
                        color: AppColors.priorityHigh,
                        icon: Icons.keyboard_double_arrow_up_rounded,
                        description: 'Base coins × this value for high priority tasks',
                        onChanged: (v) => setState(() => _config!.highTaskMultiplier = v),
                      ),
                      _ConfigSlider(
                        label: 'Medium Priority Multiplier',
                        value: _config!.mediumTaskMultiplier,
                        min: 1, max: 3,
                        color: AppColors.priorityMedium,
                        icon: Icons.drag_handle_rounded,
                        description: 'Base coins × this value for medium priority tasks',
                        onChanged: (v) => setState(() => _config!.mediumTaskMultiplier = v),
                      ),
                      const SizedBox(height: 20),
                      _CoinPreviewCard(config: _config!),
                      const SizedBox(height: 20),

                      // ── Office Attendance Settings ──────────────────────
                      const SectionHeader(title: 'Office Attendance', icon: Icons.location_on_rounded),
                      const SizedBox(height: 10),
                      _OfficeSettingsCard(
                        wifiCtrl: _wifiCtrl,
                        latCtrl: _latCtrl,
                        lngCtrl: _lngCtrl,
                        radCtrl: _radCtrl,
                        fetchingLocation: _fetchingLocation,
                        onUseCurrentLocation: _useCurrentLocation,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.save_rounded, size: 20),
                          label: const Text('Save Configuration'),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      const _SignOutSection(),
                    ]),
                  ),
                ),
    );
  }
}

class _OfficeSettingsCard extends StatelessWidget {
  final TextEditingController wifiCtrl;
  final TextEditingController latCtrl;
  final TextEditingController lngCtrl;
  final TextEditingController radCtrl;
  final bool fetchingLocation;
  final VoidCallback onUseCurrentLocation;

  const _OfficeSettingsCard({
    required this.wifiCtrl,
    required this.latCtrl,
    required this.lngCtrl,
    required this.radCtrl,
    required this.fetchingLocation,
    required this.onUseCurrentLocation,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.getCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.info.withAlpha(50)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: AppColors.info.withAlpha(25), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.wifi_rounded, color: AppColors.info, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Office WiFi & Location', style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w600, fontSize: 13)),
              Text('Employees can only check in when connected to this WiFi or within this location radius',
                  style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11, height: 1.3)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),

        // WiFi SSID
        TextField(
          controller: wifiCtrl,
          style: TextStyle(color: AppColors.getTextPrimary(context), fontSize: 14),
          decoration: InputDecoration(
            labelText: 'Office WiFi Name (SSID)',
            hintText: 'e.g. Office_5G',
            prefixIcon: const Icon(Icons.wifi_rounded, size: 18),
          ),
        ),
        const SizedBox(height: 10),

        // Lat / Lng row
        Row(children: [
          Expanded(
            child: TextField(
              controller: latCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              style: TextStyle(color: AppColors.getTextPrimary(context), fontSize: 14),
              decoration: const InputDecoration(
                labelText: 'Latitude',
                hintText: '12.9716',
                prefixIcon: Icon(Icons.explore_rounded, size: 18),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: lngCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              style: TextStyle(color: AppColors.getTextPrimary(context), fontSize: 14),
              decoration: const InputDecoration(
                labelText: 'Longitude',
                hintText: '77.5946',
                prefixIcon: Icon(Icons.explore_rounded, size: 18),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 10),

        // Radius + Use Current Location button
        Row(children: [
          Expanded(
            child: TextField(
              controller: radCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: AppColors.getTextPrimary(context), fontSize: 14),
              decoration: const InputDecoration(
                labelText: 'Radius (meters)',
                hintText: '100',
                prefixIcon: Icon(Icons.radio_button_unchecked_rounded, size: 18),
              ),
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: fetchingLocation ? null : onUseCurrentLocation,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.info,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            icon: fetchingLocation
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.my_location_rounded, size: 16),
            label: Text(fetchingLocation ? '...' : 'My Location', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.warning.withAlpha(15),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.warning.withAlpha(40)),
          ),
          child: Row(children: [
            const Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 14),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Leave both WiFi and coordinates empty to allow check-in from anywhere.',
                style: TextStyle(color: AppColors.getTextSecondary(context), fontSize: 11, height: 1.4),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _SignOutSection extends StatelessWidget {
  const _SignOutSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Account', icon: Icons.manage_accounts_rounded),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.getCard(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.getBorder(context)),
          ),
          child: InkWell(
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  backgroundColor: AppColors.getCard(context),
                  title: const Text('Sign Out'),
                  content: Text('Are you sure you want to sign out?',
                      style: TextStyle(color: AppColors.getTextSecondary(context))),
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
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.error.withAlpha(22),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.logout_rounded, color: AppColors.error, size: 18),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Sign Out', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700, fontSize: 14)),
                    Text('Log out of your admin account', style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 12)),
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, color: AppColors.getTextMuted(context), size: 20),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(18),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withAlpha(60)),
      ),
      child: Row(children: [
        const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Configure how coins are earned and deducted. Changes apply to future task completions.',
            style: TextStyle(color: AppColors.getTextSecondary(context), fontSize: 13, height: 1.4),
          ),
        ),
      ]),
    );
  }
}

class _ConfigSlider extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final Color color;
  final IconData icon;
  final String description;
  final ValueChanged<int> onChanged;

  const _ConfigSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.icon,
    required this.description,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.getCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(50)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w600, fontSize: 13)),
              Text(description, style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11, height: 1.3)),
            ]),
          ),
          const SizedBox(width: 8),
          Container(
            width: 48,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: color.withAlpha(25),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withAlpha(60)),
            ),
            child: Text('$value',
                textAlign: TextAlign.center,
                style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ]),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: color,
            thumbColor: color,
            inactiveTrackColor: color.withAlpha(35),
            overlayColor: color.withAlpha(25),
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
          ),
          child: Slider(
            value: value.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('$min', style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 10)),
            Text('$max', style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 10)),
          ]),
        ),
      ]),
    );
  }
}

class _CoinPreviewCard extends StatelessWidget {
  final CoinConfig config;
  const _CoinPreviewCard({required this.config});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.gold.withAlpha(30),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.toll_rounded, color: AppColors.gold, size: 18),
          ),
          const SizedBox(width: 10),
          Text('Coin Preview',
              style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w700, fontSize: 14)),
          const Spacer(),
          Text('Live estimate', style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11)),
        ]),
        const SizedBox(height: 14),
        Divider(color: AppColors.getBorder(context), height: 1),
        const SizedBox(height: 12),
        _previewRow(context, 'Low task (on time)', config.baseCoinsPerTask, AppColors.priorityLow),
        _previewRow(context, 'Medium task (on time)', config.baseCoinsPerTask * config.mediumTaskMultiplier, AppColors.priorityMedium),
        _previewRow(context, 'High task (on time)', config.baseCoinsPerTask * config.highTaskMultiplier, AppColors.priorityHigh),
        _previewRow(context, 'Urgent task (on time)', config.baseCoinsPerTask * config.urgentTaskMultiplier, AppColors.priorityUrgent),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Divider(color: AppColors.getBorder(context), height: 1),
        ),
        _previewRow(
          context,
          'Urgent + early bonus',
          config.baseCoinsPerTask * config.urgentTaskMultiplier + config.earlyCompletionBonus * config.urgentTaskMultiplier,
          AppColors.gold,
          icon: Icons.star_rounded,
        ),
        _previewRow(
          context,
          'Medium late 3d (max ${config.maxDeductionPercent}%)',
          (config.baseCoinsPerTask * config.mediumTaskMultiplier - (config.lateDeductionPerDay * 3).clamp(
              0, config.baseCoinsPerTask * config.mediumTaskMultiplier * config.maxDeductionPercent ~/ 100)),
          AppColors.error,
          icon: Icons.timer_off_rounded,
        ),
      ]),
    );
  }

  Widget _previewRow(BuildContext context, String label, int coins, Color color, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        if (icon != null) ...[
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
        ],
        Expanded(child: Text(label, style: TextStyle(color: AppColors.getTextSecondary(context), fontSize: 12))),
        CoinBadge(coins: coins, fontSize: 12),
      ]),
    );
  }
}
