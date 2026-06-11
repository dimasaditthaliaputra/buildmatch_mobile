import '../../domain/entities/milestone_entity.dart';
import 'progress_model.dart';

class MilestoneModel extends MilestoneEntity {
  const MilestoneModel({
    required super.id,
    required super.title,
    required super.description,
    required super.status,
    required super.isConstruction,
    required super.paymentAmount,
    required super.paymentStatus,
    required super.evidencePhotos,
    super.progressList,
    required super.completionPercentage,
    super.reportNote = '',
    super.isDp = false,
    super.parentMilestoneId,
    super.revisionDescription,
    super.reportedBy,
    super.latitude,
    super.longitude,
    super.uploadAddress,
  });

  static String _normalizeStatus(String raw) {
    switch (raw.toLowerCase()) {
      case 'menunggu':
      case 'under_review':
      case 'in_progress':
      case 'in progress':
        return 'MENUNGGU';
      case 'selesai':
      case 'completed':
        return 'SELESAI';
      case 'pending':
      case 'belum mulai':
      case 'not started':
        return 'BELUM MULAI';
      default:
        return raw.toUpperCase();
    }
  }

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

  factory MilestoneModel.fromJson(Map<String, dynamic> json) {
    final isConstruction =
        (json['tipe_milestone_contractor'] as String? ?? '').toLowerCase() ==
            'pembangunan' ||
        (json['is_construction'] ?? json['isConstruction'] ?? false);

    List<ProgressModel>? parsedProgressList;
    bool hasProgressData =
        json.containsKey('milestone_progresses') ||
        json.containsKey('progressList');

    if (hasProgressData &&
        (json['milestone_progresses'] ?? json['progressList']) != null) {
      parsedProgressList =
          (((json['milestone_progresses'] ?? json['progressList']) as List)
              .map((e) => ProgressModel.fromJson(e))
              .toList()
            ..sort((a, b) => a.percentage.compareTo(b.percentage)));
    }

    double completionPct = _parseDouble(
        json['completion_percentage'] ?? json['completionPercentage']);

    if (completionPct > 1.0) {
      completionPct = completionPct / 100.0;
    }

    // Hanya hitung dinamis jika ini milestone pembangunan dan data progress ikut ditarik (tidak null/omitted dari query)
    if (isConstruction && hasProgressData) {
      if (parsedProgressList != null && parsedProgressList.isNotEmpty) {
        completionPct = parsedProgressList.last.percentage;
      } else {
        completionPct = 0.0; // Jika kosong, berarti benar-benar dihapus
      }
    }

    if (completionPct > 1.0) {
      completionPct = completionPct / 100.0;
    }

    final rawStatus = json['status'] ?? '';
    final paymentAmount = _parseInt(json['amount_due'] ??
        json['payment_amount'] ??
        json['paymentAmount']);
    final paymentStatus = json['payment_status'] ?? json['paymentStatus'] ?? '';

    String resolvedStatus;
    final normalizedRawStatus = _normalizeStatus(rawStatus);

    if (rawStatus.toString().toUpperCase() == 'REJECTED') {
      resolvedStatus = 'REJECTED';
    } else if (isConstruction) {
      // Logic for construction milestone (strictly depends on progress percentage)
      if (completionPct >= 1.0) {
        if (normalizedRawStatus == 'MENUNGGU') {
          resolvedStatus = 'MENUNGGU'; // Client hasn't approved yet
        } else if (paymentAmount > 0 && paymentStatus != 'LUNAS') {
          resolvedStatus =
              'MENUNGGU'; // Client approved, but payment is not LUNAS
        } else {
          resolvedStatus =
              'SELESAI'; // Client approved and payment is LUNAS (or no payment)
        }
      } else if (completionPct == 0.0) {
        if (rawStatus != 'in_progress' && rawStatus != 'under_review') {
          resolvedStatus = 'BELUM MULAI';
        } else {
          resolvedStatus = 'MENUNGGU';
        }
      } else {
        // completionPct is between 0.0 and 1.0
        resolvedStatus = 'MENUNGGU';
      }
    } else {
      // Logic for non-construction milestone (e.g., DP, licensing, handover)
      if (normalizedRawStatus == 'SELESAI') {
        if (paymentAmount > 0 && paymentStatus != 'LUNAS') {
          resolvedStatus = 'MENUNGGU'; // Approved but payment not fully settled
        } else {
          resolvedStatus = 'SELESAI';
        }
      } else {
        resolvedStatus = normalizedRawStatus;
      }
    }

    return MilestoneModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      status: resolvedStatus,
      isConstruction: isConstruction,
      paymentAmount: paymentAmount,
      paymentStatus: paymentStatus,
      evidencePhotos: List<String>.from(
        json['attachment_urls'] ??
            json['evidence_photos'] ??
            json['evidencePhotos'] ??
            [],
      ),
      progressList: parsedProgressList,
      completionPercentage: completionPct,
      reportNote: json['report_notes'] ?? json['reportNote'] ?? '',
      isDp: json['is_dp'] ?? false,
      parentMilestoneId: json['parent_milestone_id'] as String?,
      revisionDescription: json['revision_description'] as String?,
      reportedBy: json['reported_by'] as String?,
      latitude: _parseNullableDouble(json['latitude']),
      longitude: _parseNullableDouble(json['longitude']),
      uploadAddress: json['upload_address'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'status': status,
      'isConstruction': isConstruction,
      'paymentAmount': paymentAmount,
      'paymentStatus': paymentStatus,
      'evidencePhotos': evidencePhotos,
      'progressList': progressList
          ?.map((e) => (e as ProgressModel).toJson())
          .toList(),
      'completionPercentage': completionPercentage,
      'reportNote': reportNote,
      'is_dp': isDp,
      'parent_milestone_id': parentMilestoneId,
      'revision_description': revisionDescription,
      'reported_by': reportedBy,
      'latitude': latitude,
      'longitude': longitude,
      'upload_address': uploadAddress,
    };
  }
}
