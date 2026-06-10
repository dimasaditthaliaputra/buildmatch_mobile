import 'dart:ui' show PathMetric;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/idr_formatter.dart';
import '../../../../core/widgets/badge_widget.dart';
import '../../../../core/widgets/custom_progress_bar.dart';
import '../../../../core/widgets/global_card.dart';
import '../../domain/entities/milestone_entity.dart';
import '../../domain/entities/progress_entity.dart';
import 'milestone_progress_item_widget.dart';
import 'photo_with_location_overlay_widget.dart';
import 'revision_request_card.dart';
import '../pages/milestone_proof_page.dart';

class MilestoneTimelineItemWidget extends StatefulWidget {
  final MilestoneEntity milestone;
  final bool isLast;
  final bool showGradientLine;
  final String? projectLocation;
  final int? phaseNumber;
  final VoidCallback? onAddProgressPressed;
  final void Function(
    List<String> combinedEvidence,
    String reportNote,
    double percentage,
    LocationMetadata? locationMetadata,
  )? onSaveProof;
  final void Function(String revisionProgressId, String parentProgressId)? onProgressRevisionCompleted;
  final List<MilestoneEntity> revisions;

  const MilestoneTimelineItemWidget({
    super.key,
    required this.milestone,
    this.isLast = false,
    this.showGradientLine = false,
    this.projectLocation,
    this.phaseNumber,
    this.onAddProgressPressed,
    this.onSaveProof,
    this.onProgressRevisionCompleted,
    this.revisions = const [],
  });

  @override
  State<MilestoneTimelineItemWidget> createState() =>
      _MilestoneTimelineItemWidgetState();
}

