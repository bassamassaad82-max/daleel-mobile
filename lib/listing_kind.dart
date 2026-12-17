import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as pkg_provider;
import 'auth_state.dart';
import 'screens/add_role_screen.dart';
import 'screens/agent_properties_screen.dart';
import 'screens/host_rentals_screen.dart';
import 'screens/provider_profile_screen.dart';
import 'screens/quick_listing_screen.dart';
import 'screens/register_screen.dart';
import 'screens/seller_cars_screen.dart';
import 'screens/seller_marketplace_screen.dart';

/// Everything a person can add on 7ajtak. One list behind every "Add listing" button,
/// in the same order as the website's /Join page (Helpers/ListingKinds.cs).
enum ListingKind {
  property(Icons.apartment_outlined, 'أضف عقاراً', 'Add a property', 'للبيع أو الإيجار - للمالك أو المكتب العقاري', 'إضافة عقار'),
  service(Icons.design_services_outlined, 'أضف خدمة أو صور أعمالك', 'Add a service or photos', 'سباكة، كهرباء، مكياج، تدريس وغيرها', 'تقديم خدمة'),
  stay(Icons.house_outlined, 'أضف إقامة قصيرة', 'Add a short stay', 'غرفة أو شقة بالليلة', 'إضافة إقامة قصيرة'),
  car(Icons.directions_car_outlined, 'أضف سيارة', 'Add a car', 'سيارة للبيع', 'إضافة سيارة'),
  item(Icons.shopping_bag_outlined, 'أضف غرضاً أو عرضاً', 'Add an item or offer', 'أغراض للبيع أو عروض خدمات', 'إضافة غرض أو عرض');

  const ListingKind(this.icon, this.addAr, this.addEn, this.hintAr, this.stepAr);
  final IconData icon;
  final String addAr;
  final String addEn;
  final String hintAr;
  final String stepAr;

  bool isMine(AuthState auth) => switch (this) {
        ListingKind.property => auth.isAgent,
        ListingKind.service => auth.isProvider,
        ListingKind.stay => auth.isHost,
        ListingKind.car || ListingKind.item => auth.isSeller,
      };

  /// What this account already posts comes first, the rest stays available.
  static List<ListingKind> sortedFor(AuthState auth) =>
      [...values.where((k) => k.isMine(auth)), ...values.where((k) => !k.isMine(auth))];

  /// The short "add" form. Visitors without an account sign up first and then land on it.
  Widget addScreen(AuthState auth) {
    if (!auth.isLoggedIn) return RegisterScreen(next: this);
    if (this == ListingKind.service) {
      return auth.isProvider ? const ProviderProfileScreen() : const AddProviderRoleScreen();
    }
    return QuickListingScreen(kind: this);
  }

  /// "My listings" for this kind.
  Widget mineScreen() => switch (this) {
        ListingKind.property => const AgentPropertiesScreen(),
        ListingKind.service => const ProviderProfileScreen(),
        ListingKind.stay => const HostRentalsScreen(),
        ListingKind.car => const SellerCarsScreen(),
        ListingKind.item => const SellerMarketplaceScreen(),
      };
}

/// Opens the form for [kind]. Completes with true when something was saved.
Future<bool?> openAddListing(BuildContext context, ListingKind kind) {
  final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
  return Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => kind.addScreen(auth)));
}
