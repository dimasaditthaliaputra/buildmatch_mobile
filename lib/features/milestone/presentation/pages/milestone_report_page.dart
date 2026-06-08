import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/global_card.dart';
import '../../../../core/widgets/global_skeleton.dart';
import '../../../../core/widgets/global_empty_state.dart';
import '../../domain/entities/client_milestone_entity.dart';
import '../../data/models/client_milestone_model.dart';

class ClientMilestoneReportPage extends StatefulWidget {
  final ClientMilestoneEntity milestone;

  const ClientMilestoneReportPage({
    super.key,
    required this.milestone,
  });

  @override
  State<ClientMilestoneReportPage> createState() => _ClientMilestoneReportPageState();
}

class _ClientMilestoneReportPageState extends State<ClientMilestoneReportPage> {
  bool _isLoading = true;
  String? _errorMessage;
  ClientMilestoneEntity? _milestoneDetails;

  @override
  void initState() {
    super.initState();
    _fetchMilestoneDetails();
  }

  Future<void> _fetchMilestoneDetails() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final response = await Supabase.instance.client
          .from('milestones')
          .select()
          .eq('id', widget.milestone.id)
          .single();

      final model = ClientMilestoneModel.fromJson(response);

      setState(() {
        _milestoneDetails = model;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Gagal memuat detail laporan: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _openAttachment(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tidak dapat membuka lampiran.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _openInGoogleMaps(double lat, double lng) async {
    final googleMapsUrl = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    final uri = Uri.parse(googleMapsUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka Google Maps.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Detail Laporan',
        showBackButton: true,
        backgroundColor: AppColors.surface,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildSkeletonLoading();
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                LucideIcons.alertCircle,
                size: 64,
                color: AppColors.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Terjadi Kesalahan',
                style: AppTextStyles.heading3.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondaryDark),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _fetchMilestoneDetails,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final m = _milestoneDetails ?? widget.milestone;

    // Check if the report detail is completely empty
    final bool isNotesEmpty = m.reportNotes == null || m.reportNotes!.trim().isEmpty;
    final bool isAttachmentsEmpty = m.attachmentUrls.isEmpty;
    final bool isLocationEmpty = m.uploadAddress == null || m.uploadAddress!.trim().isEmpty;
    final bool isCoordinatesEmpty = m.latitude == null || m.longitude == null;

    final imageExtensions = ['jpg', 'jpeg', 'png', 'webp', 'gif'];
    final images = m.attachmentUrls.where((url) {
      final ext = url.split('.').last.split('?').first.toLowerCase();
      return imageExtensions.contains(ext);
    }).toList();

    final documents = m.attachmentUrls.where((url) {
      final ext = url.split('.').last.split('?').first.toLowerCase();
      return !imageExtensions.contains(ext);
    }).toList();

    if (isNotesEmpty && isAttachmentsEmpty && isLocationEmpty && isCoordinatesEmpty) {
      return const GlobalEmptyState(
        title: 'Belum Ada Detail Laporan',
        message: 'Laporan milestone ini belum diisi atau tidak memiliki data.',
        icon: LucideIcons.fileQuestion,
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchMilestoneDetails,
      color: AppColors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildMilestoneHeaderCard(m),
            const SizedBox(height: 16),
            if (!isNotesEmpty) ...[
              _buildReportNotesCard(m),
              const SizedBox(height: 16),
            ],
            if (images.isNotEmpty) ...[
              _buildEvidencePhotosCard(m, images),
              const SizedBox(height: 16),
            ],
            if (documents.isNotEmpty) ...[
              _buildSupportingFilesCard(m, documents),
              const SizedBox(height: 16),
            ],
            if (!isLocationEmpty || !isCoordinatesEmpty) ...[
              _buildLocationCard(m),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMilestoneHeaderCard(ClientMilestoneEntity m) {
    String formattedDate = '';
    try {
      formattedDate = DateFormat('d MMMM yyyy, HH:mm', 'id').format(m.updatedAt.toLocal());
    } catch (_) {
      formattedDate = m.updatedAt.toLocal().toString();
    }

    return GlobalCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.successBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'SELESAI',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                formattedDate,
                style: AppTextStyles.caption.copyWith(color: AppColors.textSecondaryDark),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            m.title,
            style: AppTextStyles.heading3.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            m.description,
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondaryDark),
          ),
        ],
      ),
    );
  }

  Widget _buildReportNotesCard(ClientMilestoneEntity m) {
    return GlobalCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.clipboardList, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                'Catatan Laporan',
                style: AppTextStyles.heading3.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfacePale,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              m.reportNotes!,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEvidencePhotosCard(ClientMilestoneEntity m, List<String> imageUrls) {
    return GlobalCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.image, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                'Bukti Pengerjaan (Foto)',
                style: AppTextStyles.heading3.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: imageUrls.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              final url = imageUrls[index];
              return InkWell(
                onTap: () => _showPhotoDetailDialog(context, url),
                borderRadius: BorderRadius.circular(8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    url,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: AppColors.primaryLightGrey,
                      child: const Icon(LucideIcons.imageOff, color: AppColors.gray),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showPhotoDetailDialog(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      useSafeArea: false,
      builder: (BuildContext dialogContext) {
        return Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  child: Image.network(
                    imageUrl,
                    width: MediaQuery.of(dialogContext).size.width,
                    height: MediaQuery.of(dialogContext).size.height,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Icon(LucideIcons.imageOff, color: Colors.white, size: 48),
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, size: 28),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSupportingFilesCard(ClientMilestoneEntity m, List<String> documentUrls) {
    return GlobalCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.fileText, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                'File Pendukung',
                style: AppTextStyles.heading3.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: documentUrls.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final url = documentUrls[index];
              final uri = Uri.tryParse(url);
              final name = (uri != null && uri.pathSegments.isNotEmpty)
                  ? uri.pathSegments.last
                  : url.split('/').last;
              final decodedName = Uri.decodeComponent(name);
              final extParts = decodedName.split('.');
              final ext = extParts.length > 1 ? extParts.last.toLowerCase() : '';

              String displayName = decodedName;
              if (!displayName.startsWith('build_match_')) {
                final underscoreIndex = displayName.indexOf('_');
                if (underscoreIndex != -1 && underscoreIndex < displayName.length - 1) {
                  displayName = displayName.substring(underscoreIndex + 1);
                }
              }

              IconData fileIcon = LucideIcons.file;
              Color fileIconColor = AppColors.gray;

              if (ext == 'pdf') {
                fileIcon = LucideIcons.fileText;
                fileIconColor = AppColors.error;
              } else if (ext == 'docx' || ext == 'doc') {
                fileIcon = LucideIcons.fileText;
                fileIconColor = Colors.indigo;
              } else if (ext == 'xlsx' || ext == 'xls' || ext == 'csv') {
                fileIcon = LucideIcons.fileSpreadsheet;
                fileIconColor = Colors.green;
              } else if (ext == 'zip' || ext == 'rar' || ext == '7z') {
                fileIcon = LucideIcons.archive;
                fileIconColor = Colors.amber;
              }

              return InkWell(
                onTap: () => _openAttachment(url),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: fileIconColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(fileIcon, color: fileIconColor, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              style: AppTextStyles.bodyMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              ext.toUpperCase(),
                              style: AppTextStyles.labelSmall.copyWith(
                                color: AppColors.textSecondaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        LucideIcons.download,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(ClientMilestoneEntity m) {
    final bool hasCoordinates = m.latitude != null && m.longitude != null;
    final String addressText = m.uploadAddress ?? 'Lokasi tidak terdeteksi secara detail.';

    return GlobalCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      borderRadius: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.mapPin, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                'Lokasi Laporan',
                style: AppTextStyles.heading3.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Alamat:',
            style: AppTextStyles.labelSmall.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondaryDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            addressText,
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary, height: 1.4),
          ),
          if (hasCoordinates) ...[
            const SizedBox(height: 12),
            Text(
              'Koordinat:',
              style: AppTextStyles.labelSmall.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondaryDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${m.latitude!}, ${m.longitude!}',
              style: AppTextStyles.bodyMedium.copyWith(
                fontFamily: 'Courier',
                fontWeight: FontWeight.w600,
                color: AppColors.primaryOrange,
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Fallback map representation or static map image
                  Image.network(
                    'https://static-maps.yandex.ru/1.x/?ll=${m.longitude!},${m.latitude!}&z=15&l=map&size=600,300&pt=${m.longitude!},${m.latitude!},pm2rdm',
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: double.infinity,
                        height: 180,
                        color: AppColors.primaryLightGrey,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(LucideIcons.map, size: 40, color: AppColors.gray),
                            const SizedBox(height: 8),
                            Text(
                              'Peta Lokasi',
                              style: AppTextStyles.labelSmall.copyWith(color: AppColors.textSecondaryDark),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  Positioned.fill(
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _openInGoogleMaps(m.latitude!, m.longitude!),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _openInGoogleMaps(m.latitude!, m.longitude!),
                icon: Icon(LucideIcons.externalLink, size: 16, color: AppColors.primary),
                label: Text(
                  'Buka di Google Maps',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSkeletonLoading() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Skeleton
          GlobalSkeleton.card(height: 120),
          const SizedBox(height: 16),
          // Notes Skeleton
          GlobalSkeleton.card(height: 140),
          const SizedBox(height: 16),
          // Attachments Skeleton
          GlobalCard(
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.all(16),
            borderRadius: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlobalSkeleton.text(width: 150, height: 20),
                const SizedBox(height: 16),
                GlobalSkeleton.card(height: 60),
                const SizedBox(height: 8),
                GlobalSkeleton.card(height: 60),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Location Skeleton
          GlobalCard(
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.all(16),
            borderRadius: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlobalSkeleton.text(width: 130, height: 20),
                const SizedBox(height: 16),
                GlobalSkeleton.text(width: double.infinity, height: 16),
                const SizedBox(height: 6),
                GlobalSkeleton.text(width: 200, height: 16),
                const SizedBox(height: 16),
                GlobalSkeleton.card(height: 180),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
