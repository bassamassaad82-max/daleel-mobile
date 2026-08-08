class ServiceCategory {
  final int id;
  final String name;
  final String nameAr;

  ServiceCategory({required this.id, required this.name, required this.nameAr});

  factory ServiceCategory.fromJson(Map<String, dynamic> json) => ServiceCategory(
        id: json['id'],
        name: json['name'] ?? '',
        nameAr: json['nameAr'] ?? '',
      );
}

class ProviderSearchResult {
  final int providerProfileId;
  final String fullName;
  final String? profilePhotoUrl;
  final String city;
  final String area;
  final String? phoneNumber;
  final double? distanceKm;
  final double averageRating;
  final int totalReviews;
  final bool isVerified;
  final bool isAvailableNow;

  ProviderSearchResult({
    required this.providerProfileId,
    required this.fullName,
    this.profilePhotoUrl,
    required this.city,
    required this.area,
    this.phoneNumber,
    this.distanceKm,
    required this.averageRating,
    required this.totalReviews,
    required this.isVerified,
    required this.isAvailableNow,
  });

  factory ProviderSearchResult.fromJson(Map<String, dynamic> json) => ProviderSearchResult(
        providerProfileId: json['providerProfileId'],
        fullName: json['fullName'] ?? '',
        profilePhotoUrl: json['profilePhotoUrl'],
        city: json['city'] ?? '',
        area: json['area'] ?? '',
        phoneNumber: json['phoneNumber'],
        distanceKm: (json['distanceKm'] as num?)?.toDouble(),
        averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0,
        totalReviews: json['totalReviews'] ?? 0,
        isVerified: json['isVerified'] ?? false,
        isAvailableNow: json['isAvailableNow'] ?? false,
      );
}

class ProviderServiceItem {
  final int id;
  final String title;
  final String? description;
  final double priceUsd;
  final bool isHourlyRate;
  final String categoryName;

  ProviderServiceItem({
    required this.id,
    required this.title,
    this.description,
    required this.priceUsd,
    required this.isHourlyRate,
    required this.categoryName,
  });

  factory ProviderServiceItem.fromJson(Map<String, dynamic> json) => ProviderServiceItem(
        id: json['id'],
        title: json['title'] ?? '',
        description: json['description'],
        priceUsd: (json['priceUsd'] as num?)?.toDouble() ?? 0,
        isHourlyRate: json['isHourlyRate'] ?? false,
        categoryName: json['categoryName'] ?? '',
      );
}

class ProviderDetails {
  final int providerProfileId;
  final String fullName;
  final String bio;
  final String city;
  final String area;
  final String? phoneNumber;
  final String? profilePhotoUrl;
  final List<String> photoUrls;
  final double averageRating;
  final int totalReviews;
  final bool isVerified;
  final bool isAvailableNow;
  final List<ProviderServiceItem> services;

  ProviderDetails({
    required this.providerProfileId,
    required this.fullName,
    required this.bio,
    required this.city,
    required this.area,
    this.phoneNumber,
    this.profilePhotoUrl,
    required this.photoUrls,
    required this.averageRating,
    required this.totalReviews,
    required this.isVerified,
    required this.isAvailableNow,
    required this.services,
  });

  factory ProviderDetails.fromJson(Map<String, dynamic> json) => ProviderDetails(
        providerProfileId: json['providerProfileId'],
        fullName: json['fullName'] ?? '',
        bio: json['bio'] ?? '',
        city: json['city'] ?? '',
        area: json['area'] ?? '',
        phoneNumber: json['phoneNumber'],
        profilePhotoUrl: json['profilePhotoUrl'],
        photoUrls: (json['photoUrls'] as List?)?.map((e) => e.toString()).toList() ?? [],
        averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0,
        totalReviews: json['totalReviews'] ?? 0,
        isVerified: json['isVerified'] ?? false,
        isAvailableNow: json['isAvailableNow'] ?? false,
        services: (json['services'] as List? ?? [])
            .map((e) => ProviderServiceItem.fromJson(e))
            .toList(),
      );
}

