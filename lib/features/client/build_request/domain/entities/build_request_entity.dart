class BuildRequestEntity {
  final String title;
  final double budgetMin;
  final double budgetMax;
  final List<String> referenceFileUrls;
  final String? location;
  final double? buildingAreaM2;
  final double? buildingHeight;
  final DateTime? startDate;
  final double? dealPrice;
  final String? description;

  BuildRequestEntity({
    required this.title,
    required this.budgetMin,
    required this.budgetMax,
    required this.referenceFileUrls,
    this.location,
    this.buildingAreaM2,
    this.buildingHeight,
    this.startDate,
    this.dealPrice,
    this.description,
  });

  BuildRequestEntity copyWith({
    String? title,
    double? budgetMin,
    double? budgetMax,
    List<String>? referenceFileUrls,
    String? location,
    double? buildingAreaM2,
    double? buildingHeight,
    DateTime? startDate,
    double? dealPrice,
    String? description,
  }) {
    return BuildRequestEntity(
      title: title ?? this.title,
      budgetMin: budgetMin ?? this.budgetMin,
      budgetMax: budgetMax ?? this.budgetMax,
      referenceFileUrls: referenceFileUrls ?? this.referenceFileUrls,
      location: location ?? this.location,
      buildingAreaM2: buildingAreaM2 ?? this.buildingAreaM2,
      buildingHeight: buildingHeight ?? this.buildingHeight,
      startDate: startDate ?? this.startDate,
      dealPrice: dealPrice ?? this.dealPrice,
      description: description ?? this.description,
    );
  }
}
