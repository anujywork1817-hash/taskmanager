import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/app_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/app_widgets.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  PeriodStats? _stats;
  bool _loading = true;
  String _period = 'month';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _stats = await ApiService.getStats(period: _period);
    } catch (_) {}
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final isEmployee = !(context.watch<AppProvider>().user?.isAdmin ?? false);

    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.getBg(context),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Statistics'),
          Text(
            isEmployee ? 'Your performance overview' : 'Team performance overview',
            style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context), fontWeight: FontWeight.w400),
          ),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: PeriodSelector(
            value: _period,
            onChanged: (p) {
              setState(() => _period = p);
              _load();
            },
          ),
        ),
        Expanded(
          child: _loading
              ? _buildSkeleton()
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.primary,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    child: _stats == null
                        ? const EmptyState(icon: Icons.bar_chart_rounded, title: 'No data yet')
                        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            // ── Summary stats ─────────────────────────────────
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 1.35,
                              children: [
                                StatTile(
                                  label: 'Total Tasks',
                                  value: '${_stats!.totalTasks}',
                                  icon: Icons.assignment_rounded,
                                  color: AppColors.primary,
                                ),
                                StatTile(
                                  label: 'Completed',
                                  value: '${_stats!.completedTasks}',
                                  icon: Icons.check_circle_rounded,
                                  color: AppColors.success,
                                  progress: _stats!.totalTasks > 0
                                      ? _stats!.completedTasks / _stats!.totalTasks
                                      : 0,
                                ),
                                StatTile(
                                  label: 'On Time',
                                  value: '${_stats!.onTimeTasks}',
                                  icon: Icons.timer_rounded,
                                  color: AppColors.secondary,
                                ),
                                StatTile(
                                  label: 'Late',
                                  value: '${_stats!.lateTasks}',
                                  icon: Icons.warning_rounded,
                                  color: AppColors.error,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(children: [
                              Expanded(child: StatTile(
                                label: 'Coins Earned',
                                value: '${_stats!.totalCoins}',
                                icon: Icons.toll_rounded,
                                color: AppColors.gold,
                              )),
                              const SizedBox(width: 10),
                              Expanded(child: StatTile(
                                label: 'On-Time Rate',
                                value: '${_stats!.onTimeRate.toStringAsFixed(0)}%',
                                icon: Icons.percent_rounded,
                                color: _stats!.onTimeRate >= 80
                                    ? AppColors.success
                                    : _stats!.onTimeRate >= 50
                                        ? AppColors.warning
                                        : AppColors.error,
                                progress: _stats!.onTimeRate / 100,
                              )),
                            ]),
                            const SizedBox(height: 16),

                            // ── On-time rate gauge ─────────────────────────────
                            _OnTimeGauge(rate: _stats!.onTimeRate),
                            const SizedBox(height: 12),

                            // ── Status breakdown ───────────────────────────────
                            _StatusBreakdown(stats: _stats!),
                            const SizedBox(height: 12),

                            // ── Monthly chart ──────────────────────────────────
                            if (_stats!.monthlyPerformance.isNotEmpty) ...[
                              _MonthlyChart(data: _stats!.monthlyPerformance),
                              const SizedBox(height: 12),
                              _MonthlyTable(data: _stats!.monthlyPerformance),
                            ],
                          ]),
                  ),
                ),
        ),
      ]),
    );
  }

  Widget _buildSkeleton() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      child: Column(children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.35,
          children: List.generate(4, (_) =>
            const SkeletonBox(width: double.infinity, height: 90, radius: 18)),
        ),
        const SizedBox(height: 10),
        const Row(children: [
          Expanded(child: SkeletonBox(width: double.infinity, height: 90, radius: 18)),
          SizedBox(width: 10),
          Expanded(child: SkeletonBox(width: double.infinity, height: 90, radius: 18)),
        ]),
        const SizedBox(height: 16),
        const SkeletonBox(width: double.infinity, height: 110, radius: 18),
      ]),
    );
  }
}

// ─── On-time gauge ─────────────────────────────────────────────────────────────
class _OnTimeGauge extends StatelessWidget {
  final double rate;
  const _OnTimeGauge({required this.rate});

  @override
  Widget build(BuildContext context) {
    final color = rate >= 80
        ? AppColors.success
        : rate >= 50
            ? AppColors.warning
            : AppColors.error;
    final message = rate >= 80
        ? '🎯 Excellent — keep it up!'
        : rate >= 50
            ? '📈 Good, room to improve'
            : '⚠️ Needs attention';

    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('On-Time Completion Rate',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.getTextPrimary(context))),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: rate / 100,
                backgroundColor: color.withAlpha(28),
                valueColor: AlwaysStoppedAnimation(color),
                minHeight: 14,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            '${rate.toStringAsFixed(1)}%',
            style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 20),
          ),
        ]),
        const SizedBox(height: 8),
        Text(
          message,
          style: TextStyle(color: color.withAlpha(200), fontSize: 12),
        ),
      ]),
    );
  }
}

// ─── Status breakdown ──────────────────────────────────────────────────────────
class _StatusBreakdown extends StatelessWidget {
  final PeriodStats stats;
  const _StatusBreakdown({required this.stats});

