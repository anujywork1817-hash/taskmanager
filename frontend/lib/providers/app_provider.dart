import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class AppProvider extends ChangeNotifier {
  User? _user;
  bool _loading = false;
  String? _error;
  ThemeMode _themeMode = ThemeMode.dark;

  User? get user => _user;
  bool get loading => _loading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;
  ThemeMode get themeMode => _themeMode;

  Future<void> init() async {
    await ApiService.init();
    final prefs = await SharedPreferences.getInstance();
    
    // Load theme
    final themeStr = prefs.getString('themeMode');
    if (themeStr == 'light') {
      _themeMode = ThemeMode.light;
    } else {
      _themeMode = ThemeMode.dark;
    }

    final userJson = prefs.getString('user');
    if (userJson != null) {
      try {
        _user = User.fromJson(jsonDecode(userJson));
        notifyListeners();
        // refresh user from server
        _user = await ApiService.getMe();
        await prefs.setString('user', jsonEncode({
          'ID': _user!.id,
          'name': _user!.name,
          'email': _user!.email,
          'role': _user!.role,
          'department': _user!.department,
          'avatar_url': _user!.avatarUrl,
          'total_coins': _user!.totalCoins,
          'is_active': _user!.isActive,
        }));
        notifyListeners();
      } catch (_) {
        await logout();
      }
    }
  }

  Future<bool> login(String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiService.login(email, password);
      await ApiService.saveToken(res['token']);
      _user = User.fromJson(res['user']);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user', jsonEncode(res['user']));
      _loading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await ApiService.clearToken();
    _user = null;
    notifyListeners();
  }

  Future<void> refreshUser() async {
    try {
      _user = await ApiService.getMe();
      notifyListeners();
    } catch (_) {}
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('themeMode', _themeMode == ThemeMode.light ? 'light' : 'dark');
  }
}
