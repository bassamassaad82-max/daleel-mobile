import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import 'package:url_launcher/url_launcher.dart';
import '../auth_state.dart';
import '../config.dart';
import '../models/models.dart';
import '../widgets/photo_carousel.dart';
import 'place_edit_screen.dart';

const Map<String, String> _categoryLabels = {
  'Historical': 'Historical / تاريخي',
  'Religious': 'Religious sites / أماكن دينية',
  'Souk': 'Souks & markets / أسواق',
  'Restaurant': 'Restaurants / مطاعم',
  'Cafe': 'Cafes / مقاهي',
  'Shop': 'Shops / محلات',
  'Nature': 'Parks & waterfront / حدائق',
  'Pharmacy': 'Pharmacies / صيدليات',
  'Hotel': 'Hotels / فنادق',
  'CarRental': 'Car rental / تأجير سيارات',
  'BeachResort': 'Beach resorts / منتجعات بحرية',
};

const Map<String, IconData> _categoryIcons = {
  'Historical': Icons.account_balance,
  'Religious': Icons.mosque,
  'Souk': Icons.storefront,
  'Restaurant': Icons.restaurant,
  'Cafe': Icons.local_cafe,
  'Shop': Icons.shopping_bag,
  'Nature': Icons.park,
  'Pharmacy': Icons.local_pharmacy,
  'Hotel': Icons.hotel,
  'CarRental': Icons.directions_car,
  'BeachResort': Icons.beach_access,
};

String? _fullPhotoUrl(String? relativeOrAbsolute) {
  if (relativeOrAbsolute == null) return null;
  return relativeOrAbsolute.startsWith('http') ? relativeOrAbsolute : '${ApiConfig.baseUrl}$relativeOrAbsolute';
}

/// "Explore Tripoli" - a read-only tourism section (landmarks, souks,
/// restaurants, shops) for regular users; Admin accounts additionally get an
/// "Add place" button and edit/delete actions, matching the web admin panel.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  List<Place> _places = [];
  String? _selectedCategory;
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
      final places = await auth.api.places(category: _selectedCategory, q: _searchController.text);
      setState(() => _places = places);
    } catch (e) {
      setState(() => _error = 'Could not load places.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addOrEdit({Place? existing}) async {
    final refreshed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => PlaceEditScreen(existing: existing)));
    if (refreshed == true) _load();
  }

  Future<void> _delete(Place p) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete place?'),
        content: Text('Delete "${p.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;

    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      await auth.api.deletePlace(p.id);
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not delete this place.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = pkg_provider.Provider.of<AuthState>(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Explore Tripoli & North Lebanon')),
      floatingActionButton: auth.isAdmin
          ? FloatingActionButton(onPressed: () => _addOrEdit(), child: const Icon(Icons.add))
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search: pharmacy, restaurant... / صيدلية، مطعم...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                isDense: true,
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _load();
                        },
                      ),
              ),
              onChanged: (_) => setState(() {}), // just to refresh the clear ("x") icon
              onSubmitted: (_) => _load(),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: const Text('All'),
                    selected: _selectedCategory == null,
                    onSelected: (_) {
                      setState(() => _selectedCategory = null);
                      _load();
                    },
                  ),
                ),
                ..._categoryLabels.entries.map((e) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(e.value),
                        selected: _selectedCategory == e.key,
                        onSelected: (_) {
                          setState(() => _selectedCategory = e.key);
                          _load();
                        },
                      ),
                    )),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                    : _places.isEmpty
                        ? const Center(child: Text('No places found.'))
                        : ListView.builder(
                            itemCount: _places.length,
                            itemBuilder: (context, index) {
                              final p = _places[index];
                              final photoUrl = _fullPhotoUrl(p.photoUrl);
                              return Card(
                                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                                    child: photoUrl == null ? Icon(_categoryIcons[p.category] ?? Icons.place) : null,
                                  ),
                                  title: Row(children: [
                                    Expanded(child: Text(p.name)),
                                    if (p.isFeatured) const Icon(Icons.star, color: Colors.amber, size: 18),
                                  ]),
                                  subtitle: Text('${_categoryLabels[p.category] ?? p.category} · ${p.area}'),
                                  trailing: auth.isAdmin
                                      ? PopupMenuButton<String>(
                                          onSelected: (v) {
                                            if (v == 'edit') _addOrEdit(existing: p);
                                            if (v == 'delete') _delete(p);
                                          },
                                          itemBuilder: (_) => const [
                                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                                            PopupMenuItem(value: 'delete', child: Text('Delete')),
                                          ],
                                        )
                                      : null,
                                  onTap: () => showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    builder: (_) => _PlaceDetailsSheet(place: p),
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

class _PlaceDetailsSheet extends StatelessWidget {
  final Place place;
  const _PlaceDetailsSheet({required this.place});

  Future<void> _launchGoogleMaps() async {
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=${place.latitude},${place.longitude}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  // maps.apple.com links open the native Apple Maps app on iPhone/iPad
  // (App Review guideline 4 asks for this option on iOS).
  Future<void> _launchAppleMaps() async {
    final name = Uri.encodeComponent(place.name);
    final uri = Uri.parse('https://maps.apple.com/?ll=${place.latitude},${place.longitude}&q=$name');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openMaps(BuildContext context) async {
    if (place.latitude == null || place.longitude == null) return;
    // Android: go straight to Google Maps. iOS: let the user pick Apple Maps or Google Maps.
    if (!Platform.isIOS) {
      await _launchGoogleMaps();
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.map_outlined),
              title: const Text('Open in Apple Maps'),
              onTap: () {
                Navigator.pop(ctx);
                _launchAppleMaps();
              },
            ),
            ListTile(
              leading: const Icon(Icons.public),
              title: const Text('Open in Google Maps'),
              onTap: () {
                Navigator.pop(ctx);
                _launchGoogleMaps();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _call() async {
    if (place.phoneNumber == null) return;
    await launchUrl(Uri(scheme: 'tel', path: place.phoneNumber));
  }

  @override
  Widget build(BuildContext context) {
    // Prefer the full album; fall back to the single cover photo if there's no album yet.
    final albumUrls = place.photos.map((p) => _fullPhotoUrl(p.url)!).toList();
    final fallbackCover = _fullPhotoUrl(place.photoUrl);
    final images = albumUrls.isNotEmpty ? albumUrls : (fallbackCover != null ? [fallbackCover] : <String>[]);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.all(16),
        children: [
          if (images.isNotEmpty) PhotoCarousel(imageUrls: images),
          const SizedBox(height: 12),
          Text(place.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          if (place.nameAr.isNotEmpty)
            Directionality(textDirection: TextDirection.rtl, child: Text(place.nameAr, style: const TextStyle(color: Colors.grey))),
          const SizedBox(height: 4),
          Text('${_categoryLabels[place.category] ?? place.category} · ${place.area}'),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            if (place.latitude != null) OutlinedButton.icon(onPressed: () => _openMaps(context), icon: const Icon(Icons.map), label: const Text('Directions')),
            if (place.phoneNumber != null) OutlinedButton.icon(onPressed: _call, icon: const Icon(Icons.call), label: const Text('Call')),
          ]),
          const SizedBox(height: 16),
          if (place.description.isNotEmpty) Text(place.description),
        ],
      ),
    );
  }
}
