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

String? _fullCarImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

const List<String> _conditionValues = ['New', 'Used'];
const List<String> _transmissionValues = ['Automatic', 'Manual'];
const List<String> _fuelValues = ['Petrol', 'Diesel', 'Hybrid', 'Electric'];

/// Browse + filter cars for sale ("Buy & Sell Cars" - Daleel's OLX-style
/// section). Read-only browsing here; listing management lives in
/// SellerCarListingsScreen, reached from the drawer when signed in as a Seller.
class CarsScreen extends StatefulWidget {
  const CarsScreen({super.key});
  @override
  State<CarsScreen> createState() => _CarsScreenState();
}

class _CarsScreenState extends State<CarsScreen> {
  List<CarListingItem> _listings = [];
  List<CarBrand> _brands = [];
  final _searchController = TextEditingController();
  int? _brandId;
  int? _modelId;
  String? _condition;
  String? _transmission;
  String? _fuel;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final brands = await auth.api.carBrands();
      if (mounted) setState(() => _brands = brands);
    } catch (_) {
      // Non-fatal - filters just won't populate.
    }
    await _load();
  }

  Future<void> _load() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    setState(() => _loading = true);
    try {
      final listings = await auth.api.cars(
        brandId: _brandId,
        modelId: _modelId,
        condition: _condition,
        transmission: _transmission,
        fuel: _fuel,
        q: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
      );
      setState(() => _listings = listings);
    } catch (e) {
      setState(() => _error = 'Could not load cars.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<CarModelItem> get _modelsForSelectedBrand {
    if (_brandId == null) return [];
    return _brands.firstWhere((b) => b.id == _brandId, orElse: () => CarBrand(id: 0, name: '')).models;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: const AddListingButton(kind: ListingKind.car),
      appBar: AppBar(title: const Text('Buy & Sell Cars')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Search brand, model, area...',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _load),
              ),
              onSubmitted: (_) => _load(),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 140,
                  child: DropdownButtonFormField<int?>(
                    value: _brandId,
                    decoration: const InputDecoration(labelText: 'Brand', border: OutlineInputBorder(), isDense: true),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Any brand')),
                      ..._brands.map((b) => DropdownMenuItem(value: b.id, child: Text(b.name))),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _brandId = v;
                        _modelId = null;
                      });
                      _load();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 140,
                  child: DropdownButtonFormField<int?>(
                    value: _modelId,
                    decoration: const InputDecoration(labelText: 'Model', border: OutlineInputBorder(), isDense: true),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Any model')),
                      ..._modelsForSelectedBrand.map((m) => DropdownMenuItem(value: m.id, child: Text(m.name))),
                    ],
                    onChanged: (v) {
                      setState(() => _modelId = v);
                      _load();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 130,
                  child: DropdownButtonFormField<String?>(
                    value: _condition,
                    decoration: const InputDecoration(labelText: 'Condition', border: OutlineInputBorder(), isDense: true),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Any')),
                      ..._conditionValues.map((c) => DropdownMenuItem(value: c, child: Text(c))),
                    ],
                    onChanged: (v) {
                      setState(() => _condition = v);
                      _load();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 150,
                  child: DropdownButtonFormField<String?>(
                    value: _transmission,
                    decoration: const InputDecoration(labelText: 'Transmission', border: OutlineInputBorder(), isDense: true),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Any')),
                      ..._transmissionValues.map((t) => DropdownMenuItem(value: t, child: Text(t))),
                    ],
                    onChanged: (v) {
                      setState(() => _transmission = v);
                      _load();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 130,
                  child: DropdownButtonFormField<String?>(
                    value: _fuel,
                    decoration: const InputDecoration(labelText: 'Fuel', border: OutlineInputBorder(), isDense: true),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Any')),
                      ..._fuelValues.map((f) => DropdownMenuItem(value: f, child: Text(f))),
                    ],
                    onChanged: (v) {
                      setState(() => _fuel = v);
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                    : _listings.isEmpty
                        ? const Center(child: Text('No cars match right now.'))
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.builder(
                              itemCount: _listings.length,
                              itemBuilder: (context, index) {
                                final c = _listings[index];
                                final imageUrl = _fullCarImageUrl(c.coverImageUrl);
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  child: InkWell(
                                    onTap: () => Navigator.of(context)
                                        .push(MaterialPageRoute(builder: (_) => CarDetailsScreen(listing: c))),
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
                                                    child: const Icon(Icons.directions_car),
                                                  ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('${c.year} ${c.brandName} ${c.modelName}',
                                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                                Text('${c.area}${c.mileageKm > 0 ? ' · ${c.mileageKm} km' : ''} · ${c.transmission} · ${c.fuel}',
                                                    style: const TextStyle(fontSize: 12)),
                                                Text('\$${c.priceUsd.toStringAsFixed(0)}',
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

class CarDetailsScreen extends StatelessWidget {
  final CarListingItem listing;
  const CarDetailsScreen({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final c = listing;
    final images = coverAndGallery(_fullCarImageUrl(c.coverImageUrl), c.photos.map((photo) => _fullCarImageUrl(photo.url)));

    return Scaffold(
      appBar: AppBar(title: Text('${c.year} ${c.brandName} ${c.modelName}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (images.isNotEmpty) PhotoCarousel(imageUrls: images),
          const SizedBox(height: 12),
          Text('${c.year} ${c.brandName} ${c.modelName}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(c.area, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            Chip(label: Text(c.condition)),
            if (c.mileageKm > 0) Chip(label: Text('${c.mileageKm} km')),
            Chip(label: Text(c.transmission)),
            Chip(label: Text(c.fuel)),
            if (c.color != null && c.color!.isNotEmpty) Chip(label: Text(c.color!)),
          ]),
          const SizedBox(height: 12),
          Text('\$${c.priceUsd.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          if (c.description != null && c.description!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(c.description!),
          ],
          const Divider(height: 32),
          Row(
            children: [
              Expanded(child: Text(c.sellerName, style: const TextStyle(fontWeight: FontWeight.bold))),
              ContactButtons(phoneNumber: c.contactPhone ?? c.contactWhatsApp),
            ],
          ),
        ],
      ),
    );
  }
}
