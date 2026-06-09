import 'package:equatable/equatable.dart';

class ProgressEntity extends Equatable {
  final String id;
  final String title;
  final String description;
  final double percentage;
  final List<String> evidencePhotos;
  final String paymentStatus; // e.g., 'LUNAS', 'MENUNGGU'
  final int paymentAmount;
  final String reportNote;
  final String? parentProgressId;
  final String? revisionDescription;
  final String? status;
  final String? reportedBy;
  final double? latitude;
  final double? longitude;
  final String? uploadAddress;

  const ProgressEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.percentage,
    required this.evidencePhotos,
    required this.paymentStatus,
    required this.paymentAmount,
    this.reportNote = '',
    this.parentProgressId,
    this.revisionDescription,
    this.status,
    this.reportedBy,
    this.latitude,
    this.longitude,
    this.uploadAddress,
  });

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    percentage,
    evidencePhotos,
    paymentStatus,
    paymentAmount,
    reportNote,
    parentProgressId,
    revisionDescription,
    status,
    reportedBy,
    latitude,
    longitude,
    uploadAddress,
  ];
}
