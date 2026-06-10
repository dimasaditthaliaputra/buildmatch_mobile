enum ProjectRequestStatus { offering, ongoing, completed }

class ContractorProjectRequestEntity {
  final String id;
  final String title;
  final String category; 
  final String location;
  final String city;
  final String budgetMin;
  final String budgetMax;
  final String buildingAreaM2;
  final String thumbnailUrl;
  final bool isNew;
  final ProjectRequestStatus status;
  final double? latitude;
  final double? longitude;

  const ContractorProjectRequestEntity({
    required this.id,
    required this.title,
    required this.category,
    required this.location,
    required this.city,
    required this.budgetMin,
    required this.budgetMax,
    required this.buildingAreaM2,
    required this.thumbnailUrl,
    this.isNew = false,
    this.status = ProjectRequestStatus.offering,
    this.latitude,
    this.longitude,
  });
}