enum ProjectRequestStatus { offering, ongoing, completed }

class ArchitectProjectRequestEntity {
  final String id;
  final String title;
  final String category; 
  final String location;
  final String city;
  final String budgetMin;
  final String budgetMax;
  final String buildingAreaM2;
  final String imageUrl;
  final bool isNew;
  final ProjectRequestStatus status;

  const ArchitectProjectRequestEntity({
    required this.id,
    required this.title,
    required this.category,
    required this.location,
    required this.city,
    required this.budgetMin,
    required this.budgetMax,
    required this.buildingAreaM2,
    required this.imageUrl,
    this.isNew = false,
    this.status = ProjectRequestStatus.offering,
  });
}