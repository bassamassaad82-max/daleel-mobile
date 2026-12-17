import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../models/models.dart';
import '../widgets/ad_banner.dart';
import '../widgets/add_listing_button.dart';
import '../widgets/ai_assistant_widget.dart';
import '../widgets/app_drawer.dart';
import '../widgets/app_footer.dart';
import '../widgets/whatsapp_button.dart';
import 'search_screen.dart';
import 'explore_screen.dart';
import 'news_screen.dart';
import 'rentals_screen.dart';
import 'jobs_screen.dart';
import 'cars_screen.dart';
import 'properties_screen.dart';
import 'marketplace_screen.dart';
import 'join_screen.dart';
import 'provider_details_screen.dart';
import '../config.dart';

/// The app's landing screen: a dashboard of every main service the platform
/// offers, so a user picks what they want first instead of being dropped
/// straight into provider search (which is just one of seven verticals).
/// The drawer (see AppDrawer) still provides cross-navigation between
/// services while a user is mid-task inside any one of them.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeFeature {
  final IconData icon;
  final Color color;
  final String label;
  final String labelAr;
  final String subtitle;
  final WidgetBuilder builder;
  const _HomeFeature({
    required this.icon,
    required this.color,
    required this.label,
    required this.labelAr,
    required this.subtitle,
    required this.builder,
  });
}

class _HomeScreenState extends State<HomeScreen> {
  List<AdItem> _ads = [];
  List<SponsorItem> _sponsors = [];
  List<ProviderSearchResult> _feedProviders = [];
  List<MarketplaceListingItem> _feedMarket = [];
  List<CarListingItem> _feedCars = [];
  List<PropertyListingItem> _feedProps = [];
  List<RentalListing> _feedRentals = [];

