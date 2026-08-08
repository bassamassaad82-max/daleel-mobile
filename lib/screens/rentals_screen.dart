import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../config.dart';
import '../models/models.dart';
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
      setState(() => _error = 'Could not load stays.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stays')),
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
                        ? const Center(child: Text('No stays match right now.'))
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

class RentalDetailsScreen extends StatefulWidget {
  final RentalListing listing;
  const RentalDetailsScreen({super.key, required this.listing});

  @override
  State<RentalDetailsScreen> createState() => _RentalDetailsScreenState();
}

class _RentalDetailsScreenState extends State<RentalDetailsScreen> {
  DateTime? _checkIn;
  DateTime? _checkOut;
  int _guests = 1;
  final _notesController = TextEditingController();
  bool _submitting = false;

  Future<void> _pickDate({required bool isCheckIn}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (isCheckIn) {
        _checkIn = picked;
        if (_checkOut != null && !_checkOut!.isAfter(picked)) _checkOut = null;
      } else {
        _checkOut = picked;
      }
    });
  }

  Future<void> _requestBooking() async {
    if (_checkIn == null || _checkOut == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pick check-in and check-out dates.')));
      return;
    }
    if (widget.listing.unavailableRanges.any((r) => r.overlaps(_checkIn!, _checkOut!))) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Those dates overlap an unavailable range.')));
      return;
    }

    setState(() => _submitting = true);
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      await auth.api.createRentalBooking(
        rentalListingId: widget.listing.id,
        checkIn: _checkIn!,
        checkOut: _checkOut!,
        guestsCount: _guests,
        guestNotes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Booking request sent!')));
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not book: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.listing;
    final albumUrls = l.photos.map((p) => _fullRentalImageUrl(p.url)!).toList();
    final fallbackCover = _fullRentalImageUrl(l.coverImageUrl);
    final images = albumUrls.isNotEmpty ? albumUrls : (fallbackCover != null ? [fallbackCover] : <String>[]);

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
            Chip(label: Text('${l.bedrooms} bedroom(s)')),
            Chip(label: Text('${l.bathrooms} bathroom(s)')),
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
          const Text('Request to book', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pickDate(isCheckIn: true),
                  child: Text(_checkIn == null ? 'Check-in' : _checkIn!.toString().split(' ').first),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pickDate(isCheckIn: false),
                  child: Text(_checkOut == null ? 'Check-out' : _checkOut!.toString().split(' ').first),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Guests: '),
              IconButton(onPressed: () => setState(() => _guests = (_guests - 1).clamp(1, l.maxGuests)), icon: const Icon(Icons.remove)),
              Text('$_guests'),
              IconButton(onPressed: () => setState(() => _guests = (_guests + 1).clamp(1, l.maxGuests)), icon: const Icon(Icons.add)),
            ],
          ),
          TextField(controller: _notesController, decoration: const InputDecoration(labelText: 'Notes (optional)'), maxLines: 2),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _submitting ? null : _requestBooking,
            child: _submitting ? const CircularProgressIndicator() : const Text('Request to book'),
          ),
        ],
      ),
    );
  }
}
