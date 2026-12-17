import 'dart:io';
import 'shop_card_screen.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../config.dart';
import '../listing_kind.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/confirm_delete.dart';

String? _fullCarImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

const List<String> _conditionValues = ['New', 'Used'];
const List<String> _transmissionValues = ['Automatic', 'Manual'];
const List<String> _fuelValues = ['Petrol', 'Diesel', 'Hybrid', 'Electric'];

/// Seller's own car listings ("My car listings"), reached from the drawer
/// when signed in as a Seller. Mirrors SellerController's web Manage view.
class SellerCarsScreen extends StatefulWidget {
  const SellerCarsScreen({super.key});
  @override
  State<SellerCarsScreen> createState() => _SellerCarsScreenState();
}

class _SellerCarsScreenState extends State<SellerCarsScreen> {
  List<CarListingItem> _listings = [];
  bool _loading = true;
  bool _isVerified = false;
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
      final listings = await auth.api.myCarListings();
      final verified = await auth.api.isAccountVerified();
      setState(() {
        _listings = listings;
        _isVerified = verified;
      });
    } catch (e) {
      setState(() => _error = 'Could not load your listings.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _statusBadge(CarListingItem c) {
    if (c.isSold) return const Chip(label: Text('Sold'), backgroundColor: Colors.black12);
    if (c.isApproved && c.isPublished) return const Chip(label: Text('Live'), backgroundColor: Colors.green, labelStyle: TextStyle(color: Colors.white));
    if (!c.isPublished) return const Chip(label: Text('Paused'));
    return const Chip(label: Text('Pending approval'), backgroundColor: Colors.orange, labelStyle: TextStyle(color: Colors.white));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My car listings'), actions: [IconButton(tooltip: 'My QR card · بطاقتي', icon: const Icon(Icons.qr_code_2), onPressed: () => openShopCard(context))]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: !_isVerified
            ? null
            : () async {
                final saved = await openAddListing(context, ListingKind.car);
                if (saved == true) _load();
              },
        backgroundColor: _isVerified ? null : Colors.grey,
        icon: const Icon(Icons.add),
        label: const Text('أضف إعلان / Add listing'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
              : Column(
                  children: [
                    if (!_isVerified)
                      Container(
                        width: double.infinity,
                        color: Colors.orange.shade50,
                        padding: const EdgeInsets.all(12),
                        child: const Text(
                          "Your account is awaiting admin approval - you'll be able to post listings and be notified as soon as it's approved.\n"
                          "حسابك بانتظار موافقة المسؤول - ستتمكن من نشر الإعلانات وستصلك إشعار فور الموافقة عليه.",
                          style: TextStyle(color: Colors.deepOrange, fontSize: 13),
                        ),
                      ),
                    Expanded(
                      child: _listings.isEmpty
                          ? const Center(child: Text('You have no listings yet - tap "Add listing" to post your first car.'))
                          : RefreshIndicator(
                              onRefresh: _load,
                              child: ListView.builder(
                                padding: const EdgeInsets.only(top: 8, bottom: 96), // last row stays above the Add button
                                itemCount: _listings.length,
                                itemBuilder: (context, index) {
                                  final c = _listings[index];
                                  final imageUrl = _fullCarImageUrl(c.coverImageUrl);
                                  return Card(
                                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    child: InkWell(
                                      onTap: () async {
                                        final saved = await Navigator.of(context)
                                            .push(MaterialPageRoute(builder: (_) => CarListingEditScreen(existing: c)));
                                        if (saved == true) _load();
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Row(
                                          children: [
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(8),
                                              child: imageUrl != null
                                                  ? Image.network(imageUrl, width: 90, height: 70, fit: BoxFit.cover)
                                                  : Container(width: 90, height: 70, color: Colors.grey.shade300, child: const Icon(Icons.directions_car)),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text('${c.year} ${c.brandName} ${c.modelName}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                                  Text('\$${c.priceUsd.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                                  const SizedBox(height: 4),
                                                  _statusBadge(c),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'حذف / Delete',
                                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                                              onPressed: () async {
                                                final api = pkg_provider.Provider.of<AuthState>(context, listen: false).api;
                                                if (await confirmDelete(context, '${c.year} ${c.brandName} ${c.modelName}', () => api.deleteCarListing(c.id)) && mounted) _load();
                                              },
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

class _GalleryThumb extends StatelessWidget {
  final String? imageUrl;
  final File? file;
  final VoidCallback onDelete;
  const _GalleryThumb({this.imageUrl, this.file, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 80,
      height: 80,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: file != null
                ? Image.file(file!, width: 80, height: 80, fit: BoxFit.cover)
                : Image.network(imageUrl!, width: 80, height: 80, fit: BoxFit.cover),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: GestureDetector(
              onTap: onDelete,
              child: const CircleAvatar(radius: 10, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 12, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Add/edit a car listing, including cover photo + gallery album. Reached
/// from SellerCarsScreen. Any save (create or edit) sends the listing back
/// for admin re-approval, same as the web dashboard.
class CarListingEditScreen extends StatefulWidget {
  final CarListingItem? existing; // null = creating a new listing
  const CarListingEditScreen({super.key, this.existing});

  @override
  State<CarListingEditScreen> createState() => _CarListingEditScreenState();
}

class _CarListingEditScreenState extends State<CarListingEditScreen> {
  List<CarBrand> _brands = [];
  int? _brandId;
  int? _modelId;
  late final TextEditingController _year;
  late final TextEditingController _mileage;
  late final TextEditingController _price;
  late final TextEditingController _color;
  late final TextEditingController _area;
  late final TextEditingController _description;
  late final TextEditingController _phone;
  late final TextEditingController _whatsapp;
  late String _condition;
  late String _transmission;
  late String _fuel;
  late bool _isPublished;
  late bool _isSold;

  XFile? _pickedCoverImage;
  List<XFile> _pickedGalleryImages = [];
  List<PlacePhotoItem> _existingGalleryPhotos = [];
  bool _saving = false;
  bool _uploadingGallery = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    _brandId = c?.carBrandId;
    _modelId = c?.carModelId;
    _year = TextEditingController(text: c?.year.toString() ?? DateTime.now().year.toString());
    _mileage = TextEditingController(text: c?.mileageKm.toString() ?? '');
    _price = TextEditingController(text: c?.priceUsd.toString() ?? '');
    _color = TextEditingController(text: c?.color ?? '');
    _area = TextEditingController(text: c?.area ?? '');
    _description = TextEditingController(text: c?.description ?? '');
    _phone = TextEditingController(text: c?.contactPhone ?? '');
    _whatsapp = TextEditingController(text: c?.contactWhatsApp ?? '');
    _condition = c?.condition.isNotEmpty == true ? c!.condition : _conditionValues.first;
    _transmission = c?.transmission.isNotEmpty == true ? c!.transmission : _transmissionValues.first;
    _fuel = c?.fuel.isNotEmpty == true ? c!.fuel : _fuelValues.first;
    _isPublished = c?.isPublished ?? true;
    _isSold = c?.isSold ?? false;
    _existingGalleryPhotos = List.of(c?.photos ?? []);
    _loadBrands();
  }

  Future<void> _loadBrands() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final brands = await auth.api.carBrands();
      if (mounted) setState(() => _brands = brands);
    } catch (_) {
      // Non-fatal - user can still retry by reopening the screen.
    }
  }

  List<CarModelItem> get _modelsForSelectedBrand {
    if (_brandId == null) return [];
    return _brands.firstWhere((b) => b.id == _brandId, orElse: () => CarBrand(id: 0, name: '')).models;
  }

  Future<void> _pickCoverImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
    if (picked != null) setState(() => _pickedCoverImage = picked);
  }

  Future<void> _pickGalleryImages() async {
    final picked = await ImagePicker().pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
    if (picked.isNotEmpty) setState(() => _pickedGalleryImages = [..._pickedGalleryImages, ...picked]);
  }

  Future<void> _deleteExistingGalleryPhoto(PlacePhotoItem photo) async {
    if (widget.existing == null) return;
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      await auth.api.deleteCarGalleryPhoto(widget.existing!.id, photo.id);
      setState(() => _existingGalleryPhotos.removeWhere((p) => p.id == photo.id));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not delete this photo.')));
    }
  }

  Future<void> _save() async {
    if (_brandId == null || _modelId == null) {
      setState(() => _error = 'Please select a brand and model.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);

      final listing = CarListingItem(
        id: widget.existing?.id ?? 0,
        carBrandId: _brandId!,
        brandName: '',
        carModelId: _modelId!,
        modelName: '',
        year: int.tryParse(_year.text) ?? DateTime.now().year,
        mileageKm: int.tryParse(_mileage.text) ?? 0,
        priceUsd: double.tryParse(_price.text) ?? 0,
        condition: _condition,
        transmission: _transmission,
        fuel: _fuel,
        color: _color.text.trim().isEmpty ? null : _color.text.trim(),
        area: _area.text.trim(),
        description: _description.text.trim().isEmpty ? null : _description.text.trim(),
        contactPhone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        contactWhatsApp: _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
        isPublished: _isPublished,
        isSold: _isSold,
        isApproved: false,
        sellerName: '',
      );

      var saved = widget.existing == null
          ? await auth.api.createCarListing(listing)
          : await auth.api.updateCarListing(widget.existing!.id, listing);

      if (_pickedCoverImage != null) {
        saved = await auth.api.uploadCarCover(saved.id, _pickedCoverImage!.path);
      }

      if (_pickedGalleryImages.isNotEmpty) {
        setState(() => _uploadingGallery = true);
        for (final img in _pickedGalleryImages) {
          saved = await auth.api.addCarGalleryPhoto(saved.id, img.path);
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop(true); // true = caller should refresh
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Could not save this listing.');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _uploadingGallery = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawCoverUrl = widget.existing?.coverImageUrl;
    final currentCoverUrl = _fullCarImageUrl(rawCoverUrl);

    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Add car listing' : 'Edit car listing')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.existing != null)
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: widget.existing!.isApproved ? Colors.green.shade50 : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.existing!.isApproved
                    ? 'Approved - visible in public search.'
                    : 'Pending admin approval - not visible in public search yet.',
                style: TextStyle(color: widget.existing!.isApproved ? Colors.green.shade800 : Colors.orange.shade800),
              ),
            ),
          const Text('Cover photo', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: _pickCoverImage,
            child: Container(
              height: 160,
              decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(8)),
              child: _pickedCoverImage != null
                  ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(_pickedCoverImage!.path), fit: BoxFit.cover))
                  : (currentCoverUrl != null
                      ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(currentCoverUrl, fit: BoxFit.cover))
                      : const Center(child: Icon(Icons.add_a_photo, size: 40, color: Colors.grey))),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Photo gallery', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final photo in _existingGalleryPhotos)
                _GalleryThumb(
                  imageUrl: _fullCarImageUrl(photo.url),
                  onDelete: () => _deleteExistingGalleryPhoto(photo),
                ),
              for (final img in _pickedGalleryImages)
                _GalleryThumb(file: File(img.path), onDelete: () => setState(() => _pickedGalleryImages.remove(img))),
              GestureDetector(
                onTap: _pickGalleryImages,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.add_photo_alternate, color: Colors.grey),
                ),
              ),
            ],
          ),
          if (_uploadingGallery) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 16),
          DropdownButtonFormField<int?>(
            value: _brandId,
            decoration: const InputDecoration(labelText: 'Brand', border: OutlineInputBorder()),
            items: _brands.map((b) => DropdownMenuItem(value: b.id, child: Text(b.name))).toList(),
            onChanged: (v) => setState(() {
              _brandId = v;
              _modelId = null;
            }),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            value: _modelId,
            decoration: const InputDecoration(labelText: 'Model', border: OutlineInputBorder()),
            items: _modelsForSelectedBrand.map((m) => DropdownMenuItem(value: m.id, child: Text(m.name))).toList(),
            onChanged: (v) => setState(() => _modelId = v),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _year, decoration: const InputDecoration(labelText: 'Year', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _mileage, decoration: const InputDecoration(labelText: 'Mileage (km)', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _price, decoration: const InputDecoration(labelText: 'Price (USD)', border: OutlineInputBorder()), keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _condition,
            decoration: const InputDecoration(labelText: 'Condition', border: OutlineInputBorder()),
            items: _conditionValues.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) => setState(() => _condition = v ?? _condition),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _transmission,
            decoration: const InputDecoration(labelText: 'Transmission', border: OutlineInputBorder()),
            items: _transmissionValues.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
            onChanged: (v) => setState(() => _transmission = v ?? _transmission),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _fuel,
            decoration: const InputDecoration(labelText: 'Fuel', border: OutlineInputBorder()),
            items: _fuelValues.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
            onChanged: (v) => setState(() => _fuel = v ?? _fuel),
          ),
          const SizedBox(height: 12),
          TextField(controller: _color, decoration: const InputDecoration(labelText: 'Color (optional)', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _area, decoration: const InputDecoration(labelText: 'Area', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _description, decoration: const InputDecoration(labelText: 'Description (optional)', border: OutlineInputBorder()), maxLines: 4),
          const SizedBox(height: 12),
          TextField(controller: _phone, decoration: const InputDecoration(labelText: 'Contact phone', border: OutlineInputBorder()), keyboardType: TextInputType.phone),
          const SizedBox(height: 12),
          TextField(controller: _whatsapp, decoration: const InputDecoration(labelText: 'WhatsApp (optional)', border: OutlineInputBorder()), keyboardType: TextInputType.phone),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Published (visible once also admin-approved)'),
            value: _isPublished,
            onChanged: (v) => setState(() => _isPublished = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mark as sold'),
            value: _isSold,
            onChanged: (v) => setState(() => _isSold = v),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving ? const CircularProgressIndicator() : const Text('Save'),
          ),
        ],
      ),
    );
  }
}
