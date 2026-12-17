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

String? _fullMarketplaceImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

const List<String> _itemConditionValues = ['New', 'Used'];

/// Seller's own general-marketplace items ("My marketplace items"), reached
/// from the drawer when signed in as a Seller. Mirrors SellerController's web
/// ManageItems view - same architecture/role as SellerCarsScreen, just with
/// category/sub-category instead of brand/model.
class SellerMarketplaceScreen extends StatefulWidget {
  const SellerMarketplaceScreen({super.key});
  @override
  State<SellerMarketplaceScreen> createState() => _SellerMarketplaceScreenState();
}

class _SellerMarketplaceScreenState extends State<SellerMarketplaceScreen> {
  List<MarketplaceListingItem> _listings = [];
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
      final listings = await auth.api.myMarketplaceListings();
      final verified = await auth.api.isAccountVerified();
      setState(() {
        _listings = listings;
        _isVerified = verified;
      });
    } catch (e) {
      setState(() => _error = 'Could not load your items.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _statusBadge(MarketplaceListingItem m) {
    if (m.isSold) return const Chip(label: Text('Sold'), backgroundColor: Colors.black12);
    if (m.isApproved && m.isPublished) return const Chip(label: Text('Live'), backgroundColor: Colors.green, labelStyle: TextStyle(color: Colors.white));
    if (!m.isPublished) return const Chip(label: Text('Paused'));
    return const Chip(label: Text('Pending approval'), backgroundColor: Colors.orange, labelStyle: TextStyle(color: Colors.white));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My marketplace items'), actions: [IconButton(tooltip: 'My QR card · بطاقتي', icon: const Icon(Icons.qr_code_2), onPressed: () => openShopCard(context))]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: !_isVerified
            ? null
            : () async {
                final saved = await openAddListing(context, ListingKind.item);
                if (saved == true) _load();
              },
        backgroundColor: _isVerified ? null : Colors.grey,
        icon: const Icon(Icons.add),
        label: const Text('أضف غرضاً / Add item'),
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
                          "Your account is awaiting admin approval - you'll be able to post items and be notified as soon as it's approved.\n"
                          "حسابك بانتظار موافقة المسؤول - ستتمكن من نشر الإعلانات وستصلك إشعار فور الموافقة عليه.",
                          style: TextStyle(color: Colors.deepOrange, fontSize: 13),
                        ),
                      ),
                    Expanded(
                      child: _listings.isEmpty
                          ? const Center(child: Text('You have no items yet - tap "Add item" to post your first one.'))
                          : RefreshIndicator(
                              onRefresh: _load,
                              child: ListView.builder(
                                padding: const EdgeInsets.only(top: 8, bottom: 96), // last row stays above the Add button
                                itemCount: _listings.length,
                                itemBuilder: (context, index) {
                                  final m = _listings[index];
                                  final imageUrl = _fullMarketplaceImageUrl(m.coverImageUrl);
                                  return Card(
                                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    child: InkWell(
                                      onTap: () async {
                                        final saved = await Navigator.of(context)
                                            .push(MaterialPageRoute(builder: (_) => MarketplaceListingEditScreen(existing: m)));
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
                                                  : Container(width: 90, height: 70, color: Colors.grey.shade300, child: const Icon(Icons.shopping_bag_outlined)),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(m.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                                                  Text('${m.subCategoryName} · ${m.area}', style: const TextStyle(fontSize: 12)),
                                                  if (m.priceUsd > 0) Text('\$${m.priceUsd.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                                  const SizedBox(height: 4),
                                                  _statusBadge(m),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'حذف / Delete',
                                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                                              onPressed: () async {
                                                final api = pkg_provider.Provider.of<AuthState>(context, listen: false).api;
                                                if (await confirmDelete(context, m.title, () => api.deleteMarketplaceListing(m.id)) && mounted) _load();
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

/// Add/edit a marketplace item, including cover photo + gallery album.
/// Reached from SellerMarketplaceScreen. Any save (create or edit) sends the
/// item back for admin re-approval, same as the web dashboard and Cars.
class MarketplaceListingEditScreen extends StatefulWidget {
  final MarketplaceListingItem? existing; // null = creating a new item
  const MarketplaceListingEditScreen({super.key, this.existing});

  @override
  State<MarketplaceListingEditScreen> createState() => _MarketplaceListingEditScreenState();
}

class _MarketplaceListingEditScreenState extends State<MarketplaceListingEditScreen> {
  List<MarketplaceCategory> _categories = [];
  int? _categoryId;
  int? _subCategoryId;
  late final TextEditingController _title;
  late final TextEditingController _titleAr;
  late final TextEditingController _price;
  late final TextEditingController _area;
  late final TextEditingController _description;
  late final TextEditingController _phone;
  late final TextEditingController _whatsapp;
  late String _condition;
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
    final m = widget.existing;
    _categoryId = m?.marketplaceCategoryId;
    _subCategoryId = m?.marketplaceSubCategoryId;
    _title = TextEditingController(text: m?.title ?? '');
    _titleAr = TextEditingController(text: m?.titleAr ?? '');
    _price = TextEditingController(text: m?.priceUsd.toString() ?? '');
    _area = TextEditingController(text: m?.area ?? '');
    _description = TextEditingController(text: m?.description ?? '');
    _phone = TextEditingController(text: m?.contactPhone ?? '');
    _whatsapp = TextEditingController(text: m?.contactWhatsApp ?? '');
    _condition = m?.condition.isNotEmpty == true ? m!.condition : _itemConditionValues.first;
    _isPublished = m?.isPublished ?? true;
    _isSold = m?.isSold ?? false;
    _existingGalleryPhotos = List.of(m?.photos ?? []);
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final categories = await auth.api.marketplaceCategories();
      if (mounted) setState(() => _categories = categories);
    } catch (_) {
      // Non-fatal - user can still retry by reopening the screen.
    }
  }

  List<MarketplaceSubCategoryItem> get _subCategoriesForSelectedCategory {
    if (_categoryId == null) return [];
    return _categories
        .firstWhere((c) => c.id == _categoryId, orElse: () => MarketplaceCategory(id: 0, name: ''))
        .subCategories;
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
      await auth.api.deleteMarketplaceGalleryPhoto(widget.existing!.id, photo.id);
      setState(() => _existingGalleryPhotos.removeWhere((p) => p.id == photo.id));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not delete this photo.')));
    }
  }

  Future<void> _save() async {
    if (_categoryId == null || _subCategoryId == null) {
      setState(() => _error = 'Please select a category and sub-category.');
      return;
    }
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a title.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);

      final listing = MarketplaceListingItem(
        id: widget.existing?.id ?? 0,
        marketplaceCategoryId: _categoryId!,
        categoryName: '',
        marketplaceSubCategoryId: _subCategoryId!,
        subCategoryName: '',
        title: _title.text.trim(),
        titleAr: _titleAr.text.trim().isEmpty ? null : _titleAr.text.trim(),
        condition: _condition,
        priceUsd: double.tryParse(_price.text) ?? 0,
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
          ? await auth.api.createMarketplaceListing(listing)
          : await auth.api.updateMarketplaceListing(widget.existing!.id, listing);

      if (_pickedCoverImage != null) {
        saved = await auth.api.uploadMarketplaceCover(saved.id, _pickedCoverImage!.path);
      }

      if (_pickedGalleryImages.isNotEmpty) {
        setState(() => _uploadingGallery = true);
        for (final img in _pickedGalleryImages) {
          saved = await auth.api.addMarketplaceGalleryPhoto(saved.id, img.path);
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop(true); // true = caller should refresh
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Could not save this item.');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _uploadingGallery = false;
        });
      }
    }
  }

  Future<void> _delete() async {
    if (widget.existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete item'),
        content: const Text('Are you sure you want to delete this item? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed != true) return;
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      await auth.api.deleteMarketplaceListing(widget.existing!.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not delete this item.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawCoverUrl = widget.existing?.coverImageUrl;
    final currentCoverUrl = _fullMarketplaceImageUrl(rawCoverUrl);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Add item' : 'Edit item'),
        actions: [
          if (widget.existing != null)
            IconButton(icon: const Icon(Icons.delete_outline), onPressed: _delete, tooltip: 'Delete item'),
        ],
      ),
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
                  imageUrl: _fullMarketplaceImageUrl(photo.url),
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
            value: _categoryId,
            decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
            items: _categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.nameAr.isNotEmpty ? '${c.nameAr} · ${c.name}' : c.name))).toList(),
            onChanged: (v) => setState(() {
              _categoryId = v;
              _subCategoryId = null;
            }),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int?>(
            value: _subCategoryId,
            decoration: const InputDecoration(labelText: 'Sub-category', border: OutlineInputBorder()),
            items: _subCategoriesForSelectedCategory.map((s) => DropdownMenuItem(value: s.id, child: Text(s.nameAr.isNotEmpty ? '${s.nameAr} · ${s.name}' : s.name))).toList(),
            onChanged: (v) => setState(() => _subCategoryId = v),
          ),
          const SizedBox(height: 12),
          TextField(controller: _title, decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _titleAr, decoration: const InputDecoration(labelText: 'Title (Arabic, optional)', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _condition,
            decoration: const InputDecoration(labelText: 'Condition', border: OutlineInputBorder()),
            items: _itemConditionValues.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) => setState(() => _condition = v ?? _condition),
          ),
          const SizedBox(height: 12),
          TextField(controller: _price, decoration: const InputDecoration(labelText: 'Price (USD)', border: OutlineInputBorder()), keyboardType: TextInputType.number),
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
