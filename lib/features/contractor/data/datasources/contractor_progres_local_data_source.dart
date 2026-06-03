import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../models/contractor_progres_model.dart';

abstract class ContractorProgresLocalDataSource {
  Future<List<JenisPekerjaanModel>> getJenisPekerjaan();
  Future<void> simpanProgres(ContractorProgresModel progres);
}

class ProgresLocalDataSourceImpl implements ContractorProgresLocalDataSource {
  final SupabaseClient client;

  ProgresLocalDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  @override
  Future<List<JenisPekerjaanModel>> getJenisPekerjaan() async {
    await Future.delayed(const Duration(milliseconds: 300));

    final List<Map<String, dynamic>> templates = [
      {'id': '1', 'nama': 'Survei & Pondasi', 'persentase_otomatis': 0.25},
      {'id': '2', 'nama': 'Struktur Beton', 'persentase_otomatis': 0.45},
      {'id': '3', 'nama': 'Pemasangan Atap', 'persentase_otomatis': 0.60},
      {'id': '4', 'nama': 'Instalasi Listrik', 'persentase_otomatis': 0.70},
      {'id': '5', 'nama': 'Plesteran & Acian', 'persentase_otomatis': 0.80},
      {'id': '6', 'nama': 'Pemasangan Keramik', 'persentase_otomatis': 0.90},
      {'id': '7', 'nama': 'Finishing & Cat', 'persentase_otomatis': 1.0},
    ];

    return templates
        .map((e) => JenisPekerjaanModel.fromJson(e))
        .toList();
  }

  @override
  Future<void> simpanProgres(ContractorProgresModel progres) async {
    try {
      await client.from('milestone_progres').insert(progres.toJson());
    } catch (e) {
      throw ServerException(e.toString());
    }
  }
}