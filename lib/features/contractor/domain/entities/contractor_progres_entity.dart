class ContractorProgressEntity {
  final String milestone_id;
  final String jenis_pekerjaan_id;
  final String jenis_pekerjaan_nama;
  final double persentase;
  final bool is_dari_sistem;
  final int paymentAmount;

  const ContractorProgressEntity({
    required this.milestone_id,
    required this.jenis_pekerjaan_id,
    required this.jenis_pekerjaan_nama,
    required this.persentase,
    required this.is_dari_sistem,
    this.paymentAmount = 0,
  });
}

class JenisPekerjaanEntity {
  final String id;
  final String nama;
  final double persentase_otomatis;

  const JenisPekerjaanEntity({
    required this.id,
    required this.nama,
    required this.persentase_otomatis,
  });
}