class PlacePhotoItem {
  final int id;
  final String url;
  final String? caption;

  PlacePhotoItem({required this.id, required this.url, this.caption});

  factory PlacePhotoItem.fromJson(Map<String, dynamic> json) => PlacePhotoItem(
        id: json['id'],
        url: json['url'] ?? '',
        caption: json['caption'],
      );
}

class Place {
  final int id;
  final String name;
  final String nameAr;
  final String description;
  final String category; // enum name as string, e.g. "Historical"
  final String area;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? photoUrl; // cover photo
  final List<PlacePhotoItem> photos; // full album
  final String? website;
  final String? phoneNumber;
  final bool isFeatured;

  Place({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.description,
    required this.category,
    required this.area,
    this.address,
    this.latitude,
    this.longitude,
    this.photoUrl,
    this.photos = const [],
    this.website,
    this.phoneNumber,
    required this.isFeatured,
  });

  factory Place.fromJson(Map<String, dynamic> json) => Place(
        id: json['id'],
        name: json['name'] ?? '',
        nameAr: json['nameAr'] ?? '',
        description: json['description'] ?? '',
        category: json['category']?.toString() ?? '',
        area: json['area'] ?? '',
        address: json['address'],
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        photoUrl: json['photoUrl'],
        photos: (json['photos'] as List? ?? []).map((e) => PlacePhotoItem.fromJson(e)).toList(),
        website: json['website'],
        phoneNumber: json['phoneNumber'],
        isFeatured: json['isFeatured'] ?? false,
      );
}

class NewsItem {
  final int id;
  final String title;
  final String titleAr;
  final String summary;
  final String body;
  final String category; // enum name as string, e.g. "Municipality"
  final String? imageUrl; // cover photo
  final List<PlacePhotoItem> photos; // full album (reuses the same {id,url,caption} shape as Place)
  final DateTime publishedAtUtc;
  final DateTime? updatedAtUtc;

  NewsItem({
    required this.id,
    required this.title,
    required this.titleAr,
    required this.summary,
    required this.body,
    required this.category,
    this.imageUrl,
    this.photos = const [],
    required this.publishedAtUtc,
    this.updatedAtUtc,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) => NewsItem(
        id: json['id'],
        title: json['title'] ?? '',
        titleAr: json['titleAr'] ?? '',
        summary: json['summary'] ?? '',
        body: json['body'] ?? '',
        category: json['category']?.toString() ?? '',
        imageUrl: json['imageUrl'],
        photos: (json['photos'] as List? ?? []).map((e) => PlacePhotoItem.fromJson(e)).toList(),
        publishedAtUtc: DateTime.tryParse(json['publishedAtUtc'] ?? '') ?? DateTime.now(),
        updatedAtUtc: json['updatedAtUtc'] != null ? DateTime.tryParse(json['updatedAtUtc']) : null,
      );
}

/// Banner advertisement, shown in a home-screen carousel. Read-only from the
/// mobile app - advertisers are entered exclusively via the web admin panel.
class AdItem {
  final int id;
  final String title;
  final String? description;
  final String imageUrl;
  final String? linkUrl;
  final int orderNum;

  AdItem({
    required this.id,
    required this.title,
    this.description,
    required this.imageUrl,
    this.linkUrl,
    required this.orderNum,
  });

  factory AdItem.fromJson(Map<String, dynamic> json) => AdItem(
        id: json['id'],
        title: json['title'] ?? '',
        description: json['description'],
        imageUrl: json['imageUrl'] ?? '',
        linkUrl: json['linkUrl'],
        orderNum: json['orderNum'] ?? 0,
      );
}

/// A job posting for the "Employment in Tripoli" section. Read-only from the
/// mobile app - postings are entered exclusively via the web admin panel.
/// Title/companyName/description may be in English or Arabic depending on
/// whoever posted it, so screens should render these with dir/textDirection
/// left to auto-detect rather than forcing one direction.
class JobItem {
  final int id;
  final String title;
  final String companyName;
  final String description;
  final String type; // enum name as string, e.g. "FullTime"
  final String area;
  final String? salaryRange;
  final String? contactPhone;
  final String? contactWhatsApp;
  final String? contactEmail;
  final String? applyInstructions;
  final String? imageUrl;
  final DateTime postedAtUtc;
  final DateTime? expiresAtUtc;

