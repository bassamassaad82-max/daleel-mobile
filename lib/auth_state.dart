import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/api_service.dart';

/// Holds the logged-in user's JWT + profile info, persisted to disk so the
/// user doesn't have to log in every time they reopen the app.
class AuthState extends ChangeNotifier {
  String? token;
  String? userId;
  String? fullName;
  String? email;
  List<String> roles = [];

  bool get isLoggedIn => token != null;
  bool get isProvider => roles.contains('Provider');
  bool get isAdmin => roles.contains('Admin');

  ApiService get api => ApiService(token: token);

  Future<void> loadFromDisk() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString('token');
    userId = prefs.getString('userId');
    fullName = prefs.getString('fullName');
    email = prefs.getString('email');
    roles = prefs.getStringList('roles') ?? [];
    notifyListeners();
  }

  Future<void> setFromAuthResponse(Map<String, dynamic> json) async {
    token = json['token'];
    userId = json['userId'];
    fullName = json['fullName'];
    email = json['email'];
    roles = (json['roles'] as List?)?.map((e) => e.toString()).toList() ?? [];

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token ?? '');
    await prefs.setString('userId', userId ?? '');
    await prefs.setString('fullName', fullName ?? '');
    await prefs.setString('email', email ?? '');
    await prefs.setStringList('roles', roles);

    notifyListeners();
  }

  Future<void> logout() async {
    token = null;
    userId = null;
    fullName = null;
    email = null;
    roles = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    notifyListeners();
  }
}
