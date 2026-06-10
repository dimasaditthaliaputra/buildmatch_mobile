import '../../domain/entities/architect_project_detail_entity.dart';

abstract class ArchitectProjectDetailLocalDataSource {
  ArchitectProjectDetailEntity getArchitectProjectDetail(String id);
}

class ArchitectProjectDetailLocalDataSourceImpl implements ArchitectProjectDetailLocalDataSource {
  @override
  ArchitectProjectDetailEntity getArchitectProjectDetail(String id) {
    final Map<String, ArchitectProjectDetailEntity> details = {
      '1': const ArchitectProjectDetailEntity(
        id: '1',
        title: 'Modern Zen Villa – Pejaten Terrace',
        category: 'RESIDENSIAL',
        city: 'Jakarta Selatan',
        buildingArea: '120 m²',
        imageUrl: 'assets/images/project_villa.jpg',
        status: 'Offering',
        buildingHeight: '2 Lantai (8 m²)',
        startDate: 'Jan 2025',
        endDate: 'Des 2025',
        budgetMin: 'Rp 450jt',
        budgetMax: '500jt',
        description:
            'Mencari Arsitek untuk villa 3 kamar tidur dengan konsep industrial-tropical. Fokus pada sirkulasi udara alami, pencahayaan natural, dan material lokal Bali. Diutamakan yang berpengalaman dan memiliki portofolio',
        files: [
          ArchitectProjectFile(name: 'Blueprint', type: 'PDF', size: '2.4 MB', url: ''),
          ArchitectProjectFile(name: 'Exterior_side', type: 'PNG', size: '1.1 MB', url: ''),
        ],
        clientName: 'Marcus Chen',
        clientAvatarUrl: '',
        mitra: ArchitectProjectMitra(
          id: 'mitra1',
          name: 'Studio Arsitek Nusantara',
          role: 'Arsitek',
          isVerified: true,
          location: 'Jakarta',
          avatarUrl: '',
        ),
        progressPercent: 0.1,
        completedMilestones: 1,
        totalMilestones: 10,
        timelineStatus: 'On Track',
      ),
      '2': const ArchitectProjectDetailEntity(
        id: '2',
        title: 'Creative Hub Office Expansion',
        category: 'KOMERSIAL',
        city: 'BSD, Tangerang',
        buildingArea: '120 m²',
        imageUrl: 'assets/images/project_office.jpg',
        status: 'Offering',
        buildingHeight: '3 Lantai (12 m²)',
        startDate: 'Feb 2025',
        endDate: 'Nov 2025',
        budgetMin: 'Rp 600jt',
        budgetMax: '800jt',
        description:
            'Ekspansi kantor kreatif dengan konsep open space dan coworking area. Butuh kontraktor berpengalaman di proyek komersial skala menengah.',
        files: [
          ArchitectProjectFile(name: 'Blueprint_Office', type: 'PDF', size: '3.1 MB', url: ''),
          ArchitectProjectFile(name: 'Layout_3D', type: 'PNG', size: '2.4 MB', url: ''),
        ],
        clientName: 'Rina Dewi',
        clientAvatarUrl: '',
        mitra: ArchitectProjectMitra(
          id: 'mitra2',
          name: 'Bangun Karya Sentosa',
          role: 'Kontraktor',
          isVerified: true,
          location: 'Tangerang',
          avatarUrl: '',
        ),
        progressPercent: 0.4,
        completedMilestones: 4,
        totalMilestones: 10,
        timelineStatus: 'At Risk',
      ),
      '3': const ArchitectProjectDetailEntity(
        id: '3',
        title: 'Rumah Tinggal Minimalis',
        category: 'RESIDENSIAL',
        city: 'BSD, Tangerang',
        buildingArea: '120 m²',
        imageUrl: 'assets/images/project_creative.jpg',
        status: 'Ongoing',
        buildingHeight: '2 Lantai (9 m²)',
        startDate: 'Mar 2025',
        endDate: 'Oct 2025',
        budgetMin: 'Rp 350jt',
        budgetMax: '400jt',
        description:
            'Pembangunan rumah tinggal 2 lantai dengan konsep minimalis modern. Material premium dengan finishing berkualitas tinggi.',
        files: [
          ArchitectProjectFile(name: 'Denah_Rumah', type: 'PDF', size: '1.8 MB', url: ''),
        ],
        clientName: 'Budi Santoso',
        clientAvatarUrl: '',
        mitra: ArchitectProjectMitra(
          id: 'mitra3',
          name: 'ArchiDesign Studio',
          role: 'Arsitek',
          isVerified: false,
          location: 'BSD',
          avatarUrl: '',
        ),
        progressPercent: 0.75,
        completedMilestones: 6,
        totalMilestones: 8,
        timelineStatus: 'On Track',
      ),
    };

    return details[id] ??
        const ArchitectProjectDetailEntity(
          id: '0',
          title: 'Unknown Project',
          category: 'RESIDENSIAL',
          city: '',
          buildingArea: '',
          buildingHeight: '',
          startDate: '',
          endDate: '',
          budgetMin: '',
          budgetMax: '',
          description: '',
          imageUrl: '',
          status: 'Offering',
          mitra: ArchitectProjectMitra(
            id: '0',
            name: 'Unknown',
            role: 'Arsitek',
            location: '',
            avatarUrl: '',
          ),
        );
  }
}