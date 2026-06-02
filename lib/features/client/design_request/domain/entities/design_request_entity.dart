class DesignRequestEntity {
  final String title;
  final String description;
  final double buildingAreaM2;
  final double? buildingHeight;
  final DateTime? deadline;
  final String location;
  final double budgetMin;
  final double budgetMax;
  final List<String> referenceFileUrls;

  DesignRequestEntity({
    required this.title,
    required this.description,
    required this.buildingAreaM2,
    this.buildingHeight,
    this.deadline,
    required this.location,
    required this.budgetMin,
    required this.budgetMax,
    required this.referenceFileUrls,
  });
}