  @override
  Widget build(BuildContext context) {
    final total = stats.totalTasks;
    if (total == 0) return const SizedBox();

    final items = [
      ('Completed', stats.completedTasks, AppColors.success),
      ('In Progress', stats.inProgressTasks, AppColors.info),
      ('Pending', stats.pendingTasks, AppColors.warning),
      ('Overdue', stats.overdueTasks, AppColors.error),
    ].where((e) => e.$2 > 0).toList();

    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Task Breakdown',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.getTextPrimary(context))),
        const SizedBox(height: 14),
        ...items.map((item) {
          final pct = item.$2 / total;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(children: [
              Row(children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: item.$3, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(item.$1,
                    style: TextStyle(color: AppColors.getTextSecondary(context), fontSize: 13)),
                const Spacer(),
                Text(
                  '${item.$2} (${(pct * 100).toStringAsFixed(0)}%)',
                  style: TextStyle(
                    color: item.$3,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pct,
                  backgroundColor: item.$3.withAlpha(22),
                  valueColor: AlwaysStoppedAnimation(item.$3),
                  minHeight: 6,
                ),
              ),
            ]),
          );
        }),
      ]),
    );
  }
}

// ─── Monthly bar chart ─────────────────────────────────────────────────────────
class _MonthlyChart extends StatelessWidget {
  final List<MonthlyPerformance> data;
  const _MonthlyChart({required this.data});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Monthly Performance',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.getTextPrimary(context))),
        const SizedBox(height: 4),
        Text('Tasks completed per month',
            style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context))),
        const SizedBox(height: 20),
        SizedBox(
          height: 160,
          child: BarChart(BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: data.fold<double>(0, (m, e) => e.tasksDone > m ? e.tasksDone.toDouble() : m) + 2,
            barTouchData: BarTouchData(
              enabled: true,
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => AppColors.getCard(context),
                getTooltipItem: (group, _, rod, __) {
                  final d = data[group.x];
                  return BarTooltipItem(
                    '${d.month}\n',
                    TextStyle(color: AppColors.getTextMuted(context), fontSize: 10),
                    children: [
                      TextSpan(
                        text: '${d.tasksDone} tasks\n',
                        style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w700),
                      ),
                      TextSpan(
                        text: '${d.onTime} on time',
                        style: const TextStyle(color: AppColors.success, fontSize: 10),
                      ),
                    ],
                  );
                },
              ),
            ),
            titlesData: FlTitlesData(
              bottomTitles: AxisTitles(sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, m) {
                  final i = v.toInt();
                  if (i < 0 || i >= data.length) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      data[i].month.split(' ').first,
                      style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 10),
                    ),
                  );
                },
                reservedSize: 24,
              )),
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            gridData: FlGridData(
              drawHorizontalLine: true,
              horizontalInterval: 2,
              getDrawingHorizontalLine: (_) =>
                  FlLine(color: AppColors.getBorder(context), strokeWidth: 1),
              drawVerticalLine: false,
            ),
            borderData: FlBorderData(show: false),
            barGroups: data.asMap().entries.map((e) {
              return BarChartGroupData(x: e.key, barRods: [
                BarChartRodData(
                  toY: e.value.tasksDone.toDouble(),
                  width: 18,
                  borderRadius: BorderRadius.circular(4),
                  rodStackItems: [
                    BarChartRodStackItem(0, e.value.onTime.toDouble(), AppColors.success),
                    if (e.value.late > 0)
                      BarChartRodStackItem(
                        e.value.onTime.toDouble(),
                        e.value.tasksDone.toDouble(),
                        AppColors.error,
                      ),
                  ],
                ),
              ]);
            }).toList(),
          )),
        ),
        const SizedBox(height: 12),
        Row(children: [
          _Legend(color: AppColors.success, label: 'On Time'),
          const SizedBox(width: 16),
          _Legend(color: AppColors.error, label: 'Late'),
        ]),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(children: [
    Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
    ),
    const SizedBox(width: 5),
    Text(label, style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 12)),
  ]);
}

// ─── Monthly table ─────────────────────────────────────────────────────────────
class _MonthlyTable extends StatelessWidget {
  final List<MonthlyPerformance> data;
  const _MonthlyTable({required this.data});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Monthly Breakdown',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.getTextPrimary(context))),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(flex: 2, child: Text('Month',
              style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11, fontWeight: FontWeight.w600))),
          Expanded(child: Text('Done', textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11, fontWeight: FontWeight.w600))),
          Expanded(child: Text('On Time', textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11, fontWeight: FontWeight.w600))),
          Expanded(child: Text('Coins', textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11, fontWeight: FontWeight.w600))),
          Expanded(child: Text('Rate', textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11, fontWeight: FontWeight.w600))),
        ]),
        Divider(color: AppColors.getBorder(context), height: 12),
        ...data.reversed.map((m) {
          final color = m.onTimeRate >= 80
              ? AppColors.success
              : m.onTimeRate >= 50
                  ? AppColors.warning
                  : AppColors.getTextMuted(context);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Expanded(flex: 2, child: Text(m.month,
                  style: TextStyle(
                    color: AppColors.getTextPrimary(context),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ))),
              Expanded(child: Text('${m.tasksDone}', textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.getTextPrimary(context), fontSize: 12))),
              Expanded(child: Text('${m.onTime}', textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.success,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ))),
              Expanded(child: Text('${m.coinsEarned}', textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ))),
              Expanded(child: Text('${m.onTimeRate.toStringAsFixed(0)}%',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700))),
            ]),
          );
        }),
      ]),
    );
  }
}
