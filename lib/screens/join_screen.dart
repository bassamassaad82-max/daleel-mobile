import 'package:flutter/material.dart';
import '../listing_kind.dart';
import '../widgets/add_listing_button.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// "What would you like to do?" - asked BEFORE sign-up, so a real estate agent picks
/// "property" instead of getting lost among plumbers and electricians.
class JoinScreen extends StatelessWidget {
  const JoinScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void go(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    return Scaffold(
      appBar: AppBar(title: const Text('حاجتك')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('شو حابب تعمل؟',
                textDirection: TextDirection.rtl, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const Text('What would you like to do?', textAlign: TextAlign.right, style: TextStyle(color: Color(0xFF52606F))),
            const SizedBox(height: 18),
            ListingKindList(onPick: (kind) => openAddListing(context, kind)),
            const SizedBox(height: 4),
            const Divider(height: 28),
            // No account needed to browse: services, marketplace, cars, properties, stays, jobs and news are all open.
            FilledButton.icon(
              onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              icon: const Icon(Icons.explore_outlined),
              label: const Text('تصفّح بدون حساب · Browse without an account'),
            ),
            TextButton(onPressed: () => go(const RegisterScreen()), child: const Text('إنشاء حساب · Create an account')),
            TextButton(onPressed: () => go(const LoginScreen()), child: const Text('لديك حساب؟ سجّل الدخول · Log in')),
          ],
        ),
      ),
    );
  }
}
