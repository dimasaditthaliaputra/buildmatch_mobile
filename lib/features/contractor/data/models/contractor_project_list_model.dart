import '../../domain/entities/contractor_project_list_entity.dart';

class ContractorProjectListModel extends ContractorProjectListEntity {
  const ContractorProjectListModel({
    required super.id,
    required super.name,
    required super.location,
    required super.startDate,
    required super.clientName,
    required super.clientId,
    required super.totalNilaiKontrak,
    required super.status,
  });

  factory ContractorProjectListModel.fromJson(Map<String, dynamic> json) {
    final String title = json['title'] ?? json['name'] ?? '';
    String clientName = '';
    if (json['client'] != null && json['client'] is Map) {
      clientName = json['client']['full_name'] ?? 'Klien';
    } else {
      clientName = json['client_name'] ?? 'Klien';
    }

    final String statusStr = json['status'] ?? '';
    final ProjectStatus projectStatus = (statusStr == 'in_progress' || statusStr == 'berjalan')
        ? ProjectStatus.berjalan
        : ProjectStatus.selesai;

    final DateTime parsedDate = json['start_date'] != null 
          ? DateTime.tryParse(json['start_date'].toString()) ?? DateTime.now() 
          : DateTime.now();

    return ContractorProjectListModel(
      id: json['id'] as String,
      name: title,
      location: json['location'] ?? 'Lokasi tidak diketahui',
      startDate: parsedDate,
      clientName: clientName,
      clientId: (json['client'] != null && json['client'] is Map) ? (json['client']['id']?.toString() ?? '') : '',
      totalNilaiKontrak: double.tryParse(json['total_nilai_kontrak']?.toString() ?? json['deal_price']?.toString() ?? '0') ?? 0.0,
      status: projectStatus,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': name,
      'location': location,
      'start_date': startDate.toIso8601String(),
      'client_name': clientName,
      'status': status == ProjectStatus.berjalan ? 'in_progress' : 'completed',
    };
  }
}