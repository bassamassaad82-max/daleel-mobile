import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// Thin wrapper around the ASP.NET Core JSON API (Controllers/Api/*).
/// Every method throws ApiException with a readable message on failure.
class ApiService {
  final String? token;
  ApiService({this.token});

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${ApiConfig.baseUrl}$path').replace(queryParameters: query);

  /// [emailOrPhone] accepts either the account's email address or phone number -
  /// see Controllers/Api/AuthApiController.cs Login for how it's resolved.
  Future<Map<String, dynamic>> login(String emailOrPhone, String password) async {
    final res = await http.post(_uri('/api/auth/login'),
        headers: _headers, body: jsonEncode({'emailOrPhone': emailOrPhone, 'password': password}));
    return _decodeOrThrow(res);
  }

  /// [email] and [phoneNumber] are both optional - some users don't have an
  /// email - but at least one is required (enforced server-side; see
  /// Controllers/Api/AuthApiController.cs Register).
  Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    String? email,
    String? phoneNumber,
    required String password,
    required String role, // "Client" or "Provider"
    String? city,
    String? area,
    double? latitude,
    double? longitude,
    int? serviceCategoryId,
    String? serviceTitle,
    double? servicePriceUsd,
    bool serviceIsHourlyRate = false,
  }) async {
    final res = await http.post(_uri('/api/auth/register'),
        headers: _headers,
        body: jsonEncode({
          'firstName': firstName,
          'lastName': lastName,
          'email': email,
          'phoneNumber': phoneNumber,
          'password': password,
          'role': role,
          'city': city,
          'area': area,
          'latitude': latitude,
          'longitude': longitude,
          'serviceCategoryId': serviceCategoryId,
          'serviceTitle': serviceTitle,
          'servicePriceUsd': servicePriceUsd,
          'serviceIsHourlyRate': serviceIsHourlyRate,
        }));
    return _decodeOrThrow(res);
  }

  // Adds an extra role (Provider/Host/Seller/Agent) to the ALREADY-LOGGED-IN
  // user's own account - see Controllers/Api/RolesApiController.cs. Each
  // returns the same shape as login()/register() (a fresh token with updated
  // role claims), which the caller must pass to AuthState.setFromAuthResponse
  // so the app immediately recognizes the new role instead of needing a
  // re-login.
  Future<Map<String, dynamic>> addHostRole() async {
    final res = await http.post(_uri('/api/roles/host'), headers: _headers);
    return _decodeOrThrow(res);
  }

  Future<Map<String, dynamic>> addSellerRole() async {
    final res = await http.post(_uri('/api/roles/seller'), headers: _headers);
    return _decodeOrThrow(res);
  }

  Future<Map<String, dynamic>> addAgentRole() async {
    final res = await http.post(_uri('/api/roles/agent'), headers: _headers);
    return _decodeOrThrow(res);
  }

  /// Short provider sign-up: a city, one or MORE service categories, and an
  /// optional exact GPS pin (the server falls back to the city centre).
  Future<Map<String, dynamic>> addProviderRole({
    required String city,
    String? area,
    double? latitude,
    double? longitude,
    required List<int> serviceCategoryIds,
  }) async {
    final res = await http.post(_uri('/api/roles/provider'),
        headers: _headers,
        body: jsonEncode({
          'city': city,
          'area': area,
          'latitude': latitude,
          'longitude': longitude,
          'serviceCategoryIds': serviceCategoryIds,
        }));
    return _decodeOrThrow(res);
  }

  Future<List<ServiceCategory>> categories() async {
    final res = await http.get(_uri('/api/providers/categories'), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => ServiceCategory.fromJson(e)).toList();
  }

  Future<List<ProviderSearchResult>> search({
    double? latitude,
    double? longitude,
    int? serviceCategoryId,
    double radiusKm = 15,
  }) async {
    final query = <String, String>{'radiusKm': radiusKm.toString()};
    if (latitude != null) query['latitude'] = latitude.toString();
    if (longitude != null) query['longitude'] = longitude.toString();
    if (serviceCategoryId != null) query['serviceCategoryId'] = serviceCategoryId.toString();

    final res = await http.get(_uri('/api/providers/search', query), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => ProviderSearchResult.fromJson(e)).toList();
  }

  /// Rate a provider 1-5 (rating again updates it). Requires sign-in.
  Future<void> rateProvider(int id, int rating, String? comment) async {
    final res = await http.post(_uri('/api/providers/$id/rate'),
        headers: _headers, body: jsonEncode({'rating': rating, 'comment': comment}));
    _decodeOrThrow(res);
  }

  Future<ProviderDetails> providerDetails(int id) async {
    final res = await http.get(_uri('/api/providers/$id'), headers: _headers);
    return ProviderDetails.fromJson(_decodeOrThrow(res));
  }

  Future<List<BookingItem>> myBookings() async {
    final res = await http.get(_uri('/api/bookings/mine'), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => BookingItem.fromJson(e)).toList();
  }

  Future<List<BookingItem>> myOrders() async {
    final res = await http.get(_uri('/api/bookings/orders'), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => BookingItem.fromJson(e)).toList();
  }

  Future<BookingItem> createBooking({
    required int providerProfileId,
    required int providerServiceId,
    required String locationChoice, // "ClientHome" or "ProviderLocation"
    String? clientAddressText,
    double? latitude,
    double? longitude,
    DateTime? scheduledForUtc,
    String? clientNotes,
    required String paymentMethod, // "Cash" | "Wallet" | "OmtDirect" | "WhishDirect"
  }) async {
    final res = await http.post(_uri('/api/bookings'),
        headers: _headers,
        body: jsonEncode({
          'providerProfileId': providerProfileId,
          'providerServiceId': providerServiceId,
          'locationChoice': locationChoice,
          'clientAddressText': clientAddressText,
          'latitude': latitude,
          'longitude': longitude,
          'scheduledForUtc': scheduledForUtc?.toIso8601String(),
          'clientNotes': clientNotes,
          'paymentMethod': paymentMethod,
        }));
    return BookingItem.fromJson(_decodeOrThrow(res));
  }

  Future<List<Place>> places({String? category, String? q}) async {
    final query = <String, String>{};
    if (category != null) query['category'] = category;
    if (q != null && q.trim().isNotEmpty) query['q'] = q.trim();
    final res = await http.get(_uri('/api/places', query.isEmpty ? null : query), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => Place.fromJson(e)).toList();
  }

  Future<Place> placeDetails(int id) async {
    final res = await http.get(_uri('/api/places/$id', null), headers: _headers);
    return Place.fromJson(_decodeOrThrow(res));
  }

  Future<List<NewsItem>> news({String? category}) async {
    final query = category != null ? {'category': category} : null;
    final res = await http.get(_uri('/api/news', query), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => NewsItem.fromJson(e)).toList();
  }

  Future<NewsItem> newsDetails(int id) async {
    final res = await http.get(_uri('/api/news/$id', null), headers: _headers);
    return NewsItem.fromJson(_decodeOrThrow(res));
  }

  Future<List<JobItem>> jobs({String? type, String? q}) async {
    final query = <String, String>{};
    if (type != null) query['type'] = type;
    if (q != null && q.trim().isNotEmpty) query['q'] = q.trim();
    final res = await http.get(_uri('/api/jobs', query.isEmpty ? null : query), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => JobItem.fromJson(e)).toList();
  }

  Future<JobItem> jobDetails(int id) async {
    final res = await http.get(_uri('/api/jobs/$id', null), headers: _headers);
    return JobItem.fromJson(_decodeOrThrow(res));
  }

  Future<List<RentalListing>> rentals({String? type, int? guests, String? q}) async {
    final query = <String, String>{};
    if (type != null) query['type'] = type;
    if (guests != null) query['guests'] = guests.toString();
    if (q != null && q.trim().isNotEmpty) query['q'] = q.trim();
    final res = await http.get(_uri('/api/rentals', query.isEmpty ? null : query), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => RentalListing.fromJson(e)).toList();
  }

  Future<RentalListing> rentalDetails(int id) async {
    final res = await http.get(_uri('/api/rentals/$id', null), headers: _headers);
    return RentalListing.fromJson(_decodeOrThrow(res));
  }

  Future<RentalBookingItem> createRentalBooking({
    required int rentalListingId,
    required DateTime checkIn,
    required DateTime checkOut,
    required int guestsCount,
    String? guestNotes,
  }) async {
    String d(DateTime dt) => dt.toIso8601String().split('T').first;
    final res = await http.post(
      _uri('/api/rental-bookings', null),
      headers: _headers,
      body: jsonEncode({
        'rentalListingId': rentalListingId,
        'checkInDate': d(checkIn),
        'checkOutDate': d(checkOut),
        'guestsCount': guestsCount,
        'guestNotes': guestNotes,
      }),
    );
    return RentalBookingItem.fromJson(_decodeOrThrow(res));
  }

  Future<List<RentalBookingItem>> myRentalBookings() async {
    final res = await http.get(_uri('/api/rental-bookings/mine', null), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => RentalBookingItem.fromJson(e)).toList();
  }

  Future<List<RentalBookingItem>> hostRentalBookings() async {
    final res = await http.get(_uri('/api/rental-bookings/host', null), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => RentalBookingItem.fromJson(e)).toList();
  }

  Future<RentalBookingItem> updateRentalBookingStatus(int bookingId, String status) async {
    final res = await http.post(_uri('/api/rental-bookings/$bookingId/status', null),
        headers: _headers, body: jsonEncode({'status': status}));
    return RentalBookingItem.fromJson(_decodeOrThrow(res));
  }

  // --- Buy & Sell Cars (public browse) ---

  Future<List<CarBrand>> carBrands() async {
    final res = await http.get(_uri('/api/cars/brands'), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => CarBrand.fromJson(e)).toList();
  }

  Future<List<CarListingItem>> cars({
    int? brandId,
    int? modelId,
    String? condition,
    String? transmission,
    String? fuel,
    int? minPrice,
    int? maxPrice,
    int? minYear,
    int? maxYear,
    String? q,
  }) async {
    final query = <String, String>{};
    if (brandId != null) query['brandId'] = brandId.toString();
    if (modelId != null) query['modelId'] = modelId.toString();
    if (condition != null) query['condition'] = condition;
    if (transmission != null) query['transmission'] = transmission;
    if (fuel != null) query['fuel'] = fuel;
    if (minPrice != null) query['minPrice'] = minPrice.toString();
    if (maxPrice != null) query['maxPrice'] = maxPrice.toString();
    if (minYear != null) query['minYear'] = minYear.toString();
    if (maxYear != null) query['maxYear'] = maxYear.toString();
    if (q != null && q.trim().isNotEmpty) query['q'] = q.trim();
    final res = await http.get(_uri('/api/cars', query.isEmpty ? null : query), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => CarListingItem.fromJson(e)).toList();
  }

  Future<CarListingItem> carDetails(int id) async {
    final res = await http.get(_uri('/api/cars/$id', null), headers: _headers);
    return CarListingItem.fromJson(_decodeOrThrow(res));
  }

  // --- Seller-only car listing management (Roles = "Seller" required server-side) ---

  Future<List<CarListingItem>> myCarListings() async {
    final res = await http.get(_uri('/api/seller/cars/mine', null), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => CarListingItem.fromJson(e)).toList();
  }

  Map<String, dynamic> _carBody(CarListingItem c) => {
        'carBrandId': c.carBrandId,
        'carModelId': c.carModelId,
        'year': c.year,
        'mileageKm': c.mileageKm,
        'priceUsd': c.priceUsd,
        'condition': c.condition,
        'transmission': c.transmission,
        'fuel': c.fuel,
        'color': c.color,
        'area': c.area,
        'description': c.description,
        'contactPhone': c.contactPhone,
        'contactWhatsApp': c.contactWhatsApp,
        'isPublished': c.isPublished,
        'isSold': c.isSold,
      };

  Future<CarListingItem> createCarListing(CarListingItem c) async {
    final res = await http.post(_uri('/api/seller/cars'), headers: _headers, body: jsonEncode(_carBody(c)));
    return CarListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<CarListingItem> updateCarListing(int id, CarListingItem c) async {
    final res = await http.put(_uri('/api/seller/cars/$id'), headers: _headers, body: jsonEncode(_carBody(c)));
    return CarListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<void> deleteCarListing(int id) async {
    final res = await http.delete(_uri('/api/seller/cars/$id'), headers: _headers);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(_extractError(res));
    }
  }

  /// Sets/replaces the cover photo. [filePath] is a local file path picked
  /// via image_picker.
  Future<CarListingItem> uploadCarCover(int id, String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/seller/cars/$id/cover'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return CarListingItem.fromJson(_decodeOrThrow(res));
  }

  /// Adds one photo to the gallery (each call adds another - doesn't replace
  /// anything). Call once per picked photo when uploading multiple.
  Future<CarListingItem> addCarGalleryPhoto(int id, String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/seller/cars/$id/photos'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return CarListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<CarListingItem> deleteCarGalleryPhoto(int carId, int photoId) async {
    final res = await http.delete(_uri('/api/seller/cars/$carId/photos/$photoId'), headers: _headers);
    return CarListingItem.fromJson(_decodeOrThrow(res));
  }

  // --- Marketplace (general classifieds - mobiles/accessories, electronics/
  // home appliances, furniture & decor, pets, etc) ---

  Future<List<MarketplaceCategory>> marketplaceCategories() async {
    final res = await http.get(_uri('/api/marketplace/categories'), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => MarketplaceCategory.fromJson(e)).toList();
  }

  Future<List<MarketplaceListingItem>> marketplace({
    int? categoryId,
    int? subCategoryId,
    String? condition,
    int? minPrice,
    int? maxPrice,
    String? q,
  }) async {
    final query = <String, String>{};
    if (categoryId != null) query['categoryId'] = categoryId.toString();
    if (subCategoryId != null) query['subCategoryId'] = subCategoryId.toString();
    if (condition != null) query['condition'] = condition;
    if (minPrice != null) query['minPrice'] = minPrice.toString();
    if (maxPrice != null) query['maxPrice'] = maxPrice.toString();
    if (q != null && q.trim().isNotEmpty) query['q'] = q.trim();
    final res = await http.get(_uri('/api/marketplace', query.isEmpty ? null : query), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => MarketplaceListingItem.fromJson(e)).toList();
  }

  Future<MarketplaceListingItem> marketplaceDetails(int id) async {
    final res = await http.get(_uri('/api/marketplace/$id', null), headers: _headers);
    return MarketplaceListingItem.fromJson(_decodeOrThrow(res));
  }

  // --- Seller-only marketplace item management (Roles = "Seller" required server-side) ---

  Future<List<MarketplaceListingItem>> myMarketplaceListings() async {
    final res = await http.get(_uri('/api/seller/marketplace/mine', null), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => MarketplaceListingItem.fromJson(e)).toList();
  }

  Map<String, dynamic> _marketplaceBody(MarketplaceListingItem m) => {
        'marketplaceCategoryId': m.marketplaceCategoryId,
        'marketplaceSubCategoryId': m.marketplaceSubCategoryId,
        'title': m.title,
        'titleAr': m.titleAr,
        'condition': m.condition,
        'priceUsd': m.priceUsd,
        'area': m.area,
        'description': m.description,
        'contactPhone': m.contactPhone,
        'contactWhatsApp': m.contactWhatsApp,
        'isPublished': m.isPublished,
        'isSold': m.isSold,
      };

  Future<MarketplaceListingItem> createMarketplaceListing(MarketplaceListingItem m) async {
    final res = await http.post(_uri('/api/seller/marketplace'), headers: _headers, body: jsonEncode(_marketplaceBody(m)));
    return MarketplaceListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<MarketplaceListingItem> updateMarketplaceListing(int id, MarketplaceListingItem m) async {
    final res = await http.put(_uri('/api/seller/marketplace/$id'), headers: _headers, body: jsonEncode(_marketplaceBody(m)));
    return MarketplaceListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<void> deleteMarketplaceListing(int id) async {
    final res = await http.delete(_uri('/api/seller/marketplace/$id'), headers: _headers);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(_extractError(res));
    }
  }

  /// Sets/replaces the cover photo. [filePath] is a local file path picked
  /// via image_picker.
  Future<MarketplaceListingItem> uploadMarketplaceCover(int id, String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/seller/marketplace/$id/cover'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return MarketplaceListingItem.fromJson(_decodeOrThrow(res));
  }

  /// Adds one photo to the gallery (each call adds another - doesn't replace
  /// anything). Call once per picked photo when uploading multiple.
  Future<MarketplaceListingItem> addMarketplaceGalleryPhoto(int id, String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/seller/marketplace/$id/photos'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return MarketplaceListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<MarketplaceListingItem> deleteMarketplaceGalleryPhoto(int listingId, int photoId) async {
    final res = await http.delete(_uri('/api/seller/marketplace/$listingId/photos/$photoId'), headers: _headers);
    return MarketplaceListingItem.fromJson(_decodeOrThrow(res));
  }

  // --- My Ads (any logged-in user - aggregates every vertical they own) ---

  Future<List<MyAdItem>> myAds() async {
    final res = await http.get(_uri('/api/my-ads/mine', null), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => MyAdItem.fromJson(e)).toList();
  }

  // --- Provider self-management (Roles = "Provider" required server-side) ---

  Future<MyProviderProfile> myProviderProfile() async {
    final res = await http.get(_uri('/api/provider/profile'), headers: _headers);
    return MyProviderProfile.fromJson(_decodeOrThrow(res));
  }

  Future<MyProviderProfile> updateProviderProfile({
    String? bio,
    required String city,
    String? area,
    double latitude = 0,
    double longitude = 0,
    required String locationMode,
    required bool isAvailableNow,
  }) async {
    final res = await http.put(_uri('/api/provider/profile'),
        headers: _headers,
        body: jsonEncode({
          'bio': bio,
          'city': city,
          'area': area,
          'latitude': latitude,
          'longitude': longitude,
          'locationMode': locationMode,
          'isAvailableNow': isAvailableNow,
        }));
    return MyProviderProfile.fromJson(_decodeOrThrow(res));
  }

  Future<MyProviderProfile> uploadProviderProfilePhoto(String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/provider/profile/photo'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return MyProviderProfile.fromJson(_decodeOrThrow(res));
  }

  /// Creates (id = 0) or updates one of the provider's services.
  Future<MyProviderProfile> saveProviderService({
    int id = 0,
    required int serviceCategoryId,
    required String title,
    String? description,
    required double priceUsd,
    required bool isHourlyRate,
  }) async {
    final res = await http.post(_uri('/api/provider/services'),
        headers: _headers,
        body: jsonEncode({
          'id': id,
          'serviceCategoryId': serviceCategoryId,
          'title': title,
          'description': description,
          'priceUsd': priceUsd,
          'isHourlyRate': isHourlyRate,
        }));
    return MyProviderProfile.fromJson(_decodeOrThrow(res));
  }

  Future<MyProviderProfile> deleteProviderService(int id) async {
    final res = await http.delete(_uri('/api/provider/services/$id'), headers: _headers);
    return MyProviderProfile.fromJson(_decodeOrThrow(res));
  }

  /// Adds one portfolio photo (each call adds another - doesn't replace anything).
  Future<MyProviderProfile> addProviderPhoto(String filePath, {String? caption}) async {
    final request = http.MultipartRequest('POST', _uri('/api/provider/photos'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (caption != null) request.fields['caption'] = caption;
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return MyProviderProfile.fromJson(_decodeOrThrow(res));
  }

  Future<MyProviderProfile> deleteProviderPhoto(int id) async {
    final res = await http.delete(_uri('/api/provider/photos/$id'), headers: _headers);
    return MyProviderProfile.fromJson(_decodeOrThrow(res));
  }

  // --- Host rental-listing management (Roles = "Host" required server-side) ---

  Future<List<HostRentalListingItem>> myRentalListings() async {
    final res = await http.get(_uri('/api/host/rentals/mine'), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => HostRentalListingItem.fromJson(e)).toList();
  }

  Map<String, dynamic> _hostRentalBody(HostRentalListingItem l) => {
        'title': l.title,
        'titleAr': l.titleAr,
        'description': l.description,
        'propertyType': l.propertyType,
        'area': l.area,
        'address': l.address,
        'latitude': l.latitude,
        'longitude': l.longitude,
        'pricePerNightUsd': l.pricePerNightUsd,
        'maxGuests': l.maxGuests,
        'bedrooms': l.bedrooms,
        'bathrooms': l.bathrooms,
        'amenitiesText': l.amenitiesText,
        'isPublished': l.isPublished,
      };

  Future<HostRentalListingItem> createRentalListing(HostRentalListingItem l) async {
    final res = await http.post(_uri('/api/host/rentals'), headers: _headers, body: jsonEncode(_hostRentalBody(l)));
    return HostRentalListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<HostRentalListingItem> updateRentalListing(int id, HostRentalListingItem l) async {
    final res =
        await http.put(_uri('/api/host/rentals/$id'), headers: _headers, body: jsonEncode(_hostRentalBody(l)));
    return HostRentalListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<void> deleteRentalListing(int id) async {
    final res = await http.delete(_uri('/api/host/rentals/$id'), headers: _headers);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(_extractError(res));
    }
  }

  Future<HostRentalListingItem> uploadRentalCover(int id, String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/host/rentals/$id/cover'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return HostRentalListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<HostRentalListingItem> addRentalGalleryPhoto(int id, String filePath, {String? caption}) async {
    final request = http.MultipartRequest('POST', _uri('/api/host/rentals/$id/photos'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (caption != null) request.fields['caption'] = caption;
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return HostRentalListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<HostRentalListingItem> deleteRentalGalleryPhoto(int listingId, int photoId) async {
    final res = await http.delete(_uri('/api/host/rentals/$listingId/photos/$photoId'), headers: _headers);
    return HostRentalListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<HostRentalListingItem> addRentalBlockedRange(int id, DateTime startDate, DateTime endDate,
      {String? reason}) async {
    String d(DateTime dt) => dt.toIso8601String().split('T').first;
    final res = await http.post(_uri('/api/host/rentals/$id/blocked-ranges'),
        headers: _headers,
        body: jsonEncode({'startDate': d(startDate), 'endDate': d(endDate), 'reason': reason}));
    return HostRentalListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<HostRentalListingItem> deleteRentalBlockedRange(int listingId, int rangeId) async {
    final res = await http.delete(_uri('/api/host/rentals/$listingId/blocked-ranges/$rangeId'), headers: _headers);
    return HostRentalListingItem.fromJson(_decodeOrThrow(res));
  }

  // --- Buy/Rent Properties (public browse) ---

  Future<List<PropertyListingItem>> properties({
    String? listingType,
    String? kind,
    int? minPrice,
    int? maxPrice,
    int? minBedrooms,
    int? minBathrooms,
    String? q,
  }) async {
    final query = <String, String>{};
    if (listingType != null) query['listingType'] = listingType;
    if (kind != null) query['kind'] = kind;
    if (minPrice != null) query['minPrice'] = minPrice.toString();
    if (maxPrice != null) query['maxPrice'] = maxPrice.toString();
    if (minBedrooms != null) query['minBedrooms'] = minBedrooms.toString();
    if (minBathrooms != null) query['minBathrooms'] = minBathrooms.toString();
    if (q != null && q.trim().isNotEmpty) query['q'] = q.trim();
    final res = await http.get(_uri('/api/properties', query.isEmpty ? null : query), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => PropertyListingItem.fromJson(e)).toList();
  }

  Future<PropertyListingItem> propertyDetails(int id) async {
    final res = await http.get(_uri('/api/properties/$id', null), headers: _headers);
    return PropertyListingItem.fromJson(_decodeOrThrow(res));
  }

  // --- Agent-only property listing management (Roles = "Agent" required server-side) ---

  Future<List<PropertyListingItem>> myPropertyListings() async {
    final res = await http.get(_uri('/api/agent/properties/mine', null), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => PropertyListingItem.fromJson(e)).toList();
  }

  Map<String, dynamic> _propertyBody(PropertyListingItem p) => {
        'listingType': p.listingType,
        'kind': p.kind,
        'title': p.title,
        'titleAr': p.titleAr,
        'description': p.description,
        'priceUsd': p.priceUsd,
        'bedrooms': p.bedrooms,
        'bathrooms': p.bathrooms,
        'areaSqm': p.areaSqm,
        'area': p.area,
        'address': p.address,
        'latitude': p.latitude,
        'longitude': p.longitude,
        'contactPhone': p.contactPhone,
        'contactWhatsApp': p.contactWhatsApp,
        'isPublished': p.isPublished,
        'isSold': p.isSold,
      };

  Future<PropertyListingItem> createPropertyListing(PropertyListingItem p) async {
    final res = await http.post(_uri('/api/agent/properties'), headers: _headers, body: jsonEncode(_propertyBody(p)));
    return PropertyListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<PropertyListingItem> updatePropertyListing(int id, PropertyListingItem p) async {
    final res = await http.put(_uri('/api/agent/properties/$id'), headers: _headers, body: jsonEncode(_propertyBody(p)));
    return PropertyListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<void> deletePropertyListing(int id) async {
    final res = await http.delete(_uri('/api/agent/properties/$id'), headers: _headers);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(_extractError(res));
    }
  }

  /// Sets/replaces the cover photo. [filePath] is a local file path picked
  /// via image_picker.
  Future<PropertyListingItem> uploadPropertyCover(int id, String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/agent/properties/$id/cover'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return PropertyListingItem.fromJson(_decodeOrThrow(res));
  }

  /// Adds one photo to the gallery (each call adds another - doesn't replace
  /// anything). Call once per picked photo when uploading multiple.
  Future<PropertyListingItem> addPropertyGalleryPhoto(int id, String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/agent/properties/$id/photos'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return PropertyListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<PropertyListingItem> deletePropertyGalleryPhoto(int propertyId, int photoId) async {
    final res = await http.delete(_uri('/api/agent/properties/$propertyId/photos/$photoId'), headers: _headers);
    return PropertyListingItem.fromJson(_decodeOrThrow(res));
  }

  Future<List<AdItem>> ads() async {
    final res = await http.get(_uri('/api/ads', null), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => AdItem.fromJson(e)).toList();
  }

  /// Full details for one ad (photo gallery included) - fetched when a banner
  /// or a push notification tap opens AdDetailsScreen.
  Future<AdItem> adDetails(int id) async {
    final res = await http.get(_uri('/api/ads/$id'), headers: _headers);
    return AdItem.fromJson(_decodeOrThrow(res));
  }

  /// Whether the current Host/Seller/Agent account has been approved by an
  /// admin yet - checked before showing "Add listing" so an unapproved user
  /// sees why it's disabled up front, instead of only finding out after
  /// filling the whole form (the server still enforces this on Create either way).
  Future<bool> isAccountVerified() async {
    final res = await http.get(_uri('/api/profile/status'), headers: _headers);
    return (_decodeOrThrow(res)['isVerified'] as bool?) ?? false;
  }

  /// The account's phone number (null when signed up by email only).
  Future<String?> accountPhone() async {
    final res = await http.get(_uri('/api/profile/status'), headers: _headers);
    return _decodeOrThrow(res)['phoneNumber'] as String?;
  }

  /// Adds a phone number to an account that has none, so buyers can call.
  Future<String?> setAccountPhone(String phoneNumber) async {
    final res = await http.post(_uri('/api/profile/phone'),
        headers: _headers, body: jsonEncode({'phoneNumber': phoneNumber}));
    return _decodeOrThrow(res)['phoneNumber'] as String?;
  }

  /// Curated "Useful links" (e.g. Order of Physicians directory), admin-managed on the web.
  Future<List<dynamic>> usefulLinks() async {
    final res = await http.get(_uri('/api/useful-links', null), headers: _headers);
    return _decodeListOrThrow(res);
  }

  Future<List<SponsorItem>> sponsors() async {
    final res = await http.get(_uri('/api/sponsors', null), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => SponsorItem.fromJson(e)).toList();
  }

  // --- AI Assistant (mirrors the web chat widget) ---
  // Gated server-side on Admin > AI Assistant's on/off switch AND on an API
  // key being configured (Controllers/Api/AssistantApiController.cs) - the
  // app just checks the /status flag before showing the chat button at all.

  Future<bool> aiAssistantEnabled() async {
    final res = await http.get(_uri('/api/assistant/status', null), headers: _headers);
    if (res.statusCode < 200 || res.statusCode >= 300) return false;
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    return body['enabled'] == true;
  }

  /// [history] is a short recent conversation, oldest first, each entry shaped
  /// like {'role': 'user'|'assistant', 'content': '...'} - kept in memory by
  /// the caller and resent each turn (no server-side chat storage).
  Future<String> aiAssistantAsk(String message, List<Map<String, String>> history) async {
    final res = await http.post(_uri('/api/assistant/ask', null),
        headers: _headers, body: jsonEncode({'message': message, 'history': history}));
    // Even a 403 ("assistant turned off mid-conversation") still returns a
    // JSON body with a friendly reply, so just read it either way rather
    // than throwing - the widget always has something sensible to show.
    try {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      return (body['reply'] as String?) ?? 'Sorry, something went wrong.';
    } catch (_) {
      return 'Sorry, I could not reach the assistant. Please try again.';
    }
  }

  // --- Admin-only place management (Roles = "Admin" required server-side) ---

  Map<String, dynamic> _placeBody(Place p) => {
        'name': p.name,
        'nameAr': p.nameAr,
        'description': p.description,
        'category': p.category,
        'area': p.area,
        'address': p.address,
        'latitude': p.latitude,
        'longitude': p.longitude,
        'website': p.website,
        'phoneNumber': p.phoneNumber,
        'isFeatured': p.isFeatured,
      };

  Future<Place> createPlace(Place p) async {
    final res = await http.post(_uri('/api/admin/places'), headers: _headers, body: jsonEncode(_placeBody(p)));
    return Place.fromJson(_decodeOrThrow(res));
  }

  Future<Place> updatePlace(int id, Place p) async {
    final res = await http.put(_uri('/api/admin/places/$id'), headers: _headers, body: jsonEncode(_placeBody(p)));
    return Place.fromJson(_decodeOrThrow(res));
  }

  Future<void> deletePlace(int id) async {
    final res = await http.delete(_uri('/api/admin/places/$id'), headers: _headers);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(_extractError(res));
    }
  }

  /// Sets/replaces the single cover photo shown in list thumbnails. [filePath]
  /// is a local file path picked via image_picker (gallery or camera).
  Future<Place> uploadPlacePhoto(int id, String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/admin/places/$id/photo'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return Place.fromJson(_decodeOrThrow(res));
  }

  /// Adds one photo to the place's album (each call adds another - doesn't
  /// replace anything). Call once per picked photo when uploading multiple.
  Future<Place> addPlaceGalleryPhoto(int id, String filePath, {String? caption}) async {
    final request = http.MultipartRequest('POST', _uri('/api/admin/places/$id/photos'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (caption != null) request.fields['caption'] = caption;
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return Place.fromJson(_decodeOrThrow(res));
  }

  Future<Place> deletePlaceGalleryPhoto(int placeId, int photoId) async {
    final res = await http.delete(_uri('/api/admin/places/$placeId/photos/$photoId'), headers: _headers);
    return Place.fromJson(_decodeOrThrow(res));
  }

  Future<BookingItem> updateBookingStatus(int bookingId, String status) async {
    final res = await http.post(_uri('/api/bookings/$bookingId/status'),
        headers: _headers, body: jsonEncode({'status': status}));
    return BookingItem.fromJson(_decodeOrThrow(res));
  }

  Future<BookingItem> rateBooking(int bookingId, int rating, String? comment) async {
    final res = await http.post(_uri('/api/bookings/$bookingId/review'),
        headers: _headers, body: jsonEncode({'rating': rating, 'comment': comment}));
    return BookingItem.fromJson(_decodeOrThrow(res));
  }

  // --- "Complete your profile" (optional extended info, any role, any time
  // after registration) - see Controllers/Api/ProfileApiController.cs ---

  Future<Map<String, dynamic>> getProfileExtra() async {
    final res = await http.get(_uri('/api/profile'), headers: _headers);
    return _decodeOrThrow(res);
  }

  Future<Map<String, dynamic>> updateProfileExtra({
    String? fullAddress,
    String? city,
    String? area,
    double? latitude,
    double? longitude,
  }) async {
    final res = await http.put(_uri('/api/profile'),
        headers: _headers,
        body: jsonEncode({
          'fullAddress': fullAddress,
          'city': city,
          'area': area,
          'latitude': latitude,
          'longitude': longitude,
        }));
    return _decodeOrThrow(res);
  }

  Future<Map<String, dynamic>> uploadIdentityDocument(String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/profile/identity-document'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return _decodeOrThrow(res);
  }

  Future<Map<String, dynamic>> uploadPassportDocument(String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/profile/passport-document'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return _decodeOrThrow(res);
  }

  Future<Map<String, dynamic>> addCertificate(String title, String filePath) async {
    final request = http.MultipartRequest('POST', _uri('/api/profile/certificates'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.fields['title'] = title;
    request.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    return _decodeOrThrow(res);
  }

  Future<Map<String, dynamic>> deleteCertificate(int id) async {
    final res = await http.delete(_uri('/api/profile/certificates/$id'), headers: _headers);
    return _decodeOrThrow(res);
  }

  /// Permanently deletes the signed-in user's account (anonymizes the data and
  /// unpublishes their listings) - see Controllers/Api/AccountApiController.cs.
  /// Requires the account password as confirmation.
  Future<void> deleteAccount(String password) async {
    final res = await http.post(_uri('/api/account/delete'),
        headers: _headers, body: jsonEncode({'password': password}));
    _decodeOrThrow(res);
  }

  Map<String, dynamic> _decodeOrThrow(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    throw ApiException(_extractError(res));
  }

  List<dynamic> _decodeListOrThrow(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    throw ApiException(_extractError(res));
  }

  String _extractError(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map && body['error'] != null) return body['error'].toString();
      if (body is Map && body['errors'] is List) return (body['errors'] as List).join('\n');
      // ASP.NET's automatic validation answer: {"errors": {"Field": ["message"]}}
      if (body is Map && body['errors'] is Map) {
        return (body['errors'] as Map).values.expand((v) => v is List ? v : [v]).join('\n');
      }
    } catch (_) {
      // response wasn't JSON - fall through to generic message
    }
    return 'Request failed (${res.statusCode}).';
  }

  /// Registers/refreshes this device's Firebase Cloud Messaging token so the
  /// admin News page can push notifications to it. No auth required (see
  /// Controllers/Api/DeviceTokensApiController.cs) - safe to call before login,
  /// and safe to call again with the same token (it just upserts).
  Future<void> registerDeviceToken(String fcmToken, {String platform = ''}) async {
    try {
      await http.post(_uri('/api/devices/register'),
          headers: _headers,
          body: jsonEncode({'token': fcmToken, 'platform': platform}));
    } catch (_) {
      // Best-effort - a failed registration shouldn't block app startup.
    }
  }
}
