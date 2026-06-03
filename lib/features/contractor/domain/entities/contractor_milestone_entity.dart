enum MilestoneTipe { pembangunan, nonPembangunan }

enum MilestoneInputMode { dariSistem, manual }

class ContractorMilestoneEntity {
  final String id;
  final String title;
  final double persentase; // 0.0 – 1.0
  final double amount_due;
  final DateTime? due_date;
  final MilestoneTipe tipe_milestone_contractor;
  final bool isFromSystem;

  const ContractorMilestoneEntity({
    required this.id,
    required this.title,
    required this.persentase,
    required this.amount_due,
    this.due_date,
    required this.tipe_milestone_contractor,
    this.isFromSystem = false,
  });

  ContractorMilestoneEntity copyWith({
    String? id,
    String? title,
    double? persentase,
    double? amount_due,
    DateTime? due_date,
    MilestoneTipe? tipe_milestone_contractor,
    bool? isFromSystem,
  }) {
    return ContractorMilestoneEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      persentase: persentase ?? this.persentase,
      amount_due: amount_due ?? this.amount_due,
      due_date: due_date ?? this.due_date,
      tipe_milestone_contractor: tipe_milestone_contractor ?? this.tipe_milestone_contractor,
      isFromSystem: isFromSystem ?? this.isFromSystem,
    );
  }
}
