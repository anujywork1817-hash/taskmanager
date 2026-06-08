import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/app_widgets.dart';

class WorkLogsScreen extends StatefulWidget {
  final int? filterUserId;
  final String? filterUserName;
  const WorkLogsScreen({super.key, this.filterUserId, this.filterUserName});

  @override
  State<WorkLogsScreen> createState() => _WorkLogsScreenState();
}

class _WorkLogsScreenState extends State<WorkLogsScreen> {
  List<WorkLog> _logs = [];
  List<User> _employees = [];
  bool _loading = true;
  DateTime _selectedDate = DateTime.now();
  int? _selectedUserId;

  @override
  void initState() {
    super.initState();
    _selectedUserId = widget.filterUserId;
    _loadEmployees();
    _load();
  }

  Future<void> _loadEmployees() async {
    try {
      _employees = await ApiService.getUsers();
      setState(() {});
    } catch (_) {}
  }

  String get _dateStr => DateFormat('yyyy-MM-dd').format(_selectedDate);

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _logs = await ApiService.getAllWorkLogs(
        date: _dateStr,
        userId: _selectedUserId,
      );
    } catch (_) {}
    setState(() => _loading = false);
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (date != null && mounted) {
      setState(() => _selectedDate = date);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isToday = _dateStr == DateFormat('yyyy-MM-dd').format(DateTime.now());

    return Scaffold(
      backgroundColor: AppColors.getBg(context),
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.filterUserName != null ? '${widget.filterUserName}\'s Logs' : 'Team Work Logs'),
          Text(
            isToday ? 'Today' : DateFormat('EEE, MMM d yyyy').format(_selectedDate),
            style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w500),
          ),
        ]),
        actions: [
          IconButton(icon: const Icon(Icons.calendar_today_rounded), onPressed: _pickDate, tooltip: 'Pick date'),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: Column(
        children: [
          // Filters row
          if (widget.filterUserId == null && _employees.isNotEmpty)
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: const Text('All'),
                      selected: _selectedUserId == null,
                      onSelected: (_) { setState(() => _selectedUserId = null); _load(); },
                      selectedColor: AppColors.primary.withAlpha(40),
                      checkmarkColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _selectedUserId == null ? AppColors.primary : AppColors.getTextMuted(context),
                        fontWeight: _selectedUserId == null ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 12,
                      ),
                      side: BorderSide(color: _selectedUserId == null ? AppColors.primary : AppColors.getBorder(context)),
                    ),
                  ),
                  ..._employees.map((u) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text(u.name.split(' ').first),
                      selected: _selectedUserId == u.id,
                      onSelected: (_) { setState(() => _selectedUserId = u.id); _load(); },
                      selectedColor: AppColors.primary.withAlpha(40),
                      checkmarkColor: AppColors.primary,
                      avatar: CircleAvatar(
                        backgroundColor: AppColors.primary.withAlpha(50),
                        child: Text(u.initials, style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                      labelStyle: TextStyle(
                        color: _selectedUserId == u.id ? AppColors.primary : AppColors.getTextMuted(context),
                        fontWeight: _selectedUserId == u.id ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 12,
                      ),
                      side: BorderSide(color: _selectedUserId == u.id ? AppColors.primary : AppColors.getBorder(context)),
                    ),
                  )),
                ],
              ),
            ),
          // Content
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.primary,
                    child: _logs.isEmpty
                        ? EmptyState(
                            icon: Icons.edit_note_rounded,
                            title: isToday ? 'No logs submitted today' : 'No logs for this date',
                            subtitle: isToday
                                ? 'Employees haven\'t submitted their work log yet'
                                : 'No entries found for ${DateFormat('MMM d, yyyy').format(_selectedDate)}',
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                            itemCount: _logs.length,
                            itemBuilder: (ctx, i) => _WorkLogCard(log: _logs[i]),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _WorkLogCard extends StatelessWidget {
  final WorkLog log;
  const _WorkLogCard({required this.log});

  @override
  Widget build(BuildContext context) {
    DateTime? date;
    try { date = DateTime.parse(log.date); } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.getCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.getBorder(context)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: log.user != null
              ? UserAvatar(initials: log.user!.initials, size: 40)
              : Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(color: AppColors.getBorder(context), shape: BoxShape.circle),
                  child: Icon(Icons.person_rounded, color: AppColors.getTextMuted(context), size: 20),
                ),
          title: Text(
            log.user?.name ?? 'Unknown',
            style: TextStyle(color: AppColors.getTextPrimary(context), fontWeight: FontWeight.w700, fontSize: 13),
          ),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (log.user?.department.isNotEmpty == true)
              Text(log.user!.department, style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 10)),
            Text(
              log.content,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.getTextSecondary(context), fontSize: 11),
            ),
          ]),
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (date != null)
              Text(DateFormat('MMM d').format(date), style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 10)),
            Text(
              DateFormat('h:mm a').format(log.updatedAt.toLocal()),
              style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 10),
            ),
          ]),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Divider(color: AppColors.getBorder(context), height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.getBg(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.getBorder(context)),
              ),
              child: Text(log.content, style: TextStyle(color: AppColors.getTextSecondary(context), fontSize: 13, height: 1.7)),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Submitted ${DateFormat('MMM d, h:mm a').format(log.updatedAt.toLocal())}',
                style: TextStyle(color: AppColors.getTextMuted(context), fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
