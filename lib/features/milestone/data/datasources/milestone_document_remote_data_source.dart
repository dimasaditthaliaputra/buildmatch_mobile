import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';

abstract class MilestoneDocumentRemoteDataSource {
  Future<List<Map<String, dynamic>>> getDocuments(String projectId);
}

class MilestoneDocumentRemoteDataSourceImpl implements MilestoneDocumentRemoteDataSource {
  final SupabaseClient supabaseClient;

  MilestoneDocumentRemoteDataSourceImpl({SupabaseClient? client})
      : supabaseClient = client ?? Supabase.instance.client;

  @override
  Future<List<Map<String, dynamic>>> getDocuments(String projectId) async {
    try {
      final response = await supabaseClient
          .from('projects')
          .select('reference_file_urls')
          .eq('id', projectId)
          .maybeSingle();

      if (response == null || response['reference_file_urls'] == null) {
        return [];
      }

      final urls = (response['reference_file_urls'] as List<dynamic>?) ?? [];
      
      return urls.map((url) {
        String urlStr = url.toString();
        String rawFilename = urlStr.split('/').last;
        String filename;
        try {
          filename = Uri.decodeComponent(rawFilename);
        } catch (_) {
          filename = rawFilename;
        }
        
        // Remove timestamp prefix if it exists (e.g. 1713432_file.pdf -> file.pdf)
        if (filename.contains('_')) {
          final possibleTimestamp = filename.split('_').first;
          if (int.tryParse(possibleTimestamp) != null) {
            filename = filename.replaceFirst('${possibleTimestamp}_', '');
          }
        }
        
        String ext = filename.split('.').last.toUpperCase();
        
        return {
          'title': filename,
          'subtitle': '$ext Document',
          'date': 'Tersedia',
          'icon': _getIconForCategory('DOKUMEN'),
          'category': 'DOKUMEN',
          'url': urlStr,
        };
      }).toList();
    } catch (e) {
      throw Exception('Gagal memuat dokumen: $e');
    }
  }

  IconData _getIconForCategory(String category) {
    switch (category.toUpperCase()) {
      case 'KONTRAK':
        return Icons.description_outlined;
      case 'INVOICE':
        return Icons.receipt_long_outlined;
      case 'DESAIN':
        return Icons.architecture_outlined;
      case 'LAPORAN':
        return Icons.assignment_outlined;
      case 'DOKUMEN HUKUM':
        return Icons.gavel_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }
}