  static final _features = <_HomeFeature>[
    _HomeFeature(
      icon: Icons.search,
      color: const Color(0xFF0F766E),
      label: 'Find a Provider',
      labelAr: 'ابحث عن مزود خدمة',
      subtitle: 'Trusted local services near you',
      builder: (_) => const SearchScreen(),
    ),
    _HomeFeature(
      icon: Icons.explore_outlined,
      color: const Color(0xFF0EA5A0),
      label: 'Explore',
      labelAr: 'استكشف طرابلس',
      subtitle: 'Places, restaurants, pharmacies',
      builder: (_) => const ExploreScreen(),
    ),
    _HomeFeature(
      icon: Icons.newspaper,
      color: const Color(0xFF14B8A6),
      label: 'News & Events',
      labelAr: 'الأخبار والفعاليات',
      subtitle: 'What\'s happening in the city',
      builder: (_) => const NewsScreen(),
    ),
    _HomeFeature(
      icon: Icons.house_outlined,
      color: const Color(0xFF0B5C56),
      label: 'Accommodations',
      labelAr: 'إقامات',
      subtitle: 'Book a short-term rental',
      builder: (_) => const RentalsScreen(),
    ),
    _HomeFeature(
      icon: Icons.work_outline,
      color: const Color(0xFF0F766E),
      label: 'Jobs',
      labelAr: 'وظائف',
      subtitle: 'Job postings nearby',
      builder: (_) => const JobsScreen(),
    ),
    _HomeFeature(
      icon: Icons.directions_car_outlined,
      color: const Color(0xFF0EA5A0),
      label: 'Cars',
      labelAr: 'بيع وشراء السيارات',
      subtitle: 'Buy & sell cars',
      builder: (_) => const CarsScreen(),
    ),
    _HomeFeature(
      icon: Icons.apartment_outlined,
      color: const Color(0xFF14B8A6),
      label: 'Properties',
      labelAr: 'عقارات',
      subtitle: 'Buy or rent apartments, houses, land',
      builder: (_) => const PropertiesScreen(),
    ),
    _HomeFeature(
      icon: Icons.shopping_bag_outlined,
      color: const Color(0xFF0EA5A0),
      label: 'Marketplace',
      labelAr: 'السوق',
      subtitle: 'Mobiles, electronics, furniture, pets',
      builder: (_) => const MarketplaceScreen(),
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    try {
      final ads = await auth.api.ads();
      if (mounted) setState(() => _ads = ads);
    } catch (_) {
      // Non-critical - the home grid still works without ads.
    }
    _loadFeed(auth);
    try {
      final sponsors = await auth.api.sponsors();
      if (mounted) setState(() => _sponsors = sponsors);
    } catch (_) {
      // Non-critical - the home grid still works without sponsors.
    }
  }

  /// OLX-style "Latest" feed. Each section loads independently so one failure
  /// never hides the others; newest first (highest id).
  Future<void> _loadFeed(AuthState auth) async {
    Future<void> run(Future<void> Function() f) async {
      try { await f(); } catch (_) {}
    }
    await Future.wait([
      run(() async {
        final r = await auth.api.search();
        r.sort((a, b) => b.providerProfileId.compareTo(a.providerProfileId));
        if (mounted) setState(() => _feedProviders = r.take(10).toList());
      }),
      run(() async {
        final r = (await auth.api.marketplace()).where((e) => !e.isSold).toList()..sort((a, b) => b.id.compareTo(a.id));
        if (mounted) setState(() => _feedMarket = r.take(10).toList());
      }),
      run(() async {
        final r = (await auth.api.cars()).where((e) => !e.isSold).toList()..sort((a, b) => b.id.compareTo(a.id));
        if (mounted) setState(() => _feedCars = r.take(10).toList());
      }),
      run(() async {
        final r = (await auth.api.properties()).where((e) => !e.isSold).toList()..sort((a, b) => b.id.compareTo(a.id));
        if (mounted) setState(() => _feedProps = r.take(10).toList());
      }),
      run(() async {
        final r = (await auth.api.rentals()).toList()..sort((a, b) => b.id.compareTo(a.id));
        if (mounted) setState(() => _feedRentals = r.take(10).toList());
      }),
    ]);
  }

  static String? _img(String? url) {
    if (url == null || url.isEmpty) return null;
    return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
  }

  Widget _feedSection(String en, String ar, IconData icon, WidgetBuilder seeAll, List<_FeedCardData> items) {
    if (items.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 12, 8),
            child: Row(
              children: [
                Icon(icon, size: 20, color: const Color(0xFF0F766E)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('$en  ·  $ar',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1F2937))),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: seeAll)),
                  child: const Text('See all'),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 208,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _FeedCard(data: items[i], fallbackIcon: icon),
            ),
          ),
        ],
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final auth = pkg_provider.Provider.of<AuthState>(context);
    final firstName = (auth.fullName ?? '').split(' ').first;
    const brandTeal = Color(0xFF076E6B);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      extendBodyBehindAppBar: true,
      drawer: const AppDrawer(),
      floatingActionButton: const Padding(
        padding: EdgeInsets.only(bottom: 88),
        child: AiAssistantButton(),
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Container(
                    padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 14, 20, 28),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [brandTeal, Color(0xFF0EA5A0)],
                      ),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(28),
                        bottomRight: Radius.circular(28),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Builder(
                              builder: (ctx) => IconButton(
                                onPressed: () => Scaffold.of(ctx).openDrawer(),
                                icon: const Icon(Icons.menu, color: Colors.white),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.16),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.location_on, color: Colors.white, size: 15),
                                  SizedBox(width: 4),
                                  Text('Tripoli', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          firstName.isNotEmpty ? '${_greeting()}, $firstName 👋' : _greeting(),
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Everything Tripoli & North Lebanon, in one place',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 18),
                        Material(
                          borderRadius: BorderRadius.circular(16),
                          elevation: 4,
                          shadowColor: Colors.black.withOpacity(0.15),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                              child: Row(
                                children: [
                                  Icon(Icons.search, color: Colors.grey.shade500),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Search for a service or provider...',
                                      style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: auth.isLoggedIn
                        ? const MyAddButtons()
                        : Material(
                            color: const Color(0xFFFFF7E6),
                            borderRadius: BorderRadius.circular(16),
                            child: ListTile(
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const JoinScreen())),
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFFF59E0B),
                                child: Icon(Icons.storefront, color: Colors.white),
                              ),
                              title: const Text('عندك خدمة أو عقار أو شيء للبيع؟ انضم مجاناً',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              subtitle: const Text('Offer a service, list a property or sell - free'),
                              trailing: const Icon(Icons.chevron_right),
                            ),
                          ),
                  ),
                ),
                if (_ads.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: AdBanner(ads: _ads),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 26, 20, 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Categories', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Color(0xFF1F2937))),
                        Text('التصنيفات', style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 18,
                      crossAxisSpacing: 8,
                      childAspectRatio: 0.78,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final f = _features[index];
                        return _CategoryCircle(
                          feature: f,
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: f.builder)),
                        );
                      },
                      childCount: _features.length,
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: const SizedBox(height: 0)),
                _feedSection('Latest providers', 'أحدث مزوّدي الخدمات', Icons.person_pin_outlined, (_) => const SearchScreen(),
                    _feedProviders.map((p) => _FeedCardData(
                          title: p.fullName,
                          subtitle: p.categoryNames.isNotEmpty
                              ? List.generate(p.categoryNames.length > 2 ? 2 : p.categoryNames.length, (i) =>
                                  i < p.categoryNamesAr.length && p.categoryNamesAr[i].isNotEmpty
                                      ? '${p.categoryNames[i]} · ${p.categoryNamesAr[i]}'
                                      : p.categoryNames[i]).join('\n')
                              : p.city,
                          price: p.fromPriceUsd == null ? null : 'from \$${p.fromPriceUsd!.toStringAsFixed(p.fromPriceUsd! % 1 == 0 ? 0 : 2)}',
                          offer: p.serviceTitles.take(2).join(' · '),
                          meta: p.area.isNotEmpty ? p.area : p.city,
                          image: _img(p.profilePhotoUrl),
                          contain: true,
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProviderDetailsScreen(providerProfileId: p.providerProfileId))),
                        )).toList()),
                _feedSection('Latest in Marketplace', 'أحدث المعروضات', Icons.shopping_bag_outlined, (_) => const MarketplaceScreen(),
                    _feedMarket.map((m) => _FeedCardData(
                          title: m.title,
                          price: m.priceUsd > 0 ? '\$${m.priceUsd.toStringAsFixed(m.priceUsd % 1 == 0 ? 0 : 2)}' : null,
                          meta: m.area,
                          image: _img(m.coverImageUrl),
                          contain: m.categoryName == 'Services & Offers',
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MarketplaceDetailsScreen(listing: m))),
                        )).toList()),
                _feedSection('Latest cars', 'أحدث السيارات', Icons.directions_car_outlined, (_) => const CarsScreen(),
                    _feedCars.map((c) => _FeedCardData(
                          title: '${c.year} ${c.brandName} ${c.modelName}',
                          price: '\$${c.priceUsd.toStringAsFixed(c.priceUsd % 1 == 0 ? 0 : 2)}',
                          meta: c.area,
                          image: _img(c.coverImageUrl),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => CarDetailsScreen(listing: c))),
                        )).toList()),
                _feedSection('Latest properties', 'أحدث العقارات', Icons.apartment_outlined, (_) => const PropertiesScreen(),
                    _feedProps.map((p) => _FeedCardData(
                          title: p.title,
                          price: '\$${p.priceUsd.toStringAsFixed(p.priceUsd % 1 == 0 ? 0 : 2)}',
                          meta: p.area,
                          image: _img(p.coverImageUrl),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PropertyDetailsScreen(listing: p))),
                        )).toList()),
                _feedSection('Latest accommodations', 'أحدث الإقامات', Icons.house_outlined, (_) => const RentalsScreen(),
                    _feedRentals.map((r) => _FeedCardData(
                          title: r.title,
                          price: '\$${r.pricePerNightUsd.toStringAsFixed(r.pricePerNightUsd % 1 == 0 ? 0 : 2)} / night',
                          meta: r.area,
                          image: _img(r.coverImageUrl),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RentalDetailsScreen(listing: r))),
                        )).toList()),
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      AppFooter(sponsors: _sponsors),
                      // Room under the footer, so the yellow button doesn't cover its links.
                      const ColoredBox(
                        color: Color(0xFF10221F),
                        child: SizedBox(height: 84, width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Positioned(
            bottom: 16,
            left: 16,
            child: WhatsAppButton(),
          ),
          // Always visible, also while scrolling: every user type can add another listing in one tap.
          const Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Center(child: AddListingButton()),
          ),
        ],
      ),
    );
  }
}

