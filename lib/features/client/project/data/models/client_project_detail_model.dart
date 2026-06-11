import '../../domain/entities/client_project_detail_entity.dart';
import '../../../../../core/utils/date_formatter.dart';

class ClientProjectDetailModel extends ClientProjectDetailEntity {
  const ClientProjectDetailModel({
    required super.id,
    required super.title,
    required super.category,
    required super.city,
    required super.location,
    required super.buildingArea,
    required super.buildingHeight,
    required super.startDate,
    required super.endDate,
    required super.budgetMin,
    required super.budgetMax,
    required super.description,
    required super.imageUrl,
    required super.files,
    required super.mitra,
    required super.status,
    required super.clientName,
    required super.clientAvatarUrl,
    super.architect,
    super.contractor,
    required super.progressPercent,
    required super.completedMilestones,
    required super.totalMilestones,
    required super.timelineStatus,
  });

  factory ClientProjectDetailModel.fromJson(Map<String, dynamic> json) {
    final title = json['title'] as String? ?? 'Tanpa Judul';
    final desc = json['description'] as String? ?? '';
    final category = json['category'] as String? ?? 'build_request';

    final location = json['location'] as String? ?? '';
    String city = '';
    if (location.contains(',')) {
      city = location.split(',').last.trim();
    } else {
      city = location.isNotEmpty ? location : 'Jakarta';
    }

    final areaNum = num.tryParse(json['building_area_m2']?.toString() ?? '0') ?? 0;
    final buildingArea = areaNum == areaNum.toInt() ? '${areaNum.toInt()} m²' : '$areaNum m²';

    final heightNum = num.tryParse(json['building_height']?.toString() ?? '') ?? 0;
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

    final milestoneList = List<Map<String, dynamic>>.from(json['milestones'] ?? []);
    String startDate = '';
    String endDate = '';

    if (milestoneList.isNotEmpty) {
      final validMilestones = milestoneList
          .where((m) => m['due_date'] != null && m['due_date'].toString().trim().isNotEmpty)
          .toList();
      if (validMilestones.isNotEmpty) {
        validMilestones.sort((a, b) {
          final aDate = a['due_date'].toString();
          final bDate = b['due_date'].toString();
          return aDate.compareTo(bDate);
        });
        
        final firstDueDate = validMilestones.first['due_date'].toString();
        final lastDueDate = validMilestones.last['due_date'].toString();
        
        startDate = DateFormatter.formatString(firstDueDate);
        endDate = DateFormatter.formatString(lastDueDate);
      }
    }

    if (startDate.isEmpty) {
      startDate = DateFormatter.formatString(json['start_date'] as String?);
    }
    if (endDate.isEmpty) {
      endDate = DateFormatter.formatString(json['end_date'] as String?);
    }

    final budgetMinNum = num.tryParse(json['budget_min']?.toString() ?? '0') ?? 0;
    final budgetMaxNum = num.tryParse(json['budget_max']?.toString() ?? '0') ?? 0;

    final budgetMinStr = _formatBudget(budgetMinNum);
    final budgetMaxStr = _formatBudget(budgetMaxNum);

    final List<dynamic> rawFiles = json['reference_file_urls'] as List? ?? [];
    final List<ClientProjectFile> files = [];
    for (final rawFile in rawFiles) {
      if (rawFile is String && rawFile.isNotEmpty) {
        final uri = Uri.tryParse(rawFile);
        final name = (uri != null && uri.pathSegments.isNotEmpty)
            ? uri.pathSegments.last
            : rawFile.split('/').last;
        final decodedName = Uri.decodeComponent(name);
        final extParts = decodedName.split('.');
        final type = extParts.length > 1 ? extParts.last.toUpperCase() : 'FILE';
        files.add(
          ClientProjectFile(
            name: decodedName,
            type: type,
            size: 'Unduh',
            url: rawFile,
          ),
        );
      }
    }

    final isDesign = category == 'design_request';
    Map<String, dynamic>? mitraMap;
    String roleName = 'Kontraktor';
    if (isDesign) {
      mitraMap = json['architect'] as Map<String, dynamic>?;
      roleName = 'Arsitek';
    } else {
      mitraMap = json['contractor'] as Map<String, dynamic>?;
      roleName = 'Kontraktor';
    }

    final mitra = ClientProjectMitra(
      id: mitraMap?['id']?.toString() ?? '',
      name: mitraMap?['full_name'] as String? ?? 'Belum Ditentukan',
      role: roleName,
      isVerified: _checkVerified(mitraMap),
      location: _parseCity(mitraMap?['address'] as String? ?? ''),
      avatarUrl: mitraMap?['avatar_url'] as String? ?? 'https://images.unsplash.com/photo-1560250097-0b93528c311a?q=80&w=400',
    );

    final imageUrl = json['thumbnail_url'] as String? ?? 'assets/images/project/villa_mock.jpg';

    String status = 'MENUNGGU';
    if (json['status'] == 'in_progress') status = 'BERJALAN';
    if (json['status'] == 'completed') status = 'SELESAI';
    if (json['status'] == 'review') status = 'REVIEW';

    // milestoneList is already defined above
    final totalMilestones = milestoneList.length;
    final completedMilestones = milestoneList.where((m) => m['status'] == 'completed').length;
    final progressPercent = totalMilestones > 0 ? (completedMilestones / totalMilestones) : 0.0;

    String timelineStatus = 'On Track';
    final now = DateTime.now();
    for (final milestone in milestoneList) {
      if (milestone['status'] != 'completed' && milestone['due_date'] != null) {
        try {
          final dueDate = DateTime.parse(milestone['due_date'] as String);
          if (dueDate.isBefore(now)) {
            timelineStatus = 'Delayed';
            break;
          }
        } catch (_) {}
      }
    }

    final clientMap = json['client'] as Map<String, dynamic>?;
    final clientName = clientMap?['full_name'] as String? ?? 'Klien';
    final clientAvatarUrl = clientMap?['avatar_url'] as String? ?? '';

    final architectMap = json['architect'] as Map<String, dynamic>?;
    final contractorMap = json['contractor'] as Map<String, dynamic>?;

    final architect = architectMap == null ? null : ClientProjectMitra(
      id: architectMap['id']?.toString() ?? '',
      name: architectMap['full_name'] as String? ?? 'Belum Ditentukan',
      role: 'Arsitek',
      isVerified: _checkVerified(architectMap),
      location: _parseCity(architectMap['address'] as String? ?? ''),
      avatarUrl: architectMap['avatar_url'] as String? ?? 'https://images.unsplash.com/photo-1560250097-0b93528c311a?q=80&w=400',
    );

    final contractor = contractorMap == null ? null : ClientProjectMitra(
      id: contractorMap['id']?.toString() ?? '',
      name: contractorMap['full_name'] as String? ?? 'Belum Ditentukan',
      role: 'Kontraktor',
      isVerified: _checkVerified(contractorMap),
      location: _parseCity(contractorMap['address'] as String? ?? ''),
      avatarUrl: contractorMap['avatar_url'] as String? ?? 'https://images.unsplash.com/photo-1560250097-0b93528c311a?q=80&w=400',
    );

    return ClientProjectDetailModel(
      id: (json['id'] ?? '').toString(),
      title: title,
      category: category,
      city: city,
      location: location,
      buildingArea: buildingArea,
      buildingHeight: buildingHeight,
      startDate: startDate.isNotEmpty ? startDate : '-',
      endDate: endDate.isNotEmpty ? endDate : '-',
      budgetMin: budgetMinStr,
      budgetMax: budgetMaxStr,
      description: desc,
      imageUrl: imageUrl,
      files: files,
      mitra: mitra,
      status: status,
      clientName: clientName,
      clientAvatarUrl: clientAvatarUrl,
      architect: architect,
      contractor: contractor,
      progressPercent: progressPercent,
      completedMilestones: completedMilestones,
      totalMilestones: totalMilestones,
      timelineStatus: timelineStatus,
    );
  }

  static String _formatBudget(num budget) {
    if (budget <= 0) return 'Rp 0';
    if (budget >= 1000000000) {
      final val = budget / 1000000000;
      final formattedVal = val == val.toInt()
          ? val.toStringAsFixed(0)
          : val.toStringAsFixed(1);
      return 'Rp $formattedVal Milyar';
    } else {
      final val = budget / 1000000;
      final formattedVal = val == val.toInt()
          ? val.toStringAsFixed(0)
          : val.toStringAsFixed(1);
      return 'Rp $formattedVal Juta';
    }
  }

  static bool _checkVerified(Map<String, dynamic>? mitraMap) {
    if (mitraMap == null) return false;
    final verifications = mitraMap['contractor_verifications'] as List?;
    if (verifications == null || verifications.isEmpty) return false;
    return verifications.any((v) => v is Map && v['status'] == 'approved');
  }

  static String _parseCity(String address) {
    if (address.isEmpty) return 'Indonesia';
    if (address.contains(',')) {
      return address.split(',').last.trim();
    }
    return address;
  }
}