  JobItem({
    required this.id,
    required this.title,
    required this.companyName,
    required this.description,
    required this.type,
    required this.area,
    this.salaryRange,
    this.contactPhone,
    this.contactWhatsApp,
    this.contactEmail,
    this.applyInstructions,
    this.imageUrl,
    required this.postedAtUtc,
    this.expiresAtUtc,
  });

  factory JobItem.fromJson(Map<String, dynamic> json) => JobItem(
        id: json['id'],
        title: json['title'] ?? '',
        companyName: json['companyName'] ?? '',
        description: json['description'] ?? '',
        type: json['type']?.toString() ?? '',
        area: json['area'] ?? '',
        salaryRange: json['salaryRange'],
        contactPhone: json['contactPhone'],
        contactWhatsApp: json['contactWhatsApp'],
        contactEmail: json['contactEmail'],
        applyInstructions: json['applyInstructions'],
        imageUrl: json['imageUrl'],
        postedAtUtc: DateTime.tryParse(json['postedAtUtc'] ?? '') ?? DateTime.now(),
        expiresAtUtc: json['expiresAtUtc'] != null ? DateTime.tryParse(json['expiresAtUtc']) : null,
      );
}

/// A short-term rental listing ("Stays" - Daleel's Airbnb-style section).
/// Read-only from the mobile app for browsing/booking - listing CRUD (add a
/// property, manage photos/blocked dates) is web-only for now, same as how
/// News admin stays web-only.
class RentalListing {
  final int id;
  final String title;
  final String? titleAr;
  final String description;
  final String propertyType; // enum name as string, e.g. "Apartment"
  final String area;
  final String? address;
  final double latitude;
  final double longitude;
  final double pricePerNightUsd;
  final int maxGuests;
  final int bedrooms;
  final int bathrooms;
  final String? amenitiesText;
  final String? coverImageUrl;
  final String hostName;
  final List<PlacePhotoItem> photos; // reuses the same {id,url,caption} shape
  final List<RentalUnavailableRange> unavailableRanges;

  RentalListing({
    required this.id,
    required this.title,
    this.titleAr,
    required this.description,
    required this.propertyType,
    required this.area,
    this.address,
    required this.latitude,
    required this.longitude,
    required this.pricePerNightUsd,
    required this.maxGuests,
    required this.bedrooms,
    required this.bathrooms,
    this.amenitiesText,
    this.coverImageUrl,
    required this.hostName,
    this.photos = const [],
    this.unavailableRanges = const [],
  });

  factory RentalListing.fromJson(Map<String, dynamic> json) => RentalListing(
        id: json['id'],
        title: json['title'] ?? '',
        titleAr: json['titleAr'],
        description: json['description'] ?? '',
        propertyType: json['propertyType']?.toString() ?? '',
        area: json['area'] ?? '',
        address: json['address'],
        latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
        longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
        pricePerNightUsd: (json['pricePerNightUsd'] as num?)?.toDouble() ?? 0,
        maxGuests: json['maxGuests'] ?? 1,
        bedrooms: json['bedrooms'] ?? 0,
        bathrooms: json['bathrooms'] ?? 1,
        amenitiesText: json['amenitiesText'],
        coverImageUrl: json['coverImageUrl'],
        hostName: json['hostName'] ?? '',
        photos: (json['photos'] as List? ?? []).map((e) => PlacePhotoItem.fromJson(e)).toList(),
        unavailableRanges: (json['unavailableRanges'] as List? ?? [])
            .map((e) => RentalUnavailableRange.fromJson(e))
            .toList(),
      );
}

class RentalUnavailableRange {
  final DateTime startDate;
  final DateTime endDate; // exclusive

  RentalUnavailableRange({required this.startDate, required this.endDate});

