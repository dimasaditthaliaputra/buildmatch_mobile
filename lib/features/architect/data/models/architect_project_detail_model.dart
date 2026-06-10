import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/Architect_project_detail_entity.dart';
import '../../domain/entities/architect_project_entity.dart';

class ArchitectProjectDetailModel extends ArchitectProjectDetailEntity {
  const ArchitectProjectDetailModel({
    required super.id,
    required super.title,
    required super.category,
    required super.location,
    required super.city,
    required super.rentPriceMin,
    required super.rentPriceMax,
    required super.buildingArea,
    required super.imageUrl,
    super.isNew,
    super.status,
    super.projectLatitude,
    super.projectLongitude,
    required super.buildingHeight,
    required super.startDate,
    required super.endDate,
    required super.budgetMin,
    required super.budgetMax,
    required super.description,
    super.files,
    super.bidCount,
    super.avgBid,
    super.avgWorkDays,
    required super.client,
    super.totalNilaiKontrak,
    super.hasSubmittedBid,
  });

  factory ArchitectProjectDetailModel.fromJson(Map<String, dynamic> json) {
    final title = json['title'] as String? ?? 'Tanpa Judul';
    final desc = json['description'] as String? ?? '';
    final category = _parseCategory(
      json['category'] as String?,
      title: title,
      description: desc,
    );

    final location = json['location'] as String? ?? '';
    String cleanedLoc = location.trim();
    double? latitude;
    double? longitude;

    // Parse lat/lng from format: "CityName (Lat: -7.xxx, Lng: 112.xxx)"
    final latLngPattern = RegExp(
      r'\(Lat:\s*([\-\d\.]+),\s*Lng:\s*([\-\d\.]+)\)',
    );
    final latLngMatch = latLngPattern.firstMatch(cleanedLoc);
    if (latLngMatch != null) {
      latitude = double.tryParse(latLngMatch.group(1) ?? '');
      longitude = double.tryParse(latLngMatch.group(2) ?? '');
    }

    if (cleanedLoc.contains(' (Lat:')) {
      cleanedLoc = cleanedLoc.split(' (Lat:').first.trim();
    } else if (cleanedLoc.contains('(Lat:')) {
      cleanedLoc = cleanedLoc.split('(Lat:').first.trim();
    }

    String city = '';
    if (cleanedLoc.contains(',')) {
      city = cleanedLoc.split(',').last.trim();
    } else {
      city = cleanedLoc.isNotEmpty ? cleanedLoc : 'Jakarta';
    }

    final budgetMinNum =
        num.tryParse(json['budget_min']?.toString() ?? '0') ?? 0;
    final budgetMaxNum =
        num.tryParse(json['budget_max']?.toString() ?? '0') ?? 0;

    final budgetMinStr = _formatBudget(budgetMinNum, includePrefix: true);
    final budgetMaxStr = _formatBudget(budgetMaxNum, includePrefix: false);

    final areaNum =
        num.tryParse(json['building_area_m2']?.toString() ?? '0') ?? 0;
    final buildingAreaStr = areaNum == areaNum.toInt()
        ? '${areaNum.toInt()} m²'
        : '$areaNum m²';

    String fallbackImage = 'assets/images/desain_request.jpg';
    if (category == 'KOMERSIAL') {
      fallbackImage = 'assets/images/desain_request_komersial.jpg';
    } else if (category == 'RESIDENSIAL') {
      fallbackImage = 'assets/images/desain_request_residensial.jpg';
    }

    final thumbnailUrl =
        json['thumbnail_url'] as String? ?? fallbackImage;

    bool isNew = false;
    if (json['created_at'] != null) {
      try {
        final createdAt = DateTime.parse(json['created_at'] as String);
        isNew = DateTime.now().difference(createdAt).inDays < 3;
      } catch (_) {}
    }

    final status = _parseStatus(json['status'] as String?);

    final heightNum =
        num.tryParse(json['building_height']?.toString() ?? '') ?? 0;
    String buildingHeight = '';
    if (heightNum > 0) {
      if (heightNum == heightNum.toInt()) {
        buildingHeight = '${heightNum.toInt()} Lantai';
      } else {
        buildingHeight = '$heightNum meter';
      }
    } else {
      buildingHeight = '-';
    }

    final startDate = _formatDateString(json['start_date'] as String?);
    final endDate = _formatDateString(json['end_date'] as String?);

    // Parsing Files
    final rawFiles = json['reference_file_urls'] as List?;
    final List<ProjectFile> files = [];
    if (rawFiles != null) {
      for (final rawFile in rawFiles) {
        if (rawFile is String && rawFile.isNotEmpty) {
          final uri = Uri.parse(rawFile);
          final name = uri.pathSegments.isNotEmpty
              ? uri.pathSegments.last
              : 'File Desain';
          final extParts = name.split('.');
          final type = extParts.length > 1
              ? extParts.last.toUpperCase()
              : 'PDF';
          files.add(
            ProjectFile(name: name, type: type, size: '1.5 MB', url: rawFile),
          );
        }
      }
    }

    final clientMap = json['client'] as Map<String, dynamic>?;
    final clientName =
        clientMap?['full_name'] as String? ??
        clientMap?['username'] as String? ??
        'Klien';
    final clientLocation = clientMap?['address'] as String? ?? 'Jakarta';

    String cleanedClientLoc = clientLocation.trim();
    if (cleanedClientLoc.contains(' (Lat:')) {
      cleanedClientLoc = cleanedClientLoc.split(' (Lat:').first.trim();
    } else if (cleanedClientLoc.contains('(Lat:')) {
      cleanedClientLoc = cleanedClientLoc.split('(Lat:').first.trim();
    }

    String clientCity = cleanedClientLoc;
    if (cleanedClientLoc.contains(',')) {
      clientCity = cleanedClientLoc.split(',').last.trim();
    }

    final clientIsVerified = clientMap?['status'] == 'active';
    final clientId = clientMap?['id']?.toString() ?? '';
    final client = ProjectClient(
      id: clientId,
      name: clientName,
      avatarColor: 'orange',
      isVerified: clientIsVerified,
      location: clientCity,
      avatarUrl: clientMap?['avatar_url'] as String?,
    );

    final bids = json['project_bids'] as List? ?? [];
    final bidCount = bids.length;

    double totalBudget = 0;
    double totalDays = 0;
    int budgetCount = 0;
    int daysCount = 0;

    for (final bid in bids) {
      if (bid is Map<String, dynamic>) {
        final budgetMinBid = num.tryParse(bid['budget_min']?.toString() ?? '');
        final budgetMaxBid = num.tryParse(bid['budget_max']?.toString() ?? '');
        final budget = budgetMinBid ?? budgetMaxBid;
        if (budget != null) {
          totalBudget += budget;
          budgetCount++;
        }
        final days = num.tryParse(
          bid['estimated_duration_days']?.toString() ?? '',
        );
        if (days != null) {
          totalDays += days;
          daysCount++;
        }
      }
    }

    final avgBid = budgetCount > 0
        ? _formatBudget(totalBudget / budgetCount, includePrefix: false)
        : '-';

    final avgWorkDays = daysCount > 0
        ? '${(totalDays / daysCount).round()} Hari'
        : '-';

    final totalNilaiKontrak = double.tryParse(json['total_nilai_kontrak']?.toString() ?? json['deal_price']?.toString() ?? '0') ?? 0.0;
    final String? currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final bool hasSubmittedBid = currentUserId != null && bids.any((bid) =>
        bid is Map<String, dynamic> &&
        bid['professional_id']?.toString() == currentUserId);

    return ArchitectProjectDetailModel(
      id: (json['id'] ?? '').toString(),
      title: title,
      category: category,
      location: cleanedLoc,
      city: city,
      projectLatitude: latitude,
      projectLongitude: longitude,
      rentPriceMin: budgetMinStr,
      rentPriceMax: budgetMaxStr,
      buildingArea: buildingAreaStr,
      imageUrl: thumbnailUrl,
      isNew: isNew,
      status: status,
      buildingHeight: buildingHeight,
      startDate: startDate,
      endDate: endDate,
      budgetMin: budgetMinStr,
      budgetMax: budgetMaxStr,
      description: desc,
      files: files,
      bidCount: bidCount,
      avgBid: avgBid,
      avgWorkDays: avgWorkDays,
      client: client,
      totalNilaiKontrak: totalNilaiKontrak,
      hasSubmittedBid: hasSubmittedBid,
    );
  }

