import '../../domain/entities/architect_project_offer_entity.dart';

class ArchitectProjectOfferModel extends ArchitectProjectOfferEntity {
  const ArchitectProjectOfferModel({
    required super.id,
    required super.projectId,
    required super.architectId,
    required super.budgetMin,
    required super.budgetMax,
    required super.pesan,
    required super.estimasiWaktu,
    super.status,
    required super.createdAt,
  });

  factory ArchitectProjectOfferModel.fromJson(Map<String, dynamic> json) {
    return ArchitectProjectOfferModel(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      architectId: json['professional_id'] as String? ?? json['architect_id'] as String? ?? '',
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
      'professional_id': architectId,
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

  ArchitectProjectOfferModel copyWith({
    String? id,
    String? projectId,
    String? architectId,
    int? budgetMin,
    int? budgetMax,
    String? pesan,
    DateTime? estimasiWaktu,
    PenawaranStatus? status,
    DateTime? createdAt,
  }) {
    return ArchitectProjectOfferModel(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      architectId: architectId ?? this.architectId,
      budgetMin: budgetMin ?? this.budgetMin,
      budgetMax: budgetMax ?? this.budgetMax,
      pesan: pesan ?? this.pesan,
      estimasiWaktu: estimasiWaktu ?? this.estimasiWaktu,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}