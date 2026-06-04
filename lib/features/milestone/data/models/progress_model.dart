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
  });

  factory ProgressModel.fromJson(Map<String, dynamic> json) {
    return ProgressModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      percentage: (json['percentage'] ?? 0.0).toDouble(),
      evidencePhotos: List<String>.from(
        json['evidence_photos'] ?? json['evidencePhotos'] ?? [],
      ),
      paymentStatus: json['payment_status'] ?? json['paymentStatus'] ?? '',
      paymentAmount: (json['payment_amount'] ?? json['paymentAmount'] ?? 0)
          .toInt(),
      reportNote: json['report_notes'] ?? json['reportNote'] ?? '',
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
    };
  }
}
