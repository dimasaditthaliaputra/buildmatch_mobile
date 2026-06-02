import '../../domain/entities/contractor_project_offer_entity.dart';

class ContractorProjectOfferModel extends ContractorProjectOfferEntity {
  const ContractorProjectOfferModel({
    required super.id,
    required super.projectId,
    required super.contractorId,
    required super.budgetMin,
    required super.budgetMax,
    required super.pesan,
    required super.estimasiWaktu,
    super.status,
    required super.createdAt,
  });

  factory ContractorProjectOfferModel.fromJson(Map<String, dynamic> json) {
    return ContractorProjectOfferModel(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      contractorId: json['professional_id'] as String? ?? json['contractor_id'] as String? ?? '',
      budgetMin: (json['budget_min'] as num?)?.toInt() ?? 0,
      budgetMax: (json['budget_max'] as num?)?.toInt() ?? 0,
      pesan: json['cover_letter'] as String? ?? json['pesan'] as String? ?? '',
      estimasiWaktu: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
      status: _statusFromString(json['status'] as String? ?? 'pending'),
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'project_id': projectId,
      'professional_id': contractorId,
      'budget_min': budgetMin,
      'budget_max': budgetMax,
      'cover_letter': pesan,
      'status': status.name,
    };
  }

  static PenawaranStatus _statusFromString(String status) {
    switch (status) {
      case 'diterima':
        return PenawaranStatus.diterima;
      case 'ditolak':
        return PenawaranStatus.ditolak;
      case 'menunggu':
      default:
        return PenawaranStatus.menunggu;
    }
  }

  ContractorProjectOfferModel copyWith({
    String? id,
    String? projectId,
    String? contractorId,
    int? budgetMin,
    int? budgetMax,
    String? pesan,
    DateTime? estimasiWaktu,
    PenawaranStatus? status,
    DateTime? createdAt,
  }) {
    return ContractorProjectOfferModel(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      contractorId: contractorId ?? this.contractorId,
      budgetMin: budgetMin ?? this.budgetMin,
      budgetMax: budgetMax ?? this.budgetMax,
      pesan: pesan ?? this.pesan,
      estimasiWaktu: estimasiWaktu ?? this.estimasiWaktu,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}