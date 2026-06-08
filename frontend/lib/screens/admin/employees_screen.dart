import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/app_widgets.dart';
import '../shared/task_detail_screen.dart';
import '../../widgets/task_card.dart';
import 'work_logs_screen.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  List<User> _users = [];
  bool _loading = true;
  String? _error;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      _users = await ApiService.getUsers();
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) setState(() => _loading = false);
  }

  List<User> get _filtered => _users.where((u) =>
    u.name.toLowerCase().contains(_search.toLowerCase()) ||
    u.email.toLowerCase().contains(_search.toLowerCase()) ||
    u.department.toLowerCase().contains(_search.toLowerCase())).toList();

  void _openCreate() {
    Navigator.push(context,
      MaterialPageRoute(builder: (_) => const CreateEmployeeScreen()),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        backgroundColor: AppColors.secondary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Employee', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 4,
      ),
      appBar: AppBar(
        backgroundColor: AppColors.getBg(context),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Team'),
          if (_users.isNotEmpty)
            Text('${_users.length} member${_users.length == 1 ? '' : 's'}',
                style: TextStyle(fontSize: 11, color: AppColors.getTextMuted(context), fontWeight: FontWeight.w400)),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WorkLogsScreen())),
            tooltip: 'Work Logs',
          ),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            style: TextStyle(color: AppColors.getTextPrimary(context)),
            decoration: InputDecoration(
              hintText: 'Search by name, email or department…',
              prefixIcon: Icon(Icons.search_rounded, color: AppColors.getTextMuted(context), size: 20),
              suffixIcon: _search.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear_rounded, size: 18, color: AppColors.getTextMuted(context)),
                      onPressed: () => setState(() => _search = ''))
                  : null,
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : _error != null
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.wifi_off_rounded, color: AppColors.getTextMuted(context), size: 48),
                      const SizedBox(height: 16),
                      Text('Failed to load team', style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      ElevatedButton(onPressed: _load, child: const Text('Retry')),
                    ]))
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.primary,
                      child: _filtered.isEmpty
                          ? CustomScrollView(slivers: [
                              SliverFillRemaining(
                                child: EmptyState(
                                  icon: Icons.people_outline_rounded,
                                  title: _search.isNotEmpty ? 'No results for "$_search"' : 'No employees yet',
                                  subtitle: _search.isEmpty ? 'Tap + to add your first employee' : null,
                                ),
                              ),
                            ])
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                              itemCount: _filtered.length,
                              itemBuilder: (ctx, i) => _EmployeeTile(
                                user: _filtered[i],
                                onTap: () => Navigator.push(context,
                                  MaterialPageRoute(builder: (_) => EmployeeDetailScreen(user: _filtered[i])),
                                ).then((_) => _load()),
                              ),
                            ),
                    ),
        ),
      ]),
    );
  }
}

class _EmployeeTile extends StatelessWidget {
  final User user;
  final VoidCallback onTap;
  const _EmployeeTile({required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.getCard(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.getBorder(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(Theme.of(context).brightness == Brightness.dark ? 40 : 8),
              blurRadius: 8,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: Row(children: [
          UserAvatar(initials: user.initials, size: 46),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user.name, style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 2),
            Text(user.email, style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 12)),
            if (user.department.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(user.department, style: const TextStyle(color: AppColors.secondary, fontSize: 12, fontWeight: FontWeight.w500)),
            ],
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            CoinBadge(coins: user.totalCoins, fontSize: 13),
            const SizedBox(height: 4),
            Icon(Icons.chevron_right_rounded, color: AppColors.getTextMuted(context), size: 18),
          ]),
        ]),
      ),
    );
  }
}

// ─── Employee detail ─────────────────────────────────────────────────────────
class EmployeeDetailScreen extends StatefulWidget {
  final User user;
  const EmployeeDetailScreen({super.key, required this.user});

  @override
  State<EmployeeDetailScreen> createState() => _EmployeeDetailScreenState();
}

