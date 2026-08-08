import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../contact_launcher.dart';
import '../models/models.dart';
import '../widgets/ad_banner.dart';
import 'provider_details_screen.dart';
import 'my_bookings_screen.dart';
import 'explore_screen.dart';
import 'news_screen.dart';
import 'jobs_screen.dart';
import 'rentals_screen.dart';
import 'login_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  List<ServiceCategory> _categories = [];
  List<ProviderSearchResult> _results = [];
  List<AdItem> _ads = [];
  int? _selectedCategoryId;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final cats = await auth.api.categories();
      setState(() => _categories = cats);
    } catch (_) {
      // Non-fatal - "All categories" still works without the dropdown populated.
    }
    try {
      final ads = await auth.api.ads();
      if (mounted) setState(() => _ads = ads);
    } catch (_) {
      // Non-fatal - banner is optional.
    }
    await _search();
  }

  Future<void> _search() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // No location sent -> backend returns all approved providers sorted by
      // rating (see ProviderSearchService.SearchAsync's browse-all mode).
      final results = await auth.api.search(serviceCategoryId: _selectedCategoryId);
      setState(() => _results = results);
    } catch (e) {
      setState(() => _error = 'Could not load providers. Check your connection / ApiConfig.baseUrl.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = pkg_provider.Provider.of<AuthState>(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find a provider'),
        actions: [
          IconButton(
            icon: const Icon(Icons.compass_calibration),
            tooltip: 'Explore Tripoli',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ExploreScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.newspaper),
            tooltip: 'News & Events',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NewsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.house),
            tooltip: 'Stays',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RentalsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.work),
            tooltip: 'Employment',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const JobsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month),
            tooltip: 'My bookings',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MyBookingsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () async {
              await auth.logout();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (_ads.isNotEmpty) AdBanner(ads: _ads),
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButtonFormField<int?>(
              value: _selectedCategoryId,
              decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
              items: [
                const DropdownMenuItem(value: null, child: Text('All categories')),
                ..._categories.map((c) => DropdownMenuItem(value: c.id, child: Text('${c.name} / ${c.nameAr}'))),
              ],
              onChanged: (v) {
                setState(() => _selectedCategoryId = v);
                _search();
              },
            ),
          ),
          if (_error != null) Padding(padding: const EdgeInsets.all(12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                    ? const Center(child: Text('No providers found.'))
                    : ListView.builder(
                        itemCount: _results.length,
                        itemBuilder: (context, index) {
                          final r = _results[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: InkWell(
                              onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => ProviderDetailsScreen(providerProfileId: r.providerProfileId))),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundImage: r.profilePhotoUrl != null ? NetworkImage(r.profilePhotoUrl!) : null,
                                      child: r.profilePhotoUrl == null ? const Icon(Icons.person) : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(r.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                          Text('${r.city}${r.area.isNotEmpty ? " - ${r.area}" : ""}'
                                              '${r.distanceKm != null ? " · ${r.distanceKm!.toStringAsFixed(1)} km" : ""}'),
                                          Text('⭐ ${r.averageRating.toStringAsFixed(1)} (${r.totalReviews})', style: const TextStyle(fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    ContactButtons(phoneNumber: r.phoneNumber),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
