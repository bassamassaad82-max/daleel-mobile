import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../config.dart';
import '../contact_launcher.dart';
import '../models/models.dart';
import '../widgets/photo_carousel.dart';
import 'login_screen.dart';

class ProviderDetailsScreen extends StatefulWidget {
  final int providerProfileId;
  const ProviderDetailsScreen({super.key, required this.providerProfileId});

  @override
  State<ProviderDetailsScreen> createState() => _ProviderDetailsScreenState();
}

class _ProviderDetailsScreenState extends State<ProviderDetailsScreen> {
  ProviderDetails? _details;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final d = await auth.api.providerDetails(widget.providerProfileId);
      setState(() => _details = d);
    } catch (e) {
      setState(() => _error = 'Could not load this provider.');
    }
  }

  Future<void> _rate() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    if (!auth.isLoggedIn) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }
    int stars = 0;
    final commentCtl = TextEditingController();
    final submit = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('قيّم مزوّد الخدمة · Rate this provider'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      onPressed: () => setSt(() => stars = i),
                      icon: Icon(i <= stars ? Icons.star : Icons.star_border, color: const Color(0xFFF59E0B), size: 34),
                    ),
                ],
              ),
              TextField(
                controller: commentCtl,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(hintText: 'تعليق (اختياري) · Comment (optional)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: stars == 0 ? null : () => Navigator.pop(ctx, true), child: const Text('Submit')),
          ],
        ),
      ),
    );
    if (submit != true || stars == 0) return;
    try {
      await auth.api.rateProvider(widget.providerProfileId, stars, commentCtl.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('شكراً لتقييمك · Thanks for your rating!')));
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
    }
  }

  void _openPhotos(List<String> urls, int index) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => FullscreenGallery(imageUrls: urls, initialIndex: index)));

  @override
  Widget build(BuildContext context) {
    final d = _details;
    final profilePhoto = ApiConfig.image(d?.profilePhotoUrl);
    final workPhotos = [for (final url in d?.photoUrls ?? const <String>[]) ApiConfig.image(url)].whereType<String>().toList();
    return Scaffold(
      appBar: AppBar(title: Text(d?.fullName ?? 'Provider')),
      body: _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
          : d == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: profilePhoto == null ? null : () => _openPhotos([profilePhoto], 0),
                          child: CircleAvatar(
                            radius: 40,
                            backgroundImage: profilePhoto != null ? NetworkImage(profilePhoto) : null,
                            child: profilePhoto == null ? const Icon(Icons.person, size: 40) : null,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              Text('${d.city}${d.area.isNotEmpty ? " - ${d.area}" : ""}'),
                              Text('⭐ ${d.averageRating.toStringAsFixed(1)} (${d.totalReviews} reviews)'),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ContactButtons(phoneNumber: d.phoneNumber),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (d.bio.isNotEmpty) Text(d.bio),
                    const Divider(height: 32),
                    const Text('Services', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    // In-app booking is temporarily hidden (feature flag - see the "temporarily
                    // hidden" comment in _Layout.cshtml on the web side). Tapping a service no
                    // longer opens BookingCreateScreen; contact the provider via ContactButtons
                    // above instead. BookingCreateScreen itself is left intact to re-enable later.
                    ...d.services.map((s) => Card(
                          child: ListTile(
                            title: Text(s.title),
                            subtitle: Text(s.description ?? s.categoryName),
                            trailing: Text(s.priceUsd <= 0
                                ? 'السعر عند التواصل'
                                : '\$${s.priceUsd.toStringAsFixed(2)}${s.isHourlyRate ? "/hr" : ""}'),
                          ),
                        )),
                    const Divider(height: 32),
                    Row(
                      children: [
                        const Expanded(
                          child: Text('التقييمات · Reviews', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                        FilledButton.icon(
                          onPressed: _rate,
                          icon: const Icon(Icons.star_outline, size: 18),
                          label: const Text('قيّم · Rate'),
                        ),
                      ],
                    ),
                    if (d.reviews.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text('No reviews yet · لا توجد تقييمات بعد', style: TextStyle(color: Colors.grey.shade600)),
                      ),
                    ...d.reviews.map((r) => Card(
                          child: ListTile(
                            title: Text('${'⭐' * r.rating.clamp(1, 5)}  ${r.name}'),
                            subtitle: (r.comment ?? '').isEmpty ? null : Text(r.comment!),
                          ),
                        )),
                    if (workPhotos.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text('صور الأعمال · Portfolio (${workPhotos.length})',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8),
                        itemCount: workPhotos.length,
                        itemBuilder: (_, i) => GestureDetector(
                          onTap: () => _openPhotos(workPhotos, i),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: ColoredBox(
                              color: const Color(0xFFE9EFEE),
                              child: Image.network(
                                workPhotos[i],
                                fit: BoxFit.cover,
                                cacheWidth: 400, // small copies in memory: some providers have dozens of photos
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.image_not_supported_outlined, color: Color(0xFF8494A7)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }
}
