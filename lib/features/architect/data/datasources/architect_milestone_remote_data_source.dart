import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/architect_milestone_model.dart';
import '../../domain/entities/architect_milestone_entity.dart';

abstract class ArchitectMilestoneRemoteDataSource {
  Future<void> publishMilestones({
    required String projectId,
    required List<ArchitectMilestoneEntity> milestones,
  });

  Future<List<ArchitectMilestoneEntity>> getSystemMilestones(double totalNilaiKontrak);
}

class ArchitectMilestoneRemoteDataSourceImpl implements ArchitectMilestoneRemoteDataSource {
  final SupabaseClient supabaseClient;
  final _uuid = const Uuid();

  ArchitectMilestoneRemoteDataSourceImpl({SupabaseClient? client})
      : supabaseClient = client ?? Supabase.instance.client;

  @override
  Future<List<ArchitectMilestoneEntity>> getSystemMilestones(
      double totalNilaiKontrak) async {
    // Simulasikan latency jaringan
    await Future.delayed(const Duration(milliseconds: 300));

    final List<Map<String, dynamic>> templates = [
      {
        'nama': 'Down Payment (DP)',
        'persentase': 0.50,
        'tipe': MilestoneTipe.nonPembangunan,
      },
      {
        'nama': 'Design & Permitting',
        'persentase': 0.20,
        'tipe': MilestoneTipe.nonPembangunan,
      },
      {
        'nama': 'Desain Akhir & Serah Terima',
        'persentase': 0.30,
        'tipe': MilestoneTipe.nonPembangunan,
      },
    ];

    return templates.map((t) {
      final persentase = t['persentase'] as double;
      return ArchitectMilestoneModel(
        id: _uuid.v4(),
        nama: t['nama'] as String,
        persentase: persentase,
        jumlahUang: totalNilaiKontrak * persentase,
        tipe: t['tipe'] as MilestoneTipe,
        isFromSystem: true,
      );
    }).toList();
  }

  @override
  Future<void> publishMilestones({
    required String projectId,
    required List<ArchitectMilestoneEntity> milestones,
  }) async {
    try {
      final List<Map<String, dynamic>> milestoneJsonList = milestones.asMap().entries.map((entry) {
        final i = entry.key;
        final m = entry.value;
        final isFirst = i == 0;
        final isDp = isFirst ||
            m.nama.toLowerCase().contains('dp') ||
            m.nama.toLowerCase().contains('down payment') ||
            m.nama.toLowerCase().contains('uang muka');

        return {
          'id': m.id,
          'project_id': projectId,
          'title': m.nama,
          'description': m.nama,
          'is_dp': isDp,
          'amount_due': m.jumlahUang,
          'status': isFirst ? 'under_review' : 'pending',
          'due_date': m.deadline?.toIso8601String(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        };
      }).toList();

      await supabaseClient.from('milestones').insert(milestoneJsonList);
    } catch (e) {
      throw Exception('Gagal menyimpan milestone ke Supabase: $e');
    }
  }
}
