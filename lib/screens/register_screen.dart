import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../listing_kind.dart';
import '../phone_utils.dart';
import '../services/api_service.dart';
import '../widgets/whatsapp_button.dart';
import 'home_screen.dart';
import 'login_screen.dart';

/// Three fields: name, phone, password (email only for people without a phone number).
/// [next] is what they came to add: after sign-up they land directly on that form.
/// Every new account is a plain Client; the right role is added when the first listing is saved.
class RegisterScreen extends StatefulWidget {
  final ListingKind? next;
  const RegisterScreen({super.key, this.next});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _useEmail = false;
  bool _showPassword = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    final navigator = Navigator.of(context);
    try {
      final response = await ApiService().register(
        firstName: _name.text.trim(),
        lastName: '',
        email: _useEmail ? _email.text.trim() : null,
        phoneNumber: _useEmail ? null : toLatinDigits(_phone.text).trim(),
        password: _password.text,
        role: 'Client',
      );
      await auth.setFromAuthResponse(response);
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
    const gap = SizedBox(height: 18);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('أنشئ حسابك')),
        body: SafeArea(
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.next != null)
                    Text('الخطوة 1 من 2 · ${widget.next!.stepAr}',
                        style: const TextStyle(color: Color(0xFF0F766E), fontWeight: FontWeight.w600, fontSize: 15)),
                  const Text('ثلاث معلومات فقط، ومجاني', style: TextStyle(color: Color(0xFF52606F), fontSize: 15)),
                  gap,
                  const Text('الاسم الكامل', style: label),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'اكتب اسمك' : null,
                  ),
                  gap,
                  if (!_useEmail) ...[
                    const Text('رقم الهاتف (واتساب)', style: label),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: const InputDecoration(
                        hintText: '03 123 456',
                        helperText: 'به تسجّل الدخول، وعليه يتواصل معك الزبائن',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => whatsAppNumber(v).length < 10 ? 'اكتب رقم هاتف صحيحاً' : null,
                    ),
                  ] else ...[
                    const Text('البريد الإلكتروني', style: label),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(border: OutlineInputBorder()),
                      validator: (v) => (v ?? '').contains('@') ? null : 'اكتب بريداً صحيحاً',
                    ),
                  ],
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () => setState(() => _useEmail = !_useEmail),
                      child: Text(_useEmail ? 'استخدم رقم الهاتف' : 'ليس لديك رقم؟ استخدم البريد الإلكتروني'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text('كلمة المرور', style: label),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _password,
                    obscureText: !_showPassword,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      helperText: '9 أحرف أو أرقام على الأقل',
                      border: const OutlineInputBorder(),
                      suffixIcon: TextButton(
                        onPressed: () => setState(() => _showPassword = !_showPassword),
                        child: Text(_showPassword ? 'إخفاء' : 'إظهار'),
                      ),
                    ),
                    validator: (v) => (v ?? '').length < 9 ? 'كلمة المرور قصيرة: 9 أحرف أو أرقام على الأقل' : null,
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(_error!, style: const TextStyle(color: Color(0xFFB42318), fontSize: 15)),
                    ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      minimumSize: const Size.fromHeight(54),
                      textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    child: Text(_loading ? 'لحظة من فضلك...' : (widget.next == null ? 'إنشاء حساب' : 'متابعة')),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context)
                        .pushReplacement(MaterialPageRoute(builder: (_) => LoginScreen(next: widget.next))),
                    child: const Text('لديك حساب؟ سجّل الدخول'),
                  ),
                  TextButton(
                    onPressed: () => WhatsAppButton.openChat('مرحباً، أحتاج مساعدة في إنشاء حساب على حاجتك'),
                    child: const Text('بحاجة لمساعدة؟ راسلنا على واتساب'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// After sign-up or log-in: Home underneath (so Back works), then the form they came for.
void openAfterSignIn(NavigatorState navigator, AuthState auth, ListingKind? next) {
  navigator.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeScreen()), (route) => false);
  if (next != null) navigator.push(MaterialPageRoute(builder: (_) => next.addScreen(auth)));
}
