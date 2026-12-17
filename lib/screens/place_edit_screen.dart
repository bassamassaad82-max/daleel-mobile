import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../config.dart';
import '../models/models.dart';
import '../services/api_service.dart';

const List<String> _categoryValues = [
  'Historical', 'Religious', 'Souk', 'Restaurant', 'Cafe', 'Shop', 'Nature',
  'Pharmacy', 'Hotel', 'CarRental', 'BeachResort'
];

/// One thumbnail in the album grid, with a small "x" to remove it. Pass
/// either [imageUrl] (already-uploaded photo) or [file] (freshly picked,
/// not uploaded yet) - not both.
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
              child: const CircleAvatar(
                radius: 10,
                backgroundColor: Colors.black54,
                child: Icon(Icons.close, size: 12, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Admin-only screen to add a new place or edit an existing one, including
/// picking/uploading its photo. Reached from ExploreScreen when
/// AuthState.isAdmin is true.
class PlaceEditScreen extends StatefulWidget {
  final Place? existing; // null = creating a new place
  const PlaceEditScreen({super.key, this.existing});

  @override
  State<PlaceEditScreen> createState() => _PlaceEditScreenState();
}

class _PlaceEditScreenState extends State<PlaceEditScreen> {
  late final TextEditingController _name;
  late final TextEditingController _nameAr;
  late final TextEditingController _description;
  late final TextEditingController _area;
  late final TextEditingController _address;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;
  late final TextEditingController _website;
  late final TextEditingController _phone;
  late String _category;
  late bool _isFeatured;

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
    _name = TextEditingController(text: p?.name ?? '');
    _nameAr = TextEditingController(text: p?.nameAr ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _area = TextEditingController(text: p?.area ?? '');
    _address = TextEditingController(text: p?.address ?? '');
    _latitude = TextEditingController(text: p?.latitude?.toString() ?? '');
    _longitude = TextEditingController(text: p?.longitude?.toString() ?? '');
    _website = TextEditingController(text: p?.website ?? '');
    _phone = TextEditingController(text: p?.phoneNumber ?? '');
    _category = p?.category.isNotEmpty == true ? p!.category : _categoryValues.first;
    _isFeatured = p?.isFeatured ?? false;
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
      await auth.api.deletePlaceGalleryPhoto(widget.existing!.id, photo.id);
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

      final place = Place(
        id: widget.existing?.id ?? 0,
        name: _name.text.trim(),
        nameAr: _nameAr.text.trim(),
        description: _description.text.trim(),
        category: _category,
        area: _area.text.trim(),
        address: _address.text.trim().isEmpty ? null : _address.text.trim(),
        latitude: double.tryParse(_latitude.text),
        longitude: double.tryParse(_longitude.text),
        website: _website.text.trim().isEmpty ? null : _website.text.trim(),
        phoneNumber: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        isFeatured: _isFeatured,
      );

      var saved = widget.existing == null
          ? await auth.api.createPlace(place)
          : await auth.api.updatePlace(widget.existing!.id, place);

      if (_pickedCoverImage != null) {
        saved = await auth.api.uploadPlacePhoto(saved.id, _pickedCoverImage!.path);
      }

      if (_pickedGalleryImages.isNotEmpty) {
        setState(() => _uploadingGallery = true);
        for (final img in _pickedGalleryImages) {
          saved = await auth.api.addPlaceGalleryPhoto(saved.id, img.path);
        }
      }

      if (!mounted) return;
      // Cover + any newly picked gallery photos were already uploaded above
      // using the place's id (freshly created or existing), so it's safe to
      // finish here either way.
      Navigator.of(context).pop(true); // true = caller (ExploreScreen) should refresh
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Could not save this place.');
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
    // photoUrl from the server is relative (e.g. "/uploads/places/5/x.jpg") -
    // Image.network needs the full address.
    final rawPhotoUrl = widget.existing?.photoUrl;
    final currentPhotoUrl = rawPhotoUrl == null
        ? null
        : (rawPhotoUrl.startsWith('http') ? rawPhotoUrl : '${ApiConfig.baseUrl}$rawPhotoUrl');
    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'Add place' : 'Edit place')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Cover photo (shown in lists)', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: _pickCoverImage,
            child: Container(
              height: 160,
              decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(8)),
              child: _pickedCoverImage != null
                  ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(_pickedCoverImage!.path), fit: BoxFit.cover))
                  : (currentPhotoUrl != null
                      ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(currentPhotoUrl, fit: BoxFit.cover))
                      : const Center(child: Icon(Icons.add_a_photo, size: 40, color: Colors.grey))),
            ),
          ),
          const SizedBox(height: 4),
          const Text('Tap to pick a cover photo', style: TextStyle(color: Colors.grey, fontSize: 12), textAlign: TextAlign.center),

          const SizedBox(height: 20),
          const Text('Photo album (multiple photos)', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // Already-uploaded gallery photos (only present when editing).
              for (final photo in _existingGalleryPhotos)
                _GalleryThumb(
                  imageUrl: photo.url.startsWith('http') ? photo.url : '${ApiConfig.baseUrl}${photo.url}',
                  onDelete: () => _deleteExistingGalleryPhoto(photo),
                ),
              // Newly picked photos, not uploaded yet - go up when Save is tapped.
              for (final img in _pickedGalleryImages)
                _GalleryThumb(
                  file: File(img.path),
                  onDelete: () => setState(() => _pickedGalleryImages.remove(img)),
                ),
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
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name (English)', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _nameAr, decoration: const InputDecoration(labelText: 'Name (Arabic)', border: OutlineInputBorder()), textDirection: TextDirection.rtl),
          const SizedBox(height: 12),
          TextField(controller: _description, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()), maxLines: 4),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _category,
            decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
            items: _categoryValues.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) => setState(() => _category = v ?? _category),
          ),
          const SizedBox(height: 12),
          TextField(controller: _area, decoration: const InputDecoration(labelText: 'Area / neighborhood', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _address, decoration: const InputDecoration(labelText: 'Address (optional)', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _latitude, decoration: const InputDecoration(labelText: 'Latitude', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _longitude, decoration: const InputDecoration(labelText: 'Longitude', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _website, decoration: const InputDecoration(labelText: 'Website (optional)', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _phone, decoration: const InputDecoration(labelText: 'Phone number (optional)', border: OutlineInputBorder())),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Featured (shown first)'),
            value: _isFeatured,
            onChanged: (v) => setState(() => _isFeatured = v),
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
