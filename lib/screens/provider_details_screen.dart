import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../contact_launcher.dart';
import '../models/models.dart';
import 'booking_create_screen.dart';

class ProviderDetailsScreen extends StatefulWidget {
  final int providerProfileId;
  const ProviderDetailsScreen({super.key, required this.providerProfileId});

  @override
  State<ProviderDetailsScreen> createState() => _ProviderDetailsScreenState();
}

class _ProviderDetailsScreenState extends State<ProviderDetailsScreen> {
  ProviderDetails? _details;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final d = await auth.api.providerDetails(widget.providerProfileId);
      setState(() => _details = d);
    } catch (e) {
      setState(() => _error = 'Could not load this provider.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _details;
    return Scaffold(
      appBar: AppBar(title: Text(d?.fullName ?? 'Provider')),
      body: _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
          : d == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 32,
                          backgroundImage: d.profilePhotoUrl != null ? NetworkImage(d.profilePhotoUrl!) : null,
                          child: d.profilePhotoUrl == null ? const Icon(Icons.person, size: 32) : null,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              Text('${d.city}${d.area.isNotEmpty ? " - ${d.area}" : ""}'),
                              Text('⭐ ${d.averageRating.toStringAsFixed(1)} (${d.totalReviews} reviews)'),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ContactButtons(phoneNumber: d.phoneNumber),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Prefer to book directly instead? Pick a service below.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    if (d.bio.isNotEmpty) Text(d.bio),
                    const Divider(height: 32),
                    const Text('Services', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ...d.services.map((s) => Card(
                          child: ListTile(
                            title: Text(s.title),
                            subtitle: Text(s.description ?? s.categoryName),
                            trailing: Text('\$${s.priceUsd.toStringAsFixed(2)}${s.isHourlyRate ? "/hr" : ""}'),
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => BookingCreateScreen(providerProfileId: d.providerProfileId, providerName: d.fullName, service: s))),
                          ),
                        )),
                  ],
                ),
    );
  }
}
