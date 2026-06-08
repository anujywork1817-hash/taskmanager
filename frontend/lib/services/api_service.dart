import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../utils/constants.dart';

class ApiService {
  static String? _token;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
  }

  static Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  static Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
  }

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  static Map<String, dynamic> _decodeJson(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return decoded as Map<String, dynamic>;
      return {'data': decoded};
    } catch (_) {
      throw 'Server error ($statusCode)';
    }
  }

  static Future<Map<String, dynamic>> _get(String path) async {
    final res =
        await http.get(Uri.parse('$baseUrl$path'), headers: _headers);
    final body = _decodeJson(res.body, res.statusCode);
    if (res.statusCode >= 400) throw body['error'] ?? 'Request failed';
    return body;
  }

  static Future<dynamic> _getRaw(String path) async {
    final res =
        await http.get(Uri.parse('$baseUrl$path'), headers: _headers);
    if (res.statusCode >= 400) {
      final body = _decodeJson(res.body, res.statusCode);
      throw body['error'] ?? 'Request failed';
    }
    try {
      return jsonDecode(res.body);
    } catch (_) {
      throw 'Server error (${res.statusCode})';
    }
  }

  static Future<Map<String, dynamic>> _post(
      String path, Map<String, dynamic> data) async {
    final res = await http.post(Uri.parse('$baseUrl$path'),
        headers: _headers, body: jsonEncode(data));
    final body = _decodeJson(res.body, res.statusCode);
    if (res.statusCode >= 400) throw body['error'] ?? 'Request failed';
    return body;
  }

  static Future<Map<String, dynamic>> _put(
      String path, Map<String, dynamic> data) async {
    final res = await http.put(Uri.parse('$baseUrl$path'),
        headers: _headers, body: jsonEncode(data));
    final body = _decodeJson(res.body, res.statusCode);
    if (res.statusCode >= 400) throw body['error'] ?? 'Request failed';
    return body;
  }

  static Future<void> _delete(String path) async {
    final res =
        await http.delete(Uri.parse('$baseUrl$path'), headers: _headers);
    if (res.statusCode >= 400) {
      final body = jsonDecode(res.body);
      throw body['error'] ?? 'Request failed';
    }
  }

  // Auth
  static Future<Map<String, dynamic>> login(
          String email, String password) async =>
      _post('/auth/login', {'email': email, 'password': password});

  static Future<User> getMe() async {
    final data = await _get('/me');
    return User.fromJson(data);
  }

  // Tasks
  static Future<List<Task>> getTasks(
      {String? status, String? priority, int? assigneeId}) async {
    var path = '/tasks';
    final params = <String>[];
    if (status != null) params.add('status=$status');
    if (priority != null) params.add('priority=$priority');
    if (assigneeId != null) params.add('assignee_id=$assigneeId');
    if (params.isNotEmpty) path += '?${params.join('&')}';
    final data = await _getRaw(path);
    return (data as List).map((e) => Task.fromJson(e)).toList();
  }

  static Future<Task> getTask(int id) async {
    final data = await _get('/tasks/$id');
    return Task.fromJson(data);
  }

  static Future<Task> createTask(Map<String, dynamic> data) async {
    final res = await _post('/tasks', data);
    return Task.fromJson(res);
  }

  static Future<Task> updateTask(int id, Map<String, dynamic> data) async {
    final res = await _put('/tasks/$id', data);
    return Task.fromJson(res);
  }

  static Future<Task> startTask(int id) async {
    final res = await _post('/tasks/$id/start', {});
    return Task.fromJson(res);
  }

  static Future<Map<String, dynamic>> completeTask(int id, {String completionNotes = ''}) async =>
      _post('/tasks/$id/complete', {'completion_notes': completionNotes});

  static Future<void> deleteTask(int id) async => _delete('/tasks/$id');

  // Users / Employees
  static Future<User> createEmployee(Map<String, dynamic> data) async {
    final res = await _post('/users', data);
    return User.fromJson(res);
  }

  static Future<List<User>> getUsers() async {
    final data = await _getRaw('/users');
    return (data as List).map((e) => User.fromJson(e)).toList();
  }

  static Future<User> updateUser(int id, Map<String, dynamic> data) async {
    final res = await _put('/users/$id', data);
    return User.fromJson(res);
  }

  static Future<void> deactivateUser(int id) async =>
      _delete('/users/$id');

  // Stats
  static Future<PeriodStats> getStats({String period = 'month'}) async {
    final data = await _get('/stats?period=$period');
    return PeriodStats.fromJson(data);
  }

  static Future<List<LeaderboardEntry>> getLeaderboard(
      {String period = 'month'}) async {
    final data = await _getRaw('/leaderboard?period=$period');
    if (data == null) return [];
    return (data as List).map((e) => LeaderboardEntry.fromJson(e)).toList();
  }

  static Future<List<CoinTransaction>> getCoinHistory(
      {int? userId}) async {
    var path = '/coins/history';
    if (userId != null) path += '?user_id=$userId';
    final data = await _getRaw(path);
    if (data == null) return [];
    return (data as List).map((e) => CoinTransaction.fromJson(e)).toList();
  }

  // Work Logs
  static Future<WorkLog> saveWorkLog(String date, String content) async {
    final res = await _post('/work-logs', {'date': date, 'content': content});
    return WorkLog.fromJson(res);
  }

  static Future<List<WorkLog>> getMyWorkLogs({String? date}) async {
    var path = '/work-logs';
    if (date != null) path += '?date=$date';
    final data = await _getRaw(path);
    if (data == null) return [];
    return (data as List).map((e) => WorkLog.fromJson(e)).toList();
  }

  static Future<List<WorkLog>> getAllWorkLogs({String? date, int? userId}) async {
    var path = '/work-logs/all';
    final params = <String>[];
    if (date != null) params.add('date=$date');
    if (userId != null) params.add('user_id=$userId');
    if (params.isNotEmpty) path += '?${params.join('&')}';
    final data = await _getRaw(path);
    if (data == null) return [];
    return (data as List).map((e) => WorkLog.fromJson(e)).toList();
  }

  static Future<List<Activity>> getRecentActivity() async {
    final data = await _getRaw('/activity');
    if (data == null) return [];
    return (data as List).map((e) => Activity.fromJson(e)).toList();
  }

  // Attendance
  static Future<Attendance> checkIn({
    required String wifiSsid,
    required double latitude,
    required double longitude,
  }) async {
    final res = await _post('/attendance/check-in', {
      'wifi_ssid': wifiSsid,
      'latitude': latitude,
      'longitude': longitude,
    });
    return Attendance.fromJson(res);
  }

  static Future<Attendance> checkOut({
    required String wifiSsid,
    required double latitude,
    required double longitude,
  }) async {
    final res = await _post('/attendance/check-out', {
      'wifi_ssid': wifiSsid,
      'latitude': latitude,
      'longitude': longitude,
    });
    return Attendance.fromJson(res);
  }

  static Future<Attendance?> getTodayAttendance() async {
    try {
      final data = await _get('/attendance/today');
      return Attendance.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  // Config
  static Future<CoinConfig> getConfig() async {
    final data = await _get('/config');
    return CoinConfig.fromJson(data);
  }

  static Future<CoinConfig> updateConfig(CoinConfig config) async {
    final res = await _put('/config', config.toJson());
    return CoinConfig.fromJson(res);
  }
}
