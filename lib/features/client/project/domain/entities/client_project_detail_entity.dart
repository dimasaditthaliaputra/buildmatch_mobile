class ClientProjectDetailEntity {
  final String id;
  final String title;
  final String category;
  final String city;
  final String location;
  final String buildingArea;
  final String buildingHeight;
  final String startDate;
  final String endDate;
  final String budgetMin;
  final String budgetMax;
  final String description;
  final String imageUrl;
  final List<ClientProjectFile> files;
  final ClientProjectMitra mitra;
  final String status;

  final String clientName;
  final String clientAvatarUrl;

  final double progressPercent;
  final int completedMilestones;
  final int totalMilestones;
  final String timelineStatus;

  final ClientProjectMitra? architect;
  final ClientProjectMitra? contractor;

  const ClientProjectDetailEntity({
    required this.id,
    required this.title,
    required this.category,
    required this.city,
    required this.location,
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
  });
}

class ClientProjectFile {
  final String name;
  final String type;
  final String size;
  final String url;

  const ClientProjectFile({
    required this.name,
    required this.type,
    required this.size,
    this.url = '',
  });
}

class ClientProjectMitra {
  final String id;
  final String name;
  final String role; // 'Arsitek' or 'Kontraktor'
  final bool isVerified;
  final String location;
  final String avatarUrl;

  const ClientProjectMitra({
    required this.id,
    required this.name,
    required this.role,
    this.isVerified = false,
    required this.location,
    required this.avatarUrl,
  });
}
