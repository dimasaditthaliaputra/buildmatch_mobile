import '../../domain/entities/build_request_entity.dart';

class BuildRequestModel extends BuildRequestEntity {
  BuildRequestModel({
    required super.title,
    required super.budgetMin,
    required super.budgetMax,
    required super.referenceFileUrls,
    super.location,
    super.buildingAreaM2,
    super.buildingHeight,
    super.startDate,
    super.dealPrice,
    super.description,
  });

  Map<String, dynamic> toJson(String clientId) {
    return {
      'client_id': clientId,
      'category': 'build_request',
      'title': title,
      'budget_min': budgetMin,
      'budget_max': budgetMax,
      'reference_file_urls': referenceFileUrls,
      'location': location,
      'building_area_m2': buildingAreaM2,
      'building_height': buildingHeight,
      'start_date': startDate?.toIso8601String().split('T').first,
      'deal_price': dealPrice,
      'description': description,
      'status': 'open_bidding',
    };
  }
}
