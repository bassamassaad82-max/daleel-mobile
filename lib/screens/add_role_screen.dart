import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../listing_kind.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import 'host_rentals_screen.dart';
import 'seller_cars_screen.dart';
import 'seller_marketplace_screen.dart';
import 'agent_properties_screen.dart';
import 'provider_profile_screen.dart';
import 'quick_listing_screen.dart';

/// Lets an already-logged-in user add extra roles (Provider/Host/Seller/Agent)
/// to the account they already have, instead of creating a separate account -
/// and a new phone number - for every vertical of the platform they want to
/// use (selling a car AND renting a property AND offering a service, etc).
class AddRoleScreen extends StatelessWidget {
  const AddRoleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = pkg_provider.Provider.of<AuthState>(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Do more with your account')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              'One account, every vertical - add any of these to the account you already have. '
              'No new phone number or password needed.\n'
              'حساب واحد لكل شيء - أضف أياً مما يلي إلى حسابك الحالي دون الحاجة لرقم هاتف أو كلمة مرور جديدة.',
              style: TextStyle(color: Colors.grey),
            ),
          ),
          _RoleCard(
            icon: Icons.design_services_outlined,
            color: const Color(0xFF076E6B),
            title: 'Offer a service',
            titleAr: 'قدّم خدمة',
            subtitle: 'Electricity, plumbing, cleaning, and more',
            active: auth.isProvider,
            onGetStarted: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const AddProviderRoleScreen())),
            onManage: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const ProviderProfileScreen())),
          ),
          _RoleCard(
            icon: Icons.house_outlined,
            color: const Color(0xFF0B5C56),
            title: 'Rent out accommodations',
            titleAr: 'أجّر إقامات',
            subtitle: 'List a short-term rental',
            active: auth.isHost,
            onGetStarted: () => openAddListing(context, ListingKind.stay),
            onManage: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const HostRentalsScreen())),
          ),
          _RoleCard(
            icon: Icons.directions_car_outlined,
            color: const Color(0xFF0EA5A0),
            title: 'Sell a car',
            titleAr: 'بيع سيارة',
            subtitle: 'Post a car for sale with photos and details',
            active: auth.isSeller,
            onGetStarted: () => openAddListing(context, ListingKind.car),
            onManage: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SellerCarsScreen())),
          ),
          _RoleCard(
            icon: Icons.shopping_bag_outlined,
            color: const Color(0xFF0EA5A0),
            title: 'Sell items',
            titleAr: 'بيع أغراض',
            subtitle: 'Mobiles, electronics, furniture, pets, and more',
            active: auth.isSeller,
            onGetStarted: () => openAddListing(context, ListingKind.item),
            onManage: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SellerMarketplaceScreen())),
          ),
          _RoleCard(
            icon: Icons.apartment_outlined,
            color: const Color(0xFF14B8A6),
            title: 'List a property',
            titleAr: 'أدرج عقاراً',
            subtitle: 'Sell or rent an apartment, house, or land',
            active: auth.isAgent,
            onGetStarted: () => openAddListing(context, ListingKind.property),
            onManage: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const AgentPropertiesScreen())),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String titleAr;
  final String subtitle;
  final bool active;
  final VoidCallback onGetStarted;
  final VoidCallback onManage;
  const _RoleCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.titleAr,
    required this.subtitle,
    required this.active,
    required this.onGetStarted,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$title / $titleAr', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (active)
              OutlinedButton(onPressed: onManage, child: const Text('Manage / إدارة'))
            else
              FilledButton(onPressed: onGetStarted, child: const Text('Get started / ابدأ الآن')),
          ],
        ),
      ),
    );
  }
}

/// Short provider sign-up (same flow as the website's /Roles/AddProvider): pick a
/// city, tick one or MORE service categories, and set your location (optional but
/// recommended - it powers "near me" search; without it the city centre is used).
class AddProviderRoleScreen extends StatefulWidget {
  const AddProviderRoleScreen({super.key});
  @override
  State<AddProviderRoleScreen> createState() => _AddProviderRoleScreenState();
}

