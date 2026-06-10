import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/badge_widget.dart';
import '../../../../core/widgets/global_text_field.dart';
import '../../../../core/widgets/file_upload_widget.dart';
import '../../../../core/widgets/global_card.dart';
import '../../../../core/widgets/main_button.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/screen_size.dart';
import '../../domain/entities/milestone_entity.dart';
import '../widgets/photo_with_location_overlay_widget.dart';

class MilestoneProofPage extends StatefulWidget {
  final MilestoneEntity milestone;
  final String? projectLocation;
  final List<String> initialLocalPhotos;
  final Map<String, LocationMetadata> initialPhotoLocations;
  final String initialReportNote;
  final List<PlatformFile> initialUploadedFiles;
  final bool? isReadOnly;
  final bool isFromProgress;
  final bool isDownPayment;
  final Function(
    List<String> photos,
    Map<String, LocationMetadata> locations,
    String reportNote,
    List<PlatformFile> files,
    double completionPercentage,
  )
  onSave;
  final Function(String reason)? onReject;
  final DateTime? uploadDate;

  const MilestoneProofPage({
    super.key,
    required this.milestone,
    this.projectLocation,
    required this.initialLocalPhotos,
    required this.initialPhotoLocations,
    required this.initialReportNote,
    required this.initialUploadedFiles,
    this.isReadOnly,
    this.isFromProgress = false,
    this.isDownPayment = false,
    required this.onSave,
    this.onReject,
    this.uploadDate,
  });

  @override
  State<MilestoneProofPage> createState() => _MilestoneProofPageState();
}

class _MilestoneProofPageState extends State<MilestoneProofPage> {
  late List<String> _localPhotos;
  late Map<String, LocationMetadata> _photoLocations;
  late List<PlatformFile> _uploadedFiles;
  late TextEditingController _noteController;
  bool _isLocating = false;
  bool _isReadOnly = false;
  double _completionPercentage = 0.0;

  @override
  void initState() {
    super.initState();
    _localPhotos = List<String>.from(widget.initialLocalPhotos);
    _photoLocations = Map<String, LocationMetadata>.from(
      widget.initialPhotoLocations,
    );
    _uploadedFiles = List<PlatformFile>.from(widget.initialUploadedFiles);
    _isReadOnly = widget.isReadOnly ?? widget.milestone.status == 'SELESAI';
    _completionPercentage = widget.milestone.completionPercentage;
    _noteController = TextEditingController(text: widget.initialReportNote);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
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
    if (_isReadOnly) return;
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (image == null) return;

      final size = await image.length();
      if (size > 2 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ukuran foto melebihi batas 2MB.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      if (!mounted) return;

      setState(() {
        _isLocating = true;
      });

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
                'Gagal mengambil GPS ($e). Menggunakan lokasi default proyek.',
              ),
              backgroundColor: Colors.orangeAccent,
              duration: const Duration(seconds: 3),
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
          const SnackBar(
            content: Text('Foto bukti berhasil ditambahkan!'),
            backgroundColor: AppColors.success,
            duration: Duration(seconds: 2),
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
            content: Text('Gagal mengambil foto: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showPhotoDetailDialog(String photo, LocationMetadata? location) {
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
                  child: AspectRatioImage(
                    url: photo,
                    builder: (context, ratio) {
                      return AspectRatio(
                        aspectRatio: ratio,
                        child: PhotoWithLocationOverlayWidget(
                          photoPath: photo,
                          location:
                              location ??
                              _getCoordinatesForLocation(widget.projectLocation),
                          isThumbnail: false,
                        ),
                      );
                    },
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ),
                ),
              ),
              if (!photo.startsWith('assets/') && !_isReadOnly)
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
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Hapus Foto',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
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

  void _onSavePressed() {
    if (_isReadOnly) {
      Navigator.of(context).pop();
      widget.onSave(
        _localPhotos,
        _photoLocations,
        _noteController.text.trim(),
        _uploadedFiles,
        _completionPercentage,
      );
    } else {
      widget.onSave(
        _localPhotos,
        _photoLocations,
        _noteController.text.trim(),
        _uploadedFiles,
        _completionPercentage,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan berhasil disimpan!'),
          backgroundColor: AppColors.success,
          duration: Duration(seconds: 2),
        ),
      );
      Navigator.of(context).pop();
    }
  }

