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
  final List<String> categoryNames;
  final List<String> categoryNamesAr;
  final List<String> serviceTitles;
  final double? fromPriceUsd;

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
    this.categoryNames = const [],
    this.categoryNamesAr = const [],
    this.serviceTitles = const [],
    this.fromPriceUsd,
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
        categoryNames: (json['categoryNames'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        categoryNamesAr: (json['categoryNamesAr'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        serviceTitles: (json['serviceTitles'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        fromPriceUsd: (json['fromPriceUsd'] as num?)?.toDouble(),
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
  final List<ProviderReviewItem> reviews;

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
    this.reviews = const [],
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
        reviews: (json['reviews'] as List? ?? []).map((e) => ProviderReviewItem.fromJson(e)).toList(),
      );
}

class ProviderReviewItem {
  final String name;
  final int rating;
  final String? comment;
  final DateTime? createdAtUtc;
  ProviderReviewItem({required this.name, required this.rating, this.comment, this.createdAtUtc});
  factory ProviderReviewItem.fromJson(Map<String, dynamic> json) => ProviderReviewItem(
        name: json['name'] ?? '',
        rating: json['rating'] ?? 0,
        comment: json['comment'],
        createdAtUtc: DateTime.tryParse(json['createdAtUtc'] ?? ''),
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

/// One photo in an ad's gallery (e.g. photos of a restaurant's offers).
/// Only populated when fetched via ApiService.adDetails, not in the banner list.
class AdPhotoItem {
  final int id;
  final String url;
  final String? caption;

  AdPhotoItem({required this.id, required this.url, this.caption});

  factory AdPhotoItem.fromJson(Map<String, dynamic> json) => AdPhotoItem(
        id: json['id'],
        url: json['url'] ?? '',
        caption: json['caption'],
      );
}

/// Banner advertisement, shown in a home-screen carousel. Read-only from the
/// mobile app - advertisers are entered exclusively via the web admin panel.
/// Tapping a banner opens AdDetailsScreen (in-platform page with name/address/
/// description/photo gallery) instead of launching linkUrl directly - linkUrl
/// is kept as an optional secondary "Visit website" button on that screen.
class AdItem {
  final int id;
  final String title;
  final String? description;
  final String? address;
  final String imageUrl;
  final String? linkUrl;
  final int orderNum;
  final List<AdPhotoItem> photos;

  AdItem({
    required this.id,
    required this.title,
    this.description,
    this.address,
    required this.imageUrl,
    this.linkUrl,
    required this.orderNum,
    this.photos = const [],
  });

  factory AdItem.fromJson(Map<String, dynamic> json) => AdItem(
        id: json['id'],
        title: json['title'] ?? '',
        description: json['description'],
        address: json['address'],
        imageUrl: json['imageUrl'] ?? '',
        linkUrl: json['linkUrl'],
        orderNum: json['orderNum'] ?? 0,
        photos: (json['photos'] as List<dynamic>? ?? [])
            .map((e) => AdPhotoItem.fromJson(e as Map<String, dynamic>))
            .toList(),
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
  final String? hostPhone; // for WhatsApp/Call - in-app booking is paused, contact is direct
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
    this.hostPhone,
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
        hostPhone: json['hostPhone'],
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

/// Admin-managed brand/model, used to populate filter and listing-form
/// dropdowns for the "Buy & Sell Cars" section.
class CarBrand {
  final int id;
  final String name;
  final List<CarModelItem> models;

  CarBrand({required this.id, required this.name, this.models = const []});

  factory CarBrand.fromJson(Map<String, dynamic> json) => CarBrand(
        id: json['id'],
        name: json['name'] ?? '',
        models: (json['models'] as List? ?? []).map((e) => CarModelItem.fromJson(e)).toList(),
      );
}

class CarModelItem {
  final int id;
  final String name;

  CarModelItem({required this.id, required this.name});

  factory CarModelItem.fromJson(Map<String, dynamic> json) => CarModelItem(
        id: json['id'],
        name: json['name'] ?? '',
      );
}

/// A car-for-sale listing ("Buy & Sell Cars" - Daleel's OLX-style section).
/// Full create/edit parity is supported on mobile for Sellers, unlike Stays
/// where listing management stays web-only - see SellerCarsApiController.
class CarListingItem {
  final int id;
  final int carBrandId;
  final String brandName;
  final int carModelId;
  final String modelName;
  final int year;
  final int mileageKm;
  final double priceUsd;
  final String condition; // enum name as string, e.g. "Used"
  final String transmission; // e.g. "Automatic"
  final String fuel; // e.g. "Petrol"
  final String? color;
  final String area;
  final String? description;
  final String? contactPhone;
  final String? contactWhatsApp;
  final String? coverImageUrl;
  final bool isApproved;
  final bool isPublished;
  final bool isSold;
  final String sellerName;
  final List<PlacePhotoItem> photos; // reuses the same {id,url,caption} shape

  CarListingItem({
    required this.id,
    required this.carBrandId,
    required this.brandName,
    required this.carModelId,
    required this.modelName,
    required this.year,
    required this.mileageKm,
    required this.priceUsd,
    required this.condition,
    required this.transmission,
    required this.fuel,
    this.color,
    required this.area,
    this.description,
    this.contactPhone,
    this.contactWhatsApp,
    this.coverImageUrl,
    required this.isApproved,
    required this.isPublished,
    required this.isSold,
    required this.sellerName,
    this.photos = const [],
  });

  factory CarListingItem.fromJson(Map<String, dynamic> json) => CarListingItem(
        id: json['id'],
        carBrandId: json['carBrandId'],
        brandName: json['brandName'] ?? '',
        carModelId: json['carModelId'],
        modelName: json['modelName'] ?? '',
        year: json['year'] ?? 0,
        mileageKm: json['mileageKm'] ?? 0,
        priceUsd: (json['priceUsd'] as num?)?.toDouble() ?? 0,
        condition: json['condition']?.toString() ?? '',
        transmission: json['transmission']?.toString() ?? '',
        fuel: json['fuel']?.toString() ?? '',
        color: json['color'],
        area: json['area'] ?? '',
        description: json['description'],
        contactPhone: json['contactPhone'],
        contactWhatsApp: json['contactWhatsApp'],
        coverImageUrl: json['coverImageUrl'],
        isApproved: json['isApproved'] ?? false,
        isPublished: json['isPublished'] ?? false,
        isSold: json['isSold'] ?? false,
        sellerName: json['sellerName'] ?? '',
        photos: (json['photos'] as List? ?? []).map((e) => PlacePhotoItem.fromJson(e)).toList(),
      );
}

class MarketplaceCategory {
  final int id;
  final String name;
  final String nameAr;
  final List<MarketplaceSubCategoryItem> subCategories;

  MarketplaceCategory({required this.id, required this.name, this.nameAr = '', this.subCategories = const []});

  factory MarketplaceCategory.fromJson(Map<String, dynamic> json) => MarketplaceCategory(
        id: json['id'],
        name: json['name'] ?? '',
        nameAr: json['nameAr'] ?? '',
        subCategories: (json['subCategories'] as List? ?? []).map((e) => MarketplaceSubCategoryItem.fromJson(e)).toList(),
      );
}

class MarketplaceSubCategoryItem {
  final int id;
  final String name;
  final String nameAr;

  MarketplaceSubCategoryItem({required this.id, required this.name, this.nameAr = ''});

  factory MarketplaceSubCategoryItem.fromJson(Map<String, dynamic> json) => MarketplaceSubCategoryItem(
        id: json['id'],
        name: json['name'] ?? '',
        nameAr: json['nameAr'] ?? '',
      );
}

/// A general classifieds item for sale (mobiles/accessories, electronics/home
/// appliances, furniture & decor, pets, etc - see MarketplaceCategory). Full
/// create/edit parity is supported on mobile for Sellers, same as Cars - see
/// SellerMarketplaceApiController. Uses the SAME "Seller" role as Cars.
class MarketplaceListingItem {
  final int id;
  final int marketplaceCategoryId;
  final String categoryName;
  final int marketplaceSubCategoryId;
  final String subCategoryName;
  final String title;
  final String? titleAr;
  final String condition; // enum name as string, e.g. "Used"
  final double priceUsd;
  final String area;
  final String? description;
  final String? contactPhone;
  final String? contactWhatsApp;
  final String? coverImageUrl;
  final bool isApproved;
  final bool isPublished;
  final bool isSold;
  final String sellerName;
  final List<PlacePhotoItem> photos; // reuses the same {id,url,caption} shape

  MarketplaceListingItem({
    required this.id,
    required this.marketplaceCategoryId,
    required this.categoryName,
    required this.marketplaceSubCategoryId,
    required this.subCategoryName,
    required this.title,
    this.titleAr,
    required this.condition,
    required this.priceUsd,
    required this.area,
    this.description,
    this.contactPhone,
    this.contactWhatsApp,
    this.coverImageUrl,
    required this.isApproved,
    required this.isPublished,
    required this.isSold,
    required this.sellerName,
    this.photos = const [],
  });

  factory MarketplaceListingItem.fromJson(Map<String, dynamic> json) => MarketplaceListingItem(
        id: json['id'],
        marketplaceCategoryId: json['marketplaceCategoryId'],
        categoryName: json['categoryName'] ?? '',
        marketplaceSubCategoryId: json['marketplaceSubCategoryId'],
        subCategoryName: json['subCategoryName'] ?? '',
        title: json['title'] ?? '',
        titleAr: json['titleAr'],
        condition: json['condition']?.toString() ?? '',
        priceUsd: (json['priceUsd'] as num?)?.toDouble() ?? 0,
        area: json['area'] ?? '',
        description: json['description'],
        contactPhone: json['contactPhone'],
        contactWhatsApp: json['contactWhatsApp'],
        coverImageUrl: json['coverImageUrl'],
        isApproved: json['isApproved'] ?? false,
        isPublished: json['isPublished'] ?? false,
        isSold: json['isSold'] ?? false,
        sellerName: json['sellerName'] ?? '',
        photos: (json['photos'] as List? ?? []).map((e) => PlacePhotoItem.fromJson(e)).toList(),
      );
}

/// A property-for-sale-or-rent listing ("Buy/Rent Properties"). Full
/// create/edit parity is supported on mobile for Agents, same as Cars/Sellers
/// - see AgentPropertiesApiController.
class PropertyListingItem {
  final int id;
  final String listingType; // "ForSale" | "ForRent"
  final String kind; // e.g. "Apartment", "House", "Land", "Office", "Shop", "Warehouse", "Chalet"
  final String title;
  final String? titleAr;
  final String? description;
  final double priceUsd; // sale price, or monthly rent when listingType == "ForRent"
  final int bedrooms;
  final int bathrooms;
  final int? areaSqm;
  final String area;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? contactPhone;
  final String? contactWhatsApp;
  final String? coverImageUrl;
  final bool isApproved;
  final bool isPublished;
  final bool isSold;
  final String agentName;
  final List<PlacePhotoItem> photos; // reuses the same {id,url,caption} shape

  PropertyListingItem({
    required this.id,
    required this.listingType,
    required this.kind,
    required this.title,
    this.titleAr,
    this.description,
    required this.priceUsd,
    required this.bedrooms,
    required this.bathrooms,
    this.areaSqm,
    required this.area,
    this.address,
    this.latitude,
    this.longitude,
    this.contactPhone,
    this.contactWhatsApp,
    this.coverImageUrl,
    required this.isApproved,
    required this.isPublished,
    required this.isSold,
    required this.agentName,
    this.photos = const [],
  });

  factory PropertyListingItem.fromJson(Map<String, dynamic> json) => PropertyListingItem(
        id: json['id'],
        listingType: json['listingType']?.toString() ?? '',
        kind: json['kind']?.toString() ?? '',
        title: json['title'] ?? '',
        titleAr: json['titleAr'],
        description: json['description'],
        priceUsd: (json['priceUsd'] as num?)?.toDouble() ?? 0,
        bedrooms: json['bedrooms'] ?? 0,
        bathrooms: json['bathrooms'] ?? 0,
        areaSqm: json['areaSqm'],
        area: json['area'] ?? '',
        address: json['address'],
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        contactPhone: json['contactPhone'],
        contactWhatsApp: json['contactWhatsApp'],
        coverImageUrl: json['coverImageUrl'],
        isApproved: json['isApproved'] ?? false,
        isPublished: json['isPublished'] ?? false,
        isSold: json['isSold'] ?? false,
        agentName: json['agentName'] ?? '',
        photos: (json['photos'] as List? ?? []).map((e) => PlacePhotoItem.fromJson(e)).toList(),
      );
}

/// The logged-in provider's own profile ("My profile" screen) - editable
/// twin of ProviderDetails, matching MyProviderProfileDto from
/// ProviderProfileApiController. Ids on services/photos are included so the
/// app can edit or delete a specific one.
class MyProviderProfile {
  final int providerProfileId;
  final String bio;
  final String city;
  final String area;
  final double latitude;
  final double longitude;
  final String locationMode; // e.g. "ProviderLocation" | "ClientHome"
  final bool isAvailableNow;
  final String? profilePhotoUrl;
  final bool isVerified;
  final List<MyProviderServiceItem> services;
  final List<PlacePhotoItem> photos; // reuses the same {id,url,caption} shape

  MyProviderProfile({
    required this.providerProfileId,
    required this.bio,
    required this.city,
    required this.area,
    required this.latitude,
    required this.longitude,
    required this.locationMode,
    required this.isAvailableNow,
    this.profilePhotoUrl,
    required this.isVerified,
    this.services = const [],
    this.photos = const [],
  });

  factory MyProviderProfile.fromJson(Map<String, dynamic> json) => MyProviderProfile(
        providerProfileId: json['providerProfileId'],
        bio: json['bio'] ?? '',
        city: json['city'] ?? '',
        area: json['area'] ?? '',
        latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
        longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
        locationMode: json['locationMode']?.toString() ?? '',
        isAvailableNow: json['isAvailableNow'] ?? false,
        profilePhotoUrl: json['profilePhotoUrl'],
        isVerified: json['isVerified'] ?? false,
        services: (json['services'] as List? ?? []).map((e) => MyProviderServiceItem.fromJson(e)).toList(),
        photos: (json['photos'] as List? ?? []).map((e) => PlacePhotoItem.fromJson(e)).toList(),
      );
}

class MyProviderServiceItem {
  final int id;
  final int serviceCategoryId;
  final String categoryName;
  final String title;
  final String? description;
  final double priceUsd;
  final bool isHourlyRate;

  MyProviderServiceItem({
    required this.id,
    required this.serviceCategoryId,
    required this.categoryName,
    required this.title,
    this.description,
    required this.priceUsd,
    required this.isHourlyRate,
  });

  factory MyProviderServiceItem.fromJson(Map<String, dynamic> json) => MyProviderServiceItem(
        id: json['id'],
        serviceCategoryId: json['serviceCategoryId'],
        categoryName: json['categoryName'] ?? '',
        title: json['title'] ?? '',
        description: json['description'],
        priceUsd: (json['priceUsd'] as num?)?.toDouble() ?? 0,
        isHourlyRate: json['isHourlyRate'] ?? false,
      );
}

/// A rental listing owned by the logged-in host ("My listings" screen) -
/// editable twin of RentalListing, matching HostRentalListingDto from
/// HostRentalsApiController. Includes IsApproved/IsPublished status and each
/// blocked range's Id so the app can delete a specific one.
class HostRentalListingItem {
  final int id;
  final String title;
  final String? titleAr;
  final String description;
  final String propertyType;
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
  final bool isApproved;
  final bool isPublished;
  final DateTime createdAtUtc;
  final List<PlacePhotoItem> photos;
  final List<HostRentalBlockedRangeItem> blockedRanges;

  HostRentalListingItem({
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
    required this.isApproved,
    required this.isPublished,
    required this.createdAtUtc,
    this.photos = const [],
    this.blockedRanges = const [],
  });

  factory HostRentalListingItem.fromJson(Map<String, dynamic> json) => HostRentalListingItem(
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
        isApproved: json['isApproved'] ?? false,
        isPublished: json['isPublished'] ?? false,
        createdAtUtc: DateTime.tryParse(json['createdAtUtc']?.toString() ?? '') ?? DateTime.now(),
        photos: (json['photos'] as List? ?? []).map((e) => PlacePhotoItem.fromJson(e)).toList(),
        blockedRanges:
            (json['blockedRanges'] as List? ?? []).map((e) => HostRentalBlockedRangeItem.fromJson(e)).toList(),
      );
}

class HostRentalBlockedRangeItem {
  final int id;
  final DateTime startDate;
  final DateTime endDate;
  final String? reason;

  HostRentalBlockedRangeItem({
    required this.id,
    required this.startDate,
    required this.endDate,
    this.reason,
  });

  factory HostRentalBlockedRangeItem.fromJson(Map<String, dynamic> json) => HostRentalBlockedRangeItem(
        id: json['id'],
        startDate: DateTime.parse(json['startDate']),
        endDate: DateTime.parse(json['endDate']),
        reason: json['reason'],
      );
}

/// A launch/platform sponsor, shown as a logo strip on the home screen.
/// Read-only from the mobile app - sponsors are entered exclusively via the
/// web admin panel.
class SponsorItem {
  final int id;
  final String name;
  final String logoUrl;
  final String? websiteUrl;
  final int orderNum;

  SponsorItem({
    required this.id,
    required this.name,
    required this.logoUrl,
    this.websiteUrl,
    required this.orderNum,
  });

  factory SponsorItem.fromJson(Map<String, dynamic> json) => SponsorItem(
        id: json['id'],
        name: json['name'] ?? '',
        logoUrl: json['logoUrl'] ?? '',
        websiteUrl: json['websiteUrl'],
        orderNum: json['orderNum'] ?? 0,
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

/// One ad the logged-in user owns, in any vertical (Car/Marketplace/Property/
/// Accommodation), with its view count. Mirrors the web MyAdRow - see
/// MyAdsApiController.Mine().
class MyAdItem {
  final int id;
  final String type; // "Car", "Marketplace", "Property", "Accommodation"
  final String title;
  final String? subTitle;
  final String? coverImageUrl;
  final int viewCount;
  final bool isApproved;
  final bool isPublished;
  final bool isSold;

  MyAdItem({
    required this.id,
    required this.type,
    required this.title,
    this.subTitle,
    this.coverImageUrl,
    required this.viewCount,
    required this.isApproved,
    required this.isPublished,
    required this.isSold,
  });

  factory MyAdItem.fromJson(Map<String, dynamic> json) => MyAdItem(
        id: json['id'],
        type: json['type'] ?? '',
        title: json['title'] ?? '',
        subTitle: json['subTitle'],
        coverImageUrl: json['coverImageUrl'],
        viewCount: json['viewCount'] ?? 0,
        isApproved: json['isApproved'] ?? false,
        isPublished: json['isPublished'] ?? false,
        isSold: json['isSold'] ?? false,
      );
}
