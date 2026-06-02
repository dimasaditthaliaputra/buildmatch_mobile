import '../models/milestone_model.dart';
import '../models/progress_model.dart';

abstract class MilestoneArchitectLocalDataSource {
  Future<List<MilestoneModel>> getMilestones({String? projectId});
}

class MilestoneArchitectLocalDataSourceImpl implements MilestoneArchitectLocalDataSource {
  @override
  Future<List<MilestoneModel>> getMilestones({String? projectId}) async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 800));

    if (projectId == '2') {
      return [];
    }

    final milestones = [
      const MilestoneModel(
        id: '1',
        title: 'Konsultasi',
        description: 'Konsultasi Via Chat untuk referensi client',
        status: 'SELESAI',
        isConstruction: false,
        paymentAmount: 210000000,
        paymentStatus: 'LUNAS',
        evidencePhotos: [],
        completionPercentage: 1.0,
      ),
      const MilestoneModel(
        id: '2',
        title: 'Desain & Konsep',
        description: 'Penyempurnaan denah & pemilihan material',
        status: 'SELESAI',
        isConstruction: false,
        paymentAmount: 0,
        paymentStatus: '',
        evidencePhotos: [
          'assets/images/gambar_denah_1.png',
          'assets/images/gambar_denah_2.png',
          'assets/images/gambar_denah_3.png'
        ],
        completionPercentage: 1.0,
      ),
      const MilestoneModel(
        id: '3',
        title: 'Revisi Desain & Konsep',
        description: 'Revisi Desain & Material bangunan\n\nDaftar Revisi:\n- Revisi 1: Revisi Desain denah 1',
        status: 'SELESAI',
        isConstruction: false,
        paymentAmount: 0,
        paymentStatus: '',
        evidencePhotos: [
          'Gambar_denah_1.pdf'
        ],
        completionPercentage: 1.0,
      ),
      const MilestoneModel(
        id: '4',
        title: 'Desain approval',
        description: 'Pelunasan desain',
        status: 'SELESAI',
        isConstruction: false,
        paymentAmount: 105000000,
        paymentStatus: 'LUNAS',
        evidencePhotos: [],
        completionPercentage: 1.0,
      ),
      const MilestoneModel(
        id: '5',
        title: 'Perizinan & Kontrak',
        description: 'Pengurusan IMB dan penandatanganan kontrak kerja',
        status: 'MENUNGGU', // Di-set menunggu untuk merepresentasikan fase aktif (75%)
        isConstruction: false,
        paymentAmount: 0,
        paymentStatus: '',
        evidencePhotos: [],
        completionPercentage: 0.75,
      ),
      const MilestoneModel(
        id: '6',
        title: 'Konstruksi & Serah Terima',
        description: 'Pembangunan fisik proyek dan serah terima kunci',
        status: 'BELUM MULAI',
        isConstruction: true,
        paymentAmount: 0,
        paymentStatus: '',
        evidencePhotos: [],
        completionPercentage: 0.0,
      ),
    ];

    // Jika ingin mempertahankan logika dummy khusus untuk projectId tertentu
    if (projectId == '5') {
      return milestones.map((m) {
        if (m.id == '5') {
          return MilestoneModel(
            id: m.id,
            title: m.title,
            description: m.description,
            status: 'SELESAI',
            isConstruction: m.isConstruction,
            paymentAmount: m.paymentAmount,
            paymentStatus: m.paymentStatus,
            evidencePhotos: m.evidencePhotos,
            completionPercentage: 1.0,
          );
        }
        return m;
      }).toList();
    }

    return milestones;
  }
}