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
import '../bloc/milestone_architect_bloc.dart';
import '../bloc/milestone_architect_event.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MilestoneArchitectTimelineItemWidget extends StatefulWidget {
  final MilestoneEntity milestone;
  final bool isLast;
  final bool showGradientLine;
  final String? projectLocation;
  final String? projectId;
  final int? phaseNumber;

  const MilestoneArchitectTimelineItemWidget({
    super.key,
    required this.milestone,
    this.isLast = false,
    this.showGradientLine = false,
    this.projectLocation,
    this.projectId,
    this.phaseNumber,
  });

  @override
  State<MilestoneArchitectTimelineItemWidget> createState() =>
      _MilestoneArchitectTimelineItemWidgetState();
}

class _MilestoneArchitectTimelineItemWidgetState
    extends State<MilestoneArchitectTimelineItemWidget> {
  late List<String> _localPhotos;
  final Map<String, LocationMetadata> _photoLocations = {};
  bool _isLocating = false;
  String _reportNote = '';
  final List<PlatformFile> _uploadedFiles = [];

  @override
  void initState() {
    super.initState();
    _reportNote = widget.milestone.reportNote;
    _parseAttachments(widget.milestone.evidencePhotos);
  }

  @override
  void didUpdateWidget(covariant MilestoneArchitectTimelineItemWidget oldWidget) {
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
      }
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
                        ...widget.milestone.progressList!.asMap().entries.map((entry) {
                          final index = entry.key;
                          final progress = entry.value;
                          final previousPercentage = index > 0 
                              ? widget.milestone.progressList![index - 1].percentage 
                              : 0.0;
                          final increment = progress.percentage - previousPercentage;
                          
                          return MilestoneProgressItemWidget(
                            progress: progress,
                            projectLocation: widget.projectLocation,
                            incrementPercentage: increment.clamp(0.0, 1.0),
                          );
                        }),
                        if (widget.milestone.status != 'SELESAI' && 
                            widget.milestone.status != 'BELUM MULAI' &&
                            (widget.milestone.progressList!.isEmpty || 
                             widget.milestone.progressList!
                                .map((p) => (p.percentage * 100).round())
                                .reduce((a, b) => a > b ? a : b) < 100))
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
    } else if (widget.milestone.status == 'MENUNGGU' || widget.milestone.status == 'IN PROGRESS') {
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
    if (widget.milestone.status == 'SELESAI') return AppColors.success;
    if (widget.milestone.status == 'MENUNGGU' || widget.milestone.status == 'IN PROGRESS') return AppColors.primaryLight;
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
                widget.milestone.paymentStatus == 'MENUNGGU PEMBAYARAN' ||
                widget.milestone.paymentStatus == 'MENUNGGU')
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
          widget.milestone.reportNote.isNotEmpty
              ? widget.milestone.reportNote
              : widget.milestone.description,
          style: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 12,
            color: (widget.milestone.status == 'MENUNGGU' || widget.milestone.status == 'IN PROGRESS') ? AppColors.textDark : AppColors.surfaceBeige,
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
                          : widget.milestone.paymentStatus == 'MENUNGGU PEMBAYARAN' || widget.milestone.paymentStatus == 'MENUNGGU'
                              ? AppColors.textOrangeSecondary
                              : AppColors.textSecondary,
                      backgroundColor: widget.milestone.paymentStatus == 'LUNAS'
                          ? AppColors.successBackground
                          : widget.milestone.paymentStatus == 'MENUNGGU PEMBAYARAN' || widget.milestone.paymentStatus == 'MENUNGGU'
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
            final bloc = context.read<MilestoneArchitectBloc>();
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

                    bloc.add(
                      SaveMilestoneProofArchitect(
                        milestoneId: widget.milestone.id,
                        evidencePhotos: combinedEvidence,
                        reportNote: _reportNote,
                        completionPercentage: percentage,
                        projectId: widget.projectId,
                      ),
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
      useSafeArea: false,
      builder: (BuildContext dialogContext) {
        return Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(
            children: [
              // Photo viewer
              Center(
                child: InteractiveViewer(
                  child: PhotoWithLocationOverlayWidget(
                    photoPath: photo,
                    location: location ?? _getCoordinatesForLocation(widget.projectLocation),
                    width: MediaQuery.of(context).size.width,
                    height: MediaQuery.of(context).size.height,
                    isThumbnail: false,
                  ),
                ),
              ),
              // Top Bar with Close button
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
              // Bottom Bar with Delete button
              if (!photo.startsWith('assets/') && widget.milestone.status != 'SELESAI')
                SafeArea(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 24.0),
                      child: ElevatedButton.icon(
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
                        icon: const Icon(Icons.delete_outline, color: Colors.white),
                        label: const Text('Hapus Foto', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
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
          : () async {
              await context.push(
                '/architect-add-progres', // Note: change route if architect has a separate page, or use general
                extra: {
                  'milestone_id': widget.milestone.id,
                  'progresSebelumnya': widget.milestone.completionPercentage,
                  'paymentAmount': widget.milestone.paymentAmount,
                  'isConstruction': widget.milestone.isConstruction,
                },
              );
              if (widget.projectId != null && context.mounted) {
                context.read<MilestoneArchitectBloc>().add(
                      LoadMilestoneArchitectData(projectId: widget.projectId!),
                    );
              }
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
