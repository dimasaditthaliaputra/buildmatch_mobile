class ArchitectProjectDetailEntity {
  final String id;
  final String title;
  final String category;
  final String city;
  final String buildingArea;
  final String buildingHeight;
  final String startDate;
  final String endDate;
  final String budgetMin;
  final String budgetMax;
  final String description;
  final String imageUrl;
  final List<ArchitectProjectFile> files;
  final ArchitectProjectMitra mitra;
  final String status;

  final String clientName;
  final String clientAvatarUrl;

  final double progressPercent;
  final int completedMilestones;
  final int totalMilestones;
  final String timelineStatus;
  final bool hasSubmittedBid;

  final ArchitectProjectMitra? architect;
  final ArchitectProjectMitra? contractor;

  final String location;
  final double? latitude;
  final double? longitude;

  final int bidCount;
  final String avgBid;
  final String avgWorkDays;

  final String clientId;
  final double totalNilaiKontrak;

  const ArchitectProjectDetailEntity({
    required this.id,
    required this.title,
    required this.category,
    required this.city,
    this.location = '',
    this.latitude,
    this.longitude,
    required this.buildingArea,
    required this.buildingHeight,
    required this.startDate,
    required this.endDate,
    required this.budgetMin,
    required this.budgetMax,
    required this.description,
    required this.imageUrl,
    this.files = const [],
    required this.mitra,
    required this.status,
    this.clientName = 'Klien',
    this.clientAvatarUrl = '',
    this.architect,
    this.contractor,
    this.progressPercent = 0.0,
    this.completedMilestones = 0,
    this.totalMilestones = 0,
    this.timelineStatus = 'On Track',
    this.hasSubmittedBid = false,
    this.bidCount = 0,
    this.avgBid = '-',
    this.avgWorkDays = '-',
    this.clientId = '',
    this.totalNilaiKontrak = 0.0,
  });
}

class ArchitectProjectFile {
  final String name;
  final String type;
  final String size;
  final String url;

  const ArchitectProjectFile({
    required this.name,
    required this.type,
    required this.size,
    this.url = '',
  });
}

class ArchitectProjectMitra {
  final String id;
  final String name;
  final String role; // 'Arsitek' or 'Kontraktor'
  final bool isVerified;
  final String location;
  final String avatarUrl;

  const ArchitectProjectMitra({
    required this.id,
    required this.name,
    required this.role,
    this.isVerified = false,
    required this.location,
    required this.avatarUrl,
  });
}