class _AddProviderRoleScreenState extends State<AddProviderRoleScreen> {
  // (value sent to the server, Arabic label)
  static const _cities = <List<String>>[
    ['Tripoli', 'طرابلس'],
    ['Mina', 'الميناء'],
    ['Beddawi', 'البداوي'],
    ['Koura', 'الكورة'],
    ['Minieh', 'المنية'],
    ['Dinniyeh', 'الضنية'],
    ['Zgharta', 'زغرتا'],
    ['Batroun', 'البترون'],
    ['Bcharre', 'بشري'],
    ['Akkar', 'عكار'],
  ];

  static const _icons = <String, IconData>{
    'Electricity': Icons.bolt,
    'Carpentry': Icons.handyman,
    'Plumbing': Icons.water_drop,
    'Painting': Icons.format_paint,
    'AC & Refrigeration': Icons.ac_unit,
    'Manicure & Pedicure': Icons.back_hand,
    'Wrought Iron': Icons.hardware,
    'Tiling': Icons.grid_on,
    'Upholstery': Icons.weekend,
    'Manicure': Icons.back_hand,
    'Pedicure': Icons.spa,
    'Hairdressing': Icons.content_cut,
    'Makeup': Icons.brush,
    'Laser Hair Removal': Icons.auto_awesome,
    'IT Support': Icons.computer,
    'Dietitian': Icons.restaurant,
    'Private Tutoring': Icons.school,
    'Interior Designer': Icons.chair,
    'Satellite Dish': Icons.satellite_alt,
    'Cleaning': Icons.cleaning_services,
    'Appliance Repair': Icons.build,
  };

