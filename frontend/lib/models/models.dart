import 'package:flutter/material.dart';

class User {
  final int id;
  final String name;
  final String email;
  final String role;
  final String department;
  final String avatarUrl;
  final int totalCoins;
  final bool isActive;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.department,
    required this.avatarUrl,
    required this.totalCoins,
    required this.isActive,
  });

  bool get isAdmin => role == 'admin';
  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['ID'] ?? 0,
        name: json['name'] ?? '',
        email: json['email'] ?? '',
        role: json['role'] ?? 'employee',
        department: json['department'] ?? '',
        avatarUrl: json['avatar_url'] ?? '',
        totalCoins: json['total_coins'] ?? 0,
        isActive: json['is_active'] ?? true,
      );
}

class Task {
  final int id;
  final String title;
  final String description;
  final String priority;
  final String status;
  final int assigneeId;
  final User? assignee;
  final User? assignedBy;
  final DateTime deadline;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final int coinsRewarded;
  final int pointsDeducted;
  final String tags;
  final String notes;
  final String completionNotes;
  final bool earlyBonus;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    required this.status,
    required this.assigneeId,
    this.assignee,
    this.assignedBy,
    required this.deadline,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
    required this.coinsRewarded,
    required this.pointsDeducted,
    required this.tags,
    required this.notes,
    required this.completionNotes,
    required this.earlyBonus,
  });

  bool get isCompleted => status == 'completed';
  bool get isPending => status == 'pending';
  bool get isInProgress => status == 'in_progress';
  bool get isOverdue => status == 'overdue';
  bool get isDueSoon {
    if (isCompleted) return false;
    final diff = deadline.difference(DateTime.now());
    return diff.inHours >= 0 && diff.inHours <= 24;
  }

  int get netCoins => coinsRewarded - pointsDeducted;
  Duration? get workDuration {
    if (startedAt == null || completedAt == null) return null;
    return completedAt!.difference(startedAt!);
  }

  List<String> get tagList =>
      tags.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList();

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['ID'] ?? 0,
        title: json['title'] ?? '',
        description: json['description'] ?? '',
        priority: json['priority'] ?? 'medium',
        status: json['status'] ?? 'pending',
        assigneeId: json['assignee_id'] ?? 0,
        assignee:
            json['assignee'] != null ? User.fromJson(json['assignee']) : null,
        assignedBy:
            json['assigned_by'] != null ? User.fromJson(json['assigned_by']) : null,
        deadline: DateTime.parse(json['deadline']),
        createdAt: DateTime.parse(json['CreatedAt']),
        startedAt: json['started_at'] != null
            ? DateTime.parse(json['started_at'])
            : null,
        completedAt: json['completed_at'] != null
            ? DateTime.parse(json['completed_at'])
            : null,
        coinsRewarded: json['coins_rewarded'] ?? 0,
        pointsDeducted: json['points_deducted'] ?? 0,
        tags: json['tags'] ?? '',
        notes: json['notes'] ?? '',
        completionNotes: json['completion_notes'] ?? '',
        earlyBonus: json['early_bonus'] ?? false,
      );
}

class WorkLog {
  final int id;
  final int userId;
  final User? user;
  final String date;
  final String content;
  final DateTime updatedAt;

  WorkLog({
    required this.id,
    required this.userId,
    this.user,
    required this.date,
    required this.content,
    required this.updatedAt,
  });

  factory WorkLog.fromJson(Map<String, dynamic> json) => WorkLog(
        id: json['ID'] ?? 0,
        userId: json['user_id'] ?? 0,
        user: json['user'] != null ? User.fromJson(json['user']) : null,
        date: json['date'] ?? '',
        content: json['content'] ?? '',
        updatedAt: DateTime.parse(json['UpdatedAt']),
      );
}

class CoinTransaction {
  final int id;
  final int userId;
  final int? taskId;
  final int amount;
  final String type;
  final String description;
  final DateTime createdAt;

  CoinTransaction({
    required this.id,
    required this.userId,
    this.taskId,
    required this.amount,
    required this.type,
    required this.description,
    required this.createdAt,
  });

