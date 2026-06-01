import 'package:flutter_bloc/flutter_bloc.dart';
import 'client_project_detail_event.dart';
import 'client_project_detail_state.dart';
import '../../domain/entities/client_project_detail_entity.dart';

class ClientProjectDetailBloc extends Bloc<ClientProjectDetailEvent, ClientProjectDetailState> {
  ClientProjectDetailBloc() : super(const ClientProjectDetailState()) {
    on<LoadClientProjectDetail>((event, emit) async {
      emit(state.copyWith(isLoading: true));
      await Future.delayed(const Duration(milliseconds: 1000));
      
      try {
        // Return dummy mockup data
        final mockDetail = ClientProjectDetailEntity(
          id: event.projectId,
          title: 'Renovasi Villa Tropis',
          category: 'Residensial',
          city: 'Kab. Badung',
          buildingArea: '240 m²',
          buildingHeight: '2 Lantai (± 9 meter)',
          startDate: '10 Mei 2026',
          endDate: '20 Des 2026',
          budgetMin: 'Rp 650 Juta',
          budgetMax: 'Rp 800 Juta',
          description: 'Renovasi villa berkonsep tropis modern. Perlu pembaruan pada area kolam renang, perombakan struktur atap untuk pencahayaan alami, dan pengerjaan ulang ruang keluarga agar lebih terbuka dan menyatu dengan taman.',
          imageUrl: 'assets/images/project/villa_mock.jpg', // mock image fallback
          status: 'BERJALAN',
          files: const [
            ClientProjectFile(name: 'Blueprint_Lantai_1_dan_2.pdf', type: 'PDF', size: '4.2 MB'),
            ClientProjectFile(name: '3D_Render_Fasad_Baru.pdf', type: 'PDF', size: '12.5 MB'),
            ClientProjectFile(name: 'RAB_Awal_Villa.xlsx', type: 'XLSX', size: '1.1 MB'),
          ],
          mitra: const ClientProjectMitra(
            name: 'UrbanCore Construction',
            role: 'Kontraktor',
            isVerified: true,
            location: 'Denpasar',
            avatarUrl: 'https://images.unsplash.com/photo-1560250097-0b93528c311a?q=80&w=400',
          ),
        );

        emit(state.copyWith(isLoading: false, project: mockDetail));
      } catch (e) {
        emit(state.copyWith(isLoading: false, error: e.toString()));
      }
    });
  }
}
