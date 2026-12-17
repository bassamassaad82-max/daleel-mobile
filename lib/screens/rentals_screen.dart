import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../config.dart';
import '../contact_launcher.dart';
import '../listing_kind.dart';
import '../models/models.dart';
import '../phone_utils.dart';
import '../widgets/add_listing_button.dart';
import '../widgets/photo_carousel.dart';

String? _fullRentalImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

/// Browse + book short-term stays ("Stays" - Daleel's Airbnb-style section).
/// Read-only browsing here; listing management (adding a property) stays
/// web-only for hosts, same as News admin staying web-only.
class RentalsScreen extends StatefulWidget {
  const RentalsScreen({super.key});
  @override
  State<RentalsScreen> createState() => _RentalsScreenState();
}

class _RentalsScreenState extends State<RentalsScreen> {
  List<RentalListing> _listings = [];
  final _searchController = TextEditingController();
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    setState(() => _loading = true);
    try {
      final listings = await auth.api.rentals(q: _searchController.text.trim().isEmpty ? null : _searchController.text.trim());
      setState(() => _listings = listings);
    } catch (e) {
      setState(() => _error = 'Could not load accommodations.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: const AddListingButton(kind: ListingKind.stay),
      appBar: AppBar(title: const Text('Accommodations')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Search title, area...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _load),
              ),
              onSubmitted: (_) => _load(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                    : _listings.isEmpty
                        ? const Center(child: Text('No accommodations match right now.'))
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.builder(
                              itemCount: _listings.length,
                              itemBuilder: (context, index) {
                                final l = _listings[index];
                                final imageUrl = _fullRentalImageUrl(l.coverImageUrl);
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  child: InkWell(
                                    onTap: () => Navigator.of(context)
                                        .push(MaterialPageRoute(builder: (_) => RentalDetailsScreen(listing: l))),
                                    child: Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: imageUrl != null
                                                ? Image.network(imageUrl, width: 90, height: 70, fit: BoxFit.cover)
                                                : Container(
                                                    width: 90,
                                                    height: 70,
                                                    color: Colors.grey.shade300,
                                                    child: const Icon(Icons.house),
                                                  ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(l.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                                                Text('${l.area} · ${l.propertyType} · up to ${l.maxGuests} guests',
                                                    style: const TextStyle(fontSize: 12)),
                                                Text('\$${l.pricePerNightUsd.toStringAsFixed(2)} / night',
                                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

// In-app booking requests are temporarily hidden - the booking concept is
// removed from the platform for now. Guests contact the host directly by
// phone/WhatsApp instead (same pattern as provider search/details), via the
// shared ContactButtons widget. ApiService.createRentalBooking and the
// host-side accept/decline flow are left fully intact server-side, so this
// can be turned back into a real booking form later.
class RentalDetailsScreen extends StatelessWidget {
  final RentalListing listing;
  const RentalDetailsScreen({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final images = coverAndGallery(_fullRentalImageUrl(l.coverImageUrl), l.photos.map((photo) => _fullRentalImageUrl(photo.url)));

    return Scaffold(
      appBar: AppBar(title: Text(l.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (images.isNotEmpty) PhotoCarousel(imageUrls: images),
          const SizedBox(height: 12),
          Text(l.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text('${l.area} · ${l.propertyType}', style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            Chip(label: Text('Up to ${l.maxGuests} guests')),
            if (l.bedrooms > 0) Chip(label: Text('${l.bedrooms} bedroom(s)')),
            if (l.bathrooms > 0) Chip(label: Text('${l.bathrooms} bathroom(s)')),
          ]),
          const SizedBox(height: 12),
          Text('\$${l.pricePerNightUsd.toStringAsFixed(2)} / night', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          if (l.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(l.description),
          ],
          if (l.amenitiesText != null && l.amenitiesText!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Amenities: ${l.amenitiesText}', style: const TextStyle(fontStyle: FontStyle.italic)),
          ],
          const Divider(height: 32),
          const Text('Contact the host', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          if (l.hostPhone != null && l.hostPhone!.isNotEmpty)
            ContactButtons(phoneNumber: l.hostPhone)
          else
            const Text('No contact number on file for this host yet.', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
