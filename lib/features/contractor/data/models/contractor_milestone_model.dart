import '../../domain/entities/contractor_milestone_entity.dart';

class ContractorMilestoneModel extends ContractorMilestoneEntity {
  const ContractorMilestoneModel({
    required super.id,
    required super.title,
    required super.persentase,
    required super.amount_due,
    super.due_date,
    required super.tipe_milestone_contractor,
    super.isFromSystem,
  });

  factory ContractorMilestoneModel.fromJson(Map<String, dynamic> json) {
    return ContractorMilestoneModel(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      persentase: (json['persentase'] as num? ?? 0.0).toDouble(),
      amount_due: (json['amount_due'] as num? ?? 0.0).toDouble(),
      due_date: json['due_date'] != null
          ? DateTime.parse(json['due_date'] as String)
          : null,
      tipe_milestone_contractor: _tipeFromString(json['tipe_milestone_contractor'] as String? ?? 'non_pembangunan'),
      isFromSystem: json['is_from_system'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'persentase': persentase,
      'amount_due': amount_due,
      'due_date': due_date?.toIso8601String(),
      'tipe_milestone_contractor': tipe_milestone_contractor == MilestoneTipe.pembangunan ? 'pembangunan' : 'non_pembangunan',
      'is_from_system': isFromSystem,
    };
  }

  static MilestoneTipe _tipeFromString(String tipe) {
    switch (tipe) {
      case 'pembangunan':
        return MilestoneTipe.pembangunan;
      case 'non_pembangunan':
      default:
        return MilestoneTipe.nonPembangunan;
    }
  }

  factory ContractorMilestoneModel.fromEntity(ContractorMilestoneEntity entity) {
    return ContractorMilestoneModel(
      id: entity.id,
      title: entity.title,
      persentase: entity.persentase,
      amount_due: entity.amount_due,
      due_date: entity.due_date,
      tipe_milestone_contractor: entity.tipe_milestone_contractor,
      isFromSystem: entity.isFromSystem,
    );
  }
}