  factory RentalUnavailableRange.fromJson(Map<String, dynamic> json) => RentalUnavailableRange(
        startDate: DateTime.parse(json['startDate']),
        endDate: DateTime.parse(json['endDate']),
      );

  bool overlaps(DateTime checkIn, DateTime checkOut) => checkIn.isBefore(endDate) && startDate.isBefore(checkOut);
}

class RentalBookingItem {
  final int id;
  final int rentalListingId;
  final String listingTitle;
  final String? listingCoverImageUrl;
  final String guestName;
  final String? guestPhone;
  final String hostName;
  final DateTime checkInDate;
  final DateTime checkOutDate;
  final int guestsCount;
  final String status;
  final double totalPriceUsd;
  final String? guestNotes;

  RentalBookingItem({
    required this.id,
    required this.rentalListingId,
    required this.listingTitle,
    this.listingCoverImageUrl,
    required this.guestName,
    this.guestPhone,
    required this.hostName,
    required this.checkInDate,
    required this.checkOutDate,
    required this.guestsCount,
    required this.status,
    required this.totalPriceUsd,
    this.guestNotes,
  });

  factory RentalBookingItem.fromJson(Map<String, dynamic> json) => RentalBookingItem(
        id: json['id'],
        rentalListingId: json['rentalListingId'],
        listingTitle: json['listingTitle'] ?? '',
        listingCoverImageUrl: json['listingCoverImageUrl'],
        guestName: json['guestName'] ?? '',
        guestPhone: json['guestPhone'],
        hostName: json['hostName'] ?? '',
        checkInDate: DateTime.parse(json['checkInDate']),
        checkOutDate: DateTime.parse(json['checkOutDate']),
        guestsCount: json['guestsCount'] ?? 1,
        status: json['status']?.toString() ?? '',
        totalPriceUsd: (json['totalPriceUsd'] as num?)?.toDouble() ?? 0,
        guestNotes: json['guestNotes'],
      );
}

class BookingItem {
  final int id;
  final String status; // enum name as string, e.g. "PendingAcceptance"
  final int providerProfileId;
  final String providerName;
  final String clientName;
  final String? clientPhone;
  final String serviceTitle;
  final String categoryName;
  final String? clientAddressText;
  final DateTime requestedAtUtc;
  final DateTime? scheduledForUtc;
  final double agreedPriceUsd;
  final String? clientNotes;
  final String? paymentMethod;
  final String? paymentStatus;
  final int? reviewRating; // null = client hasn't rated this booking yet
  final String? reviewComment;

  BookingItem({
    required this.id,
    required this.status,
    required this.providerProfileId,
    required this.providerName,
    required this.clientName,
    this.clientPhone,
    required this.serviceTitle,
    required this.categoryName,
    this.clientAddressText,
    required this.requestedAtUtc,
    this.scheduledForUtc,
    required this.agreedPriceUsd,
    this.clientNotes,
    this.paymentMethod,
    this.paymentStatus,
    this.reviewRating,
    this.reviewComment,
  });

  factory BookingItem.fromJson(Map<String, dynamic> json) => BookingItem(
        id: json['id'],
        status: json['status']?.toString() ?? '',
        providerProfileId: json['providerProfileId'],
        providerName: json['providerName'] ?? '',
        clientName: json['clientName'] ?? '',
        clientPhone: json['clientPhone'],
        serviceTitle: json['serviceTitle'] ?? '',
        categoryName: json['categoryName'] ?? '',
        clientAddressText: json['clientAddressText'],
        requestedAtUtc: DateTime.tryParse(json['requestedAtUtc'] ?? '') ?? DateTime.now(),
        scheduledForUtc: json['scheduledForUtc'] != null ? DateTime.tryParse(json['scheduledForUtc']) : null,
        agreedPriceUsd: (json['agreedPriceUsd'] as num?)?.toDouble() ?? 0,
        clientNotes: json['clientNotes'],
        paymentMethod: json['paymentMethod']?.toString(),
        paymentStatus: json['paymentStatus']?.toString(),
        reviewRating: json['reviewRating'],
        reviewComment: json['reviewComment'],
      );
}
