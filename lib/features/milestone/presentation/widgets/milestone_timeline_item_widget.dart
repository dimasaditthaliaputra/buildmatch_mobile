import 'dart:ui' show PathMetric;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/idr_formatter.dart';
import '../../../../core/widgets/badge_widget.dart';
import '../../../../core/widgets/custom_progress_bar.dart';
import '../../../../core/widgets/global_card.dart';
import '../../domain/entities/milestone_entity.dart';
import 'milestone_progress_item_widget.dart';
import 'photo_with_location_overlay_widget.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../pages/milestone_proof_page.dart';

class MilestoneTimelineItemWidget extends StatefulWidget {
  final MilestoneEntity milestone;
  final bool isLast;
  final bool showGradientLine;
  final String? projectLocation;

  const MilestoneTimelineItemWidget({
    super.key,
    required this.milestone,
    this.isLast = false,
    this.showGradientLine = false,
    this.projectLocation,
  });

  @override
  State<MilestoneTimelineItemWidget> createState() =>
      _MilestoneTimelineItemWidgetState();
}

class _MilestoneTimelineItemWidgetState
    extends State<MilestoneTimelineItemWidget> {
  late List<String> _localPhotos;
  final Map<String, LocationMetadata> _photoLocations = {};
  bool _isLocating = false;
  String _reportNote = '';
  final List<PlatformFile> _uploadedFiles = [];

  @override
  void initState() {
    super.initState();
    _localPhotos = List<String>.from(widget.milestone.evidencePhotos);
  }

  @override
  void didUpdateWidget(covariant MilestoneTimelineItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.milestone.evidencePhotos != widget.milestone.evidencePhotos) {
      _localPhotos = List<String>.from(widget.milestone.evidencePhotos);
    }
  }

  LocationMetadata _getCoordinatesForLocation(String? location) {
    final loc = (location ?? '').toLowerCase();
    if (loc.contains('bali')) {
      return const LocationMetadata(
        latitude: '-8.506854',
        longitude: '115.262482',
        jalan: 'Jl. Raya Ubud No. 15',
        kelurahan: 'Ubud',
        kecamatan: 'Ubud',
        kabupaten: 'Gianyar',
        provinsi: 'Bali',
        negara: 'Indonesia',
      );
    } else if (loc.contains('jakarta')) {
      return const LocationMetadata(
        latitude: '-6.273891',
        longitude: '106.821487',
        jalan: 'Jl. Pejaten Barat No. 22',
        kelurahan: 'Pejaten Barat',
        kecamatan: 'Pasar Minggu',
        kabupaten: 'Jakarta Selatan',
        provinsi: 'DKI Jakarta',
        negara: 'Indonesia',
      );
    } else if (loc.contains('tangerang') || loc.contains('bsd')) {
      return const LocationMetadata(
        latitude: '-6.300582',
        longitude: '106.671379',
        jalan: 'Jl. BSD Grand Boulevard No. 1',
        kelurahan: 'Sampora',
        kecamatan: 'Cisauk',
        kabupaten: 'Tangerang',
        provinsi: 'Banten',
        negara: 'Indonesia',
      );
    } else {
      // Default: Malang
      return const LocationMetadata(
        latitude: '-7.942426',
        longitude: '112.615632',
        jalan: 'Jl. Soekarno Hatta No. 9',
        kelurahan: 'Jatimulyo',
        kecamatan: 'Lowokwaru',
        kabupaten: 'Kota Malang',
        provinsi: 'Jawa Timur',
        negara: 'Indonesia',
      );
    }
  }

  Future<LocationMetadata> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw 'Location services are disabled.';
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw 'Location permission denied.';
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw 'Location permission permanently denied.';
    }

    final Position position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 8),
      ),
    );

    try {
      final List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final Placemark place = placemarks.first;
        final String jalan =
            place.street ?? place.name ?? 'Jl. Tidak Diketahui';
        final String kelurahan = place.subLocality ?? 'Tidak Diketahui';
        final String kecamatan = place.locality ?? 'Tidak Diketahui';
        final String kabupaten =
            place.subAdministrativeArea ?? 'Tidak Diketahui';
        final String provinsi = place.administrativeArea ?? 'Tidak Diketahui';
        final String negara = place.country ?? 'Indonesia';

        return LocationMetadata(
          latitude: position.latitude.toStringAsFixed(6),
          longitude: position.longitude.toStringAsFixed(6),
          jalan: jalan,
          kelurahan: kelurahan,
          kecamatan: kecamatan,
          kabupaten: kabupaten,
          provinsi: provinsi,
          negara: negara,
        );
      }
    } catch (_) {}

    return LocationMetadata(
      latitude: position.latitude.toStringAsFixed(6),
      longitude: position.longitude.toStringAsFixed(6),
      jalan: 'Koordinat GPS Terdeteksi',
      kelurahan: 'Koordinat Terdeteksi',
      kecamatan: 'Koordinat Terdeteksi',
      kabupaten: 'Koordinat Terdeteksi',
      provinsi: 'Koordinat Terdeteksi',
      negara: 'Indonesia',
    );
  }

  Future<void> _onUploadPressed() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (image == null) return;

      if (!mounted) return;

      setState(() {
        _isLocating = true;
      });

      // Show temporary loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              ),
              SizedBox(width: 12),
              Text('Memperoleh lokasi GPS...'),
            ],
          ),
          duration: Duration(milliseconds: 1500),
        ),
      );

      LocationMetadata coords;
      try {
        coords = await _getCurrentLocation();
      } catch (e) {
        final fallback = _getCoordinatesForLocation(widget.projectLocation);
        coords = fallback;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Gagal mengambil GPS real-time ($e). Menggunakan lokasi default proyek.',
              ),
              backgroundColor: Colors.orangeAccent,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }

      if (mounted) {
        setState(() {
          _localPhotos.add(image.path);
          _photoLocations[image.path] = coords;
          _isLocating = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Foto bukti berhasil diambil!\nKoordinat: Lat: ${coords.latitude}, Lng: ${coords.longitude}',
            ),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuka kamera atau mengambil lokasi: $e'),
            backgroundColor: AppColors.error,
          ),
        );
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
                ? AppColors.primaryLightGrey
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
                          widget.milestone.status != 'BELUM MULAI' &&
                          (_localPhotos.isNotEmpty ||
                              widget.milestone.status != 'SELESAI')) ...[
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
                        ...widget.milestone.progressList!.map(
                          (progress) => MilestoneProgressItemWidget(
                            progress: progress,
                            projectLocation: widget.projectLocation,
                          ),
                        ),
                        if (widget.milestone.status != 'SELESAI')
                          _buildAddProgressButton(context),
                      ],
                    ],
                  ),
                ),
                if (widget.milestone.paymentAmount > 0 ||
                    widget.milestone.paymentStatus.isNotEmpty)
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
    } else if (widget.milestone.status == 'MENUNGGU') {
      return Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            widget.milestone.id,
            style: const TextStyle(
              color: AppColors.surface,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    } else {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: AppColors.primaryLightGrey,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primaryLightGrey, width: 2),
        ),
      );
    }
  }

  Color _getTimelineLineColor() {
    if (widget.milestone.status == 'SELESAI') return AppColors.success;
    if (widget.milestone.status == 'MENUNGGU') return AppColors.primaryLight;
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                widget.milestone.title,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppColors.primaryBlack,
                ),
              ),
            ),
            _buildStatusBadge(),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          widget.milestone.description,
          style: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        if (widget.milestone.status == 'SELESAI' ||
            widget.milestone.status == 'MENUNGGU') ...[
          CustomProgressBar(
            percent: widget.milestone.completionPercentage,
            height: 6,
            borderRadius: 8,
            backgroundColor: AppColors.surfaceSoft,
            progressColor: _getTimelineLineColor(),
          ),
          const SizedBox(height: 4),
          if (widget.milestone.completionPercentage == 1.0)
            Text(
              '100% - Selesai',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textDark,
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
    } else if (widget.milestone.status == 'MENUNGGU') {
      textColor = AppColors.textOrangeSecondary;
      bgColor = AppColors.surfaceCream;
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
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pembayaran Fase ${widget.milestone.id}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.primaryDark,
                  ),
                ),
                Text(
                  IdrFormatter.formatFull(
                    widget.milestone.paymentAmount.toDouble(),
                  ),
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          BadgeWidget(
            text: widget.milestone.paymentStatus,
            textColor: widget.milestone.paymentStatus == 'LUNAS'
                ? AppColors.success
                : AppColors.primary,
            backgroundColor: widget.milestone.paymentStatus == 'LUNAS'
                ? AppColors.successBackground
                : AppColors.surfaceSoft,
            borderColor: Colors.transparent,
            fontSize: 10,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          ),
        ],
      ),
    );
  }

  Widget _buildEvidencePhotos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Bukti Pengerjaan',
              style: AppTextStyles.labelSmall.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 12,
                color: AppColors.textDark,
              ),
            ),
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
                      onSave: (updatedPhotos, updatedLocations, note, files) {
                        setState(() {
                          _localPhotos = List<String>.from(updatedPhotos);
                          _photoLocations.clear();
                          _photoLocations.addAll(updatedLocations);
                          _reportNote = note;
                          _uploadedFiles.clear();
                          _uploadedFiles.addAll(files);
                        });
                      },
                    ),
                  ),
                );
              },
              child: Text(
                'Lihat Semua',
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ..._localPhotos.map((photo) => _buildPhotoItem(context, photo)),
          ],
        ),
      ],
    );
  }

  Widget _buildPhotoItem(BuildContext context, String photo) {
    final LocationMetadata? location = _photoLocations[photo];

    return PhotoWithLocationOverlayWidget(
      photoPath: photo,
      location: location,
      width: 60,
      height: 60,
      isThumbnail: true,
      onTap: () => _showPhotoDetailDialog(context, photo, location),
    );
  }

  Widget _buildUploadButton(BuildContext context) {
    return GestureDetector(
      onTap: _isLocating ? null : _onUploadPressed,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.primaryLightGrey,
            style: BorderStyle.solid,
          ),
        ),
        child: _isLocating
            ? const Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'KAMERA',
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  void _showPhotoDetailDialog(
    BuildContext context,
    String photo,
    LocationMetadata? location,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 10,
          backgroundColor: AppColors.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Dialog Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Detail Bukti Foto',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.primaryLightGrey),

              // Image Display with Location overlay watermarked directly on photo
              Padding(
                padding: const EdgeInsets.all(16),
                child: PhotoWithLocationOverlayWidget(
                  photoPath: photo,
                  location:
                      location ??
                      _getCoordinatesForLocation(widget.projectLocation),
                  width: double.infinity,
                  height: 250,
                  isThumbnail: false,
                ),
              ),

              // Action buttons (Delete if not completed milestone)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    if (!photo.startsWith('assets/') &&
                        widget.milestone.status != 'SELESAI') ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(dialogContext).pop();
                            setState(() {
                              _localPhotos.remove(photo);
                              _photoLocations.remove(photo);
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Foto bukti berhasil dihapus'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                            size: 18,
                          ),
                          label: const Text(
                            'Hapus Foto',
                            style: TextStyle(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.redAccent),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(dialogContext).pop(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Tutup',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
              context.push('/contractor-add-progres');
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
