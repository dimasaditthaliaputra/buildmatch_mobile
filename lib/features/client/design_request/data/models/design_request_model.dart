import '../../domain/entities/design_request_entity.dart';

class DesignRequestModel extends DesignRequestEntity {
  DesignRequestModel({
    required super.title,
    required super.description,
    required super.buildingAreaM2,
    super.buildingHeight,
    super.deadline,
    required super.location,
    required super.budgetMin,
    required super.budgetMax,
    required super.referenceFileUrls,
  });

  Map<String, dynamic> toJson(String clientId) {
    return {
      'client_id': clientId,
      'category': 'design_request',
      'title': title,
      'description': description,
      'building_area_m2': buildingAreaM2,
      'building_height': buildingHeight,
      'deadline': deadline?.toIso8601String().split('T').first,
      'location': location,
      'budget_min': budgetMin,
      'budget_max': budgetMax,
      'reference_file_urls': referenceFileUrls,
      'status': 'open_bidding',
    };
  }
}
