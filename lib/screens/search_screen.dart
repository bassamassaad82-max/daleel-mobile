import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../config.dart';
import '../contact_launcher.dart';
import '../models/models.dart';
import '../widgets/ad_banner.dart';
import '../widgets/ai_assistant_widget.dart';
import '../widgets/app_footer.dart';
import '../widgets/whatsapp_button.dart';
import 'provider_details_screen.dart';

/// Icon per service category, matched by name (mirrors the icon set used on
/// the web home page). Falls back to a generic wrench icon for any category
/// not listed here (e.g. new categories an admin adds later).
IconData _categoryIcon(String name) {
  switch (name) {
    case 'Electricity':
      return Icons.electrical_services;
    case 'Carpentry':
      return Icons.carpenter;
    case 'Plumbing':
      return Icons.plumbing;
    case 'Painting':
      return Icons.format_paint;
    case 'AC & Refrigeration':
      return Icons.ac_unit;
    case 'Manicure & Pedicure':
    case 'Manicure':
      return Icons.back_hand;
    case 'Pedicure':
      return Icons.spa;
    case 'Wrought Iron':
      return Icons.hardware;
    case 'Tiling':
      return Icons.grid_on;
    case 'Upholstery':
      return Icons.weekend;
    case 'Hairdressing':
      return Icons.content_cut;
    case 'Makeup':
      return Icons.brush;
    case 'Laser Hair Removal':
      return Icons.auto_awesome;
    case 'Cleaning':
      return Icons.cleaning_services;
    case 'Appliance Repair':
      return Icons.build;
    case 'IT Support':
      return Icons.computer;
    case 'Dietitian':
      return Icons.restaurant;
    case 'Private Tutoring':
      return Icons.school;
    case 'Interior Designer':
      return Icons.chair;
    case 'Satellite Dish':
      return Icons.satellite_alt;
    default:
      return Icons.handyman;
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  List<ServiceCategory> _categories = [];
  List<ProviderSearchResult> _results = [];
  List<AdItem> _ads = [];
  List<SponsorItem> _sponsors = [];
  int? _selectedCategoryId;
  bool _loading = false;
  String? _error;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  List<ProviderSearchResult> get _filteredResults {
    if (_searchQuery.trim().isEmpty) return _results;
    final q = _searchQuery.trim().toLowerCase();
    return _results
        .where((r) =>
            r.fullName.toLowerCase().contains(q) ||
            r.city.toLowerCase().contains(q) ||
            r.area.toLowerCase().contains(q))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
    try {
      final sponsors = await auth.api.sponsors();
      if (mounted) setState(() => _sponsors = sponsors);
    } catch (_) {
      // Non-fatal - sponsor strip is optional.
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

  bool _catExpanded = false;

  /// All categories in a 4-column grid (no hidden horizontal swipe). Shows
  /// "All" + 7 categories (2 rows) by default with a Show all / Show fewer
  /// toggle. Scrolls together with the results so the list gets the screen.
  Widget _categoryBlock() {
    if (_categories.isEmpty) return const SizedBox.shrink();
    final w = (MediaQuery.of(context).size.width - 24) / 4;
    final selIdx = _selectedCategoryId == null ? -1 : _categories.indexWhere((c) => c.id == _selectedCategoryId);
    final expanded = _catExpanded || selIdx >= 7;
    final visible = expanded ? _categories : _categories.take(7).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 2),
          child: Text('What do you need? / ماذا تحتاج؟', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Wrap(
            children: [
              _CategoryTile(
                width: w,
                icon: Icons.apps,
                label: 'All',
                labelAr: 'الكل',
                selected: _selectedCategoryId == null,
                onTap: () {
                  setState(() => _selectedCategoryId = null);
                  _search();
                },
              ),
              ...visible.map((c) => _CategoryTile(
                    width: w,
                    icon: _categoryIcon(c.name),
                    label: c.name,
                    labelAr: c.nameAr,
                    selected: _selectedCategoryId == c.id,
                    onTap: () {
                      setState(() => _selectedCategoryId = c.id);
                      _search();
                    },
                  )),
            ],
          ),
        ),
        if (_categories.length > 7)
          Center(
            child: TextButton.icon(
              onPressed: () => setState(() => _catExpanded = !expanded),
              icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
              label: Text(expanded ? 'Show fewer / عرض أقل' : 'Show all categories / عرض كل الفئات'),
            ),
          ),
        const Divider(height: 1),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find a Provider'),
      ),
      floatingActionButton: Padding(
        // Lifts the button clear of the fixed footer band at the bottom of
        // the screen so the two never overlap.
        padding: const EdgeInsets.only(bottom: 88),
        child: const AiAssistantButton(),
      ),
      body: Stack(
        children: [
          Column(
            children: [
          if (_ads.isNotEmpty) AdBanner(ads: _ads),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search providers by name or area...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey.shade100,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
          if (_error != null) Padding(padding: const EdgeInsets.all(12), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          if (!_loading && _selectedCategoryId != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${_categories.firstWhere((c) => c.id == _selectedCategoryId, orElse: () => ServiceCategory(id: 0, name: '', nameAr: '')).name} providers',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey),
                ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _init,
              child: _loading
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [_categoryBlock(), const SizedBox(height: 80), const Center(child: CircularProgressIndicator())],
                    )
                  : _filteredResults.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            _categoryBlock(),
                            const SizedBox(height: 80),
                            Center(child: Text(_searchQuery.isNotEmpty ? 'No providers match "$_searchQuery".' : 'No providers found.')),
                          ],
                        )
                      : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: _filteredResults.length + 1,
                        itemBuilder: (context, index) {
                          if (index == 0) return _categoryBlock();
                          final r = _filteredResults[index - 1];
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
                                      backgroundImage:
                                          r.profilePhotoUrl != null ? NetworkImage(ApiConfig.image(r.profilePhotoUrl)!) : null,
                                      child: r.profilePhotoUrl == null ? const Icon(Icons.person) : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(r.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                          if (r.categoryNames.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(top: 2, bottom: 2),
                                              child: Text(
                                                List.generate(r.categoryNames.length, (i) {
                                                  final ar = i < r.categoryNamesAr.length ? r.categoryNamesAr[i] : '';
                                                  return ar.isEmpty ? r.categoryNames[i] : '${r.categoryNames[i]} · $ar';
                                                }).join('  •  '),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.primary),
                                              ),
                                            ),
                                          if (r.serviceTitles.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(bottom: 2),
                                              child: Text(
                                                '${r.serviceTitles.join(' · ')}${r.fromPriceUsd != null ? ' — from \$${r.fromPriceUsd!.toStringAsFixed(r.fromPriceUsd! % 1 == 0 ? 0 : 2)}' : ''}',
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontSize: 12.5),
                                              ),
                                            ),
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
          ),
          AppFooter(sponsors: _sponsors),
            ],
          ),
          const Positioned(
            bottom: 16,
            left: 16,
            child: WhatsAppButton(),
          ),
        ],
      ),
    );
  }
}

/// One tappable category tile in the horizontal "What do you need?" row -
/// icon in a colored circle plus a label underneath, so users can jump
/// straight into a category without going through a dropdown.
class _CategoryTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? labelAr;
  final bool selected;
  final VoidCallback onTap;

  final double width;

  const _CategoryTile({required this.icon, required this.label, this.labelAr, required this.selected, required this.onTap, this.width = 84});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: selected ? color : color.withOpacity(0.12),
              child: Icon(icon, color: selected ? Colors.white : color, size: 24),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.bold : FontWeight.normal),
            ),
            if (labelAr != null && labelAr!.isNotEmpty)
              Text(
                labelAr!,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: selected ? FontWeight.bold : FontWeight.normal),
              ),
          ],
        ),
      ),
    );
  }
}
