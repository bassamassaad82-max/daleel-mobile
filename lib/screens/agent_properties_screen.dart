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

String? _fullPropertyImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

const List<String> _listingTypeValues = ['ForSale', 'ForRent'];
const List<String> _kindValues = ['Apartment', 'House', 'Land', 'Office', 'Shop', 'Warehouse', 'Chalet'];

String _listingTypeLabel(String v) => v == 'ForRent' ? 'For Rent' : 'For Sale';

/// Agent's own property listings ("My property listings"), reached from the
/// drawer when signed in as an Agent. Mirrors AgentController's web Manage view.
class AgentPropertiesScreen extends StatefulWidget {
  const AgentPropertiesScreen({super.key});
  @override
  State<AgentPropertiesScreen> createState() => _AgentPropertiesScreenState();
}

class _AgentPropertiesScreenState extends State<AgentPropertiesScreen> {
  List<PropertyListingItem> _listings = [];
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
      final listings = await auth.api.myPropertyListings();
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

  Widget _statusBadge(PropertyListingItem p) {
    if (p.isSold) return Chip(label: Text(p.listingType == 'ForRent' ? 'Rented' : 'Sold'), backgroundColor: Colors.black12);
    if (p.isApproved && p.isPublished) return const Chip(label: Text('Live'), backgroundColor: Colors.green, labelStyle: TextStyle(color: Colors.white));
    if (!p.isPublished) return const Chip(label: Text('Paused'));
    return const Chip(label: Text('Pending approval'), backgroundColor: Colors.orange, labelStyle: TextStyle(color: Colors.white));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My property listings'), actions: [IconButton(tooltip: 'My QR card · بطاقتي', icon: const Icon(Icons.qr_code_2), onPressed: () => openShopCard(context))]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: !_isVerified
            ? null
            : () async {
                final saved = await openAddListing(context, ListingKind.property);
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
              : Column(children: [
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
                        ? const Center(child: Text('You have no listings yet - tap "Add listing" to post your first property.'))
                        : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.only(top: 8, bottom: 96), // last row stays above the Add button
                        itemCount: _listings.length,
                        itemBuilder: (context, index) {
                          final p = _listings[index];
                          final imageUrl = _fullPropertyImageUrl(p.coverImageUrl);
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: InkWell(
                              onTap: () async {
                                final saved = await Navigator.of(context)
                                    .push(MaterialPageRoute(builder: (_) => PropertyListingEditScreen(existing: p)));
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
                                          : Container(width: 90, height: 70, color: Colors.grey.shade300, child: const Icon(Icons.apartment)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(p.title, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                          Text('\$${p.priceUsd.toStringAsFixed(0)}${p.listingType == 'ForRent' ? ' / mo' : ''}',
                                              style: const TextStyle(fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 4),
                                          _statusBadge(p),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'حذف / Delete',
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      onPressed: () async {
                                        final api = pkg_provider.Provider.of<AuthState>(context, listen: false).api;
                                        if (await confirmDelete(context, p.title, () => api.deletePropertyListing(p.id)) && mounted) _load();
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
                ]),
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

/// Add/edit a property listing, including cover photo + gallery album.
/// Reached from AgentPropertiesScreen. Any save (create or edit) sends the
/// listing back for admin re-approval, same as the web dashboard.
class PropertyListingEditScreen extends StatefulWidget {
  final PropertyListingItem? existing; // null = creating a new listing
  const PropertyListingEditScreen({super.key, this.existing});

  @override
  State<PropertyListingEditScreen> createState() => _PropertyListingEditScreenState();
}

class _PropertyListingEditScreenState extends State<PropertyListingEditScreen> {
  late final TextEditingController _title;
  late final TextEditingController _titleAr;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _bedrooms;
  late final TextEditingController _bathrooms;
  late final TextEditingController _areaSqm;
  late final TextEditingController _area;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _whatsapp;
  late String _listingType;
  late String _kind;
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
    final p = widget.existing;
    _title = TextEditingController(text: p?.title ?? '');
    _titleAr = TextEditingController(text: p?.titleAr ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _price = TextEditingController(text: p?.priceUsd.toString() ?? '');
    _bedrooms = TextEditingController(text: p?.bedrooms.toString() ?? '');
    _bathrooms = TextEditingController(text: p?.bathrooms.toString() ?? '');
    _areaSqm = TextEditingController(text: p?.areaSqm?.toString() ?? '');
    _area = TextEditingController(text: p?.area ?? '');
    _address = TextEditingController(text: p?.address ?? '');
    _phone = TextEditingController(text: p?.contactPhone ?? '');
    _whatsapp = TextEditingController(text: p?.contactWhatsApp ?? '');
    _listingType = p?.listingType.isNotEmpty == true ? p!.listingType : _listingTypeValues.first;
    _kind = p?.kind.isNotEmpty == true ? p!.kind : _kindValues.first;
    _isPublished = p?.isPublished ?? true;
    _isSold = p?.isSold ?? false;
    _existingGalleryPhotos = List.of(p?.photos ?? []);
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
      await auth.api.deletePropertyGalleryPhoto(widget.existing!.id, photo.id);
      setState(() => _existingGalleryPhotos.removeWhere((p) => p.id == photo.id));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not delete this photo.')));
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);

      final listing = PropertyListingItem(
        id: widget.existing?.id ?? 0,
        listingType: _listingType,
        kind: _kind,
        title: _title.text.trim(),
        titleAr: _titleAr.text.trim().isEmpty ? null : _titleAr.text.trim(),
        description: _description.text.trim().isEmpty ? null : _description.text.trim(),
        priceUsd: double.tryParse(_price.text) ?? 0,
        bedrooms: int.tryParse(_bedrooms.text) ?? 0,
        bathrooms: int.tryParse(_bathrooms.text) ?? 0,
        areaSqm: _areaSqm.text.trim().isEmpty ? null : int.tryParse(_areaSqm.text),
        area: _area.text.trim(),
        address: _address.text.trim().isEmpty ? null : _address.text.trim(),
        contactPhone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        contactWhatsApp: _whatsapp.text.trim().isEmpty ? null : _whatsapp.text.trim(),
        isPublished: _isPublished,
        isSold: _isSold,
        isApproved: false,
        agentName: '',
      );

      var saved = widget.existing == null
          ? await auth.api.createPropertyListing(listing)
          : await auth.api.updatePropertyListing(widget.existing!.id, listing);

      if (_pickedCoverImage != null) {
        saved = await auth.api.uploadPropertyCover(saved.id, _pickedCoverImage!.path);
      }

      if (_pickedGalleryImages.isNotEmpty) {
        setState(() => _uploadingGallery = true);
        for (final img in _pickedGalleryImages) {
          saved = await auth.api.addPropertyGalleryPhoto(saved.id, img.path);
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
    final currentCoverUrl = _fullPropertyImageUrl(widget.existing?.coverImageUrl);

    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Add property listing' : 'Edit property listing')),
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
                  imageUrl: _fullPropertyImageUrl(photo.url),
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
          DropdownButtonFormField<String>(
            value: _listingType,
            decoration: const InputDecoration(labelText: 'Listing type', border: OutlineInputBorder()),
            items: _listingTypeValues.map((t) => DropdownMenuItem(value: t, child: Text(_listingTypeLabel(t)))).toList(),
            onChanged: (v) => setState(() => _listingType = v ?? _listingType),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _kind,
            decoration: const InputDecoration(labelText: 'Property type', border: OutlineInputBorder()),
            items: _kindValues.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
            onChanged: (v) => setState(() => _kind = v ?? _kind),
          ),
          const SizedBox(height: 12),
          TextField(controller: _title, decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()), textDirection: TextDirection.ltr),
          const SizedBox(height: 12),
          TextField(controller: _titleAr, decoration: const InputDecoration(labelText: 'Title (Arabic, optional)', border: OutlineInputBorder()), textDirection: TextDirection.rtl),
          const SizedBox(height: 12),
          TextField(controller: _description, decoration: const InputDecoration(labelText: 'Description (optional)', border: OutlineInputBorder()), maxLines: 4),
          const SizedBox(height: 12),
          TextField(controller: _price, decoration: InputDecoration(labelText: _listingType == 'ForRent' ? 'Monthly rent (USD)' : 'Price (USD)', border: const OutlineInputBorder()), keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _bedrooms, decoration: const InputDecoration(labelText: 'Bedrooms', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _bathrooms, decoration: const InputDecoration(labelText: 'Bathrooms', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _areaSqm, decoration: const InputDecoration(labelText: 'Area (sqm, optional)', border: OutlineInputBorder()), keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          TextField(controller: _area, decoration: const InputDecoration(labelText: 'Area / neighborhood', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _address, decoration: const InputDecoration(labelText: 'Address (optional)', border: OutlineInputBorder())),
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
            title: Text(_listingType == 'ForRent' ? 'Mark as rented' : 'Mark as sold'),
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
