import '../models/client_milestone_model.dart';

abstract class ClientMilestoneRemoteDataSource {
  Future<List<ClientMilestoneModel>> getMilestonesByProject({
    required String projectId,
  });
}

class ClientMilestoneRemoteDataSourceImpl
    implements ClientMilestoneRemoteDataSource {
  @override
  Future<List<ClientMilestoneModel>> getMilestonesByProject({
    required String projectId,
  }) async {
    // TODO: Replace with actual Supabase call:
    // final response = await supabase
    //     .from('milestones')
    //     .select()
    //     .eq('project_id', projectId)
    //     .order('created_at', ascending: true);
    // return (response as List)
    //     .map((e) => ClientMilestoneModel.fromJson(e))
    //     .toList();

    await Future.delayed(const Duration(milliseconds: 900));

    if (projectId == 'empty') return [];

    return [
      ClientMilestoneModel(
        id: 'm1',
        projectId: projectId,
        title: 'Survei Lokasi & Pondasi',
        description: 'Konfirmasi batas lokasi & survei tanah',
        isDownPayment: true,
        amountDue: 210000000,
        status: 'completed',
        attachmentUrls: [],
        dueDate: '2025-06-15',
        createdAt: DateTime(2025, 5, 1),
        updatedAt: DateTime(2025, 6, 15),
      ),
      ClientMilestoneModel(
        id: 'm2',
        projectId: projectId,
        title: 'Desain & Konsep',
        description: 'Penyempurnaan denah & pemilihan material',
        isDownPayment: false,
        amountDue: 310000000,
        status: 'completed',
        attachmentUrls: [
          'https://picsum.photos/300/200?random=1',
          'https://picsum.photos/300/200?random=2',
        ],
        dueDate: '2025-07-20',
        createdAt: DateTime(2025, 6, 16),
        updatedAt: DateTime(2025, 7, 20),
      ),
      ClientMilestoneModel(
        id: 'm3',
        projectId: projectId,
        title: 'Konstruksi Struktur Utama',
        description: 'Pembangunan struktur utama & pengawasan lapangan',
        isDownPayment: false,
        amountDue: 450000000,
        status: 'in_progress',
        reportNotes: 'Progres mencapai 40%. Struktur kolom lantai 2 sedang dikerjakan.',
        attachmentUrls: [],
        dueDate: '2025-10-31',
        createdAt: DateTime(2025, 7, 21),
        updatedAt: DateTime(2025, 9, 10),
      ),
      ClientMilestoneModel(
        id: 'm4',
        projectId: projectId,
        title: 'Finishing Interior & Eksterior',
        description: 'Pengecatan, pemasangan keramik, dan finishing',
        isDownPayment: false,
        amountDue: 200000000,
        status: 'pending',
        attachmentUrls: [],
        dueDate: '2025-12-15',
        createdAt: DateTime(2025, 7, 21),
        updatedAt: DateTime(2025, 7, 21),
      ),
      ClientMilestoneModel(
        id: 'm5',
        projectId: projectId,
        title: 'Serah Terima Proyek',
        description: 'Inspeksi akhir & penyerahan kunci kepada klien',
        isDownPayment: false,
        amountDue: 80000000,
        status: 'pending',
        attachmentUrls: [],
        dueDate: '2026-01-15',
        createdAt: DateTime(2025, 7, 21),
        updatedAt: DateTime(2025, 7, 21),
      ),
    ];
  }
}