class _EmployeeDetailScreenState extends State<EmployeeDetailScreen>
    with SingleTickerProviderStateMixin {
  List<Task> _tasks = [];
  List<CoinTransaction> _history = [];
  bool _loading = true;
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.getTasks(assigneeId: widget.user.id),
        ApiService.getCoinHistory(userId: widget.user.id),
      ]);
      if (mounted) {
        setState(() {
          _tasks = results[0] as List<Task>;
          _history = results[1] as List<CoinTransaction>;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deactivate() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.getCard(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Remove Employee', style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w700)),
        content: Text(
          'Deactivate ${widget.user.name}?\nThey will lose access immediately.',
          style: TextStyle(color: AppColors.getTextSecondary(context), height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Cancel', style: TextStyle(color: AppColors.getTextMuted(context)))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      try {
        await ApiService.deactivateUser(widget.user.id);
        if (mounted) { Navigator.pop(context, true); }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _tasks.where((t) => t.isCompleted).length;
    final inProg = _tasks.where((t) => t.isInProgress).length;
    final pending = _tasks.where((t) => t.isPending).length;
    final overdue = _tasks.where((t) => t.isOverdue && !t.isCompleted).length;
    final onTime = _tasks.where((t) => t.isCompleted && t.completedAt != null && t.completedAt!.isBefore(t.deadline)).length;

    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      appBar: AppBar(
        title: Text(widget.user.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_off_rounded, color: AppColors.error),
            onPressed: _deactivate,
            tooltip: 'Deactivate employee',
          ),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          indicatorSize: TabBarIndicatorSize.label,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.getTextMuted(context),
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: const [Tab(text: 'Overview'), Tab(text: 'Tasks')],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : TabBarView(controller: _tabCtrl, children: [
              // ── Overview tab ──
              RefreshIndicator(
                onRefresh: _load,
                color: AppColors.primary,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // Hero card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primary.withAlpha(40), AppColors.getCard(context)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.primary.withAlpha(60)),
                      ),
                      child: Row(children: [
                        UserAvatar(initials: widget.user.initials, size: 64),
                        const SizedBox(width: 16),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(widget.user.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.getTextPrimary(context))),
                          const SizedBox(height: 2),
                          Text(widget.user.email, style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 12)),
                          if (widget.user.department.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Row(children: [
                              const Icon(Icons.business_outlined, size: 12, color: AppColors.secondary),
                              const SizedBox(width: 4),
                              Text(widget.user.department, style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w600, fontSize: 13)),
                            ]),
                          ],
                        ])),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          CoinBadge(coins: widget.user.totalCoins, fontSize: 16),
                          const SizedBox(height: 4),
                          Text('total coins', style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 10)),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    // Stats grid
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.05,
                      children: [
                        StatTile(label: 'Completed', value: '$done', icon: Icons.check_circle_rounded, color: AppColors.success),
                        StatTile(label: 'In Progress', value: '$inProg', icon: Icons.timelapse_rounded, color: AppColors.info),
                        StatTile(label: 'Pending', value: '$pending', icon: Icons.pending_rounded, color: AppColors.warning),
                        StatTile(label: 'Overdue', value: '$overdue', icon: Icons.error_rounded, color: AppColors.error),
                        StatTile(label: 'On Time', value: '$onTime', icon: Icons.timer_rounded, color: AppColors.secondary),
                        StatTile(
                          label: 'On-Time %',
                          value: done > 0 ? '${(onTime / done * 100).toStringAsFixed(0)}%' : '—',
                          icon: Icons.percent_rounded,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const SectionHeader(title: 'Coin History'),
                    const SizedBox(height: 12),
                    if (_history.isEmpty)
                      const EmptyState(icon: Icons.toll_rounded, title: 'No coin history yet',
                          subtitle: 'Coins appear when tasks are completed')
                    else
                      ..._history.map((tx) => _CoinTile(tx: tx)),
                    const SizedBox(height: 80),
                  ]),
                ),
              ),
              // ── Tasks tab ──
              RefreshIndicator(
                onRefresh: _load,
                color: AppColors.primary,
                child: _tasks.isEmpty
                    ? const EmptyState(icon: Icons.assignment_outlined, title: 'No tasks assigned',
                        subtitle: 'Create a task and assign it to this employee')
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                        itemCount: _tasks.length,
                        itemBuilder: (ctx, i) => TaskCard(
                          task: _tasks[i],
                          onTap: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: _tasks[i].id, onUpdated: _load)),
                          ),
                        ),
                      ),
              ),
            ]),
    );
  }
}

class _CoinTile extends StatelessWidget {
  final CoinTransaction tx;
  const _CoinTile({required this.tx});

