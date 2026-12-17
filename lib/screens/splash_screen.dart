import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../main.dart' show consumePendingInitialNotification;
import 'home_screen.dart';

/// Shown for a split second on launch while we check whether a token was
/// already saved from a previous session (see AuthState.loadFromDisk).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _decide());
  }

  Future<void> _decide() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    await auth.loadFromDisk();
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => const HomeScreen(),
    ));
    // Only push a notification's target screen once HomeScreen is actually
    // on the stack - doing this before pushReplacement finishes is what
    // caused a cold-start notification tap to open the home screen instead
    // of the article/ad (pushReplacement always swaps out whatever route is
    // currently on top).
    consumePendingInitialNotification();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
