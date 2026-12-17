import 'dart:io' show Platform;
import 'package:firebase_messaging/firebase_messaging.dart';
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
  String? phone; // used as the contact number on new listings
  List<String> roles = [];

  bool get isLoggedIn => token != null;
  bool get isProvider => roles.contains('Provider');
  bool get isSeller => roles.contains('Seller');
  bool get isAgent => roles.contains('Agent');
  bool get isHost => roles.contains('Host');
  bool get isAdmin => roles.contains('Admin');

  ApiService get api => ApiService(token: token);

  Future<void> loadFromDisk() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString('token');
    userId = prefs.getString('userId');
    fullName = prefs.getString('fullName');
    email = prefs.getString('email');
    phone = prefs.getString('phone');
    roles = prefs.getStringList('roles') ?? [];
    notifyListeners();
  }

  Future<void> setFromAuthResponse(Map<String, dynamic> json) async {
    token = json['token'];
    userId = json['userId'];
    fullName = json['fullName'];
    email = json['email'];
    phone = (json['phoneNumber'] as String?) ?? phone;
    roles = (json['roles'] as List?)?.map((e) => e.toString()).toList() ?? [];

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token ?? '');
    await prefs.setString('userId', userId ?? '');
    await prefs.setString('fullName', fullName ?? '');
    await prefs.setString('email', email ?? '');
    await prefs.setString('phone', phone ?? '');
    await prefs.setStringList('roles', roles);

    notifyListeners();

    // Device tokens are registered once at app startup in main.dart, before
    // the user has logged in - so that registration never had a JWT to link
    // to a UserId (DeviceTokensApiController.Register only links the UserId
    // best-effort, from whatever auth is present at the time). Without this,
    // an admin approving an account (or any other per-user push) silently
    // finds zero device tokens for that user. Re-registering here, now that
    // we have both a token AND a logged-in user, links the two so per-user
    // notifications actually reach this device. Best-effort: never blocks login.
    _relinkDeviceToken();
  }

  Future<void> setPhone(String? value) async {
    phone = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('phone', value ?? '');
    notifyListeners();
  }

  Future<void> _relinkDeviceToken() async {
    if (kIsWeb) return;
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken == null) return;
      final platform = Platform.isIOS ? 'ios' : 'android';
      await api.registerDeviceToken(fcmToken, platform: platform);
    } catch (_) {
      // Firebase not configured/available on this device - not fatal, the
      // user just won't get personal push notifications until it resolves.
    }
  }

  Future<void> logout() async {
    token = null;
    userId = null;
    fullName = null;
    email = null;
    phone = null;
    roles = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    notifyListeners();
  }
}