  factory CoinTransaction.fromJson(Map<String, dynamic> json) =>
      CoinTransaction(
        id: json['ID'] ?? 0,
        userId: json['user_id'] ?? 0,
        taskId: json['task_id'],
        amount: json['amount'] ?? 0,
        type: json['type'] ?? 'earn',
        description: json['description'] ?? '',
        createdAt: DateTime.parse(json['CreatedAt']),
      );
}

class CoinConfig {
  int baseCoinsPerTask;
  int earlyCompletionBonus;
  int lateDeductionPerDay;
  int urgentTaskMultiplier;
  int highTaskMultiplier;
  int mediumTaskMultiplier;
  int maxDeductionPercent;
  String officeWifi;
  double officeLat;
  double officeLng;
  double officeRadius;

  CoinConfig({
    required this.baseCoinsPerTask,
    required this.earlyCompletionBonus,
    required this.lateDeductionPerDay,
    required this.urgentTaskMultiplier,
    required this.highTaskMultiplier,
    required this.mediumTaskMultiplier,
    required this.maxDeductionPercent,
    this.officeWifi = '',
    this.officeLat = 0,
    this.officeLng = 0,
    this.officeRadius = 100,
  });

  bool get hasOfficeConfig => officeWifi.isNotEmpty || (officeLat != 0 && officeLng != 0);

  factory CoinConfig.fromJson(Map<String, dynamic> json) => CoinConfig(
        baseCoinsPerTask: json['base_coins_per_task'] ?? 10,
        earlyCompletionBonus: json['early_completion_bonus'] ?? 5,
        lateDeductionPerDay: json['late_deduction_per_day'] ?? 2,
        urgentTaskMultiplier: json['urgent_task_multiplier'] ?? 3,
        highTaskMultiplier: json['high_task_multiplier'] ?? 2,
        mediumTaskMultiplier: json['medium_task_multiplier'] ?? 1,
        maxDeductionPercent: json['max_deduction_percent'] ?? 50,
        officeWifi: json['office_wifi'] ?? '',
        officeLat: (json['office_lat'] ?? 0).toDouble(),
        officeLng: (json['office_lng'] ?? 0).toDouble(),
        officeRadius: (json['office_radius'] ?? 100).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'base_coins_per_task': baseCoinsPerTask,
        'early_completion_bonus': earlyCompletionBonus,
        'late_deduction_per_day': lateDeductionPerDay,
        'urgent_task_multiplier': urgentTaskMultiplier,
        'high_task_multiplier': highTaskMultiplier,
        'medium_task_multiplier': mediumTaskMultiplier,
        'max_deduction_percent': maxDeductionPercent,
        'office_wifi': officeWifi,
        'office_lat': officeLat,
        'office_lng': officeLng,
        'office_radius': officeRadius,
      };
}

class PeriodStats {
  final String period;
  final int totalTasks;
  final int completedTasks;
  final int pendingTasks;
  final int overdueTasks;
  final int inProgressTasks;
  final int onTimeTasks;
  final int lateTasks;
  final int totalCoins;
  final double onTimeRate;
  final List<MonthlyPerformance> monthlyPerformance;

  PeriodStats({
    required this.period,
    required this.totalTasks,
    required this.completedTasks,
    required this.pendingTasks,
    required this.overdueTasks,
    required this.inProgressTasks,
    required this.onTimeTasks,
    required this.lateTasks,
    required this.totalCoins,
    required this.onTimeRate,
    required this.monthlyPerformance,
  });

  factory PeriodStats.fromJson(Map<String, dynamic> json) => PeriodStats(
        period: json['period'] ?? '',
        totalTasks: json['total_tasks'] ?? 0,
        completedTasks: json['completed_tasks'] ?? 0,
        pendingTasks: json['pending_tasks'] ?? 0,
        overdueTasks: json['overdue_tasks'] ?? 0,
        inProgressTasks: json['in_progress_tasks'] ?? 0,
        onTimeTasks: json['on_time_tasks'] ?? 0,
        lateTasks: json['late_tasks'] ?? 0,
        totalCoins: json['total_coins'] ?? 0,
        onTimeRate: (json['on_time_rate'] ?? 0).toDouble(),
        monthlyPerformance: json['monthly_performance'] != null
            ? (json['monthly_performance'] as List)
                .map((e) => MonthlyPerformance.fromJson(e))
                .toList()
            : [],
      );
}

