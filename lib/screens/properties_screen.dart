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

String? _fullPropertyImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

const List<String> _kindValues = ['Apartment', 'House', 'Land', 'Office', 'Shop', 'Warehouse', 'Chalet'];

/// Browse + filter properties for sale/rent ("Buy/Rent Properties"). Read-only
/// browsing here; listing management lives in AgentPropertiesScreen, reached
/// from the drawer when signed in as an Agent.
class PropertiesScreen extends StatefulWidget {
  const PropertiesScreen({super.key});
  @override
  State<PropertiesScreen> createState() => _PropertiesScreenState();
}

class _PropertiesScreenState extends State<PropertiesScreen> {
  List<PropertyListingItem> _listings = [];
  final _searchController = TextEditingController();
  String? _listingType;
  String? _kind;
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
      final listings = await auth.api.properties(
        listingType: _listingType,
        kind: _kind,
        q: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
      );
      setState(() => _listings = listings);
    } catch (e) {
      setState(() => _error = 'Could not load properties.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: const AddListingButton(kind: ListingKind.property),
      appBar: AppBar(title: const Text('Buy/Rent Properties')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _listingType == null,
                    onSelected: (_) {
                      setState(() => _listingType = null);
                      _load();
                    },
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text('For Sale'),
                    selected: _listingType == 'ForSale',
                    onSelected: (_) {
                      setState(() => _listingType = 'ForSale');
                      _load();
                    },
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text('For Rent'),
                    selected: _listingType == 'ForRent',
                    onSelected: (_) {
                      setState(() => _listingType = 'ForRent');
                      _load();
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButtonFormField<String?>(
              value: _kind,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Type', border: OutlineInputBorder(), isDense: true),
              items: [
                const DropdownMenuItem(value: null, child: Text('Any type')),
                ..._kindValues.map((k) => DropdownMenuItem(value: k, child: Text(k))),
              ],
              onChanged: (v) {
                setState(() => _kind = v);
                _load();
              },
            ),
          ),
          const SizedBox(height: 4),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                    : _listings.isEmpty
                        ? const Center(child: Text('No properties match right now.'))
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.builder(
                              itemCount: _listings.length,
                              itemBuilder: (context, index) {
                                final p = _listings[index];
                                final imageUrl = _fullPropertyImageUrl(p.coverImageUrl);
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  child: InkWell(
                                    onTap: () => Navigator.of(context)
                                        .push(MaterialPageRoute(builder: (_) => PropertyDetailsScreen(listing: p))),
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
                                                    child: const Icon(Icons.apartment),
                                                  ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(p.title, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                                Text('${p.kind} · ${p.area}${p.bedrooms > 0 ? ' · ${p.bedrooms} bd' : ''}${p.bathrooms > 0 ? ' / ${p.bathrooms} ba' : ''}',
                                                    style: const TextStyle(fontSize: 12)),
                                                Text('\$${p.priceUsd.toStringAsFixed(0)}${p.listingType == 'ForRent' ? ' / mo' : ''}',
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

class PropertyDetailsScreen extends StatelessWidget {
  final PropertyListingItem listing;
  const PropertyDetailsScreen({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final p = listing;
    final images = coverAndGallery(_fullPropertyImageUrl(p.coverImageUrl), p.photos.map((photo) => _fullPropertyImageUrl(photo.url)));

    return Scaffold(
      appBar: AppBar(title: Text(p.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (images.isNotEmpty) PhotoCarousel(imageUrls: images),
          const SizedBox(height: 12),
          Text(p.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(p.area, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            Chip(label: Text(p.listingType == 'ForRent' ? 'For Rent' : 'For Sale')),
            Chip(label: Text(p.kind)),
            if (p.bedrooms > 0) Chip(label: Text('${p.bedrooms} bedroom(s)')),
            if (p.bathrooms > 0) Chip(label: Text('${p.bathrooms} bathroom(s)')),
            if (p.areaSqm != null) Chip(label: Text('${p.areaSqm} sqm')),
          ]),
          const SizedBox(height: 12),
          Text('\$${p.priceUsd.toStringAsFixed(0)}${p.listingType == 'ForRent' ? ' / month' : ''}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          if (p.description != null && p.description!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(p.description!),
          ],
          if (p.address != null && p.address!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Address: ${p.address}', style: const TextStyle(color: Colors.grey)),
          ],
          const Divider(height: 32),
          Row(
            children: [
              Expanded(child: Text(p.agentName, style: const TextStyle(fontWeight: FontWeight.bold))),
              ContactButtons(phoneNumber: p.contactPhone ?? p.contactWhatsApp),
            ],
          ),
        ],
      ),
    );
  }
}
