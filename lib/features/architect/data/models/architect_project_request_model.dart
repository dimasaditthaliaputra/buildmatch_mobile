import '../../domain/entities/architect_project_request_entity.dart';

class ArchitectProjectRequestModel extends ArchitectProjectRequestEntity {
  const ArchitectProjectRequestModel({
    required super.id,
    required super.title,
    required super.category,
    required super.location,
    required super.city,
    required super.priceMin,
    required super.priceMax,
    required super.buildingArea,
    required super.imageUrl,
    super.isNew,
    super.status,
  });

  factory ArchitectProjectRequestModel.fromJson(Map<String, dynamic> json) {
    final budgetMinNum = num.tryParse(json['budget_min']?.toString() ?? '0') ?? 0;
    final budgetMaxNum = num.tryParse(json['budget_max']?.toString() ?? '0') ?? 0;

    final parsedPriceMin = _formatBudget(budgetMinNum, includePrefix: true);
    final parsedPriceMax = _formatBudget(budgetMaxNum, includePrefix: false);

    final parsedBuildingArea = json['building_area_m2'] != null 
        ? '${json['building_area_m2']} m²' 
        : '0 m²';

    final parsedTitle = json['title'] as String? ?? 'Tanpa Judul';

    final category = _parseCategory(
      json['category'] as String?,
      title: parsedTitle,
      description: json['description'] as String?,
    );

    String fallbackImage = 'assets/images/desain_request.jpg';
    if (category == 'KOMERSIAL') {
      fallbackImage = 'assets/images/desain_request_komersial.jpg';
    } else if (category == 'RESIDENSIAL') {
      fallbackImage = 'assets/images/desain_request_residensial.jpg';
    }

    final parsedImageUrl = (json['thumbnail_url'] as String?) ?? fallbackImage;

    final parsedLocation = json['location'] as String? ?? '';
    String cleanedLoc = parsedLocation.trim();
    if (cleanedLoc.contains(' (Lat:')) {
      cleanedLoc = cleanedLoc.split(' (Lat:').first.trim();
    } else if (cleanedLoc.contains('(Lat:')) {
      cleanedLoc = cleanedLoc.split('(Lat:').first.trim();
    }

    String parsedCity = '';
    if (cleanedLoc.contains(',')) {
      parsedCity = cleanedLoc.split(',').last.trim();
    } else {
      parsedCity = cleanedLoc.isNotEmpty ? cleanedLoc : 'Jakarta';
    }

    bool parsedIsNew = false;
    if (json['created_at'] != null) {
      try {
        final createdAt = DateTime.parse(json['created_at'] as String);
        parsedIsNew = DateTime.now().difference(createdAt).inDays < 3;
      } catch (_) {}
    }

    return ArchitectProjectRequestModel(
      id: (json['id'] ?? '').toString(),
      title: parsedTitle,
      category: category,
      location: parsedLocation,
      city: parsedCity,
      priceMin: parsedPriceMin,
      priceMax: parsedPriceMax,
      buildingArea: parsedBuildingArea,
      imageUrl: parsedImageUrl,
      isNew: parsedIsNew,
      status: _parseStatus(json['status'] as String?),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'location': location,
      'city': city,
      'price_min': priceMin,
      'price_max': priceMax,
      'building_area': buildingArea,
      'image_url': imageUrl,
      'is_new': isNew,
      'status': status.name,
    };
  }

  static String _parseCategory(String? categoryStr, {String? title, String? description}) {
    if (categoryStr != null) {
      final catLower = categoryStr.toLowerCase();
      if (catLower == 'komersial') return 'KOMERSIAL';
      if (catLower == 'residensial') return 'RESIDENSIAL';
    }

    final String searchStr = '${title ?? ''} ${description ?? ''}'.toLowerCase();
    final commercialKeywords = [
      'komersial', 'commercial', 'kantor', 'office', 'ruko', 'toko', 'shop', 
      'kafe', 'cafe', 'hub', 'mall', 'gudang', 'warehouse', 'hotel', 'restoran', 'restaurant'
    ];

    for (final keyword in commercialKeywords) {
      if (searchStr.contains(keyword)) {
        return 'KOMERSIAL';
      }
    }

    return 'RESIDENSIAL';
  }

  static ProjectRequestStatus _parseStatus(String? statusString) {
    if (statusString == null) return ProjectRequestStatus.offering;
    
    switch (statusString.toLowerCase()) {
      case 'ongoing':
      case 'in_progress':
        return ProjectRequestStatus.ongoing;
      case 'offering':
      case 'open_bidding':
      default:
        return ProjectRequestStatus.offering;
    }
  }

  static String _formatBudget(num budget, {bool includePrefix = false}) {
    if (budget <= 0) return '';
    final String prefix = includePrefix ? 'Rp ' : '';
    
    if (budget >= 1000000000) {
      final val = budget / 1000000000;
      final formattedVal = val == val.toInt() ? val.toStringAsFixed(0) : val.toStringAsFixed(1);
      return '$prefix$formattedVal M';
    } else {
      final val = budget / 1000000;
      final formattedVal = val == val.toInt() ? val.toStringAsFixed(0) : val.toStringAsFixed(1);
      return '$prefix${formattedVal}jt';
    }
  }
}