class MonthlyPerformance {
  final String month;
  final int tasksDone;
  final int onTime;
  final int late;
  final int coinsEarned;
  final double onTimeRate;

  MonthlyPerformance({
    required this.month,
    required this.tasksDone,
    required this.onTime,
    required this.late,
    required this.coinsEarned,
    required this.onTimeRate,
  });

  factory MonthlyPerformance.fromJson(Map<String, dynamic> json) =>
      MonthlyPerformance(
        month: json['month'] ?? '',
        tasksDone: json['tasks_done'] ?? 0,
        onTime: json['on_time'] ?? 0,
        late: json['late'] ?? 0,
        coinsEarned: json['coins_earned'] ?? 0,
        onTimeRate: (json['on_time_rate'] ?? 0).toDouble(),
      );

      
}

class LeaderboardEntry {
  final int userId;
  final String name;
  final String department;
  final int totalCoins;
  final int tasksDone;
  final int onTime;
  final int late;
  final int rank;
  final double onTimeRate;

  LeaderboardEntry({
    required this.userId,
    required this.name,
    required this.department,
    required this.totalCoins,
    required this.tasksDone,
    required this.onTime,
    required this.late,
    required this.rank,
    required this.onTimeRate,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      LeaderboardEntry(
        userId: json['user_id'] ?? 0,
        name: json['name'] ?? '',
        department: json['department'] ?? '',
        totalCoins: json['total_coins'] ?? 0,
        tasksDone: json['tasks_done'] ?? 0,
        onTime: json['on_time'] ?? 0,
        late: json['late'] ?? 0,
        rank: json['rank'] ?? 0,
        onTimeRate: (json['on_time_rate'] ?? 0).toDouble(),
      );

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}

class Attendance {
  final int id;
  final int userId;
  final String date;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final String checkInWifi;
  final double checkInLat;
  final double checkInLng;
  final String checkOutWifi;
  final double checkOutLat;
  final double checkOutLng;

  Attendance({
    required this.id,
    required this.userId,
    required this.date,
    this.checkInAt,
    this.checkOutAt,
    required this.checkInWifi,
    required this.checkInLat,
    required this.checkInLng,
    required this.checkOutWifi,
    required this.checkOutLat,
    required this.checkOutLng,
  });

  bool get isCheckedIn => checkInAt != null;
  bool get isCheckedOut => checkOutAt != null;

  Duration? get workedDuration {
    if (checkInAt == null || checkOutAt == null) return null;
    return checkOutAt!.difference(checkInAt!);
  }

  String get workedDurationText {
    final d = workedDuration;
    if (d == null) return '';
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return '${h}h ${m}m';
  }

  factory Attendance.fromJson(Map<String, dynamic> json) => Attendance(
        id: json['ID'] ?? 0,
        userId: json['user_id'] ?? 0,
        date: json['date'] ?? '',
        checkInAt: json['check_in_at'] != null ? DateTime.parse(json['check_in_at']) : null,
        checkOutAt: json['check_out_at'] != null ? DateTime.parse(json['check_out_at']) : null,
        checkInWifi: json['check_in_wifi'] ?? '',
        checkInLat: (json['check_in_lat'] ?? 0).toDouble(),
        checkInLng: (json['check_in_lng'] ?? 0).toDouble(),
        checkOutWifi: json['check_out_wifi'] ?? '',
        checkOutLat: (json['check_out_lat'] ?? 0).toDouble(),
        checkOutLng: (json['check_out_lng'] ?? 0).toDouble(),
      );
}

class Activity {
  final int id;
  final String type;
  final String title;
  final String description;
  final DateTime createdAt;

  Activity({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.createdAt,
  });

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
        id: json['ID'] ?? 0,
        type: json['type'] ?? 'info',
        title: json['title'] ?? '',
        description: json['description'] ?? '',
        createdAt: DateTime.parse(json['CreatedAt']),
      );
}
