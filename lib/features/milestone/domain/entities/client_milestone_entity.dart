import 'package:equatable/equatable.dart';

/// Status milestone sesuai enum di database:
/// pending, in_progress, under_review, completed, rejected
class ClientMilestoneEntity extends Equatable {
  final String id;
  final String projectId;
  final String? parentMilestoneId;
  final String title;
  final String description;
  final bool isDownPayment;
  final double amountDue;
  final String status;
  final String? reportNotes;
  final List<String> attachmentUrls;
  final double? latitude;
  final double? longitude;
  final String? uploadAddress;
  final String dueDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ClientMilestoneEntity({
    required this.id,
    required this.projectId,
    this.parentMilestoneId,
    required this.title,
    required this.description,
    required this.isDownPayment,
    required this.amountDue,
    required this.status,
    this.reportNotes,
    required this.attachmentUrls,
    this.latitude,
    this.longitude,
    this.uploadAddress,
    required this.dueDate,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isCompleted => status == 'completed';
  bool get isInProgress => status == 'in_progress';
  bool get isPending => status == 'pending';
  bool get isUnderReview => status == 'under_review';
  bool get isRejected => status == 'rejected';

  @override
  List<Object?> get props => [
        id,
        projectId,
        parentMilestoneId,
        title,
        description,
        isDownPayment,
        amountDue,
        status,
        reportNotes,
        attachmentUrls,
        latitude,
        longitude,
        uploadAddress,
        dueDate,
        createdAt,
        updatedAt,
      ];
}
