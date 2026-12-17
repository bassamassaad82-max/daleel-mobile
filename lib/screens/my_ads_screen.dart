import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../config.dart';
import '../models/models.dart';
import 'seller_cars_screen.dart';
import 'seller_marketplace_screen.dart';
import 'agent_properties_screen.dart';
import 'host_rentals_screen.dart';

String? _fullMyAdImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

IconData _iconForType(String type) {
  switch (type) {
    case 'Car':
      return Icons.directions_car_outlined;
    case 'Marketplace':
      return Icons.shopping_bag_outlined;
    case 'Property':
      return Icons.apartment_outlined;
    case 'Accommodation':
      return Icons.house_outlined;
    default:
      return Icons.local_offer_outlined;
  }
}

/// One place to see every ad the signed-in user has posted, across every
/// vertical (Cars, Marketplace, Properties, Accommodations), with how many
/// times each one has been viewed - the mobile twin of the web MyAdsController.
/// Read-only: tapping an ad's "Manage" chip jumps to that vertical's own
/// management screen (SellerCarsScreen, etc), same as the drawer entries.
class MyAdsScreen extends StatefulWidget {
  const MyAdsScreen({super.key});
  @override
  State<MyAdsScreen> createState() => _MyAdsScreenState();
}

class _MyAdsScreenState extends State<MyAdsScreen> {
  List<MyAdItem> _ads = [];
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
      final ads = await auth.api.myAds();
      setState(() => _ads = ads);
    } catch (e) {
      setState(() => _error = 'Could not load your ads.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, List<MyAdItem>> get _grouped {
    final map = <String, List<MyAdItem>>{};
    for (final ad in _ads) {
      map.putIfAbsent(ad.type, () => []).add(ad);
    }
    return map;
  }

  int get _totalViews => _ads.fold(0, (sum, a) => sum + a.viewCount);

  void _openManageScreen(String type) {
    Widget screen;
    switch (type) {
      case 'Car':
        screen = const SellerCarsScreen();
        break;
      case 'Marketplace':
        screen = const SellerMarketplaceScreen();
        break;
      case 'Property':
        screen = const AgentPropertiesScreen();
        break;
      case 'Accommodation':
        screen = const HostRentalsScreen();
        break;
      default:
        return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Widget _statusBadge(MyAdItem a) {
    if (a.isSold) return const Chip(label: Text('Sold'), backgroundColor: Colors.black12, visualDensity: VisualDensity.compact);
    if (!a.isApproved) return const Chip(label: Text('Pending'), backgroundColor: Colors.orange, labelStyle: TextStyle(color: Colors.white), visualDensity: VisualDensity.compact);
    if (!a.isPublished) return const Chip(label: Text('Paused'), visualDensity: VisualDensity.compact);
    return const Chip(label: Text('Live'), backgroundColor: Colors.green, labelStyle: TextStyle(color: Colors.white), visualDensity: VisualDensity.compact);
  }

  @override
  Widget build(BuildContext context) {
    final groups = _grouped;
    return Scaffold(
      appBar: AppBar(title: const Text('My ads & views')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
              : _ads.isEmpty
                  ? const Center(child: Text("You don't have any ads yet."))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          Card(
                            color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.25),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Total views (all your ads)', style: TextStyle(fontWeight: FontWeight.w600)),
                                  Text('$_totalViews', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final entry in groups.entries) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                              child: Row(
                                children: [
                                  Icon(_iconForType(entry.key), size: 18),
                                  const SizedBox(width: 6),
                                  Text('${entry.key}s', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                  const Spacer(),
                                  TextButton(onPressed: () => _openManageScreen(entry.key), child: const Text('Manage')),
                                ],
                              ),
                            ),
                            for (final ad in entry.value)
                              Card(
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: _fullMyAdImageUrl(ad.coverImageUrl) != null
                                            ? Image.network(_fullMyAdImageUrl(ad.coverImageUrl)!, width: 64, height: 52, fit: BoxFit.cover)
                                            : Container(
                                                width: 64,
                                                height: 52,
                                                color: Colors.grey.shade300,
                                                child: Icon(_iconForType(ad.type)),
                                              ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(ad.title, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                            if (ad.subTitle != null && ad.subTitle!.isNotEmpty)
                                              Text(ad.subTitle!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                            const SizedBox(height: 4),
                                            _statusBadge(ad),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.visibility_outlined, size: 16, color: Colors.grey),
                                          Text('${ad.viewCount}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
    );
  }
}
