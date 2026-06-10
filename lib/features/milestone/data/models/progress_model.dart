import '../../domain/entities/progress_entity.dart';

class ProgressModel extends ProgressEntity {
  const ProgressModel({
    required super.id,
    required super.title,
    required super.description,
    required super.percentage,
    required super.evidencePhotos,
    required super.paymentStatus,
    required super.paymentAmount,
    super.reportNote = '',
    super.parentProgressId,
    super.revisionDescription,
    super.status,
    super.reportedBy,
    super.latitude,
    super.longitude,
    super.uploadAddress,
  });

  factory ProgressModel.fromJson(Map<String, dynamic> json) {
    double pct = (json['percentage'] ?? 0.0).toDouble();
    if (pct > 1.0) {
      pct = pct / 100.0;
    }
    return ProgressModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      percentage: pct,
      evidencePhotos: List<String>.from(
        json['evidence_photos'] ?? json['evidencePhotos'] ?? [],
      ),
      paymentStatus: json['payment_status'] ?? json['paymentStatus'] ?? '',
      paymentAmount: (json['payment_amount'] ?? json['paymentAmount'] ?? 0)
          .toInt(),
      reportNote: json['report_notes'] ?? json['reportNote'] ?? '',
      parentProgressId: json['parent_progress_id'] as String?,
      revisionDescription: json['revision_description'] as String?,
      status: json['status'] as String?,
      reportedBy: json['reported_by'] as String?,
      latitude: json['latitude'] != null ? (json['latitude'] as num).toDouble() : null,
      longitude: json['longitude'] != null ? (json['longitude'] as num).toDouble() : null,
      uploadAddress: json['address'] as String? ?? json['upload_address'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'percentage': percentage,
      'evidencePhotos': evidencePhotos,
      'paymentStatus': paymentStatus,
      'paymentAmount': paymentAmount,
      'reportNote': reportNote,
      'parent_progress_id': parentProgressId,
      'revision_description': revisionDescription,
      'status': status,
      'reported_by': reportedBy,
      'latitude': latitude,
      'longitude': longitude,
      'upload_address': uploadAddress,
    };
  }
}
