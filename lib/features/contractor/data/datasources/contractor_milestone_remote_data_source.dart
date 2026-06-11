import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/contractor_milestone_entity.dart';

abstract class ContractorMilestoneRemoteDataSource {
  Future<void> publikasiMilestone({
    required String projectId,
    required double totalNilaiKontrak,
    required List<ContractorMilestoneEntity> milestones,
  });

  Future<List<ContractorMilestoneEntity>> getSystemMilestones(double totalNilaiKontrak);
}

class ContractorMilestoneRemoteDataSourceImpl
    implements ContractorMilestoneRemoteDataSource {
  final SupabaseClient client;

  ContractorMilestoneRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<List<ContractorMilestoneEntity>> getSystemMilestones(
      double totalNilaiKontrak) async {
    // Simulasikan latency jaringan
    await Future.delayed(const Duration(milliseconds: 300));
    const uuid = Uuid();

    final List<Map<String, dynamic>> templates = [
      {
        'title': 'Uang Muka (DP)',
        'persentase': 0.20,
        'tipe_milestone_contractor': MilestoneTipe.nonPembangunan,
      },
      {
        'title': 'Perencanaan & Perizinan',
        'persentase': 0.15,
        'tipe_milestone_contractor': MilestoneTipe.nonPembangunan,
      },
      {
        'title': 'Tahap Konstruksi Utama',
        'persentase': 0.40,
        'tipe_milestone_contractor': MilestoneTipe.pembangunan,
      },
      {
        'title': 'Serah Terima & Penyelesaian',
        'persentase': 0.25,
        'tipe_milestone_contractor': MilestoneTipe.nonPembangunan,
      },
    ];

    return templates.map((t) {
      final persentase = t['persentase'] as double;
      return ContractorMilestoneEntity(
        id: uuid.v4(),
        title: t['title'] as String,
        persentase: persentase,
        amount_due: totalNilaiKontrak * persentase,
        tipe_milestone_contractor: t['tipe_milestone_contractor'] as MilestoneTipe,
        isFromSystem: true,
      );
    }).toList();
  }

  @override
  Future<void> publikasiMilestone({
    required String projectId,
    required double totalNilaiKontrak,
    required List<ContractorMilestoneEntity> milestones,
  }) async {
    try {
      await client
          .from('projects')
          .update({'deal_price': totalNilaiKontrak})
          .eq('id', projectId);

      final List<Map<String, dynamic>> milestoneJsonList = milestones.asMap().entries.map((entry) {
        final i = entry.key;
        final m = entry.value;
        final isFirst = i == 0;
        final isDp = isFirst ||
            m.title.toLowerCase().contains('dp') ||
            m.title.toLowerCase().contains('down payment') ||
            m.title.toLowerCase().contains('uang muka');

        return {
          'id': m.id,
          'project_id': projectId,
          'title': m.title,
          'description': m.title,
          'is_dp': isDp,
          'amount_due': m.amount_due,
          'tipe_milestone_contractor': m.tipe_milestone_contractor == MilestoneTipe.pembangunan ? 'pembangunan' : 'non-pembangunan',
          'status': isFirst ? 'under_review' : 'pending', 
          'due_date': m.due_date?.toIso8601String(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        };
      }).toList();

      await client.from('milestones').insert(milestoneJsonList);
    } catch (e) {
      throw const ServerException('Gagal memublikasikan milestone. Silakan coba lagi.');
    }
  }
}
