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

  static double _parseDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? 0.0;
    return 0.0;
  }

  static double? _parseNullableDouble(dynamic val) {
    if (val == null) return null;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val);
    return null;
  }

  static int _parseInt(dynamic val) {
    if (val == null) return 0;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val) ?? double.tryParse(val)?.toInt() ?? 0;
    return 0;
  }

  factory ProgressModel.fromJson(Map<String, dynamic> json) {
    double pct = _parseDouble(json['percentage']);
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
      paymentAmount: _parseInt(json['payment_amount'] ?? json['paymentAmount']),
      reportNote: json['report_notes'] ?? json['reportNote'] ?? '',
      parentProgressId: json['parent_progress_id'] as String?,
      revisionDescription: json['revision_description'] as String?,
      status: json['status'] as String?,
      reportedBy: json['reported_by'] as String?,
      latitude: _parseNullableDouble(json['latitude']),
      longitude: _parseNullableDouble(json['longitude']),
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
