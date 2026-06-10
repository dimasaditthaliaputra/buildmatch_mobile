import '../../domain/entities/client_milestone_entity.dart';
import 'progress_model.dart';

class ClientMilestoneModel extends ClientMilestoneEntity {
  const ClientMilestoneModel({
    required super.id,
    required super.projectId,
    super.parentMilestoneId,
    required super.title,
    required super.description,
    required super.isDownPayment,
    required super.amountDue,
    required super.status,
    super.paymentStatus,
    super.reportNotes,
    required super.attachmentUrls,
    super.latitude,
    super.longitude,
    super.uploadAddress,
    required super.dueDate,
    required super.createdAt,
    required super.updatedAt,
    super.completionPercentage,
    super.isConstruction,
    super.progressList,
  });

  factory ClientMilestoneModel.fromJson(Map<String, dynamic> json) {
    final isCons =
        (json['tipe_milestone_contractor'] as String? ?? '').toLowerCase() ==
            'pembangunan' ||
        (json['is_construction'] ?? json['isConstruction'] ?? false);

    double completionPct =
        (json['completion_percentage'] as num?)?.toDouble() ?? 0.0;

    // Normalize if database stores values on a 0-100 scale (e.g., 100.0 instead of 1.0)
    if (completionPct > 1.0) {
      completionPct = completionPct / 100.0;
    }

    if (isCons) {
      List<ProgressModel>? progresses;
      if ((json['milestone_progresses'] ?? json['progressList']) != null) {
        progresses =
            (((json['milestone_progresses'] ?? json['progressList']) as List)
                .map((e) => ProgressModel.fromJson(e as Map<String, dynamic>))
                .toList()
              ..sort((a, b) => a.percentage.compareTo(b.percentage)));
      }
      if (progresses != null && progresses.isNotEmpty) {
        completionPct = progresses.last.percentage;
      } else {
        completionPct = 0.0;
      }
    }

    if (completionPct > 1.0) {
      completionPct = completionPct / 100.0;
    }

    return ClientMilestoneModel(
      id: json['id'] as String,
      projectId: json['project_id'] as String,
      parentMilestoneId: json['parent_milestone_id'] as String?,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      isDownPayment: json['is_dp'] as bool? ?? false,
      amountDue: (json['amount_due'] as num?)?.toDouble() ?? 0.0,
      status: () {
        String rawStatus = json['status'] as String? ?? 'pending';
        if (isCons) {
          if (completionPct < 1.0 &&
              (rawStatus.toLowerCase() == 'completed' ||
                  rawStatus.toLowerCase() == 'selesai')) {
            return 'in_progress';
          }
        }
        return rawStatus;
      }(),
      paymentStatus: json['payment_status'] as String? ?? '',
      reportNotes: json['report_notes'] as String?,
      attachmentUrls:
          (json['attachment_urls'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      uploadAddress: json['upload_address'] as String?,
      dueDate: json['due_date'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
      completionPercentage: completionPct,
      isConstruction: isCons,
      progressList: () {
        List<ProgressModel>? result;
        if ((json['milestone_progresses'] ?? json['progressList']) != null) {
          result =
              (((json['milestone_progresses'] ?? json['progressList']) as List)
                  .map((e) => ProgressModel.fromJson(e as Map<String, dynamic>))
                  .toList()
                ..sort((a, b) => a.percentage.compareTo(b.percentage)));
        }

        final isCons =
            (json['tipe_milestone_contractor'] as String? ?? '')
                    .toLowerCase() ==
                'pembangunan' ||
            (json['is_construction'] ?? json['isConstruction'] ?? false);
        double completionPct =
            (json['completion_percentage'] as num?)?.toDouble() ?? 0.0;
        if (completionPct > 1.0) {
          completionPct = completionPct / 100.0;
        }

        if (isCons &&
            (result == null || result.isEmpty) &&
            completionPct > 0.0) {
          result = [
            ProgressModel(
              id: json['id'] as String,
              title: 'Progres Keseluruhan',
              description: json['description'] as String? ?? '',
              percentage: completionPct,
              evidencePhotos:
                  (json['attachment_urls'] as List<dynamic>?)
                      ?.map((e) => e as String)
                      .toList() ??
                  [],
              paymentStatus: json['payment_status'] as String? ?? 'BELUM BAYAR',
              paymentAmount: (json['amount_due'] as num?)?.toInt() ?? 0,
              reportNote: json['report_notes'] as String? ?? '',
            ),
          ];
        }
        return result;
      }(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'project_id': projectId,
      'parent_milestone_id': parentMilestoneId,
      'title': title,
      'description': description,
      'is_dp': isDownPayment,
      'amount_due': amountDue,
      'status': status,
      'payment_status': paymentStatus,
      'report_notes': reportNotes,
      'attachment_urls': attachmentUrls,
      'latitude': latitude,
      'longitude': longitude,
      'upload_address': uploadAddress,
      'due_date': dueDate,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'completion_percentage': completionPercentage,
      'isConstruction': isConstruction,
      'progressList': progressList
          ?.map((e) => (e as ProgressModel).toJson())
          .toList(),
    };
  }
}
