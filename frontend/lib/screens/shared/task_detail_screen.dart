import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/app_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/app_widgets.dart';
import '../admin/create_task_screen.dart';

class TaskDetailScreen extends StatefulWidget {
  final int taskId;
  final VoidCallback? onUpdated;

  const TaskDetailScreen({super.key, required this.taskId, this.onUpdated});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  Task? _task;
  bool _loading = true;
  bool _acting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _task = await ApiService.getTask(widget.taskId);
    } catch (_) {}
    setState(() => _loading = false);
  }

  Future<void> _start() async {
    setState(() => _acting = true);
    try {
      _task = await ApiService.startTask(widget.taskId);
      widget.onUpdated?.call();
      setState(() {});
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    }
    setState(() => _acting = false);
  }

  Future<void> _complete() async {
    final notes = await _showCompleteDialog();
    if (notes == null) return;
    setState(() => _acting = true);
    try {
      final result = await ApiService.completeTask(widget.taskId, completionNotes: notes);
      final net = result['net'] as int? ?? 0;
      final earlyBonus = result['early_bonus'] as bool? ?? false;
      final deducted = result['deducted'] as int? ?? 0;
      if (mounted) {
        context.read<AppProvider>().refreshUser();
        _task = await ApiService.getTask(widget.taskId);
        widget.onUpdated?.call();
        setState(() {});
        _showRewardSheet(net, earlyBonus, deducted);
      }
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    }
    setState(() => _acting = false);
  }

  Future<String?> _showCompleteDialog() {
    final task = _task!;
    final notesCtrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.getCard(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Mark as Complete',
            style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: task.isOverdue ? AppColors.error.withAlpha(18) : AppColors.success.withAlpha(18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: task.isOverdue
                      ? AppColors.error.withAlpha(60)
                      : AppColors.success.withAlpha(60),
                ),
              ),
              child: Row(children: [
                Icon(
                  task.isOverdue ? Icons.warning_amber_rounded : Icons.bolt_rounded,
                  color: task.isOverdue ? AppColors.error : AppColors.gold,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  task.isOverdue
                      ? 'Task is overdue — coins will be deducted for late submission.'
                      : 'Completing on time earns full coins. 24h+ early = bonus!',
                  style: TextStyle(
                    color: task.isOverdue ? AppColors.error : AppColors.success,
                    fontSize: 12,
                  ),
                )),
              ]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: notesCtrl,
              maxLines: 4,
              style: TextStyle(color: AppColors.getTextPrimary(context), fontSize: 13),
              decoration: InputDecoration(
                labelText: 'Completion notes (optional)',
                alignLabelWithHint: true,
                hintText: 'What did you accomplish? Any blockers, blockers resolved, or handoff notes…',
                hintStyle: TextStyle(color: AppColors.getTextMuted(context), fontSize: 12),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: AppColors.getTextMuted(context))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, notesCtrl.text.trim()),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  void _showRewardSheet(int net, bool earlyBonus, int deducted) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.getCard(context),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: earlyBonus
                    ? AppColors.gold.withAlpha(28)
                    : AppColors.success.withAlpha(28),
              ),
              child: Icon(
                earlyBonus ? Icons.bolt_rounded : Icons.check_circle_rounded,
                color: earlyBonus ? AppColors.gold : AppColors.success,
                size: 48,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              earlyBonus ? '⚡ Early Bonus!' : 'Task Complete!',
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.getTextPrimary(context)),
            ),
            const SizedBox(height: 6),
            Text(
              earlyBonus
                  ? 'Completed 24h+ before deadline'
                  : deducted > 0
                      ? 'Completed late — some coins deducted'
                      : 'Completed on time',
              style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            CoinBadge(coins: net, fontSize: 24),
            const SizedBox(height: 8),
            Text('coins added to your balance',
                style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 13)),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Awesome! 🎉',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.error : AppColors.success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AppProvider>().user;
    final isAdmin = me?.isAdmin ?? false;

    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      appBar: AppBar(
        title: const Text('Task Details'),
        actions: [
          if (_task != null && isAdmin && !_task!.isCompleted)
            IconButton(
              icon: const Icon(Icons.edit_rounded),
              tooltip: 'Edit task',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CreateTaskScreen(task: _task),
                ),
              ).then((_) => _load()),
            ),
          if (_task != null && !_task!.isCompleted)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _load,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _task == null
              ? const EmptyState(icon: Icons.error_outline, title: 'Task not found')
              : _buildContent(me),
    );
  }

  Widget _buildContent(User? me) {
    final task = _task!;
    final canAct = me?.isAdmin == true || task.assigneeId == me?.id;
    final pColor = priorityColor(task.priority);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header card ──────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [pColor.withAlpha(28), AppColors.getCard(context)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: pColor.withAlpha(60)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    PriorityChip(priority: task.priority),
                    StatusChip(status: task.status),
                    if (task.earlyBonus)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withAlpha(28),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.gold.withAlpha(80)),
                        ),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.bolt_rounded, color: AppColors.gold, size: 12),
                          SizedBox(width: 3),
                          Text('Early bonus',
                              style: TextStyle(color: AppColors.gold, fontSize: 10, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    if (task.isOverdue && !task.isCompleted)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.error.withAlpha(28),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.error.withAlpha(80)),
                        ),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.warning_rounded, color: AppColors.error, size: 12),
                          SizedBox(width: 3),
                          Text('Overdue',
                              style: TextStyle(color: AppColors.error, fontSize: 10, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(task.title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.getTextPrimary(context),
                      letterSpacing: -0.3,
                    )),
                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(task.description,
                      style: TextStyle(
                        color: AppColors.getTextSecondary(context),
                        fontSize: 14,
                        height: 1.5,
                      )),
                ],
                if (task.tagList.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: task.tagList
                        .map((t) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withAlpha(22),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(t,
                                  style: const TextStyle(color: AppColors.primaryLight, fontSize: 11)),
                            ))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Admin notes to employee ──────────────────────────────────────
          if (task.notes.isNotEmpty) ...[
            GlassCard(
              borderColor: AppColors.primary.withAlpha(50),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(22),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.sticky_note_2_rounded, color: AppColors.primary, size: 15),
                  ),
                  const SizedBox(width: 10),
                  Text('Notes from Admin',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.getTextPrimary(context))),
                ]),
                const SizedBox(height: 12),
                Text(task.notes,
                    style: TextStyle(color: AppColors.getTextSecondary(context), fontSize: 13, height: 1.6)),
              ]),
            ),
            const SizedBox(height: 12),
          ],

          // ── Timeline card ────────────────────────────────────────────────
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Timeline',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.getTextPrimary(context))),
                const SizedBox(height: 16),
                _TimelineEvent(
                  icon: Icons.add_task_rounded,
                  color: AppColors.primary,
                  label: 'Task Created',
                  time: task.createdAt,
                  isFirst: true,
                ),
                _TimelineEvent(
                  icon: Icons.play_circle_rounded,
                  color: AppColors.info,
                  label: 'Work Started',
                  time: task.startedAt,
                  placeholder: 'Not started yet',
                ),
                _TimelineEvent(
                  icon: Icons.flag_rounded,
                  color: AppColors.warning,
                  label: 'Deadline',
                  time: task.deadline,
                  isDeadline: true,
                  isPast: task.deadline.isBefore(DateTime.now()),
                ),
                _TimelineEvent(
                  icon: task.isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.hourglass_empty_rounded,
                  color: task.isCompleted ? AppColors.success : AppColors.getTextMuted(context),
                  label: task.isCompleted ? 'Completed' : 'Completion',
                  time: task.completedAt,
                  placeholder: 'Pending',
                  isLast: true,
                ),
                if (task.workDuration != null) ...[
                  Divider(color: AppColors.getBorder(context), height: 24),
                  Row(children: [
                    Icon(Icons.timer_outlined, size: 14, color: AppColors.getTextMuted(context)),
                    const SizedBox(width: 6),
                    Text(
                      'Work time: ${_formatDuration(task.workDuration!)}',
                      style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 13),
                    ),
                  ]),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── People card ──────────────────────────────────────────────────
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('People',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.getTextPrimary(context))),
                const SizedBox(height: 14),
                if (task.assignee != null)
                  _PersonRow(label: 'Assigned to', user: task.assignee!),
                if (task.assignedBy != null) ...[
                  const SizedBox(height: 12),
                  _PersonRow(label: 'Assigned by', user: task.assignedBy!),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // ── Completion notes card ─────────────────────────────────────────
          if (task.isCompleted && task.completionNotes.isNotEmpty) ...[
            GlassCard(
              borderColor: AppColors.info.withAlpha(60),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.info.withAlpha(22),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.notes_rounded, color: AppColors.info, size: 15),
                  ),
                  const SizedBox(width: 10),
                  Text('Completion Notes',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.getTextPrimary(context))),
                ]),
                const SizedBox(height: 12),
                Text(task.completionNotes,
                    style: TextStyle(color: AppColors.getTextSecondary(context), fontSize: 13, height: 1.6)),
              ]),
            ),
            const SizedBox(height: 12),
          ],

          // ── Coins card ────────────────────────────────────────────────────
          if (task.isCompleted)
            GlassCard(
              borderColor: task.earlyBonus ? AppColors.gold.withAlpha(80) : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Coin Result',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.getTextPrimary(context))),
                  const SizedBox(height: 14),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    _CoinResult(label: 'Earned', value: task.coinsRewarded, color: AppColors.success),
                    if (task.pointsDeducted > 0)
                      _CoinResult(label: 'Deducted', value: task.pointsDeducted, color: AppColors.error),
                    _CoinResult(
                      label: 'Net Coins',
                      value: task.netCoins,
                      color: task.netCoins >= 0 ? AppColors.gold : AppColors.error,
                    ),
                  ]),
                ],
              ),
            ),

          // ── Action buttons ────────────────────────────────────────────────
          if (!task.isCompleted && canAct) ...[
            const SizedBox(height: 20),
            if (task.isPending && !_acting)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _start,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start Working on This Task'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.info,
                    side: const BorderSide(color: AppColors.info),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _acting ? null : _complete,
                icon: _acting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(_acting ? 'Processing…' : 'Mark as Complete'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.success,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
              ),
            ),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    if (d.inDays > 0) return '${d.inDays}d ${d.inHours % 24}h';
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes % 60}m';
    return '${d.inMinutes}m';
  }
}