class _MilestoneTimelineItemWidgetState
    extends State<MilestoneTimelineItemWidget> {
  late List<String> _localPhotos;
  final Map<String, LocationMetadata> _photoLocations = {};
  String _reportNote = '';
  final List<PlatformFile> _uploadedFiles = [];

  @override
  void initState() {
    super.initState();
    _reportNote = widget.milestone.reportNote;
    _parseAttachments(widget.milestone.evidencePhotos);
  }

  @override
  void didUpdateWidget(covariant MilestoneTimelineItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.milestone.evidencePhotos != widget.milestone.evidencePhotos ||
        oldWidget.milestone.reportNote != widget.milestone.reportNote) {
      _reportNote = widget.milestone.reportNote;
      _parseAttachments(widget.milestone.evidencePhotos);
    }
  }

  void _parseAttachments(List<String> attachments) {
    _localPhotos = [];
    _uploadedFiles.clear();
    _photoLocations.clear();
    
    LocationMetadata? dbLocation;
    if (widget.milestone.latitude != null && widget.milestone.longitude != null) {
      dbLocation = LocationMetadata(
        latitude: widget.milestone.latitude.toString(),
        longitude: widget.milestone.longitude.toString(),
        jalan: widget.milestone.uploadAddress ?? 'Koordinat Terdeteksi',
        kelurahan: '',
        kecamatan: '',
        kabupaten: '',
        provinsi: '',
        negara: '',
      );
    }

    for (var attachment in attachments) {
      final ext = attachment.toLowerCase();
      if (ext.endsWith('.pdf') || ext.endsWith('.doc') || ext.endsWith('.docx') || ext.endsWith('.xls') || ext.endsWith('.xlsx')) {
        String rawName = attachment.split('/').last;
        String decodedName;
        try {
          decodedName = Uri.decodeComponent(rawName);
        } catch (_) {
          decodedName = rawName;
        }
        if (decodedName.contains('_')) {
          final possibleTimestamp = decodedName.split('_').first;
          if (int.tryParse(possibleTimestamp) != null) {
            decodedName = decodedName.replaceFirst('${possibleTimestamp}_', '');
          }
        }
        _uploadedFiles.add(PlatformFile(name: decodedName, size: 0, path: attachment));
      } else {
        _localPhotos.add(attachment);
        if (dbLocation != null) {
          _photoLocations[attachment] = dbLocation;
        }
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (!widget.isLast)
          Positioned(
            left: 14,
            top: 36,
            bottom: 0,
            child: Container(width: 3, decoration: _getLineDecoration()),
          ),
        Positioned(left: 3, top: 12, child: _buildTimelineIcon()),
        Padding(
          padding: const EdgeInsets.only(left: 42, bottom: 24),
          child: GlobalCard(
            width: null,
            margin: EdgeInsets.zero,
            padding: EdgeInsets.zero,
            backgroundColor: widget.milestone.status == 'BELUM MULAI'
                ? AppColors.primaryUltraLightGrey
                : AppColors.surface,
            borderRadius: 8.0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      if (!widget.milestone.isConstruction &&
                          widget.milestone.status != 'BELUM MULAI') ...[
                        const SizedBox(height: 12),
                        _buildEvidencePhotos(),
                      ],
                      if (widget.milestone.isConstruction &&
                          widget.milestone.progressList != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Daftar Progres',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...(() {
                          final parentProgresses = widget.milestone.progressList?.where((p) => p.parentProgressId == null).toList() ?? [];

                          return parentProgresses.asMap().entries.map((entry) {
                            final index = entry.key;
                            final progress = entry.value;
                            final previousPercentage = index > 0 
                                ? parentProgresses[index - 1].percentage 
                                : 0.0;
                            final increment = progress.percentage - previousPercentage;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MilestoneProgressItemWidget(
                                  progress: progress,
                                  projectLocation: widget.projectLocation,
                                  incrementPercentage: increment.clamp(0.0, 1.0),
                                  onSaveProof: widget.onSaveProof,
                                  ),
                                ...(widget.milestone.progressList?.where((p) => p.parentProgressId == progress.id) ?? []).map((revision) {
                                  return Padding(
                                    padding: const EdgeInsets.only(left: 16.0, bottom: 8.0),
                                    child: RevisionRequestCard(
                                      title: 'Revisi Progres',
                                      description: revision.revisionDescription?.isNotEmpty == true
                                          ? revision.revisionDescription!
                                          : 'Klien meminta revisi progres.',
                                      isRejected: revision.status == 'REJECTED' || revision.status == 'rejected',
                                      onChatPressed: () {
                                        // Generic chat push pattern
                                      },
                                      onRevisionCompleted: () {
                                        widget.onProgressRevisionCompleted?.call(revision.id, progress.id);
                                      },
                                    ),
                                  );
                                }).toList(),
                              ],
                            );
                          }).toList();
                        })(),
                        if (widget.milestone.status != 'SELESAI' && 
                            widget.milestone.status != 'BELUM MULAI' &&
                            (widget.milestone.progressList!.isEmpty || 
                             widget.milestone.progressList!
                                .where((p) => p.parentProgressId == null)
                                .fold(0.0, (max, p) => p.percentage > max ? p.percentage : max) < 1.0))
                          _buildAddProgressButton(context),
                      ],
                    ],
                  ),
                ),
                if (!widget.milestone.isConstruction &&
                    widget.milestone.status != 'BELUM MULAI' &&
                    (widget.milestone.paymentAmount > 0 ||
                     widget.milestone.paymentStatus.isNotEmpty))
                  _buildPaymentCard(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineIcon() {
    if (widget.milestone.status == 'SELESAI') {
      return Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: AppColors.success,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.check, color: AppColors.surface, size: 16),
      );
    } else if (widget.milestone.status == 'MENUNGGU' || widget.milestone.status == 'IN PROGRESS' || widget.milestone.status == 'REJECTED') {
      return Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Icon(
            widget.milestone.status == 'SELESAI' ? Icons.check : Icons.circle,
            color: AppColors.surface,
            size: 14,
          ),
        ),
      );
    } else {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(
            color: widget.milestone.status == 'BELUM MULAI'
                ? AppColors.surfaceBeige
                : AppColors.primaryLightGrey,
            width: 2,
          ),
        ),
        child: widget.milestone.status == 'BELUM MULAI'
            ? Center(
                child: Text(
                  widget.phaseNumber?.toString() ?? '',
                  style: const TextStyle(
                    color: AppColors.surfaceBeige,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            : const SizedBox.shrink(),
      );
    }
  }

  Color _getTimelineLineColor() {
      if (widget.milestone.status == 'SELESAI') {
        return AppColors.success;
      } else if (widget.milestone.status == 'MENUNGGU' || widget.milestone.status == 'IN PROGRESS' || widget.milestone.status == 'REJECTED') {
        return AppColors.primary;
      }
      return AppColors.primaryLightGrey;
  }

  BoxDecoration _getLineDecoration() {
    if (widget.showGradientLine) {
      return const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.primary, AppColors.primaryLightGrey],
        ),
      );
    }
    return BoxDecoration(color: _getTimelineLineColor());
  }

  Widget _buildHeader() {
    // Untuk milestone konstruksi: hitung persentase dari item progres tertinggi
    final double effectivePercent = () {
      if (widget.milestone.isConstruction &&
          widget.milestone.progressList != null &&
          widget.milestone.progressList!.isNotEmpty) {
        final maxPct = widget.milestone.progressList!
            .map((p) => p.percentage)
            .reduce((a, b) => a > b ? a : b);
        return maxPct.clamp(0.0, 1.0);
      }
      return widget.milestone.completionPercentage;
    }();

    final double displayPercent =
        (widget.milestone.status == 'SELESAI' ||
                (!widget.milestone.isConstruction && 
                 (widget.milestone.paymentStatus == 'MENUNGGU PEMBAYARAN' ||
                  widget.milestone.paymentStatus == 'MENUNGGU')))
            ? 1.0
            : effectivePercent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                widget.milestone.title,
                style: () {
                  if (widget.milestone.status == 'SELESAI') {
                    return AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    );
                  } else if (widget.milestone.status == 'MENUNGGU' || widget.milestone.status == 'IN PROGRESS' || widget.milestone.status == 'REJECTED') {
                    return AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    );
                  }
                  return AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.primaryBlack,
                  );
                }(),
              ),
            ),
            _buildStatusBadge(),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          widget.milestone.reportNote.isNotEmpty
              ? widget.milestone.reportNote
              : widget.milestone.description,
          style: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: (widget.milestone.status == 'MENUNGGU' || widget.milestone.status == 'IN PROGRESS' || widget.milestone.status == 'REJECTED') ? AppColors.textDark : AppColors.surfaceBeige,
          ),
        ),
        const SizedBox(height: 8),
        if (widget.milestone.status != 'BELUM MULAI') ...[
          CustomProgressBar(
            percent: displayPercent,
            height: 6,
            borderRadius: 8,
            backgroundColor: widget.milestone.status == 'SELESAI' ? AppColors.successBackground : AppColors.surfaceCream,
            progressColor: widget.milestone.status == 'SELESAI' ? AppColors.success : _getTimelineLineColor(),
          ),
          const SizedBox(height: 4),
          Text(
            '${(displayPercent * 100).round()}% Selesai',
            style: AppTextStyles.labelSmall.copyWith(
              color: AppColors.surfaceBeige,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatusBadge() {
    final Color textColor;
    final Color bgColor;

    if (widget.milestone.status == 'SELESAI') {
      textColor = AppColors.success;
      bgColor = AppColors.successBackground;
    } else if (widget.milestone.status == 'MENUNGGU' || widget.milestone.status == 'IN PROGRESS') {
      textColor = AppColors.textOrangeSecondary;
      bgColor = AppColors.surfaceCream;
    } else if (widget.milestone.status == 'BELUM MULAI') {
      textColor = AppColors.textLight;
      bgColor = AppColors.primaryDarkGrey;
    } else {
      textColor = AppColors.textLight;
      bgColor = AppColors.primaryUltraGrey;
    }

    return BadgeWidget(
      text: widget.milestone.status,
      textColor: textColor,
      backgroundColor: bgColor,
      borderColor: Colors.transparent,
      fontSize: 10,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }

  Widget _buildPaymentCard() {
    return Container(
      width: double.infinity,
      color: AppColors.surfaceCream,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              LucideIcons.banknote,
              color: AppColors.surface,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Pembayaran ${widget.milestone.title}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primaryDark,
                          fontSize: 11,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    BadgeWidget(
                      text: widget.milestone.paymentStatus.isEmpty
                          ? 'BELUM DIAJUKAN'
                          : widget.milestone.paymentStatus,
                      textColor: widget.milestone.paymentStatus == 'LUNAS'
                          ? AppColors.success
                          : widget.milestone.paymentStatus == 'MENUNGGU PEMBAYARAN'
                              ? AppColors.textOrangeSecondary
                              : AppColors.textSecondary,
                      backgroundColor: widget.milestone.paymentStatus == 'LUNAS'
                          ? AppColors.successBackground
                          : widget.milestone.paymentStatus == 'MENUNGGU PEMBAYARAN'
                              ? AppColors.surfaceCream
                              : AppColors.surfaceSoft,
                      borderColor: Colors.transparent,
                      fontSize: 9,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  IdrFormatter.formatFull(
                    widget.milestone.paymentAmount.toDouble(),
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEvidencePhotos() {
    final photoCount = _localPhotos.length;
    final fileCount = _uploadedFiles.length;
    
    String summaryText = 'Belum ada bukti';
    if (photoCount > 0 && fileCount > 0) {
      summaryText = '$photoCount Foto, $fileCount Dokumen terlampir';
    } else if (photoCount > 0) {
      summaryText = '$photoCount Foto terlampir';
    } else if (fileCount > 0) {
      summaryText = '$fileCount Dokumen terlampir';
    } else if (_reportNote.trim().isNotEmpty) {
      summaryText = 'Terdapat catatan laporan';
    }

    final isSelesai = widget.milestone.status == 'SELESAI';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bukti Pengerjaan',
                  style: AppTextStyles.labelSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  summaryText,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondaryDark,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MilestoneProofPage(
                  milestone: widget.milestone,
                  projectLocation: widget.projectLocation,
                  initialLocalPhotos: _localPhotos,
                  initialPhotoLocations: _photoLocations,
                  initialReportNote: _reportNote,
                  initialUploadedFiles: _uploadedFiles,
                  isReadOnly: isSelesai,
                  onSave: (updatedPhotos, updatedLocations, note, files, percentage) {
                    if (isSelesai) return;

                    setState(() {
                      _localPhotos = List<String>.from(updatedPhotos);
                      _photoLocations.clear();
                      _photoLocations.addAll(updatedLocations);
                      _reportNote = note;
                      _uploadedFiles.clear();
                      _uploadedFiles.addAll(files);
                    });
                    
                    List<String> combinedEvidence = List<String>.from(_localPhotos);
                    for (var file in _uploadedFiles) {
                      combinedEvidence.add(file.path ?? file.name);
                    }

                    final firstPhotoLocation = updatedLocations.values.firstOrNull;

                    widget.onSaveProof?.call(
                      combinedEvidence,
                      _reportNote,
                      percentage,
                      firstPhotoLocation,
                    );
                  },
                ),
              ),
            );
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.primary),
            ),
            child: Center(
              child: Text(
                isSelesai ? 'Lihat Bukti Pengerjaan' : 'Update Progres',
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }


  Widget _buildAddProgressButton(BuildContext context) {
    final bool hasPendingPayment =
        widget.milestone.progressList?.any(
          (p) => p.paymentStatus == 'MENUNGGU',
        ) ??
        false;

    return GestureDetector(
      onTap: hasPendingPayment
          ? () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Selesaikan pembayaran progres sebelumnya terlebih dahulu untuk menambah progres baru.',
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          : () {
              widget.onAddProgressPressed?.call();
            },
      child: CustomPaint(
        foregroundPainter: DashedBorderPainter(
          color: hasPendingPayment
              ? AppColors.primaryUltraGrey
              : AppColors.primaryUltraGrey,
          radius: 12.0,
          strokeWidth: 1.5,
          gap: 4.0,
          dash: 6.0,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: hasPendingPayment
                ? AppColors.primaryUltraLightGrey
                : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Icon(
                Icons.add_circle_outline,
                color: hasPendingPayment
                    ? AppColors.textLight.withValues(alpha: 0.6)
                    : AppColors.textPrimary,
                size: 24,
              ),
              const SizedBox(height: 8),
              Text(
                'Tambah Progres Baru',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: hasPendingPayment
                      ? AppColors.textLight.withValues(alpha: 0.6)
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double dash;
  final double radius;

  DashedBorderPainter({
    this.color = Colors.grey,
    this.strokeWidth = 1.0,
    this.gap = 4.0,
    this.dash = 4.0,
    this.radius = 12.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        strokeWidth / 2,
        strokeWidth / 2,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(radius),
    );

    final Path path = Path()..addRRect(rrect);

    final Path dashPath = _buildDashedPath(path, dash, gap);
    canvas.drawPath(dashPath, paint);
  }

  Path _buildDashedPath(Path source, double dashWidth, double gapWidth) {
    final Path dest = Path();
    for (final PathMetric metric in source.computeMetrics()) {
      double distance = 0.0;
      bool draw = true;
      while (distance < metric.length) {
        final double len = draw ? dashWidth : gapWidth;
        if (draw) {
          dest.addPath(
            metric.extractPath(
              distance,
              (distance + len).clamp(0.0, metric.length),
            ),
            Offset.zero,
          );
        }
        distance += len;
        draw = !draw;
      }
    }
    return dest;
  }

  @override
  bool shouldRepaint(covariant DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.gap != gap ||
        oldDelegate.dash != dash ||
        oldDelegate.radius != radius;
  }
}
