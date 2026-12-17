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

String? _fullRentalImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

const List<String> _propertyTypeValues = ['Apartment', 'Room', 'House', 'Studio', 'Villa'];

/// Host's own rental listings ("My listings"), reached from the drawer when
/// signed in as a Host. Mirrors HostController's web dashboard (listing
/// management half - booking accept/reject already has its own mobile flow).
class HostRentalsScreen extends StatefulWidget {
  const HostRentalsScreen({super.key});
  @override
  State<HostRentalsScreen> createState() => _HostRentalsScreenState();
}

class _HostRentalsScreenState extends State<HostRentalsScreen> {
  List<HostRentalListingItem> _listings = [];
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
      final listings = await auth.api.myRentalListings();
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

  Future<void> _delete(HostRentalListingItem l) async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete listing?'),
        content: Text('This will permanently remove "${l.title}".'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await auth.api.deleteRentalListing(l.id);
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not delete this listing.')));
    }
  }

  Widget _statusBadge(HostRentalListingItem l) {
    if (l.isApproved && l.isPublished) return const Chip(label: Text('Live'), backgroundColor: Colors.green, labelStyle: TextStyle(color: Colors.white));
    if (!l.isPublished) return const Chip(label: Text('Paused'));
    return const Chip(label: Text('Pending approval'), backgroundColor: Colors.orange, labelStyle: TextStyle(color: Colors.white));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My rental listings'), actions: [IconButton(tooltip: 'My QR card · بطاقتي', icon: const Icon(Icons.qr_code_2), onPressed: () => openShopCard(context))]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: !_isVerified
            ? null
            : () async {
                final saved = await openAddListing(context, ListingKind.stay);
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
                        ? const Center(child: Text('You have no listings yet - tap "Add listing" to post your first stay.'))
                        : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.only(top: 8, bottom: 96), // last row stays above the Add button
                        itemCount: _listings.length,
                        itemBuilder: (context, index) {
                          final l = _listings[index];
                          final imageUrl = _fullRentalImageUrl(l.coverImageUrl);
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: InkWell(
                              onTap: () async {
                                final saved = await Navigator.of(context)
                                    .push(MaterialPageRoute(builder: (_) => RentalListingEditScreen(existing: l)));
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
                                          : Container(width: 90, height: 70, color: Colors.grey.shade300, child: const Icon(Icons.home)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(l.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                                          Text('\$${l.pricePerNightUsd.toStringAsFixed(0)}/night', style: const TextStyle(fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 4),
                                          _statusBadge(l),
                                        ],
                                      ),
                                    ),
                                    IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(l)),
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

/// Add/edit a rental listing, including cover photo, gallery album, and
/// manually blocked date ranges. Reached from HostRentalsScreen. Any save
/// (create or edit) sends the listing back for admin re-approval, same as
/// the web dashboard.
class RentalListingEditScreen extends StatefulWidget {
  final HostRentalListingItem? existing; // null = creating a new listing
  const RentalListingEditScreen({super.key, this.existing});

  @override
  State<RentalListingEditScreen> createState() => _RentalListingEditScreenState();
}

class _RentalListingEditScreenState extends State<RentalListingEditScreen> {
  late final TextEditingController _title;
  late final TextEditingController _titleAr;
  late final TextEditingController _description;
  late final TextEditingController _area;
  late final TextEditingController _address;
  late final TextEditingController _price;
  late final TextEditingController _maxGuests;
  late final TextEditingController _bedrooms;
  late final TextEditingController _bathrooms;
  late final TextEditingController _amenities;
  late String _propertyType;
  late bool _isPublished;

  XFile? _pickedCoverImage;
  List<XFile> _pickedGalleryImages = [];
  List<PlacePhotoItem> _existingGalleryPhotos = [];
  List<HostRentalBlockedRangeItem> _blockedRanges = [];
  bool _saving = false;
  bool _uploadingGallery = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final l = widget.existing;
    _title = TextEditingController(text: l?.title ?? '');
    _titleAr = TextEditingController(text: l?.titleAr ?? '');
    _description = TextEditingController(text: l?.description ?? '');
    _area = TextEditingController(text: l?.area ?? '');
    _address = TextEditingController(text: l?.address ?? '');
    _price = TextEditingController(text: l?.pricePerNightUsd.toString() ?? '');
    _maxGuests = TextEditingController(text: l?.maxGuests.toString() ?? '1');
    _bedrooms = TextEditingController(text: l?.bedrooms.toString() ?? '');
    _bathrooms = TextEditingController(text: l?.bathrooms.toString() ?? '1');
    _amenities = TextEditingController(text: l?.amenitiesText ?? '');
    _propertyType = l?.propertyType.isNotEmpty == true ? l!.propertyType : _propertyTypeValues.first;
    _isPublished = l?.isPublished ?? true;
    _existingGalleryPhotos = List.of(l?.photos ?? []);
    _blockedRanges = List.of(l?.blockedRanges ?? []);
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
      await auth.api.deleteRentalGalleryPhoto(widget.existing!.id, photo.id);
      setState(() => _existingGalleryPhotos.removeWhere((p) => p.id == photo.id));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not delete this photo.')));
    }
  }

  Future<void> _addBlockedRange() async {
    if (widget.existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Save the listing first, then block dates.')));
      return;
    }
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (range == null) return;
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final updated = await auth.api.addRentalBlockedRange(widget.existing!.id, range.start, range.end);
      setState(() => _blockedRanges = updated.blockedRanges);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not block these dates.')));
    }
  }

  Future<void> _deleteBlockedRange(HostRentalBlockedRangeItem range) async {
    if (widget.existing == null) return;
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final updated = await auth.api.deleteRentalBlockedRange(widget.existing!.id, range.id);
      setState(() => _blockedRanges = updated.blockedRanges);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not remove this block.')));
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty || _area.text.trim().isEmpty) {
      setState(() => _error = 'Please fill in the title and area.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);

      final listing = HostRentalListingItem(
        id: widget.existing?.id ?? 0,
        title: _title.text.trim(),
        titleAr: _titleAr.text.trim().isEmpty ? null : _titleAr.text.trim(),
        description: _description.text.trim(),
        propertyType: _propertyType,
        area: _area.text.trim(),
        address: _address.text.trim().isEmpty ? null : _address.text.trim(),
        latitude: widget.existing?.latitude ?? 0,
        longitude: widget.existing?.longitude ?? 0,
        pricePerNightUsd: double.tryParse(_price.text) ?? 0,
        maxGuests: int.tryParse(_maxGuests.text) ?? 1,
        bedrooms: int.tryParse(_bedrooms.text) ?? 0,
        bathrooms: int.tryParse(_bathrooms.text) ?? 1,
        amenitiesText: _amenities.text.trim().isEmpty ? null : _amenities.text.trim(),
        isApproved: false,
        isPublished: _isPublished,
        createdAtUtc: widget.existing?.createdAtUtc ?? DateTime.now(),
      );

      var saved = widget.existing == null
          ? await auth.api.createRentalListing(listing)
          : await auth.api.updateRentalListing(widget.existing!.id, listing);

      if (_pickedCoverImage != null) {
        saved = await auth.api.uploadRentalCover(saved.id, _pickedCoverImage!.path);
      }

      if (_pickedGalleryImages.isNotEmpty) {
        setState(() => _uploadingGallery = true);
        for (final img in _pickedGalleryImages) {
          saved = await auth.api.addRentalGalleryPhoto(saved.id, img.path);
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
    final currentCoverUrl = _fullRentalImageUrl(rawCoverUrl);

    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Add listing' : 'Edit listing')),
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
                  imageUrl: _fullRentalImageUrl(photo.url),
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
          TextField(controller: _title, decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _titleAr, decoration: const InputDecoration(labelText: 'Title (Arabic, optional)', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _propertyType,
            decoration: const InputDecoration(labelText: 'Property type', border: OutlineInputBorder()),
            items: _propertyTypeValues.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
            onChanged: (v) => setState(() => _propertyType = v ?? _propertyType),
          ),
          const SizedBox(height: 12),
          TextField(controller: _area, decoration: const InputDecoration(labelText: 'Area', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _address, decoration: const InputDecoration(labelText: 'Address (optional)', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _price, decoration: const InputDecoration(labelText: 'Price per night (USD)', border: OutlineInputBorder()), keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _maxGuests, decoration: const InputDecoration(labelText: 'Max guests', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _bedrooms, decoration: const InputDecoration(labelText: 'Bedrooms', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _bathrooms, decoration: const InputDecoration(labelText: 'Bathrooms', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _description, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()), maxLines: 4),
          const SizedBox(height: 12),
          TextField(controller: _amenities, decoration: const InputDecoration(labelText: 'Amenities (optional)', border: OutlineInputBorder()), maxLines: 2),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Published (visible once also admin-approved)'),
            value: _isPublished,
            onChanged: (v) => setState(() => _isPublished = v),
          ),
          const Divider(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Blocked dates', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              TextButton.icon(onPressed: _addBlockedRange, icon: const Icon(Icons.event_busy), label: const Text('Block dates')),
            ],
          ),
          if (widget.existing == null)
            const Text('Save the listing first, then you can block specific dates.', style: TextStyle(color: Colors.grey)),
          for (final r in _blockedRanges)
            Card(
              child: ListTile(
                title: Text('${r.startDate.toString().split(" ").first} - ${r.endDate.toString().split(" ").first}'),
                subtitle: r.reason != null ? Text(r.reason!) : null,
                trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _deleteBlockedRange(r)),
              ),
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
