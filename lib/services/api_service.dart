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

  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http.post(_uri('/api/auth/login'),
        headers: _headers, body: jsonEncode({'email': email, 'password': password}));
    return _decodeOrThrow(res);
  }

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
    required String role, // "Client" or "Provider"
    String? city,
    String? area,
    double? latitude,
    double? longitude,
  }) async {
    final res = await http.post(_uri('/api/auth/register'),
        headers: _headers,
        body: jsonEncode({
          'fullName': fullName,
          'email': email,
          'phoneNumber': phoneNumber,
          'password': password,
          'role': role,
          'city': city,
          'area': area,
          'latitude': latitude,
          'longitude': longitude,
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

  Future<List<NewsItem>> news({String? category}) async {
    final query = category != null ? {'category': category} : null;
    final res = await http.get(_uri('/api/news', query), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => NewsItem.fromJson(e)).toList();
  }

  Future<List<JobItem>> jobs({String? type, String? q}) async {
    final query = <String, String>{};
    if (type != null) query['type'] = type;
    if (q != null && q.trim().isNotEmpty) query['q'] = q.trim();
    final res = await http.get(_uri('/api/jobs', query.isEmpty ? null : query), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => JobItem.fromJson(e)).toList();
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

  Future<List<AdItem>> ads() async {
    final res = await http.get(_uri('/api/ads', null), headers: _headers);
    final list = _decodeListOrThrow(res);
    return list.map((e) => AdItem.fromJson(e)).toList();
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
      if (body is Map && body['errors'] != null) return (body['errors'] as List).join(', ');
    } catch (_) {
      // response wasn't JSON - fall through to generic message
    }
    return 'Request failed (${res.statusCode}).';
  }
}
