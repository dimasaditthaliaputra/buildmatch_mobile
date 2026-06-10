import 'package:equatable/equatable.dart';
import 'progress_entity.dart';

class MilestoneEntity extends Equatable {
  final String id;
  final String title;
  final String description;
  final String status; // 'SELESAI', 'MENUNGGU', 'BELUM MULAI'
  final bool isConstruction; // True if it contains progress list
  final int paymentAmount;
  final String paymentStatus; // 'LUNAS', 'MENUNGGU', ''
  final List<String> evidencePhotos;
  final List<ProgressEntity>? progressList;
  final double completionPercentage;
  final String reportNote;
  final bool isDp;
  final String? parentMilestoneId;
  final String? revisionDescription;
  final String? reportedBy;
  final double? latitude;
  final double? longitude;
  final String? uploadAddress;
  final bool isDownPayment;

  const MilestoneEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.isConstruction,
    required this.paymentAmount,
    required this.paymentStatus,
    required this.evidencePhotos,
    this.progressList,
    required this.completionPercentage,
    this.reportNote = '',
    this.isDp = false,
    this.parentMilestoneId,
    this.revisionDescription,
    this.reportedBy,
    this.latitude,
    this.longitude,
    this.uploadAddress,
    this.isDownPayment = false,
  });

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        status,
        isConstruction,
        paymentAmount,
        paymentStatus,
        evidencePhotos,
        progressList,
        completionPercentage,
        reportNote,
        isDp,
        parentMilestoneId,
        revisionDescription,
        reportedBy,
        latitude,
        longitude,
        uploadAddress,
        isDownPayment,
      ];
}
