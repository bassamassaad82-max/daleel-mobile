import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import 'package:url_launcher/url_launcher.dart';
import '../auth_state.dart';
import '../config.dart';
import '../screens/explore_screen.dart';
import '../screens/news_screen.dart';
import '../screens/jobs_screen.dart';
import '../screens/rentals_screen.dart';
import '../screens/cars_screen.dart';
import '../screens/seller_cars_screen.dart';
import '../screens/marketplace_screen.dart';
import '../screens/seller_marketplace_screen.dart';
import '../screens/my_ads_screen.dart';
import '../screens/properties_screen.dart';
import '../screens/agent_properties_screen.dart';
import '../screens/provider_profile_screen.dart';
import '../screens/host_rentals_screen.dart';
import '../screens/join_screen.dart';
import '../screens/login_screen.dart';
import '../screens/home_screen.dart';
import '../screens/profile_completion_screen.dart';
import '../screens/search_screen.dart';
import '../screens/add_role_screen.dart';
import '../screens/delete_account_screen.dart';
import '../screens/useful_links_screen.dart';

/// Shared app-wide navigation drawer - available from the home screen and
/// every main feature screen, so a user browsing e.g. Cars can jump straight
/// to Properties or News without backing out to the home grid first.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  static void _go(BuildContext context, Widget screen) {
    Navigator.of(context).pop();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final auth = pkg_provider.Provider.of<AuthState>(context);
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0B5C56), Color(0xFF0F766E)],
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Image.network(
                    '${ApiConfig.baseUrl}/images/logonotext-white.png',
                    width: 34,
                    height: 34,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(Icons.location_on, color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('7ajtak', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
                        if (auth.fullName != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              auth.fullName!,
                              style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 4),
                children: [
                  _DrawerTile(
                    icon: Icons.add_circle,
                    color: const Color(0xFFF59E0B),
                    label: 'Add listing',
                    labelAr: 'أضف إعلان',
                    onTap: () {
                      final navigator = Navigator.of(context);
                      navigator.pop();
                      navigator.push(MaterialPageRoute(builder: (_) => const JoinScreen()));
                    },
                  ),
                  const _SectionLabel('BROWSE'),
                  _DrawerTile(
                    icon: Icons.search,
                    color: const Color(0xFF076E6B),
                    label: 'Find a provider',
                    labelAr: 'ابحث عن مزود خدمة',
                    onTap: () => _go(context, const SearchScreen()),
                  ),
                  _DrawerTile(
                    icon: Icons.explore_outlined,
                    color: const Color(0xFF0EA5A0),
                    label: 'Explore',
                    labelAr: 'استكشف طرابلس',
                    onTap: () => _go(context, const ExploreScreen()),
                  ),
                  _DrawerTile(
                    icon: Icons.newspaper,
                    color: const Color(0xFF14B8A6),
                    label: 'News & Events',
                    labelAr: 'الأخبار والفعاليات',
                    onTap: () => _go(context, const NewsScreen()),
                  ),
                  _DrawerTile(
                    icon: Icons.house_outlined,
                    color: const Color(0xFF0B5C56),
                    label: 'Accommodations',
                    labelAr: 'إقامات',
                    onTap: () => _go(context, const RentalsScreen()),
                  ),
                  _DrawerTile(
                    icon: Icons.work_outline,
                    color: const Color(0xFF076E6B),
                    label: 'Jobs',
                    labelAr: 'وظائف',
                    onTap: () => _go(context, const JobsScreen()),
                  ),
                  _DrawerTile(
                    icon: Icons.directions_car_outlined,
                    color: const Color(0xFF0EA5A0),
                    label: 'Cars',
                    labelAr: 'بيع وشراء السيارات',
                    onTap: () => _go(context, const CarsScreen()),
                  ),
                  _DrawerTile(
                    icon: Icons.apartment_outlined,
                    color: const Color(0xFF14B8A6),
                    label: 'Properties',
                    labelAr: 'عقارات',
                    onTap: () => _go(context, const PropertiesScreen()),
                  ),
                  _DrawerTile(
                    icon: Icons.shopping_bag_outlined,
                    color: const Color(0xFF0EA5A0),
                    label: 'Marketplace',
                    labelAr: 'السوق',
                    onTap: () => _go(context, const MarketplaceScreen()),
                  ),
                  _DrawerTile(
                    icon: Icons.link,
                    color: const Color(0xFF14B8A6),
                    label: 'Useful links',
                    labelAr: 'روابط مفيدة (أطباء وأكثر)',
                    onTap: () => _go(context, const UsefulLinksScreen()),
                  ),
                  if (auth.isLoggedIn) ...[
                    const _SectionLabel('MY ACCOUNT'),
                    _DrawerTile(
                      icon: Icons.insert_chart_outlined,
                      color: const Color(0xFF0EA5A0),
                      label: 'My ads & views',
                      labelAr: 'إعلاناتي والمشاهدات',
                      onTap: () => _go(context, const MyAdsScreen()),
                    ),
                    // Independent ifs (not else-if) - a single account can now
                    // hold several of these roles at once (see AddRoleScreen),
                    // so every applicable "My X listings" link must show, not
                    // just the first one that matches.
                    if (auth.isSeller) ...[
                      _DrawerTile(
                        icon: Icons.car_repair,
                        color: const Color(0xFF076E6B),
                        label: 'My car listings',
                        labelAr: 'إعلاناتي للسيارات',
                        onTap: () => _go(context, const SellerCarsScreen()),
                      ),
                      _DrawerTile(
                        icon: Icons.storefront_outlined,
                        color: const Color(0xFF076E6B),
                        label: 'My marketplace items',
                        labelAr: 'إعلاناتي في السوق',
                        onTap: () => _go(context, const SellerMarketplaceScreen()),
                      ),
                    ],
                    if (auth.isAgent)
                      _DrawerTile(
                        icon: Icons.home_work_outlined,
                        color: const Color(0xFF076E6B),
                        label: 'My property listings',
                        labelAr: 'إعلاناتي العقارية',
                        onTap: () => _go(context, const AgentPropertiesScreen()),
                      ),
                    if (auth.isHost)
                      _DrawerTile(
                        icon: Icons.villa_outlined,
                        color: const Color(0xFF076E6B),
                        label: 'My rental listings',
                        labelAr: 'إعلاناتي للإيجار',
                        onTap: () => _go(context, const HostRentalsScreen()),
                      ),
                    // "My bookings" / "Booking requests" (service-provider booking feature)
                    // temporarily hidden - see the "temporarily hidden" comment in the web
                    // project's _Layout.cshtml. MyBookingsScreen is left intact to re-enable later.
                    if (auth.isProvider)
                      _DrawerTile(
                        icon: Icons.person_pin_circle_outlined,
                        color: const Color(0xFF076E6B),
                        label: 'My profile',
                        labelAr: 'ملفي الشخصي',
                        onTap: () => _go(context, const ProviderProfileScreen()),
                      ),
                    _DrawerTile(
                      icon: Icons.badge_outlined,
                      color: const Color(0xFF076E6B),
                      label: 'Complete your profile',
                      labelAr: 'أكمل ملفك الشخصي',
                      onTap: () => _go(context, const ProfileCompletionScreen()),
                    ),
                    // One account, every vertical: lets an existing user add
                    // Provider/Host/Seller/Agent to the account they already
                    // have instead of needing a separate signup (and phone
                    // number) per thing they want to sell/rent/offer.
                    _DrawerTile(
                      icon: Icons.add_business_outlined,
                      color: const Color(0xFF0EA5A0),
                      label: 'Do more with your account',
                      labelAr: 'افعل المزيد بحسابك',
                      onTap: () => _go(context, const AddRoleScreen()),
                    ),
                    _DrawerTile(
                      icon: Icons.delete_forever_outlined,
                      color: Colors.red,
                      label: 'Delete account',
                      labelAr: 'حذف الحساب',
                      onTap: () => _go(context, const DeleteAccountScreen()),
                    ),
                  ],
                  const _SectionLabel('MORE'),
                  // Google Play requires the privacy policy to be reachable inside the app itself.
                  _DrawerTile(
                    icon: Icons.privacy_tip_outlined,
                    color: const Color(0xFF64748B),
                    label: 'Privacy Policy',
                    labelAr: 'سياسة الخصوصية',
                    onTap: () => launchUrl(Uri.parse('${ApiConfig.baseUrl}/Home/Privacy'), mode: LaunchMode.externalApplication),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse('https://www.facebook.com/profile.php?id=61595582829252'),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.facebook, color: Color(0xFF1877F2)),
                    label: const Text('Facebook'),
                  ),
                  TextButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse('https://www.instagram.com/7ajtak.official/'),
                      mode: LaunchMode.externalApplication,
                    ),
                    icon: const Icon(Icons.camera_alt_outlined, color: Color(0xFFE1306C)),
                    label: const Text('Instagram'),
                  ),
                ],
              ),
            ),
            if (auth.isLoggedIn)
              _DrawerTile(
                icon: Icons.logout,
                color: Colors.red,
                label: 'Log out',
                labelAr: 'تسجيل الخروج',
                textColor: Colors.red,
                onTap: () async {
                  Navigator.of(context).pop();
                  await auth.logout();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const HomeScreen()), (route) => false);
                },
              )
            else
              _DrawerTile(
                icon: Icons.login,
                color: Colors.teal,
                label: 'Log in / Sign up',
                labelAr: 'تسجيل الدخول / إنشاء حساب',
                textColor: Colors.teal,
                onTap: () => _go(context, const LoginScreen()),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// Small uppercase section header ("BROWSE", "MY ACCOUNT") that groups the
/// drawer's items into scannable clusters instead of one long flat list -
/// this, plus the drawer now only being reachable from the home screen
/// (see HomeScreen/SearchScreen), is what keeps the menu feeling organized
/// rather than overwhelming.
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.grey.shade500, letterSpacing: 0.6),
      ),
    );
  }
}

/// A single drawer row: a soft pastel circular icon badge (matching the
/// home screen's category circles for visual consistency) plus an
/// English/Arabic label pair.
class _DrawerTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String labelAr;
  final VoidCallback onTap;
  final Color? textColor;
  const _DrawerTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.labelAr,
    required this.onTap,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
        child: Icon(icon, color: color, size: 19),
      ),
      title: Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5, color: textColor)),
      subtitle: Text(labelAr, style: TextStyle(fontSize: 11.5, color: textColor ?? Colors.grey.shade500)),
      dense: true,
    );
  }
}
