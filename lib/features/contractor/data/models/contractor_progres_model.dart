import '../../domain/entities/contractor_progres_entity.dart';

class JenisPekerjaanModel extends JenisPekerjaanEntity {
  const JenisPekerjaanModel({
    required super.id,
    required super.nama,
    required super.persentase_otomatis,
  });

  static double _parseDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? 0.0;
    return 0.0;
  }

  factory JenisPekerjaanModel.fromJson(Map<String, dynamic> json) {
    return JenisPekerjaanModel(
      id: json['id'] as String,
      nama: json['nama'] as String,
      persentase_otomatis: _parseDouble(json['persentase_otomatis']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
        'persentase_otomatis': persentase_otomatis,
      };
}

class ContractorProgresModel extends ContractorProgressEntity {
  const ContractorProgresModel({
    required super.milestone_id,
    required super.jenis_pekerjaan_id,
    required super.jenis_pekerjaan_nama,
    required super.persentase,
    required super.is_dari_sistem,
    super.paymentAmount = 0,
  });

  static double _parseDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? 0.0;
    return 0.0;
  }

  factory ContractorProgresModel.fromJson(Map<String, dynamic> json) {
    double pct = _parseDouble(json['persentase'] ?? json['percentage']);
    if (pct > 1.0) {
      pct = pct / 100.0;
    }
    return ContractorProgresModel(
      milestone_id: json['milestone_id'] as String? ?? '',
      jenis_pekerjaan_id: json['jenis_pekerjaan_id'] as String? ?? '',
      jenis_pekerjaan_nama: json['jenis_pekerjaan_nama'] as String? ?? json['title'] as String? ?? '',
      persentase: pct,
      is_dari_sistem: json['is_dari_sistem'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'milestone_id': milestone_id,
        'title': jenis_pekerjaan_nama,
        'description': 'Progres pekerjaan $jenis_pekerjaan_nama',
        'percentage': persentase,
        'evidence_photos': const [],
        'payment_status': 'MENUNGGU',
        'payment_amount': paymentAmount,
      };
}