  String _city = 'Tripoli';
  final _areaController = TextEditingController();
  final Set<int> _selected = {};
  List<ServiceCategory> _categories = [];
  double? _lat;
  double? _lng;
  bool _locating = false;
  String _locationStatus = '';
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCategories();
      _useMyLocation(); // ask right away, like the website
    });
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await ApiService().categories();
      if (mounted) setState(() => _categories = cats);
    } catch (_) {
      // Non-critical - the grid just stays empty; reopen the screen to retry.
    }
  }

  Future<void> _useMyLocation() async {
    setState(() {
      _locating = true;
      _locationStatus = 'جارٍ تحديد الموقع... / Locating...';
    });
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        setState(() => _locationStatus =
            'تم رفض إذن الموقع. اضغط الزر وسمح بالوصول.\nLocation permission denied. Tap the button and allow access.');
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() => _locationStatus = 'خدمات الموقع متوقفة. يرجى تفعيلها.\nLocation services are off. Please enable them.');
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      _lat = position.latitude;
      _lng = position.longitude;

      // Pre-select the matching city and area when the phone can tell us.
      try {
        final placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final loc = '${p.locality ?? ''} ${p.administrativeArea ?? ''}'.toLowerCase();
          for (final c in _cities) {
            if (loc.contains(c[0].toLowerCase()) || loc.contains(c[1])) {
              _city = c[0];
              break;
            }
          }
          final area = p.subLocality?.isNotEmpty == true ? p.subLocality! : (p.subAdministrativeArea ?? '');
          if (area.isNotEmpty && _areaController.text.isEmpty) _areaController.text = area;
        }
      } catch (_) {}

      setState(() => _locationStatus = 'تم تحديد موقعك ✓ / Location set');
    } catch (_) {
      setState(() => _locationStatus = 'تعذر تحديد موقعك. اضغط الزر للمحاولة مجدداً.\nCould not get your location. Tap the button to retry.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _submit() async {
    if (_selected.isEmpty) {
      setState(() => _error = 'اختر فئة واحدة على الأقل.\nPlease pick at least one category.');
      return;
    }
    if (_lat == null || _lng == null) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('الموقع غير محدد / Location not set'),
          content: const Text(
              'بدون موقعك ستظهر في بحث «بالقرب مني» بشكل غير دقيق. هل تريد المتابعة؟\n\n'
              'Without your location, "near me" results will be less accurate. Continue anyway?'),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('تحديد الموقع / Set location')),
            FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('متابعة / Continue')),
          ],
        ),
      );
      if (go != true) {
        _useMyLocation();
        return;
      }
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
      final response = await auth.api.addProviderRole(
        city: _city,
        area: _areaController.text.trim(),
        latitude: _lat,
        longitude: _lng,
        serviceCategoryIds: _selected.toList(),
      );
      await auth.setFromAuthResponse(response);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ProviderProfileScreen()));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'تعذر الوصول إلى الخادم. يرجى المحاولة مرة أخرى.\nCould not reach the server. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _categoryTile(ServiceCategory c) {
    final on = _selected.contains(c.id);
    const brand = Color(0xFF0F766E);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() => on ? _selected.remove(c.id) : _selected.add(c.id)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: (MediaQuery.of(context).size.width - 48 - 10) / 2,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: on ? brand : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: on ? brand : const Color(0xFFDBE5E3), width: 1.5),
          boxShadow: on ? [BoxShadow(color: brand.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))] : null,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? Colors.white.withOpacity(0.18) : const Color(0xFFE3F1EE),
              ),
              child: Icon(_icons[c.name] ?? Icons.work, size: 20, color: on ? Colors.white : brand),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.nameAr.isNotEmpty ? c.nameAr : c.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: on ? Colors.white : const Color(0xFF0B3D3A))),
                  Text(c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: on ? const Color(0xFFCFE9E4) : Colors.grey.shade600)),
                ],
              ),
            ),
            if (on) const Icon(Icons.check_circle, size: 18, color: Color(0xFFF59E0B)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('قدّم خدمة / Offer a service')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: const Color(0xFFE6F4F1),
              child: ListTile(
                leading: const Icon(Icons.apartment, color: Color(0xFF0F766E)),
                title: const Text('مكتب عقاري أو عندك عقار؟ أضف عقارك من هنا', textDirection: TextDirection.rtl),
                onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(
                    builder: (_) => const QuickListingScreen(kind: ListingKind.property))),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'دقيقة واحدة فقط، ويمكنك إضافة الصور والأسعار لاحقاً.\nTakes one minute. Add photos and prices afterwards.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            const SizedBox(height: 18),
            const Text('المدينة / City', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _cities
                  .map((c) => ChoiceChip(
                        label: Text(c[1]),
                        selected: _city == c[0],
                        onSelected: (_) => setState(() => _city = c[0]),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _areaController,
              decoration: const InputDecoration(labelText: 'المنطقة / الحي (اختياري) - Area (optional)'),
            ),
            const SizedBox(height: 22),
            const Text('ماذا تقدّم؟ / What do you offer?', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text('اختر خدمة واحدة أو أكثر · Tap all that apply', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            const SizedBox(height: 10),
            if (_categories.isEmpty)
              const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator()))
            else
              Wrap(spacing: 10, runSpacing: 10, children: _categories.map(_categoryTile).toList()),
            if (_selected.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('تم اختيار ${_selected.length} / ${_selected.length} selected',
                    style: const TextStyle(color: Color(0xFF0F766E), fontSize: 12.5)),
              ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F4F1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0x330F766E)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('📍 موقعك / Your location', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    'مهم لتظهر للناس في بحث «بالقرب مني».\nNeeded so customers find you in "near me" search.',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12.5),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _locating ? null : _useMyLocation,
                    icon: const Icon(Icons.my_location, size: 18),
                    label: const Text('تحديد موقعي / Set my location'),
                  ),
                  if (_locationStatus.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(_locationStatus, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _loading ? null : _submit,
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              child: _loading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('كن مقدم خدمة / Become a provider', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
