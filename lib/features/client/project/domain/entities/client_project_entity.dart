class ClientProjectEntity {
  final String id;
  final String name;
  final String location;
  final String startDate;
  final String status;
  final String phase;
  final double progressPercent;
  final String? professionalName;
  final String professionalType;
  final String? endDate;
  final String? deadline;
  final String? createdAt;
  final String? dbStatus;

  const ClientProjectEntity({
    required this.id,
    required this.name,
    required this.location,
    required this.startDate,
    required this.status,
    required this.phase,
    required this.progressPercent,
    this.professionalName,
    required this.professionalType,
    this.endDate,
    this.deadline,
    this.createdAt,
    this.dbStatus,
  });

  bool get isWaiting => status == 'MENUNGGU';
  bool get isRunning => status == 'BERJALAN';
  bool get isReview => status == 'REVIEW';
  bool get isDone => status == 'SELESAI';
}
