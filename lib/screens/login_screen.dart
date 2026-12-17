import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../listing_kind.dart';
import '../phone_utils.dart';
import '../services/api_service.dart';
import '../widgets/whatsapp_button.dart';
import 'join_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  /// What they wanted to add before being asked to log in (opened right after).
  final ListingKind? next;
  const LoginScreen({super.key, this.next});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailOrPhone = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailOrPhone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (_emailOrPhone.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'اكتب رقم هاتفك وكلمة المرور.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    final navigator = Navigator.of(context);
    try {
      final response = await ApiService().login(toLatinDigits(_emailOrPhone.text).trim(), _password.text);
      await auth.setFromAuthResponse(response);
      // Lands on Home (which has the ☰ menu, incl. Delete account) with the old stack cleared.
      openAfterSignIn(navigator, auth, widget.next);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر الوصول إلى الخادم. يرجى المحاولة مرة أخرى.\nCould not reach the server. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const label = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('تسجيل الدخول / Log in')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                const Text('رقم الهاتف أو البريد الإلكتروني', style: label),
                const SizedBox(height: 6),
                TextField(
                  controller: _emailOrPhone,
                  decoration: const InputDecoration(hintText: '03 123 456', border: OutlineInputBorder()),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                ),
                const SizedBox(height: 18),
                const Text('كلمة المرور', style: label),
                const SizedBox(height: 6),
                TextField(
                  controller: _password,
                  obscureText: !_showPassword,
                  onSubmitted: (_) => _submit(),
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    suffixIcon: TextButton(
                      onPressed: () => setState(() => _showPassword = !_showPassword),
                      child: Text(_showPassword ? 'إخفاء' : 'إظهار'),
                    ),
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Text(_error!, style: const TextStyle(color: Color(0xFFB42318), fontSize: 15)),
                  ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    minimumSize: const Size.fromHeight(54),
                    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  child: Text(_loading ? 'لحظة من فضلك...' : 'دخول'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => WhatsAppButton.openChat('مرحباً، نسيت كلمة المرور لحسابي على حاجتك'),
                  child: const Text('نسيت كلمة المرور؟ راسلنا على واتساب'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => widget.next == null ? const JoinScreen() : RegisterScreen(next: widget.next))),
                  child: const Text('ليس لديك حساب؟ أنشئ حساباً'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
