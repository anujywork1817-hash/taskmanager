import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import 'app_widgets.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback? onTap;
  final VoidCallback? onStart;
  final VoidCallback? onComplete;
  final bool showAssignee;
  final bool compact;

  const TaskCard({
    super.key,
    required this.task,
    this.onTap,
    this.onStart,
    this.onComplete,
    this.showAssignee = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pColor = priorityColor(task.priority);
    final now = DateTime.now();
    final hoursLeft = task.deadline.difference(now).inHours;
    final daysLeft = task.deadline.difference(now).inDays;

    final borderColor = task.isOverdue
        ? AppColors.error.withAlpha(isDark ? 100 : 140)
        : task.isDueSoon
            ? AppColors.warning.withAlpha(isDark ? 80 : 120)
            : task.isCompleted
                ? AppColors.success.withAlpha(isDark ? 40 : 80)
                : AppColors.getBorder(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.getCard(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: task.isOverdue 
                  ? AppColors.error.withAlpha(isDark ? 20 : 10) 
                  : Colors.black.withAlpha(isDark ? 40 : 8),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Column(
          children: [
            // Priority strip
            Container(
              height: 3,
              decoration: BoxDecoration(
                color: pColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header row ────────────────────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                PriorityChip(priority: task.priority),
                                StatusChip(status: task.status),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              task.title,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: task.isCompleted
                                    ? AppColors.getTextMuted(context)
                                    : AppColors.getTextPrimary(context),
                                decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                decorationColor: AppColors.getTextMuted(context),
                                letterSpacing: -0.2,
                              ),
                            ),
                            if (task.description.isNotEmpty && !compact) ...[
                              const SizedBox(height: 4),
                              Text(
                                task.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.getTextMuted(context),
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (showAssignee && task.assignee != null) ...[
                        const SizedBox(width: 10),
                        Column(children: [
                          UserAvatar(initials: task.assignee!.initials, size: 32),
                          const SizedBox(height: 3),
                          Text(
                            task.assignee!.name.split(' ').first,
                            style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 10),
                          ),
                        ]),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),

                  // ── Deadline row ──────────────────────────────────────────
                  Row(
                    children: [
                      Icon(
                        task.isCompleted
                            ? Icons.check_circle_rounded
                            : task.isOverdue
                                ? Icons.error_rounded
                                : Icons.schedule_rounded,
                        size: 13,
                        color: task.isCompleted
                            ? AppColors.success
                            : task.isOverdue
                                ? AppColors.error
                                : task.isDueSoon
                                    ? AppColors.warning
                                    : AppColors.getTextMuted(context),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          task.isCompleted
                              ? 'Done ${DateFormat('MMM d, yyyy').format(task.completedAt!)}'
                              : task.isOverdue
                                  ? 'Overdue since ${DateFormat('MMM d').format(task.deadline)}'
                                  : hoursLeft < 24
                                      ? '${hoursLeft}h left · ${DateFormat('MMM d, h:mm a').format(task.deadline)}'
                                      : '${daysLeft}d left · ${DateFormat('MMM d').format(task.deadline)}',
                          style: TextStyle(
                            fontSize: 11,
                            color: task.isCompleted
                                ? AppColors.success
                                : task.isOverdue
                                    ? AppColors.error
                                    : task.isDueSoon
                                        ? AppColors.warning
                                        : AppColors.getTextMuted(context),
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (task.tagList.isNotEmpty)
                        ...task.tagList.take(2).map((t) => Container(
                              margin: const EdgeInsets.only(left: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withAlpha(22),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(t,
                                  style: const TextStyle(
                                    color: AppColors.primaryLight,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                  )),
                            )),
                    ],
                  ),

                  // ── Coin result (completed) ────────────────────────────────
                  if (task.isCompleted) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: task.earlyBonus
                            ? AppColors.gold.withAlpha(22)
                            : task.pointsDeducted > 0
                                ? AppColors.error.withAlpha(18)
                                : AppColors.success.withAlpha(18),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: task.earlyBonus
                              ? AppColors.gold.withAlpha(60)
                              : task.pointsDeducted > 0
                                  ? AppColors.error.withAlpha(50)
                                  : AppColors.success.withAlpha(50),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            task.earlyBonus
                                ? Icons.bolt_rounded
                                : task.pointsDeducted > 0
                                    ? Icons.timer_off_rounded
                                    : Icons.toll_rounded,
                            size: 14,
                            color: task.earlyBonus
                                ? AppColors.gold
                                : task.pointsDeducted > 0
                                    ? AppColors.error
                                    : AppColors.success,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            task.earlyBonus
                                ? 'Early bonus! +${task.netCoins} coins'
                                : task.pointsDeducted > 0
                                    ? '+${task.coinsRewarded} − ${task.pointsDeducted} = ${task.netCoins} coins (late)'
                                    : '+${task.netCoins} coins earned',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: task.earlyBonus
                                  ? AppColors.gold
                                  : task.pointsDeducted > 0
                                      ? AppColors.error
                                      : AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // ── Action buttons ─────────────────────────────────────────
                  if (!task.isCompleted && (onStart != null || onComplete != null)) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (task.isPending && onStart != null)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: onStart,
                              icon: const Icon(Icons.play_arrow_rounded, size: 15),
                              label: const Text('Start', style: TextStyle(fontSize: 12)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.info,
                                side: BorderSide(color: AppColors.info.withAlpha(80)),
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                        if (task.isPending && onStart != null && onComplete != null)
                          const SizedBox(width: 8),
                        if ((task.isInProgress || task.isOverdue || task.isPending) &&
                            onComplete != null)
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: onComplete,
                              icon: const Icon(Icons.check_rounded, size: 15),
                              label: const Text('Complete', style: TextStyle(fontSize: 12)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.success,
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                                elevation: 0,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