  @override
  Widget build(BuildContext context) {
    final isPos = tx.amount >= 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.getCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isPos ? AppColors.success.withAlpha(22) : AppColors.error.withAlpha(22),
            shape: BoxShape.circle,
          ),
          child: Icon(isPos ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
              color: isPos ? AppColors.success : AppColors.error, size: 14),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tx.description, style: TextStyle(color: AppColors.getTextPrimary(context), fontSize: 13, fontWeight: FontWeight.w500)),
          Text(_fmtDate(tx.createdAt), style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 11)),
        ])),
        Text('${isPos ? '+' : ''}${tx.amount}',
            style: TextStyle(color: isPos ? AppColors.gold : AppColors.error, fontWeight: FontWeight.w800, fontSize: 16)),
      ]),
    );
  }

  String _fmtDate(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${d.day}/${d.month}/${d.year}';
  }
}

// ─── Create Employee ──────────────────────────────────────────────────────────
class CreateEmployeeScreen extends StatefulWidget {
  const CreateEmployeeScreen({super.key});

  @override
  State<CreateEmployeeScreen> createState() => _CreateEmployeeScreenState();
}

class _CreateEmployeeScreenState extends State<CreateEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();
  bool _saving = false;
  bool _obscure = true;

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _passCtrl.dispose(); _deptCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ApiService.createEmployee({
        'name': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'password': _passCtrl.text,
        'department': _deptCtrl.text.trim(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Text('${_nameCtrl.text.trim()} added successfully'),
          ]),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      appBar: AppBar(title: const Text('Add Employee')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Header
            Center(child: Column(children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.secondary.withAlpha(22),
                  border: Border.all(color: AppColors.secondary.withAlpha(60)),
                ),
                child: const Icon(Icons.person_add_rounded, color: AppColors.secondary, size: 36),
              ),
              const SizedBox(height: 12),
              Text('Create Employee Account',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.getTextPrimary(context))),
              const SizedBox(height: 4),
              Text('They will use these credentials to sign in',
                  style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 13)),
            ])),
            const SizedBox(height: 32),
            _FieldLabel('Full Name'),
            TextFormField(
              controller: _nameCtrl,
              style: TextStyle(color: AppColors.getTextPrimary(context)),
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'e.g. John Smith',
                prefixIcon: Icon(Icons.person_outline_rounded, color: AppColors.getTextMuted(context), size: 18),
              ),
              validator: (v) => v!.trim().isEmpty ? 'Name is required' : null,
            ),
            const SizedBox(height: 16),
            _FieldLabel('Work Email'),
            TextFormField(
              controller: _emailCtrl,
              style: TextStyle(color: AppColors.getTextPrimary(context)),
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'john@company.com',
                prefixIcon: Icon(Icons.alternate_email_rounded, color: AppColors.getTextMuted(context), size: 18),
              ),
              validator: (v) {
                if (v!.trim().isEmpty) return 'Email is required';
                if (!v.contains('@') || !v.contains('.')) return 'Enter a valid email';
                return null;
              },
            ),
            const SizedBox(height: 16),
            _FieldLabel('Department (optional)'),
            TextFormField(
              controller: _deptCtrl,
              style: TextStyle(color: AppColors.getTextPrimary(context)),
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'Engineering, Design, Marketing…',
                prefixIcon: Icon(Icons.business_outlined, color: AppColors.getTextMuted(context), size: 18),
              ),
            ),
            const SizedBox(height: 16),
            _FieldLabel('Temporary Password'),
            TextFormField(
              controller: _passCtrl,
              obscureText: _obscure,
              style: TextStyle(color: AppColors.getTextPrimary(context)),
              decoration: InputDecoration(
                hintText: 'Min. 6 characters',
                prefixIcon: Icon(Icons.lock_outline_rounded, color: AppColors.getTextMuted(context), size: 18),
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: AppColors.getTextMuted(context), size: 18),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) => v!.length < 6 ? 'Minimum 6 characters' : null,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.info.withAlpha(15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.info.withAlpha(50)),
              ),
              child: const Row(children: [
                Icon(Icons.info_outline_rounded, color: AppColors.info, size: 16),
                SizedBox(width: 8),
                Expanded(child: Text(
                  'Share these credentials with the employee. They can update their password after signing in.',
                  style: TextStyle(color: AppColors.info, fontSize: 12, height: 1.4),
                )),
              ]),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.person_add_rounded),
                label: Text(_saving ? 'Creating…' : 'Create Employee Account',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.getTextSecondary(context))),
  );
}
