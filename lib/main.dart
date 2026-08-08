import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import 'auth_state.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const DaleelApp());
}

class DaleelApp extends StatelessWidget {
  const DaleelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return pkg_provider.ChangeNotifierProvider(
      create: (_) => AuthState(),
      child: MaterialApp(
        title: 'Daleel',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: Colors.teal,
          useMaterial3: true,
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
