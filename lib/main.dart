import 'dart:convert';
import 'dart:io' show Platform;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart' as pkg_provider;
import 'auth_state.dart';
import 'screens/splash_screen.dart';
import 'screens/news_screen.dart';
import 'screens/ad_details_screen.dart';
import 'services/api_service.dart';

// Used to navigate from outside the widget tree (notification tap handlers
// run in main.dart, which has no BuildContext of its own).
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Shows a system-style notification banner while the app is in the
// foreground - FCM does NOT display the system tray notification itself in
// that case (only when backgrounded/terminated), so without this, "if app is
// open I can't receive notification" happens by design of FCM.
final FlutterLocalNotificationsPlugin _localNotifications =
    FlutterLocalNotificationsPlugin();
const AndroidNotificationChannel _androidChannel = AndroidNotificationChannel(
  'default_channel',
  'Notifications',
  description: 'General app notifications',
  importance: Importance.high,
);

// A notification that woke the app from fully terminated (getInitialMessage)
// is stashed here instead of being navigated to immediately, because the
// navigator/route stack isn't ready yet at that point. SplashScreen consumes
// this - AFTER it finishes its own pushReplacement(HomeScreen) - by calling
// consumePendingInitialNotification(). Navigating immediately here used to
// race with SplashScreen's own navigation: whichever pushReplacement ran
// last would silently wipe out the other's route, which is why tapping a
// notification on a cold start opened the home screen instead of the
// article/ad.
RemoteMessage? _pendingInitialMessage;

void consumePendingInitialNotification() {
  final message = _pendingInitialMessage;
  if (message == null) return;
  _pendingInitialMessage = null;
  _handleNotificationTap(message);
}

// Must be a top-level (or static) function - FCM invokes this in a separate
// isolate when a data/notification message arrives while the app is fully
// terminated. Kept minimal on purpose; the app itself handles foreground
// notifications separately.
@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Push notifications: registers this device so the admin News page can
  // broadcast to it. Wrapped in try/catch so a Firebase hiccup (e.g. missing
  // config on a dev machine) never blocks the app from starting.
  if (!kIsWeb) {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);
      await _initPushNotifications();
    } catch (e) {
      debugPrint('Push notification setup skipped: $e');
    }
  }

  runApp(const DaleelApp());
}

Future<void> _initPushNotifications() async {
  final messaging = FirebaseMessaging.instance;
  await messaging.requestPermission(alert: true, badge: true, sound: true);

  await _initLocalNotifications();

  final platform = Platform.isIOS ? 'ios' : 'android';
  final api = ApiService();

  final token = await messaging.getToken();
  if (token != null) {
    await api.registerDeviceToken(token, platform: platform);
  }

  // The token can change (app reinstall, token expiry, etc.) - keep it fresh.
  messaging.onTokenRefresh.listen((newToken) {
    api.registerDeviceToken(newToken, platform: platform);
  });

  // FCM only auto-shows a system notification when the app is backgrounded
  // or terminated. While the app is open, this stream fires instead and
  // nothing is shown unless we display it ourselves.
  FirebaseMessaging.onMessage.listen(_showForegroundNotification);

  // Tapping a notification while the app is backgrounded (not terminated)
  // fires this. App-terminated taps are handled separately below via
  // getInitialMessage, since the app has to fully boot first.
  FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

  final initialMessage = await messaging.getInitialMessage();
  if (initialMessage != null) {
    // Don't navigate yet - the app hasn't even called runApp() at this
    // point, so there's no route stack to push onto. Stash it and let
    // SplashScreen consume it once HomeScreen is actually on the stack.
    _pendingInitialMessage = initialMessage;
  }
}

Future<void> _initLocalNotifications() async {
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const iosInit = DarwinInitializationSettings();
  await _localNotifications.initialize(
    const InitializationSettings(android: androidInit, iOS: iosInit),
    onDidReceiveNotificationResponse: (response) {
      final payload = response.payload;
      if (payload == null || payload.isEmpty) return;
      try {
        final data = Map<String, dynamic>.from(jsonDecode(payload) as Map);
        _handleNotificationData(data);
      } catch (e) {
        debugPrint('Could not parse notification payload: $e');
      }
    },
  );
  await _localNotifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(_androidChannel);
}

void _showForegroundNotification(RemoteMessage message) {
  final notification = message.notification;
  if (notification == null) return;
  _localNotifications.show(
    message.hashCode,
    notification.title,
    notification.body,
    NotificationDetails(
      android: AndroidNotificationDetails(
        _androidChannel.id,
        _androidChannel.name,
        channelDescription: _androidChannel.description,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    ),
    payload: jsonEncode(message.data),
  );
}

// Reads the "type"/"newsId" data payload set in
// AdminController.SendNewsNotification (web) and PushNotificationService, and
// opens that article's details screen directly instead of just the app home.
void _handleNotificationTap(RemoteMessage message) {
  _handleNotificationData(message.data);
}

void _handleNotificationData(Map<String, dynamic> data) {
  if (data['type'] == 'news' && data['newsId'] != null) {
    final id = int.tryParse(data['newsId'].toString());
    if (id != null) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => NewsArticleLoader(newsId: id)),
      );
    }
  } else if (data['type'] == 'ad' && data['adId'] != null) {
    final id = int.tryParse(data['adId'].toString());
    if (id != null) {
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => AdNotificationLoader(adId: id)),
      );
    }
  }
}

/// Fetches a single news article by id then hands off to NewsDetailsScreen -
/// needed because notification taps only carry the id, not the full article
/// the details screen normally receives from the list screen.
class NewsArticleLoader extends StatelessWidget {
  final int newsId;
  const NewsArticleLoader({super.key, required this.newsId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: ApiService().newsDetails(newsId),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Could not load this article.')),
          );
        }
        return NewsDetailsScreen(article: snapshot.data!);
      },
    );
  }
}

class DaleelApp extends StatelessWidget {
  const DaleelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return pkg_provider.ChangeNotifierProvider(
      create: (_) => AuthState(),
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: '7ajtak',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: Colors.teal,
          useMaterial3: true,
        ),
        // Android draws the app behind the phone's own buttons (back/home/recent). Keep every
        // screen, sheet and button above them. With the keyboard open this adds nothing.
        builder: (context, child) => ColoredBox(
          color: const Color(0xFFF4F6F5),
          child: SafeArea(top: false, child: child ?? const SizedBox.shrink()),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