/// A single tappable category on the home screen: a soft-pastel circular
/// icon badge (à la OLX / most modern classifieds apps) with a short bold
/// label underneath. Chosen over the earlier flat "card with subtitle"
/// layout because a grid of circles reads as more polished/professional at
/// a glance and matches what users expect from marketplace apps.
class _CategoryCircle extends StatelessWidget {
  static const _labelStyle = TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: Color(0xFF1F2937));
  final _HomeFeature feature;
  final VoidCallback onTap;
  const _CategoryCircle({required this.feature, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(100),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [feature.color.withOpacity(0.16), feature.color.withOpacity(0.08)],
              ),
              border: Border.all(color: feature.color.withOpacity(0.18), width: 1.2),
            ),
            child: Icon(feature.icon, color: feature.color, size: 28),
          ),
          const SizedBox(height: 8),
          // One long word ("Accommodations") shrinks to fit instead of breaking in the middle.
          if (!feature.label.contains(' '))
            FittedBox(fit: BoxFit.scaleDown, child: Text(feature.label, maxLines: 1, style: _labelStyle))
          else
            Text(feature.label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: _labelStyle),
        ],
      ),
    );
  }
}


class _FeedCardData {
  final String title;
  final String? subtitle;
  final String? price;
  final String? meta;
  final String? offer;
  final String? image;
  final bool contain; // show the whole photo (providers: logos/posters) instead of cropping
  final VoidCallback onTap;
  _FeedCardData({required this.title, this.subtitle, this.price, this.meta, this.offer, this.image, this.contain = false, required this.onTap});
}

/// One card in a horizontally scrolling "Latest" row on the home screen.
class _FeedCard extends StatelessWidget {
  final _FeedCardData data;
  final IconData fallbackIcon;
  const _FeedCard({required this.data, required this.fallbackIcon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 156,
      child: Material(
        color: Colors.white,
        elevation: 1.5,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: data.onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 110,
                width: double.infinity,
                child: data.image == null
                    ? Container(color: const Color(0xFFE9EFEE), child: Icon(fallbackIcon, size: 38, color: const Color(0xFF0F766E)))
                    : Image.network(data.image!, fit: data.contain ? BoxFit.contain : BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(color: const Color(0xFFE9EFEE), child: Icon(fallbackIcon, size: 38, color: const Color(0xFF0F766E)))),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 7, 9, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (data.price != null)
                      Text(data.price!, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                    Text(data.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, height: 1.25)),
                    if (data.offer != null && data.offer!.isNotEmpty)
                      Text(data.offer!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Color(0xFF37474F))),
                    if (data.subtitle != null && data.subtitle!.isNotEmpty)
                      Text(data.subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Color(0xFF0F766E), fontWeight: FontWeight.w600)),
                    if (data.meta != null && data.meta!.isNotEmpty)
                      Text(data.meta!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
