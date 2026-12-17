import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../config.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import 'provider_card_screen.dart';
import '../listing_kind.dart';

String? _fullUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

const Map<String, String> _locationModeLabels = {
  'ClientHomeOnly': "عند العميل · At client's home",
  'ProviderLocationOnly': 'في موقعي · At my location',
  'Both': 'كلاهما · Either',
};

/// The logged-in provider's own profile management screen ("My profile"),
/// reached from the drawer when signed in as a Provider. Mirrors
/// ProviderProfileController's web "My profile" dashboard: bio, location,
/// availability toggle, services/prices, and portfolio photos.
class ProviderProfileScreen extends StatefulWidget {
  const ProviderProfileScreen({super.key});
  @override
  State<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends State<ProviderProfileScreen> {
  MyProviderProfile? _profile;
  bool _loading = true;
  String? _error;

  late final TextEditingController _bio;
  late final TextEditingController _city;
  late final TextEditingController _area;
  String _locationMode = 'Both';
  bool _isAvailableNow = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _bio = TextEditingController();
    _city = TextEditingController();
    _area = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    setState(() => _loading = true);
    try {
      final profile = await auth.api.myProviderProfile();
      setState(() {
        _profile = profile;
        _bio.text = profile.bio;
        _city.text = profile.city;
        _area.text = profile.area;
        _locationMode = profile.locationMode.isNotEmpty ? profile.locationMode : 'Both';
        _isAvailableNow = profile.isAvailableNow;
      });
    } catch (e) {
      setState(() => _error = 'Could not load your profile.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
      final updated = await auth.api.updateProviderProfile(
        bio: _bio.text.trim().isEmpty ? null : _bio.text.trim(),
        city: _city.text.trim(),
        area: _area.text.trim().isEmpty ? null : _area.text.trim(),
        locationMode: _locationMode,
        isAvailableNow: _isAvailableNow,
      );
      setState(() => _profile = updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved.')));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Could not save your profile.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickProfilePhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
    if (picked == null) return;
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final updated = await auth.api.uploadProviderProfilePhoto(picked.path);
      setState(() => _profile = updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not upload photo.')));
    }
  }

  Future<void> _pickPortfolioPhoto() async {
    // Several photos at once; each is already shrunk by the picker (max 1600 px).
    final picked = await ImagePicker().pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
    if (picked.isEmpty) return;
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    var failed = 0;
    for (final p in picked) {
      try {
        final updated = await auth.api.addProviderPhoto(p.path);
        if (mounted) setState(() => _profile = updated);
      } catch (e) {
        failed++;
      }
    }
    if (failed > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not upload $failed photo(s).')));
    }
  }

  Future<void> _deletePortfolioPhoto(PlacePhotoItem photo) async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final updated = await auth.api.deleteProviderPhoto(photo.id);
      setState(() => _profile = updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not delete this photo.')));
    }
  }

  Future<void> _deleteService(MyProviderServiceItem s) async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final updated = await auth.api.deleteProviderService(s.id);
      setState(() => _profile = updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not delete this service.')));
    }
  }

  Future<void> _openServiceEditor({MyProviderServiceItem? existing}) async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    List<ServiceCategory> categories = [];
    try {
      categories = await auth.api.categories();
    } catch (_) {
      // Non-fatal - the dropdown will just be empty; user can retry.
    }
    if (!mounted) return;

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(text: existing?.priceUsd.toString() ?? '');
    int? categoryId = existing?.serviceCategoryId;
    bool isHourly = existing?.isHourlyRate ?? false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add service' : 'Edit service'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: categoryId,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.nameAr.isNotEmpty ? '${c.nameAr} · ${c.name}' : c.name))).toList(),
                  onChanged: (v) => setDialogState(() => categoryId = v),
                ),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description (optional)')),
                TextField(
                  controller: priceCtrl,
                  decoration: const InputDecoration(labelText: 'Price (USD)'),
                  keyboardType: TextInputType.number,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hourly rate'),
                  value: isHourly,
                  onChanged: (v) => setDialogState(() => isHourly = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (categoryId == null || titleCtrl.text.trim().isEmpty) return;
                try {
                  final updated = await auth.api.saveProviderService(
                    id: existing?.id ?? 0,
                    serviceCategoryId: categoryId!,
                    title: titleCtrl.text.trim(),
                    description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
                    priceUsd: double.tryParse(priceCtrl.text) ?? 0,
                    isHourlyRate: isHourly,
                  );
                  if (mounted) setState(() => _profile = updated);
                  Navigator.pop(dialogContext, true);
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(content: Text('Could not save this service.')));
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final photoUrl = _fullUrl(profile?.profilePhotoUrl);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My profile'),
        actions: [
          if (profile != null)
            IconButton(
              tooltip: 'My card · بطاقتي',
              icon: const Icon(Icons.qr_code_2),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ProviderCardScreen(
                  profile: profile,
                  name: pkg_provider.Provider.of<AuthState>(context, listen: false).fullName ?? '',
                ),
              )),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : profile == null
              ? Center(child: Text(_error ?? 'Profile not found.'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        color: const Color(0xFFFFF7E6),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFF59E0B),
                            child: Icon(Icons.campaign, color: Colors.white),
                          ),
                          title: const Text('انشر عرضاً في السوق · Post an offer'),
                          subtitle: const Text('Text, price and pictures - shown in the Marketplace'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => openAddListing(context, ListingKind.item),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: GestureDetector(
                          onTap: _pickProfilePhoto,
                          child: CircleAvatar(
                            radius: 48,
                            backgroundColor: Colors.grey.shade300,
                            backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                            child: photoUrl == null ? const Icon(Icons.add_a_photo, size: 32) : null,
                          ),
                        ),
                      ),
                      if (profile.isVerified) ...[
                        const SizedBox(height: 8),
                        const Center(
                            child: Chip(
                                label: Text('Verified'), backgroundColor: Colors.green, labelStyle: TextStyle(color: Colors.white))),
                      ],
                      const SizedBox(height: 20),
                      TextField(controller: _bio, decoration: const InputDecoration(labelText: 'Bio', border: OutlineInputBorder()), maxLines: 3),
                      const SizedBox(height: 12),
                      TextField(controller: _city, decoration: const InputDecoration(labelText: 'City', border: OutlineInputBorder())),
                      const SizedBox(height: 12),
                      TextField(controller: _area, decoration: const InputDecoration(labelText: 'Area', border: OutlineInputBorder())),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _locationMode,
                        decoration: const InputDecoration(labelText: 'Where do you provide service?', border: OutlineInputBorder()),
                        items: _locationModeLabels.entries
                            .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                            .toList(),
                        onChanged: (v) => setState(() => _locationMode = v ?? _locationMode),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Available now'),
                        value: _isAvailableNow,
                        onChanged: (v) => setState(() => _isAvailableNow = v),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 8),
                        Text(_error!, style: const TextStyle(color: Colors.red)),
                      ],
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _saving ? null : _saveProfile,
                        child: _saving ? const CircularProgressIndicator() : const Text('Save profile'),
                      ),
                      const Divider(height: 32),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Services', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          TextButton.icon(
                            onPressed: () => _openServiceEditor(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add'),
                          ),
                        ],
                      ),
                      for (final s in profile.services)
                        Card(
                          child: ListTile(
                            title: Text(s.title),
                            subtitle: Text(s.priceUsd <= 0 ? '${s.categoryName} - السعر عند التواصل · Contact for price' : '${s.categoryName} - \$${s.priceUsd.toStringAsFixed(0)}${s.isHourlyRate ? "/hr" : ""}'),
                            onTap: () => _openServiceEditor(existing: s),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _deleteService(s),
                            ),
                          ),
                        ),
                      const Divider(height: 32),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Portfolio photos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          TextButton.icon(
                            onPressed: _pickPortfolioPhoto,
                            icon: const Icon(Icons.add_photo_alternate),
                            label: const Text('Add'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final photo in profile.photos)
                            SizedBox(
                              width: 90,
                              height: 90,
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(_fullUrl(photo.url)!, width: 90, height: 90, fit: BoxFit.cover),
                                  ),
                                  Positioned(
                                    top: 2,
                                    right: 2,
                                    child: GestureDetector(
                                      onTap: () => _deletePortfolioPhoto(photo),
                                      child: const CircleAvatar(
                                          radius: 10, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 12, color: Colors.white)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
    );
  }
}
