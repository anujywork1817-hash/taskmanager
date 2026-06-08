import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/app_widgets.dart';
import '../../widgets/task_card.dart';
import '../shared/task_detail_screen.dart';
import 'create_task_screen.dart';

class TaskManagementScreen extends StatefulWidget {
  const TaskManagementScreen({super.key});

  @override
  State<TaskManagementScreen> createState() => _TaskManagementScreenState();
}

class _TaskManagementScreenState extends State<TaskManagementScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  late final TextEditingController _searchCtrl;

  List<Task> _tasks = [];
  bool _loading = true;
  String? _error;
  String? _filterPriority;
  String _sortBy = 'deadline'; // 'deadline' | 'priority' | 'created'
  String _search = '';

  static const _statuses = ['all', 'pending', 'in_progress', 'completed', 'overdue'];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _statuses.length, vsync: this);
    _searchCtrl = TextEditingController();
    _tabCtrl.addListener(() {
      if (!_tabCtrl.indexIsChanging) _load();
    });
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final status = _statuses[_tabCtrl.index] == 'all' ? null : _statuses[_tabCtrl.index];
      _tasks = await ApiService.getTasks(status: status, priority: _filterPriority);
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) setState(() => _loading = false);
  }

  List<Task> get _filtered {
    var list = _tasks.where((t) {
      if (_search.isEmpty) return true;
      final q = _search.toLowerCase();
      return t.title.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q) ||
          (t.assignee?.name.toLowerCase().contains(q) ?? false) ||
          t.tags.toLowerCase().contains(q);
    }).toList();

    // Sort
    list.sort((a, b) {
      switch (_sortBy) {
        case 'priority':
          const order = {'urgent': 0, 'high': 1, 'medium': 2, 'low': 3};
          return (order[a.priority] ?? 2).compareTo(order[b.priority] ?? 2);
        case 'created':
          return b.createdAt.compareTo(a.createdAt);
        case 'deadline':
        default:
          // Overdue first, then by deadline ascending
          if (a.isOverdue != b.isOverdue) return a.isOverdue ? -1 : 1;
          return a.deadline.compareTo(b.deadline);
      }
    });

    return list;
  }

  void _openCreate() {
    Navigator.push(context,
      MaterialPageRoute(builder: (_) => const CreateTaskScreen()),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Task', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 4,
      ),
      appBar: AppBar(
        backgroundColor: AppColors.getBg(context),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Task Management'),
          if (!_loading && _error == null)
            Text(
              '${filtered.length} task${filtered.length == 1 ? '' : 's'}${_search.isNotEmpty ? ' found' : ''}',
              style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context), fontWeight: FontWeight.w400),
            ),
        ]),
        actions: [
          // Sort
          PopupMenuButton<String>(
            icon: Icon(
              Icons.sort_rounded,
              color: _sortBy != 'deadline' ? AppColors.primary : AppColors.getTextMuted(context),
            ),
            tooltip: 'Sort',
            offset: const Offset(0, 54),
            onSelected: (v) => setState(() => _sortBy = v),
            itemBuilder: (_) => [
              _sortItem('deadline', 'By Deadline', Icons.schedule_rounded),
              _sortItem('priority', 'By Priority', Icons.flag_rounded),
              _sortItem('created', 'By Created', Icons.calendar_today_rounded),
            ],
          ),
          // Priority filter
          IconButton(
            icon: Icon(
              _filterPriority != null ? Icons.filter_alt_rounded : Icons.filter_alt_outlined,
              color: _filterPriority != null ? AppColors.primary : null,
            ),
            onPressed: _showFilter,
            tooltip: 'Filter by priority',
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
            tooltip: 'Refresh',
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(92),
          child: Column(
            children: [
              // Search bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: AppSearchField(
                  hint: 'Search tasks, assignees, tags…',
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _search = v),
                  onClear: () => setState(() => _search = ''),
                ),
              ),
              // Tabs
              TabBar(
                controller: _tabCtrl,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.label,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.getTextMuted(context),
                labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                tabs: _statuses.map((s) => Tab(text: s == 'all' ? 'All' : formatStatus(s))).toList(),
              ),
            ],
          ),
        ),
      ),
      body: _loading
          ? _buildSkeleton()
          : _error != null
              ? _ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.primary,
                  child: filtered.isEmpty
                      ? CustomScrollView(slivers: [
                          SliverFillRemaining(
                            child: EmptyState(
                              icon: Icons.checklist_rounded,
                              title: _search.isNotEmpty
                                  ? 'No results for "$_search"'
                                  : 'No tasks',
                              subtitle: _search.isNotEmpty
                                  ? 'Try a different search term'
                                  : _filterPriority != null
                                      ? 'No ${formatPriority(_filterPriority!)} priority tasks'
                                      : 'Tap + to create the first task',
                            ),
                          ),
                        ])
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                          itemCount: filtered.length,
                          itemBuilder: (ctx, i) {
                            final task = filtered[i];
                            return Dismissible(
                              key: Key('t${task.id}'),
                              direction: DismissDirection.endToStart,
                              confirmDismiss: (_) => _confirmDelete(task),
                              onDismissed: (_) => _load(),
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color: AppColors.error.withAlpha(200),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.delete_rounded, color: Colors.white),
                                    SizedBox(height: 4),
                                    Text('Delete',
                                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                              child: TaskCard(
                                task: task,
                                showAssignee: true,
                                onTap: () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) =>
                                      TaskDetailScreen(taskId: task.id, onUpdated: _load)),
                                ),
                              ),
                            );
                          },
                        ),
                ),
    );
  }

  PopupMenuItem<String> _sortItem(String value, String label, IconData icon) {
    final sel = _sortBy == value;
    return PopupMenuItem<String>(
      value: value,
      child: Row(children: [
        Icon(icon, size: 16, color: sel ? AppColors.primary : AppColors.getTextMuted(context)),
        const SizedBox(width: 10),
        Text(label,
            style: TextStyle(
              color: sel ? AppColors.primary : AppColors.getTextPrimary(context),
              fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
            )),
        if (sel) ...[
          const Spacer(),
          const Icon(Icons.check_rounded, size: 16, color: AppColors.primary),
        ],
      ]),
    );
  }

  Widget _buildSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      itemCount: 5,
      itemBuilder: (_, __) => const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: TaskSkeletonCard(),
      ),
    );
  }

  Future<bool> _confirmDelete(Task task) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.getCard(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete Task',
            style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w700)),
        content: Text(
          'Delete "${task.title}"?\nThis action cannot be undone.',
          style: TextStyle(color: AppColors.getTextSecondary(context), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: AppColors.getTextMuted(context))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ApiService.deleteTask(task.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Text('Task "${task.title}" deleted'),
              ]),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.getCard(context),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
        return true;
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Delete failed: $e'), backgroundColor: AppColors.error),
          );
        }
      }
    }
    return false;
  }

  void _showFilter() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.getCard(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Filter by Priority',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.getTextPrimary(context))),
            const Spacer(),
            if (_filterPriority != null)
              TextButton(
                onPressed: () {
                  setState(() => _filterPriority = null);
                  Navigator.pop(context);
                  _load();
                },
                child: const Text('Clear', style: TextStyle(color: AppColors.error)),
              ),
          ]),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [null, 'low', 'medium', 'high', 'urgent'].map((p) {
              final label = p == null ? 'All Priorities' : formatPriority(p);
              final color = p == null ? AppColors.getTextMuted(context) : priorityColor(p);
              final sel = _filterPriority == p;
              return FilterChip(
                label: Text(label,
                    style: TextStyle(
                      color: sel ? color : AppColors.getTextMuted(context),
                      fontWeight: FontWeight.w600,
                    )),
                selected: sel,
                onSelected: (_) {
                  setState(() => _filterPriority = p);
                  Navigator.pop(context);
                  _load();
                },
                selectedColor: color.withAlpha(28),
                checkmarkColor: color,
                backgroundColor: AppColors.getBg(context),
                side: BorderSide(color: sel ? color : AppColors.getBorder(context)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              );
            }).toList(),
          ),
        ]),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.wifi_off_rounded, color: AppColors.getTextMuted(context), size: 48),
      const SizedBox(height: 16),
      Text('Failed to load tasks',
          style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w700, fontSize: 16)),
      const SizedBox(height: 8),
      Text(message,
          style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 13),
          textAlign: TextAlign.center),
      const SizedBox(height: 24),
      ElevatedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Retry')),
    ]),
  );
}
