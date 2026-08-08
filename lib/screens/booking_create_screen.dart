import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class BookingCreateScreen extends StatefulWidget {
  final int providerProfileId;
  final String providerName;
  final ProviderServiceItem service;

  const BookingCreateScreen({
    super.key,
    required this.providerProfileId,
    required this.providerName,
    required this.service,
  });

  @override
  State<BookingCreateScreen> createState() => _BookingCreateScreenState();
}

class _BookingCreateScreenState extends State<BookingCreateScreen> {
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  String _locationChoice = 'ClientHome';
  String _paymentMethod = 'Cash';
  bool _loading = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
      await auth.api.createBooking(
        providerProfileId: widget.providerProfileId,
        providerServiceId: widget.service.id,
        locationChoice: _locationChoice,
        clientAddressText: _addressController.text.trim(),
        clientNotes: _notesController.text.trim(),
        paymentMethod: _paymentMethod,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Booking sent!')));
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Could not send the booking.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Book ${widget.providerName}')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Text(widget.service.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text('\$${widget.service.priceUsd.toStringAsFixed(2)}${widget.service.isHourlyRate ? "/hr" : ""}'),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _locationChoice,
              decoration: const InputDecoration(labelText: 'Where should the provider go?', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'ClientHome', child: Text('My address (home visit)')),
                DropdownMenuItem(value: 'ProviderLocation', child: Text("Provider's location")),
              ],
              onChanged: (v) => setState(() => _locationChoice = v ?? 'ClientHome'),
            ),
            const SizedBox(height: 12),
            if (_locationChoice == 'ClientHome')
              TextField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Your address', border: OutlineInputBorder()),
                maxLines: 2,
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(labelText: 'Notes for the provider', border: OutlineInputBorder()),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _paymentMethod,
              decoration: const InputDecoration(labelText: 'Payment method', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'Cash', child: Text('Cash (pay on-site)')),
                DropdownMenuItem(value: 'Wallet', child: Text('In-app wallet balance')),
                DropdownMenuItem(value: 'OmtDirect', child: Text('OMT transfer')),
                DropdownMenuItem(value: 'WhishDirect', child: Text('Whish Money transfer')),
              ],
              onChanged: (v) => setState(() => _paymentMethod = v ?? 'Cash'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              child: _loading ? const CircularProgressIndicator() : const Text('Confirm booking'),
            ),
          ],
        ),
      ),
    );
  }
}
