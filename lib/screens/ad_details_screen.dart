import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/photo_carousel.dart';

String? _fullAdImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

/// In-platform details page for a banner ad - name, address, description, and
/// a photo gallery (e.g. photos of a restaurant's offers), instead of just
/// jumping straight to an external LinkUrl. Mirrors NewsDetailsScreen/the web
/// Advertisements/Details page. Opened either from tapping an AdBanner (with
/// the ad already in hand) or from a notification tap (fetches by id first -
/// see AdNotificationLoader below, mirroring NewsArticleLoader in main.dart).
class AdDetailsScreen extends StatelessWidget {
  final AdItem ad;
  const AdDetailsScreen({super.key, required this.ad});

  Future<void> _openWebsite(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final albumUrls = ad.photos.map((p) => _fullAdImageUrl(p.url)!).toList();
    final fallbackCover = _fullAdImageUrl(ad.imageUrl);
    final images = albumUrls.isNotEmpty ? albumUrls : (fallbackCover != null ? [fallbackCover] : <String>[]);

    return Scaffold(
      appBar: AppBar(title: Text(ad.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (images.isNotEmpty) PhotoCarousel(imageUrls: images),
          const SizedBox(height: 12),
          Text(ad.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          if (ad.address != null && ad.address!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, size: 18, color: Colors.grey),
                const SizedBox(width: 4),
                Expanded(child: Text(ad.address!, style: const TextStyle(color: Colors.grey))),
              ],
            ),
          ],
          if (ad.linkUrl != null && ad.linkUrl!.isNotEmpty) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _openWebsite(ad.linkUrl!),
              icon: const Icon(Icons.language),
              label: const Text('Visit website / زيارة الموقع'),
            ),
          ],
          if (ad.description != null && ad.description!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(ad.description!),
          ],
        ],
      ),
    );
  }
}

/// Fetches a single ad by id then hands off to AdDetailsScreen - needed
/// because a notification tap only carries the id, not the full ad object
/// the banner normally already has in hand. Mirrors NewsArticleLoader.
class AdNotificationLoader extends StatelessWidget {
  final int adId;
  const AdNotificationLoader({super.key, required this.adId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: ApiService().adDetails(adId),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return const Scaffold(body: Center(child: Text('Could not load this advertisement.')));
        }
        return AdDetailsScreen(ad: snapshot.data!);
      },
    );
  }
}
