import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/architect_project_detail_entity.dart';

class ArchitectProjectDetailModel extends ArchitectProjectDetailEntity {
  const ArchitectProjectDetailModel({
    required super.id,
    required super.title,
    required super.category,
    required super.city,
    super.location = '',
    super.latitude,
    super.longitude,
    required super.buildingArea,
    required super.buildingHeight,
    required super.startDate,
    required super.endDate,
    required super.budgetMin,
    required super.budgetMax,
    required super.description,
    required super.imageUrl,
    super.files,
    required super.mitra,
    required super.status,
    super.clientName,
    super.clientAvatarUrl,
    super.architect,
    super.progressPercent,
    super.completedMilestones,
    super.totalMilestones,
    super.timelineStatus,
    super.hasSubmittedBid,
    super.bidCount = 0,
    super.avgBid = '-',
    super.avgWorkDays = '-',
    super.clientId,
    super.totalNilaiKontrak,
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

    final rawImage = json['image_url'] as String? ?? '';
    final imageUrl = rawImage.isNotEmpty ? rawImage : fallbackImage;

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
    final List<ArchitectProjectFile> files = [];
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
            ArchitectProjectFile(
              name: name,
              type: type,
              size: '1.5 MB',
              url: rawFile,
            ),
          );
        }
      }
    }

    // Client Parsing
    final clientMap = json['client'] as Map<String, dynamic>?;
    final clientName = clientMap?['full_name'] as String? ??
        clientMap?['username'] as String? ??
        'Klien';
    final clientAvatarUrl = clientMap?['avatar_url'] as String? ?? '';
    final clientId = clientMap?['id']?.toString() ?? json['client_id']?.toString() ?? '';
    final totalNilaiKontrak = double.tryParse(json['total_nilai_kontrak']?.toString() ?? json['deal_price']?.toString() ?? '0') ?? 0.0;

    // Mitra Parsing
    final mitraMap = json['mitra'] as Map<String, dynamic>?;
    final mitra = ArchitectProjectMitra(
      id: mitraMap?['id']?.toString() ?? '0',
      name: mitraMap?['name']?.toString() ?? 'Mitra Belum Ditentukan',
      role: mitraMap?['role']?.toString() ?? 'Arsitek',
      isVerified: mitraMap?['is_verified'] == true,
      location: mitraMap?['location']?.toString() ?? 'Jakarta',
      avatarUrl: mitraMap?['avatar_url']?.toString() ?? '',
    );

    // Insight & Progress Parsing
    final progressPercent =
        double.tryParse(json['progress_percent']?.toString() ?? '0') ?? 0.0;
    final completedMilestones =
        int.tryParse(json['completed_milestones']?.toString() ?? '0') ?? 0;
    final totalMilestones =
        int.tryParse(json['total_milestones']?.toString() ?? '0') ?? 0;
    final timelineStatus =
        json['timeline_status']?.toString() ?? 'On Track';

    final bids = json['project_bids'] as List? ?? [];
    final String? currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final bool hasSubmittedBid = currentUserId != null && bids.any((bid) =>
        bid is Map<String, dynamic> &&
        bid['professional_id']?.toString() == currentUserId);

    int budgetCount = 0;
    double totalBudget = 0;
    int daysCount = 0;
    int totalDays = 0;

    for (final bid in bids) {
      if (bid is Map<String, dynamic>) {
        final budgetMinBid = num.tryParse(bid['budget_min']?.toString() ?? '');
        final budgetMaxBid = num.tryParse(bid['budget_max']?.toString() ?? '');
        final budget = budgetMinBid ?? budgetMaxBid;
        if (budget != null) {
          totalBudget += budget;
          budgetCount++;
        }
        final days = int.tryParse(
          bid['estimated_duration_days']?.toString() ?? '',
        );
        if (days != null) {
          totalDays += days;
          daysCount++;
        }
      }
    }

    final avgBidStr = budgetCount > 0
        ? _formatBudget(totalBudget / budgetCount, includePrefix: false)
        : '-';

    final avgWorkDaysStr = daysCount > 0
        ? '${(totalDays / daysCount).round()} Hari'
        : '-';

    return ArchitectProjectDetailModel(
      id: (json['id'] ?? '').toString(),
      title: title,
      category: category,
      city: city,
      location: cleanedLoc,
      latitude: latitude,
      longitude: longitude,
      buildingArea: buildingAreaStr,
      buildingHeight: buildingHeight,
      startDate: startDate,
      endDate: endDate,
      budgetMin: budgetMinStr,
      budgetMax: budgetMaxStr,
      description: desc,
      imageUrl: imageUrl,
      files: files,
      mitra: mitra,
      status: status,
      clientName: clientName,
      clientAvatarUrl: clientAvatarUrl,
      progressPercent: progressPercent,
      completedMilestones: completedMilestones,
      totalMilestones: totalMilestones,
      timelineStatus: timelineStatus,
      hasSubmittedBid: hasSubmittedBid,
      bidCount: bids.length,
      avgBid: avgBidStr,
      avgWorkDays: avgWorkDaysStr,
      clientId: clientId,
      totalNilaiKontrak: totalNilaiKontrak,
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
      'komersial', 'commercial', 'kantor', 'office', 'ruko', 'toko',
      'shop', 'kafe', 'cafe', 'hub', 'mall', 'gudang', 'warehouse',
      'hotel', 'restoran', 'restaurant',
    ];

    for (final keyword in commercialKeywords) {
      if (searchStr.contains(keyword)) {
        return 'KOMERSIAL';
      }
    }

    return 'RESIDENSIAL';
  }

  static String _parseStatus(String? statusString) {
    if (statusString == null) return 'Offering';
    switch (statusString.toLowerCase()) {
      case 'ongoing':
      case 'in_progress':
        return 'Ongoing';
      case 'offering':
      case 'open_bidding':
      default:
        return 'Offering';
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
        'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des',
      ];
      return '${months[date.month - 1]} ${date.year}';
    } catch (_) {
      return '-';
    }
  }
}