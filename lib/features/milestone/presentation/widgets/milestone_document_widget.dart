import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/utils/file_helper.dart' as file_helper;
import '../../../../core/utils/attachment_cache_manager.dart';
import '../../../../core/utils/snackbar_utils.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/icon_widget.dart';
import '../../../../core/widgets/global_card.dart';
import '../../../../core/widgets/section_header.dart';

import '../../data/datasources/milestone_document_remote_data_source.dart';

class MilestoneDocumentWidget extends StatefulWidget {
  final String projectId;
  const MilestoneDocumentWidget({super.key, required this.projectId});

  @override
  State<MilestoneDocumentWidget> createState() => _MilestoneDocumentWidgetState();
}

class _MilestoneDocumentWidgetState extends State<MilestoneDocumentWidget> {
  final MilestoneDocumentRemoteDataSource _dataSource = MilestoneDocumentRemoteDataSourceImpl();
  List<Map<String, dynamic>> _documents = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    try {
      final docs = await _dataSource.getDocuments(widget.projectId);
      if (mounted) {
        setState(() {
          _documents = docs.take(2).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Dokumen',
          actionText: 'Lihat Semua',
          actionTextColor: AppColors.primary,
          actionTextStyle: AppTextStyles.bodyMedium,
          onActionTap: () {
            context.push('/milestone-document', extra: widget.projectId);
          },
        ),
        const SizedBox(height: 16),
        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            ),
          )
        else if (_documents.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: Text(
                'Tidak ada dokumen',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _documents.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = _documents[index];
              return _buildDocumentItem(
                doc['title'] as String,
                doc['subtitle'] as String,
                doc['icon'] as IconData,
                doc['url'] as String?,
              );
            },
          ),
      ],
    );
  }

  Widget _buildDocumentItem(String title, String subtitle, IconData icon, String? url) {
    return GlobalCard(
      width: null,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      backgroundColor: AppColors.surface,
      borderRadius: 16.0,
      borderColor: AppColors.primaryLightGrey,
      borderWidth: 1,
      boxShadow: const [],
      child: Row(
        children: [
          IconWidget(
            icon: icon,
            backgroundColor: AppColors.primaryLightGrey.withValues(alpha: 0.5),
            iconColor: AppColors.primaryBlue,
            size: 36,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                ),
                Text(
                  subtitle,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: const Icon(LucideIcons.download, color: AppColors.textPrimary, size: 24),
            onPressed: () {
              _downloadFile(
                context,
                url ?? '',
                title,
                subtitle,
              );
            },
          ),
        ],
      ),
    );
  }

  String? _getStoragePath(String url) {
    final keyword = 'storage_public/';
    final index = url.indexOf(keyword);
    if (index != -1) {
      return url.substring(index + keyword.length);
    }
    return null;
  }

  Future<Uint8List> _downloadBytes(String url, String type) async {
    final cached = await AttachmentCacheManager.getCachedFile(url, type);
    if (cached != null) {
      return await cached.readAsBytes();
    }

    Uint8List bytes;
    final path = _getStoragePath(url);
    if (path != null) {
      try {
        final fetched = await Supabase.instance.client.storage
            .from('storage_public')
            .download(path);
        bytes = fetched;
      } catch (_) {
        final response = await http.get(Uri.parse(url));
        if (response.statusCode != 200) {
          throw Exception('Gagal mengunduh data berkas');
        }
        bytes = response.bodyBytes;
      }
    } else {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Gagal mengunduh data berkas');
      }
      bytes = response.bodyBytes;
    }

    AttachmentCacheManager.saveToCache(url, type, bytes).catchError((e) {
      debugPrint('Background caching failed: $e');
      return File('');
    });

    return bytes;
  }

  void _showLoadingDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            const CircularProgressIndicator(color: AppColors.primary),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadFile(BuildContext context, String url, String fileName, String fileType) async {
    if (url.isEmpty) {
      SnackbarUtils.showError('File tidak memiliki URL unduhan yang valid.');
      return;
    }

    _showLoadingDialog(context, 'Mengunduh file...');

    try {
      final bytes = await _downloadBytes(url, fileType.toLowerCase());
      
      final uri = Uri.parse(url);
      final filename = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : fileName;

      await file_helper.downloadBlob(bytes, filename);
      
      if (context.mounted) {
        Navigator.of(context).pop(); // Dismiss loading
      }
      
      if (kIsWeb) {
        SnackbarUtils.showSuccess('File berhasil diunduh ke folder Downloads.');
      } else {
        SnackbarUtils.showSuccess('File berhasil disimpan!');
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // Dismiss loading
      }
      debugPrint('Gagal mengunduh file: $e');
      SnackbarUtils.showError('Gagal mengunduh file');
    }
  }
}
