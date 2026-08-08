import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../services/api_service.dart';
import 'search_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _cityController = TextEditingController();
  final _areaController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();

  String _role = 'Client';
  bool _loading = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
      final response = await ApiService().register(
        fullName: _fullNameController.text.trim(),
        email: _emailController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        password: _passwordController.text,
        role: _role,
        city: _role == 'Provider' ? _cityController.text.trim() : null,
        area: _role == 'Provider' ? _areaController.text.trim() : null,
        latitude: _role == 'Provider' ? double.tryParse(_latController.text) : null,
        longitude: _role == 'Provider' ? double.tryParse(_lngController.text) : null,
      );
      await auth.setFromAuthResponse(response);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SearchScreen()));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Could not reach the server. Check ApiConfig.baseUrl in config.dart.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create an account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              value: _role,
              decoration: const InputDecoration(labelText: 'I am a', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'Client', child: Text('Client (I need a provider)')),
                DropdownMenuItem(value: 'Provider', child: Text('Provider (I offer services)')),
              ],
              onChanged: (v) => setState(() => _role = v ?? 'Client'),
            ),
            const SizedBox(height: 12),
            TextField(controller: _fullNameController, decoration: const InputDecoration(labelText: 'Full name', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _emailController, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()), keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 12),
            TextField(controller: _phoneController, decoration: const InputDecoration(labelText: 'Phone number', border: OutlineInputBorder()), keyboardType: TextInputType.phone),
            const SizedBox(height: 12),
            TextField(controller: _passwordController, decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder()), obscureText: true),
            if (_role == 'Provider') ...[
              const Divider(height: 32),
              const Text('Providers must set a base location to appear in nearby search.'),
              const SizedBox(height: 8),
              TextField(controller: _cityController, decoration: const InputDecoration(labelText: 'City', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: _areaController, decoration: const InputDecoration(labelText: 'Area / neighborhood', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: _latController, decoration: const InputDecoration(labelText: 'Latitude (e.g. 34.4346)', border: OutlineInputBorder()), keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              TextField(controller: _lngController, decoration: const InputDecoration(labelText: 'Longitude (e.g. 35.8362)', border: OutlineInputBorder()), keyboardType: TextInputType.number),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: _loading ? const CircularProgressIndicator() : const Text('Create account'),
            ),
          ],
        ),
      ),
    );
  }
}