  void _onRejectPressed() {
    if (widget.onReject == null) return;
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Alasan Penolakan',
            style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Harap masukkan alasan penolakan milestone ini.',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Contoh: Bukti foto buram atau pekerjaan belum sesuai...',
                  hintStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.textLight),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.primaryLightGrey),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                ),
                style: AppTextStyles.bodyMedium,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Batal',
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
              ),
            ),
            MainButton(
              text: 'Kirim',
              backgroundColor: AppColors.error,
              borderRadius: 8,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              onPressed: () {
                final reason = textController.text.trim();
                if (reason.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Alasan penolakan wajib diisi'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  return;
                }
                Navigator.pop(context);
                widget.onReject?.call(reason);
                Navigator.of(this.context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      debugPrint('Could not launch $urlString');
    }
  }

  Widget _buildDocumentItem(PlatformFile file) {
    final extension = file.name.split('.').last.toUpperCase();
    final sizeText = file.size > 0 ? '${(file.size / (1024 * 1024)).toStringAsFixed(1)} MB' : '';
    final subtitle = sizeText.isNotEmpty ? '$extension • $sizeText' : extension;

    return GlobalCard(
      width: null,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      backgroundColor: AppColors.surface,
      borderColor: AppColors.primaryLightGrey,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryLightGrey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.insert_drive_file,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (file.path != null && file.path!.startsWith('http')) ...[
            OutlinedButton(
              onPressed: () => _launchURL(file.path!),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: const BorderSide(color: AppColors.primary),
              ),
              child: Text(
                'Lihat',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () => _launchURL(file.path!),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                elevation: 0,
              ),
              child: Text(
                'Download',
                style: AppTextStyles.bodySmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSecondaryButton({
    required String text,
    required VoidCallback? onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: AppColors.surfaceCream,
        border: Border.all(color: AppColors.primary, width: 1.5),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  text,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSelesai = widget.milestone.status == 'SELESAI';
    final isMenunggu = widget.milestone.status == 'MENUNGGU';
    final isRejected = widget.milestone.status == 'REJECTED';

    final Color statusColor = isSelesai
        ? AppColors.success
        : isMenunggu
            ? AppColors.textOrangeSecondary
            : isRejected
                ? AppColors.error
                : AppColors.textLight;

    final Color statusBgColor = isSelesai
        ? AppColors.successBackground
        : isMenunggu
            ? AppColors.surfaceCream
            : isRejected
                ? AppColors.error.withOpacity(0.1)
                : AppColors.primaryUltraGrey;

    final String label = isSelesai
        ? 'SELESAI'
        : isMenunggu
            ? 'MENUNGGU REVIEW'
            : isRejected
                ? 'DITOLAK'
                : 'PENDING';

    final double? lat = widget.milestone.latitude ?? (double.tryParse(_photoLocations.values.firstOrNull?.latitude ?? ''));
    final double? lng = widget.milestone.longitude ?? (double.tryParse(_photoLocations.values.firstOrNull?.longitude ?? ''));
    final String? address = widget.milestone.uploadAddress ?? _photoLocations.values.firstOrNull?.jalan;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Bukti Milestone',
        centerTitle: false,
        showBackButton: true,
        backgroundColor: AppColors.surface,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Premium Header Card using GlobalCard
            GlobalCard(
              width: null,
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(16),
              backgroundColor: AppColors.surface,
              borderColor: AppColors.primaryLightGrey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          widget.milestone.title,
                          style: AppTextStyles.bodyLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryBlack,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      BadgeWidget(
                        text: label,
                        textColor: statusColor,
                        backgroundColor: statusBgColor,
                        borderColor: Colors.transparent,
                        fontSize: 10,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.milestone.description,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.calendar,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Tanggal Upload: ${DateFormatter.formatDate(widget.uploadDate ?? DateTime.now())}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (!_isReadOnly && !widget.isFromProgress) ...[
              // === PERSENTASE PENGERJAAN ===
              Text(
                'Persentase Pengerjaan',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Geser slider untuk menentukan sejauh mana pekerjaan telah selesai. Pembayaran akan diajukan ke klien saat mencapai 100%.',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textSecondaryDark,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _completionPercentage >= 1.0
                        ? AppColors.success
                        : AppColors.primaryLightGrey,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Progress Pekerjaan',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _completionPercentage >= 1.0
                                ? AppColors.success
                                : AppColors.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${(_completionPercentage * 100).toInt()}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 6,
                        activeTrackColor: _completionPercentage >= 1.0
                            ? AppColors.success
                            : AppColors.primary,
                        inactiveTrackColor: AppColors.primaryLightGrey,
                        thumbColor: _completionPercentage >= 1.0
                            ? AppColors.success
                            : AppColors.primary,
                        overlayColor:
                            (_completionPercentage >= 1.0
                                    ? AppColors.success
                                    : AppColors.primary)
                                .withOpacity(0.15),
                      ),
                      child: Slider(
                        value: _completionPercentage,
                        min: 0.0,
                        max: 1.0,
                        divisions: 20,
                        onChanged: _isReadOnly
                            ? null
                            : (value) {
                                setState(() {
                                  _completionPercentage = value;
                                });
                              },
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '0%',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textLight,
                          ),
                        ),
                        if (_completionPercentage >= 1.0)
                          Row(
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: AppColors.success,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Pekerjaan Selesai!',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          )
                        else
                          Text(
                            'Ajukan pembayaran di 100%',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textLight,
                            ),
                          ),
                        Text(
                          '100%',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_completionPercentage >= 1.0) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.successBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.success.withOpacity(0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.payments_outlined,
                        color: AppColors.success,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Pengajuan pembayaran akan dikirim ke klien setelah Anda menyimpan laporan ini.',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],

            if (!widget.isDownPayment) ...[
              // === BUKTI FOTO ===
              Text(
                'Bukti Foto',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              if (_localPhotos.isEmpty && _isReadOnly)
                Padding(
                  padding: const EdgeInsets.only(bottom: 24.0),
                  child: Text(
                    'Tidak ada bukti foto untuk milestone ini.',
                    style: AppTextStyles.caption.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                )
              else ...[
                if (_isReadOnly) ...[
                  // Dynamic Photo Display for Read Only Mode
                  if (_localPhotos.length == 1) ...[
                    AspectRatioImage(
                      url: _localPhotos.first,
                      builder: (context, ratio) {
                        return GestureDetector(
                          onTap: () => _showPhotoDetailDialog(
                            _localPhotos.first,
                            _photoLocations[_localPhotos.first],
                          ),
                          child: Container(
                            margin: EdgeInsets.only(bottom: context.heightPct(0.02)),
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.primaryLightGrey),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: AspectRatio(
                              aspectRatio: ratio,
                              child: PhotoWithLocationOverlayWidget(
                                photoPath: _localPhotos.first,
                                location: _photoLocations[_localPhotos.first],
                                isThumbnail: false,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ] else ...[
                    // Gallery chunked row layout to preserve individual aspect ratios
                    ...(() {
                      final List<List<String>> pairs = [];
                      for (int i = 0; i < _localPhotos.length; i += 2) {
                        pairs.add(
                          _localPhotos.sublist(
                            i,
                            i + 2 > _localPhotos.length ? _localPhotos.length : i + 2,
                          ),
                        );
                      }

                      return pairs.map((pair) {
                        return Padding(
                          padding: EdgeInsets.only(bottom: context.heightPct(0.015)),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: AspectRatioImage(
                                  url: pair[0],
                                  builder: (context, ratio) {
                                    return GestureDetector(
                                      onTap: () => _showPhotoDetailDialog(
                                        pair[0],
                                        _photoLocations[pair[0]],
                                      ),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: AppColors.primaryLightGrey),
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: AspectRatio(
                                          aspectRatio: ratio,
                                          child: PhotoWithLocationOverlayWidget(
                                            photoPath: pair[0],
                                            location: _photoLocations[pair[0]],
                                            isThumbnail: false,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              SizedBox(width: context.widthPct(0.03)),
                              Expanded(
                                child: pair.length > 1
                                    ? AspectRatioImage(
                                        url: pair[1],
                                        builder: (context, ratio) {
                                          return GestureDetector(
                                            onTap: () => _showPhotoDetailDialog(
                                              pair[1],
                                              _photoLocations[pair[1]],
                                            ),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(12),
                                                border: Border.all(color: AppColors.primaryLightGrey),
                                              ),
                                              clipBehavior: Clip.antiAlias,
                                              child: AspectRatio(
                                                aspectRatio: ratio,
                                                child: PhotoWithLocationOverlayWidget(
                                                  photoPath: pair[1],
                                                  location: _photoLocations[pair[1]],
                                                  isThumbnail: false,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ),
                        );
                      });
                    })(),
                  ],
                ] else ...[
                  // Edit mode Wrap logic
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ..._localPhotos.map((photo) {
                        final LocationMetadata? location = _photoLocations[photo];
                        return PhotoWithLocationOverlayWidget(
                          photoPath: photo,
                          location: location,
                          width: 76,
                          height: 76,
                          isThumbnail: true,
                          onTap: () => _showPhotoDetailDialog(photo, location),
                        );
                      }),
                      GestureDetector(
                        onTap: _isLocating ? null : _onUploadPressed,
                        child: Container(
                          width: 76,
                          height: 76,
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
                                    width: 24,
                                    height: 24,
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
                                      color: AppColors.primary,
                                      size: 24,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'KAMERA',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        fontSize: 9,
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ],

              // === DOKUMEN PENDUKUNG ===
              Text(
                'Dokumen Pendukung',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),

              if (_isReadOnly) ...[
                if (_uploadedFiles.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: Text(
                      'Tidak ada dokumen pendukung.',
                      style: AppTextStyles.caption.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                else ...[
                  ..._uploadedFiles.map((file) => _buildDocumentItem(file)),
                  const SizedBox(height: 24),
                ],
              ] else ...[
                if (_uploadedFiles.isNotEmpty) ...[
                  for (int i = 0; i < _uploadedFiles.length; i++)
                    FileUploadWidget(
                      label: i == 0 ? 'Dokumen Pendukung' : '',
                      fileName: _uploadedFiles[i].name,
                      isReadOnly: _isReadOnly,
                      onFileChanged: (fileName) {
                        if (fileName == null) {
                          setState(() {
                            _uploadedFiles.removeAt(i);
                          });
                        }
                      },
                    ),
                  FileUploadWidget(
                    label: '',
                    fileName: null,
                    isReadOnly: _isReadOnly,
                    onFileChanged: (fileName) {
                      if (fileName != null) {
                        setState(() {
                          _uploadedFiles.add(
                            PlatformFile(
                              name: fileName,
                              size: 1258291,
                              path: null,
                            ),
                          );
                        });
                      }
                    },
                  ),
                ] else ...[
                  FileUploadWidget(
                    label: 'Dokumen Pendukung',
                    fileName: null,
                    isReadOnly: _isReadOnly,
                    onFileChanged: (fileName) {
                      if (fileName != null) {
                        setState(() {
                          _uploadedFiles.add(
                            PlatformFile(name: fileName, size: 1258291, path: null),
                          );
                        });
                      }
                    },
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ],

            // === CATATAN LAPORAN ===
            Text(
              'Catatan Laporan',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),

            if (_isReadOnly)
              GlobalCard(
                width: null,
                margin: const EdgeInsets.only(bottom: 24),
                padding: const EdgeInsets.all(16),
                borderColor: AppColors.primaryLightGrey,
                backgroundColor: AppColors.surface,
                child: Text(
                  _noteController.text.trim().isNotEmpty
                      ? _noteController.text.trim()
                      : 'Tidak ada catatan laporan.',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.5,
                  ),
                ),
              )
            else ...[
              GlobalTextField(
                controller: _noteController,
                hintText: 'Tuliskan catatan kemajuan progres pekerjaan atau kendala di sini...',
                maxLines: 4,
                enabled: true,
                fillColor: AppColors.primaryLightGrey.withOpacity(0.4),
                keyboardType: TextInputType.multiline,
              ),
              const SizedBox(height: 24),
            ],

            // === LOKASI PENGERJAAN ===
            if (lat != null && lng != null) ...[
              Text(
                'Lokasi Pengerjaan',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              GlobalCard(
                width: null,
                margin: const EdgeInsets.only(bottom: 40),
                padding: const EdgeInsets.all(16),
                borderColor: AppColors.primaryLightGrey,
                backgroundColor: AppColors.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                address ?? 'Koordinat Terdeteksi',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Lat: ${lat.toStringAsFixed(6)}, Lng: ${lng.toStringAsFixed(6)}',
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primaryLightGrey),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: LatLng(lat, lng),
                          initialZoom: 15.0,
                          interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName: 'com.buildmatch.app',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: LatLng(lat, lng),
                                width: 40,
                                height: 40,
                                child: const Icon(
                                  Icons.location_pin,
                                  color: AppColors.primary,
                                  size: 32,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: (!_isReadOnly ||
              (_isReadOnly &&
                  (widget.milestone.status == 'MENUNGGU' ||
                      widget.milestone.status == 'under_review')))
          ? Container(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 16,
                bottom: 16 + MediaQuery.of(context).padding.bottom,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: !_isReadOnly
                  ? MainButton(
                      text: 'Simpan Laporan',
                      backgroundColor: AppColors.primary,
                      borderRadius: 8,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      onPressed: _onSavePressed,
                    )
                  : (widget.onReject != null
                      ? Row(
                          children: [
                            Expanded(
                              child: _buildSecondaryButton(
                                text: 'Tolak',
                                onPressed: _onRejectPressed,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: MainButton(
                                text: 'Setujui',
                                backgroundColor: AppColors.primary,
                                borderRadius: 8,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                onPressed: _onSavePressed,
                              ),
                            ),
                          ],
                        )
                      : MainButton(
                          text: 'Setujui',
                          backgroundColor: AppColors.primary,
                          borderRadius: 8,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          onPressed: _onSavePressed,
                        )),
            )
          : null,
    );
  }
}

class AspectRatioImage extends StatefulWidget {
  final String url;
  final Widget Function(BuildContext context, double aspectRatio) builder;

  const AspectRatioImage({super.key, required this.url, required this.builder});

  @override
  State<AspectRatioImage> createState() => _AspectRatioImageState();
}

class _AspectRatioImageState extends State<AspectRatioImage> {
  double _aspectRatio = 16 / 9; // default fallback

  @override
  void initState() {
    super.initState();
    _resolveAspectRatio();
  }

  void _resolveAspectRatio() {
    try {
      ImageProvider provider;
      final bool isAsset = widget.url.startsWith('assets/');
      final bool isNetwork = widget.url.startsWith('http://') || widget.url.startsWith('https://');
      
      String finalPath = widget.url;
      bool finalIsNetwork = isNetwork;
      
      if (!isAsset && !isNetwork && !widget.url.startsWith('/')) {
        try {
          finalPath = Supabase.instance.client.storage.from('storage_public').getPublicUrl(widget.url);
          finalIsNetwork = true;
        } catch (e) {
          debugPrint('Error getting public URL in AspectRatioImage: $e');
        }
      }

      if (isAsset) {
        provider = AssetImage(finalPath);
      } else if (finalIsNetwork) {
        provider = NetworkImage(finalPath);
      } else {
        provider = FileImage(File(finalPath));
      }

      provider.resolve(const ImageConfiguration()).addListener(
        ImageStreamListener(
          (ImageInfo info, bool _) {
            if (mounted) {
              setState(() {
                _aspectRatio = info.image.width / info.image.height;
              });
            }
          },
          onError: (exception, stackTrace) {
            debugPrint('Error loading image size: $exception');
          },
        ),
      );
    } catch (e) {
      debugPrint('Error in _resolveAspectRatio: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _aspectRatio);
  }
}
