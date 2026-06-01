class ClientProjectDetailEntity {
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
  final List<ClientProjectFile> files;
  final ClientProjectMitra mitra;
  final String status;

  const ClientProjectDetailEntity({
    required this.id,
    required this.title,
    required this.category,
    required this.city,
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
  });
}

class ClientProjectFile {
  final String name;
  final String type;
  final String size;

  const ClientProjectFile({
    required this.name,
    required this.type,
    required this.size,
  });
}

class ClientProjectMitra {
  final String name;
  final String role; // 'Arsitek' or 'Kontraktor'
  final bool isVerified;
  final String location;
  final String avatarUrl;

  const ClientProjectMitra({
    required this.name,
    required this.role,
    this.isVerified = false,
    required this.location,
    required this.avatarUrl,
  });
}
