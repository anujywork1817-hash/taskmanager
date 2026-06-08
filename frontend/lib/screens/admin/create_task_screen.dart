import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/app_widgets.dart';

class CreateTaskScreen extends StatefulWidget {
  final Task? task;
  const CreateTaskScreen({super.key, this.task});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _priority = 'medium';
  int? _assigneeId;
  DateTime _deadline = DateTime.now().add(const Duration(days: 3));
  List<User> _employees = [];
  bool _loading = false;
  bool _saving = false;

  bool get _isEdit => widget.task != null;

  @override
  void initState() {
    super.initState();
    _loadEmployees();
    if (_isEdit) {
      final t = widget.task!;
      _titleCtrl.text = t.title;
      _descCtrl.text = t.description;
      _priority = t.priority;
      _assigneeId = t.assigneeId;
      _deadline = t.deadline;
      _tagsCtrl.text = t.tags;
      _notesCtrl.text = t.notes;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _tagsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadEmployees() async {
    setState(() => _loading = true);
    try {
      final users = await ApiService.getUsers();
      setState(() {
        _employees = users;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_assigneeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please select an assignee'),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    setState(() => _saving = true);
    try {
      final data = {
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'priority': _priority,
        'assignee_id': _assigneeId,
        'deadline': _deadline.toUtc().toIso8601String(),
        'tags': _tagsCtrl.text.trim(),
        'notes': _notesCtrl.text.trim(),
      };

      if (_isEdit) {
        await ApiService.updateTask(widget.task!.id, data);
      } else {
        await ApiService.createTask(data);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Text('Task ${_isEdit ? 'updated' : 'created'} successfully'),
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

  Future<void> _pickDeadline() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline.isBefore(DateTime.now()) ? DateTime.now() : _deadline,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
      builder: (ctx, child) => Theme(
        data: (isDark ? ThemeData.dark() : ThemeData.light()).copyWith(
          colorScheme: isDark 
            ? const ColorScheme.dark(primary: AppColors.primary, surface: AppColors.darkCard)
            : const ColorScheme.light(primary: AppColors.primary, surface: Colors.white),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_deadline),
      builder: (ctx, child) => Theme(
        data: (isDark ? ThemeData.dark() : ThemeData.light()).copyWith(
          colorScheme: isDark 
            ? const ColorScheme.dark(primary: AppColors.primary, surface: AppColors.darkCard)
            : const ColorScheme.light(primary: AppColors.primary, surface: Colors.white),
        ),
        child: child!,
      ),
    );
    if (time == null) return;
    setState(() =>
        _deadline = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  int _estimateCoins(CoinConfig? config) {
    if (config == null) {
      const base = 10;
      switch (_priority) {
        case 'urgent': return base * 3;
        case 'high': return base * 2;
        case 'low': return base;
        default: return base;
      }
    }
    switch (_priority) {
      case 'urgent': return config.baseCoinsPerTask * config.urgentTaskMultiplier;
      case 'high': return config.baseCoinsPerTask * config.highTaskMultiplier;
      case 'medium': return config.baseCoinsPerTask * config.mediumTaskMultiplier;
      default: return config.baseCoinsPerTask;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      appBar: AppBar(
        backgroundColor: AppColors.getBg(context),
        title: Text(_isEdit ? 'Edit Task' : 'New Task'),
        actions: [
          if (!_saving)
            TextButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_rounded, size: 18),
              label: Text(_isEdit ? 'Update' : 'Create',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                children: [
                  // ── Task Info ──────────────────────────────────────────────
                  _sectionCard(
                    title: 'Task Details',
                    icon: Icons.assignment_outlined,
                    child: Column(children: [
                      FieldLabel('Title', required: true),
                      TextFormField(
                        controller: _titleCtrl,
                        style: TextStyle(color: AppColors.getTextPrimary(context)),
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: 'What needs to be done?',
                          prefixIcon: Icon(Icons.title_rounded, color: AppColors.getTextMuted(context), size: 18),
                        ),
                        validator: (v) => v!.trim().isEmpty ? 'Title is required' : null,
                      ),
                      const SizedBox(height: 14),
                      FieldLabel('Description'),
                      TextFormField(
                        controller: _descCtrl,
                        style: TextStyle(color: AppColors.getTextPrimary(context)),
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: 'Add context, requirements, or acceptance criteria…',
                          alignLabelWithHint: true,
                          prefixIcon: Padding(
                            padding: const EdgeInsets.only(bottom: 40),
                            child: Icon(Icons.description_outlined, color: AppColors.getTextMuted(context), size: 18),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),

                  // ── Priority ───────────────────────────────────────────────
                  _sectionCard(
                    title: 'Priority',
                    icon: Icons.flag_rounded,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(
                        children: ['low', 'medium', 'high', 'urgent'].map((p) {
                          final color = priorityColor(p);
                          final selected = _priority == p;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _priority = p),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: selected ? color.withAlpha(selected ? 50 : 20) : AppColors.getBg(context),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected ? color : AppColors.getBorder(context),
                                    width: selected ? 2 : 1,
                                  ),
                                ),
                                child: Column(children: [
                                  Icon(
                                    p == 'urgent' ? Icons.local_fire_department_rounded
                                        : p == 'high' ? Icons.keyboard_double_arrow_up_rounded
                                        : p == 'medium' ? Icons.drag_handle_rounded
                                        : Icons.keyboard_arrow_down_rounded,
                                    color: selected ? color : AppColors.getTextMuted(context),
                                    size: 16,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    formatPriority(p),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: selected ? color : AppColors.getTextMuted(context),
                                      fontSize: 11,
                                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                    ),
                                  ),
                                ]),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      // Coin estimate
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withAlpha(15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.gold.withAlpha(50)),
                        ),
                        child: Row(children: [
                          const Icon(Icons.toll_rounded, color: AppColors.gold, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            'Estimated reward: ~${_estimateCoins(null)} coins (on time)',
                            style: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),

                  // ── Assignee ───────────────────────────────────────────────
                  _sectionCard(
                    title: 'Assignee',
                    icon: Icons.person_rounded,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      FieldLabel('Assign to', required: true),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.getBg(context),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.getBorder(context)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                            value: _assigneeId,
                            hint: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text('Select team member',
                                  style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 14)),
                            ),
                            isExpanded: true,
                            dropdownColor: AppColors.getCard(context),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            borderRadius: BorderRadius.circular(14),
                            style: TextStyle(color: AppColors.getTextPrimary(context), fontSize: 14),
                            onChanged: (v) => setState(() => _assigneeId = v),
                            items: _employees.map((u) => DropdownMenuItem(
                              value: u.id,
                              child: Row(children: [
                                UserAvatar(initials: u.initials, size: 28),
                                const SizedBox(width: 10),
                                Expanded(child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(u.name,
                                        style: TextStyle(
                                          color: AppColors.getTextPrimary(context),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        )),
                                    if (u.department.isNotEmpty)
                                      Text(u.department,
                                          style: TextStyle(
                                              color: AppColors.getTextMuted(context), fontSize: 11)),
                                  ],
                                )),
                              ]),
                            )).toList(),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),

                  // ── Deadline ───────────────────────────────────────────────
                  _sectionCard(
                    title: 'Deadline',
                    icon: Icons.schedule_rounded,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      // Quick picks
                      Row(children: [
                        _deadlineChip('3 days', 3),
                        const SizedBox(width: 8),
                        _deadlineChip('1 week', 7),
                        const SizedBox(width: 8),
                        _deadlineChip('2 weeks', 14),
                        const SizedBox(width: 8),
                        _deadlineChip('1 month', 30),
                      ]),
                      const SizedBox(height: 12),
                      // Full picker
                      GestureDetector(
                        onTap: _pickDeadline,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.getBg(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.getBorder(context)),
                          ),
                          child: Row(children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withAlpha(22),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.calendar_today_rounded,
                                  color: AppColors.primary, size: 18),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(
                                  DateFormat('EEEE, MMMM d yyyy').format(_deadline),
                                  style: TextStyle(
                                    color: AppColors.getTextPrimary(context),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${DateFormat('h:mm a').format(_deadline)} · ${_daysFromNow()}',
                                  style: TextStyle(
                                    color: AppColors.getTextMuted(context),
                                    fontSize: 12,
                                  ),
                                ),
                              ]),
                            ),
                            Icon(Icons.edit_calendar_rounded,
                                color: AppColors.getTextMuted(context), size: 18),
                          ]),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),

                  // ── Notes to assignee ──────────────────────────────────────
                  _sectionCard(
                    title: 'Notes for Assignee',
                    icon: Icons.sticky_note_2_outlined,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      FieldLabel('Admin notes (visible to employee)'),
                      TextFormField(
                        controller: _notesCtrl,
                        style: TextStyle(color: AppColors.getTextPrimary(context)),
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: 'Any special instructions, context, or handoff notes for the assignee…',
                          alignLabelWithHint: true,
                          prefixIcon: Padding(
                            padding: const EdgeInsets.only(bottom: 40),
                            child: Icon(Icons.notes_rounded, color: AppColors.getTextMuted(context), size: 18),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 12),

                  // ── Tags ───────────────────────────────────────────────────
                  _sectionCard(
                    title: 'Tags',
                    icon: Icons.label_outline_rounded,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      FieldLabel('Tags (comma separated)'),
                      TextFormField(
                        controller: _tagsCtrl,
                        style: TextStyle(color: AppColors.getTextPrimary(context)),
                        decoration: InputDecoration(
                          hintText: 'design, frontend, bug, feature…',
                          prefixIcon: Icon(Icons.tag_rounded, color: AppColors.getTextMuted(context), size: 18),
                        ),
                      ),
                      if (_tagsCtrl.text.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          children: _tagsCtrl.text
                              .split(',')
                              .map((t) => t.trim())
                              .where((t) => t.isNotEmpty)
                              .map((t) => Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withAlpha(22),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(t,
                                        style: const TextStyle(
                                            color: AppColors.primaryLight,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500)),
                                  ))
                              .toList(),
                        ),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 24),

                  // ── Submit button ──────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(width: 18, height: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Icon(_isEdit ? Icons.save_rounded : Icons.add_task_rounded),
                      label: Text(
                        _saving
                            ? (_isEdit ? 'Updating…' : 'Creating…')
                            : (_isEdit ? 'Update Task' : 'Create Task'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.getCard(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(22),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.primary, size: 15),
          ),
          const SizedBox(width: 10),
          Text(title,
              style: TextStyle(
                color: AppColors.getTextSecondary(context),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              )),
        ]),
        const SizedBox(height: 14),
        child,
      ]),
    );
  }

  Widget _deadlineChip(String label, int days) {
    final date = DateTime.now().add(Duration(days: days));
    final isSelected = _deadline.year == date.year &&
        _deadline.month == date.month &&
        _deadline.day == date.day;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _deadline = date.copyWith(
              hour: _deadline.hour,
              minute: _deadline.minute,
            )),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withAlpha(40) : AppColors.getBg(context),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.getBorder(context),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? AppColors.primary : AppColors.getTextMuted(context),
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  String _daysFromNow() {
    final diff = _deadline.difference(DateTime.now());
    if (diff.inDays == 0) return 'Due today';
    if (diff.inDays == 1) return 'Due tomorrow';
    if (diff.inDays < 0) return '${(-diff.inDays)} days ago';
    return 'In ${diff.inDays} days';
  }
}
