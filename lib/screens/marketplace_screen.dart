import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../config.dart';
import '../contact_launcher.dart';
import '../listing_kind.dart';
import '../models/models.dart';
import '../phone_utils.dart';
import '../widgets/add_listing_button.dart';
import '../widgets/photo_carousel.dart';

String? _fullMarketplaceImageUrl(String? url) {
  if (url == null) return null;
  return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
}

const List<String> _itemConditionValues = ['New', 'Used'];

/// Browse + filter general Marketplace items (mobiles/accessories,
/// electronics/home appliances, furniture & decor, pets, etc). Read-only
/// browsing here; listing management lives in SellerMarketplaceScreen,
/// reached from the drawer when signed in as a Seller - same role/pattern as
/// CarsScreen/SellerCarListingsScreen.
class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});
  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  List<MarketplaceListingItem> _listings = [];
  List<MarketplaceCategory> _categories = [];
  final _searchController = TextEditingController();
  int? _categoryId;
  int? _subCategoryId;
  String? _condition;
  int? _minPrice;
  int? _maxPrice;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final categories = await auth.api.marketplaceCategories();
      if (mounted) setState(() => _categories = categories);
    } catch (_) {
      // Non-fatal - filters just won't populate.
    }
    await _load();
  }

  Future<void> _load() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final listings = await auth.api.marketplace(
        categoryId: _categoryId,
        subCategoryId: _subCategoryId,
        condition: _condition,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        q: _searchController.text.trim().isEmpty ? null : _searchController.text.trim(),
      );
      setState(() => _listings = listings);
    } catch (e) {
      setState(() => _error = 'Could not load items.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<MarketplaceSubCategoryItem> get _subCategoriesForSelectedCategory {
    if (_categoryId == null) return [];
    return _categories
        .firstWhere((c) => c.id == _categoryId, orElse: () => MarketplaceCategory(id: 0, name: ''))
        .subCategories;
  }

  String? get _categoryName {
    if (_categoryId == null) return null;
    return _categories.firstWhere((c) => c.id == _categoryId, orElse: () => MarketplaceCategory(id: 0, name: '')).name;
  }

  String? get _subCategoryName {
    if (_subCategoryId == null) return null;
    return _subCategoriesForSelectedCategory
        .firstWhere((s) => s.id == _subCategoryId, orElse: () => MarketplaceSubCategoryItem(id: 0, name: ''))
        .name;
  }

  int get _activeFilterCount => [_categoryId, _subCategoryId, _condition, _minPrice, _maxPrice].where((v) => v != null).length;

  void _clearFilter({bool category = false, bool subCategory = false, bool condition = false, bool price = false}) {
    setState(() {
      if (category) {
        _categoryId = null;
        _subCategoryId = null;
      }
      if (subCategory) _subCategoryId = null;
      if (condition) _condition = null;
      if (price) {
        _minPrice = null;
        _maxPrice = null;
      }
    });
    _load();
  }

  Future<void> _openFiltersSheet() async {
    var categoryId = _categoryId;
    var subCategoryId = _subCategoryId;
    var condition = _condition;
    final minController = TextEditingController(text: _minPrice?.toString() ?? '');
    final maxController = TextEditingController(text: _maxPrice?.toString() ?? '');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final subCategories = categoryId == null
                ? <MarketplaceSubCategoryItem>[]
                : _categories.firstWhere((c) => c.id == categoryId, orElse: () => MarketplaceCategory(id: 0, name: '')).subCategories;
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Text('Filters', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      const Spacer(),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            categoryId = null;
                            subCategoryId = null;
                            condition = null;
                            minController.clear();
                            maxController.clear();
                          });
                        },
                        child: const Text('Clear all'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int?>(
                    value: categoryId,
                    decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Any category')),
                      ..._categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))),
                    ],
                    onChanged: (v) => setSheetState(() {
                      categoryId = v;
                      subCategoryId = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    value: subCategoryId,
                    decoration: const InputDecoration(labelText: 'Sub-category', border: OutlineInputBorder()),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Any sub-category')),
                      ...subCategories.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))),
                    ],
                    onChanged: categoryId == null ? null : (v) => setSheetState(() => subCategoryId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    value: condition,
                    decoration: const InputDecoration(labelText: 'Condition', border: OutlineInputBorder()),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Any condition')),
                      ..._itemConditionValues.map((c) => DropdownMenuItem(value: c, child: Text(c))),
                    ],
                    onChanged: (v) => setSheetState(() => condition = v),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: minController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Min price (USD)', border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: maxController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Max price (USD)', border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _categoryId = categoryId;
                        _subCategoryId = subCategoryId;
                        _condition = condition;
                        _minPrice = int.tryParse(minController.text.trim());
                        _maxPrice = int.tryParse(maxController.text.trim());
                      });
                      Navigator.of(sheetContext).pop();
                      _load();
                    },
                    child: const Text('Apply filters'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: const AddListingButton(kind: ListingKind.item),
      appBar: AppBar(title: const Text('Marketplace')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      labelText: 'Search title, area...',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _load),
                    ),
                    onSubmitted: (_) => _load(),
                  ),
                ),
                const SizedBox(width: 8),
                Badge(
                  label: Text('$_activeFilterCount'),
                  isLabelVisible: _activeFilterCount > 0,
                  child: OutlinedButton.icon(
                    onPressed: _openFiltersSheet,
                    icon: const Icon(Icons.tune),
                    label: const Text('Filters'),
                  ),
                ),
              ],
            ),
          ),
          if (_activeFilterCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (_categoryId != null)
                    InputChip(label: Text(_categoryName ?? 'Category'), onDeleted: () => _clearFilter(category: true)),
                  if (_subCategoryId != null)
                    InputChip(label: Text(_subCategoryName ?? 'Sub-category'), onDeleted: () => _clearFilter(subCategory: true)),
                  if (_condition != null)
                    InputChip(label: Text(_condition!), onDeleted: () => _clearFilter(condition: true)),
                  if (_minPrice != null || _maxPrice != null)
                    InputChip(
                      label: Text('\$${_minPrice ?? 0}${_maxPrice != null ? " - \$$_maxPrice" : "+"}'),
                      onDeleted: () => _clearFilter(price: true),
                    ),
                ],
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                    : _listings.isEmpty
                        ? const Center(child: Text('No items match right now.'))
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.builder(
                              itemCount: _listings.length,
                              itemBuilder: (context, index) {
                                final m = _listings[index];
                                final imageUrl = _fullMarketplaceImageUrl(m.coverImageUrl);
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  child: InkWell(
                                    onTap: () => Navigator.of(context)
                                        .push(MaterialPageRoute(builder: (_) => MarketplaceDetailsScreen(listing: m))),
                                    child: Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Row(
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(8),
                                            child: imageUrl != null
                                                ? Image.network(imageUrl, width: 90, height: 70,
                                                    fit: m.categoryName == 'Services & Offers' ? BoxFit.contain : BoxFit.cover)
                                                : Container(
                                                    width: 90,
                                                    height: 70,
                                                    color: Colors.grey.shade300,
                                                    child: const Icon(Icons.shopping_bag_outlined),
                                                  ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(m.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                                                Text('${m.subCategoryName} · ${m.area} · ${m.condition}',
                                                    style: const TextStyle(fontSize: 12)),
                                                if (m.priceUsd > 0)
                                                  Text('\$${m.priceUsd.toStringAsFixed(0)}',
                                                      style: const TextStyle(fontWeight: FontWeight.bold))
                                                else
                                                  const Text('السعر بالصورة · Price in the picture', style: TextStyle(fontSize: 12)),
                                              ],
                                            ),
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

class MarketplaceDetailsScreen extends StatelessWidget {
  final MarketplaceListingItem listing;
  const MarketplaceDetailsScreen({super.key, required this.listing});

  @override
  Widget build(BuildContext context) {
    final m = listing;
    final images = coverAndGallery(_fullMarketplaceImageUrl(m.coverImageUrl), m.photos.map((photo) => _fullMarketplaceImageUrl(photo.url)));

    return Scaffold(
      appBar: AppBar(title: Text(m.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (images.isNotEmpty)
            m.categoryName == 'Services & Offers'
                ? PhotoCarousel(imageUrls: images, height: 440, fit: BoxFit.contain)
                : PhotoCarousel(imageUrls: images),
          const SizedBox(height: 12),
          Text(m.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(m.area, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            Chip(label: Text(m.categoryName)),
            Chip(label: Text(m.subCategoryName)),
            Chip(label: Text(m.condition)),
          ]),
          const SizedBox(height: 12),
          if (m.priceUsd > 0)
            Text('\$${m.priceUsd.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))
          else
            const Text('السعر بالصورة · Price in the picture', style: TextStyle(fontWeight: FontWeight.w600)),
          if (m.description != null && m.description!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(m.description!),
          ],
          const Divider(height: 32),
          Row(
            children: [
              Expanded(child: Text(m.sellerName, style: const TextStyle(fontWeight: FontWeight.bold))),
              ContactButtons(phoneNumber: m.contactPhone ?? m.contactWhatsApp),
            ],
          ),
        ],
      ),
    );
  }
}