  static String _parseCategory(
    String? categoryStr, {
    String? title,
    String? description,
  }) {
    if (categoryStr != null) {
      final catLower = categoryStr.toLowerCase();
      if (catLower == 'komersial') return 'KOMERSIAL';
      if (catLower == 'residensial') return 'RESIDENSIAL';
    }

    final String searchStr = '${title ?? ''} ${description ?? ''}'.toLowerCase();
    final commercialKeywords = [
      'komersial',
      'commercial',
      'kantor',
      'office',
      'ruko',
      'toko',
      'shop',
      'kafe',
      'cafe',
      'hub',
      'mall',
      'gudang',
      'warehouse',
      'hotel',
      'restoran',
      'restaurant',
    ];

    for (final keyword in commercialKeywords) {
      if (searchStr.contains(keyword)) {
        return 'KOMERSIAL';
      }
    }

    return 'RESIDENSIAL';
  }

  static ProjectStatus _parseStatus(String? statusString) {
    if (statusString == null) return ProjectStatus.offering;

    switch (statusString.toLowerCase()) {
      case 'ongoing':
      case 'in_progress':
        return ProjectStatus.ongoing;
      case 'offering':
      case 'open_bidding':
      default:
        return ProjectStatus.offering;
    }
  }

  static String _formatBudget(num budget, {bool includePrefix = false}) {
    if (budget <= 0) return '';
    final String prefix = includePrefix ? 'Rp ' : '';

    if (budget >= 1000000000) {
      final val = budget / 1000000000;
      final formattedVal = val == val.toInt()
          ? val.toStringAsFixed(0)
          : val.toStringAsFixed(1);
      return '$prefix$formattedVal M';
    } else {
      final val = budget / 1000000;
      final formattedVal = val == val.toInt()
          ? val.toStringAsFixed(0)
          : val.toStringAsFixed(1);
      return '$prefix${formattedVal}jt';
    }
  }

  static String _formatDateString(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Agt',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ];
      return '${months[date.month - 1]} ${date.year}';
    } catch (_) {
      return '-';
    }
  }
}
