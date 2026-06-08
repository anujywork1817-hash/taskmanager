import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/app_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/app_widgets.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List<LeaderboardEntry> _entries = [];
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
      _entries = await ApiService.getLeaderboard(period: _period);
    } catch (_) {}
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AppProvider>().user;
    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.getBg(context),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Leaderboard'),
            Text('Top performers this period',
                style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context), fontWeight: FontWeight.w400)),
          ],
        ),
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
              : _entries.isEmpty
                  ? EmptyState(
                      icon: Icons.leaderboard_rounded,
                      title: 'No data yet',
                      subtitle: 'Complete tasks to appear on the leaderboard',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.primary,
                      child: CustomScrollView(slivers: [
                        if (_entries.length >= 3)
                          SliverToBoxAdapter(
                            child: _Podium(entries: _entries.take(3).toList()),
                          ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (ctx, i) => _RankTile(
                                entry: _entries[i],
                                isMe: me?.id == _entries[i].userId,
                              ),
                              childCount: _entries.length,
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 100)),
                      ]),
                    ),
        ),
      ]),
    );
  }

  Widget _buildSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (_, i) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: const SkeletonBox(
          width: double.infinity,
          height: 68,
          radius: 14,
        ),
      ),
    );
  }
}

// ─── Podium ───────────────────────────────────────────────────────────────────
class _Podium extends StatelessWidget {
  final List<LeaderboardEntry> entries;
  const _Podium({required this.entries});

  @override
  Widget build(BuildContext context) {
    // Display order: 2nd (left), 1st (center), 3rd (right)
    final order = entries.length >= 3
        ? [entries[1], entries[0], entries[2]]
        : entries;
    final podiumHeights = [90.0, 120.0, 70.0];
    final rankColors = [AppColors.silver, AppColors.gold, AppColors.bronze];
    final rankLabels = ['2nd', '1st', '3rd'];
    final rankNumbers = [2, 1, 3]; // actual rank numbers for display
    final avatarSizes = [42.0, 56.0, 38.0];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.primary.withAlpha(isDark ? 18 : 12), AppColors.getCard(context)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(order.length, (i) {
          final entry = order[i];
          final c = rankColors[i];
          final podiumH = podiumHeights[i];
          final avatarSz = avatarSizes[i];

          return Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Rank label
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: c.withAlpha(22),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: c.withAlpha(60)),
                  ),
                  child: Text(
                    rankLabels[i],
                    style: TextStyle(
                      color: c,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Avatar with glow
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: c.withAlpha(isDark ? 80 : 40), blurRadius: 12, spreadRadius: 1),
                    ],
                  ),
                  child: UserAvatar(initials: entry.initials, size: avatarSz, color: c),
                ),
                const SizedBox(height: 6),
                // Name
                Text(
                  entry.name.split(' ').first,
                  style: TextStyle(
                    color: AppColors.getTextPrimary(context),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                CoinBadge(coins: entry.totalCoins, fontSize: 10),
                const SizedBox(height: 6),
                // Podium block
                Container(
                  height: podiumH,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [c.withAlpha(60), c.withAlpha(isDark ? 30 : 15)],
                    ),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                    border: Border(
                      left: BorderSide(color: c.withAlpha(80)),
                      right: BorderSide(color: c.withAlpha(80)),
                      top: BorderSide(color: c.withAlpha(80)),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      // Use correct rank number for this position
                      '${rankNumbers[i]}',
                      style: TextStyle(
                        color: c,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

// ─── Rank tile ────────────────────────────────────────────────────────────────
class _RankTile extends StatelessWidget {
  final LeaderboardEntry entry;
  final bool isMe;

  const _RankTile({required this.entry, required this.isMe});

  @override
  Widget build(BuildContext context) {
    Color rankColor = AppColors.getTextMuted(context);
    if (entry.rank == 1) {
      rankColor = AppColors.gold;
    } else if (entry.rank == 2) {
      rankColor = AppColors.silver;
    } else if (entry.rank == 3) {
      rankColor = AppColors.bronze;
    }

    final onTimeColor = entry.onTimeRate >= 80
        ? AppColors.success
        : entry.onTimeRate >= 50
            ? AppColors.warning
            : AppColors.error;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isMe ? AppColors.primary.withAlpha(18) : AppColors.getCard(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isMe ? AppColors.primary.withAlpha(80) : AppColors.getBorder(context),
          width: isMe ? 1.5 : 1,
        ),
      ),
      child: Row(children: [
        // Rank number
        SizedBox(
          width: 36,
          child: entry.rank <= 3
              ? Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: rankColor.withAlpha(22),
                    border: Border.all(color: rankColor.withAlpha(70)),
                  ),
                  child: Center(
                    child: Text(
                      '#${entry.rank}',
                      style: TextStyle(
                        color: rankColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                      ),
                    ),
                  ),
                )
              : Text(
                  '#${entry.rank}',
                  style: TextStyle(
                    color: AppColors.getTextMuted(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
        ),
        UserAvatar(initials: entry.initials, size: 38, color: rankColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                child: Text(
                  entry.name,
                  style: TextStyle(
                    color: AppColors.getTextPrimary(context),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isMe) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withAlpha(40),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text('You',
                      style: TextStyle(
                        color: AppColors.primaryLight,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      )),
                ),
              ],
            ]),
            const SizedBox(height: 3),
            Row(children: [
              Text('${entry.tasksDone} tasks',
                  style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11)),
              const Text(' · ', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
              Text(
                '${entry.onTimeRate.toStringAsFixed(0)}% on time',
                style: TextStyle(
                  color: onTimeColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (entry.late > 0) ...[
                const Text(' · ', style: TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                Text('${entry.late} late',
                    style: const TextStyle(color: AppColors.error, fontSize: 11)),
              ],
            ]),
            if (entry.department.isNotEmpty)
              Text(entry.department,
                  style: const TextStyle(color: AppColors.secondary, fontSize: 11)),
          ]),
        ),
        CoinBadge(coins: entry.totalCoins, fontSize: 13),
      ]),
    );
  }
}