// ─── Timeline event ───────────────────────────────────────────────────────────
class _TimelineEvent extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final DateTime? time;
  final String? placeholder;
  final bool isFirst;
  final bool isLast;
  final bool isDeadline;
  final bool isPast;

  const _TimelineEvent({
    required this.icon,
    required this.color,
    required this.label,
    this.time,
    this.placeholder,
    this.isFirst = false,
    this.isLast = false,
    this.isDeadline = false,
    this.isPast = false,
  });

  @override
  Widget build(BuildContext context) {
    final hasTime = time != null;
    final effectiveColor = hasTime ? color : AppColors.getTextMuted(context);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                if (!isFirst)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      color: AppColors.getBorder(context),
                      margin: const EdgeInsets.only(bottom: 4),
                    ),
                  ),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: effectiveColor.withAlpha(22),
                    border: Border.all(color: effectiveColor.withAlpha(80), width: 1.5),
                  ),
                  child: Icon(icon, size: 14, color: effectiveColor),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      color: AppColors.getBorder(context),
                      margin: const EdgeInsets.only(top: 4),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: hasTime ? AppColors.getTextSecondary(context) : AppColors.getTextMuted(context),
                      ),
                    ),
                    if (isDeadline && isPast && time != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.error.withAlpha(22),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('Past',
                            style: TextStyle(
                              color: AppColors.error,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            )),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 2),
                  Text(
                    hasTime
                        ? DateFormat('EEE, MMM d yyyy • h:mm a').format(time!.toLocal())
                        : (placeholder ?? '—'),
                    style: TextStyle(
                      fontSize: 13,
                      color: hasTime ? AppColors.getTextPrimary(context) : AppColors.getTextMuted(context),
                      fontWeight: hasTime ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Person row ───────────────────────────────────────────────────────────────
class _PersonRow extends StatelessWidget {
  final String label;
  final User user;

  const _PersonRow({required this.label, required this.user});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      UserAvatar(initials: user.initials, size: 36),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(user.name,
              style: TextStyle(
                color: AppColors.getTextPrimary(context),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              )),
          Text(label, style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11)),
        ]),
      ),
      if (user.department.isNotEmpty)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.secondary.withAlpha(18),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(user.department,
              style: const TextStyle(color: AppColors.secondary, fontSize: 11)),
        ),
    ]);
  }
}

// ─── Coin result ──────────────────────────────────────────────────────────────
class _CoinResult extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _CoinResult({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(label, style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11)),
      const SizedBox(height: 4),
      Text('$value',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: color)),
      Text('coins', style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11)),
    ]);
  }
}
