import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/badge_widget.dart';
import '../../../../core/widgets/global_text_field.dart';
import '../../../../core/widgets/file_upload_widget.dart';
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
  final Function(
    List<String> photos,
    Map<String, LocationMetadata> locations,
    String reportNote,
    List<PlatformFile> files,
    double completionPercentage,
  )
  onSave;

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
    required this.onSave,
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
    // Restore existing completion percentage, force 1.0 if not construction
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
          SnackBar(
            content: Text('Foto bukti berhasil ditambahkan!'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 2),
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
              // Photo viewer
              Center(
                child: InteractiveViewer(
                  child: PhotoWithLocationOverlayWidget(
                    photoPath: photo,
                    location:
                        location ??
                        _getCoordinatesForLocation(widget.projectLocation),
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
              // Bottom Bar with Delete button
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

  @override
  Widget build(BuildContext context) {
    final statusColor = widget.milestone.status == 'SELESAI'
        ? AppColors.success
        : widget.milestone.status == 'MENUNGGU'
        ? AppColors.textOrangeSecondary
        : AppColors.textLight;

    final statusBgColor = widget.milestone.status == 'SELESAI'
        ? AppColors.successBackground
        : widget.milestone.status == 'MENUNGGU'
        ? AppColors.surfaceCream
        : AppColors.primaryUltraGrey;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: GlobalAppBar(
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
            // Milestone Info Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryLightGrey),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                        text: widget.milestone.status,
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
                ],
              ),
            ),
            const SizedBox(height: 20),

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
                                .withValues(alpha: 0.15),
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
              // Notifikasi pembayaran saat 100%
              if (_completionPercentage >= 1.0) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.successBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.4),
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
            ],
            const SizedBox(height: 24),

            // Section Title: Bukti Foto
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Bukti Foto',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (!_isReadOnly)
                  Text(
                    '${_localPhotos.length} Foto',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondaryDark,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Photos Wrap / Grid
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
                if (!_isReadOnly)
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
            if (_isReadOnly && _localPhotos.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  'Tidak ada bukti foto untuk milestone ini.',
                  style: AppTextStyles.caption.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            const SizedBox(height: 24),

            if (_isReadOnly && _uploadedFiles.isEmpty) ...[
              Text(
                'Dokumen Pendukung',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  'Tidak ada dokumen pendukung.',
                  style: AppTextStyles.caption.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ] else if (_uploadedFiles.isNotEmpty) ...[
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
              if (!_isReadOnly)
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

            // Section Title: Catatan Laporan
            Text(
              'Catatan Laporan',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),

            // TextFormField
            GlobalTextField(
              controller: _noteController,
              hintText: _isReadOnly
                  ? 'Tidak ada catatan laporan.'
                  : 'Tuliskan catatan kemajuan progres pekerjaan atau kendala di sini...',
              maxLines: 4,
              enabled: !_isReadOnly,
              fillColor: _isReadOnly
                  ? AppColors.primaryLightGrey.withValues(alpha: 0.2)
                  : AppColors.primaryLightGrey.withValues(alpha: 0.4),
              keyboardType: TextInputType.multiline,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
      bottomNavigationBar:
          (!_isReadOnly ||
              (_isReadOnly &&
                  (widget.milestone.status == 'MENUNGGU' ||
                      widget.milestone.status == 'under_review')))
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: !_isReadOnly
                    ? SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _onSavePressed,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 2,
                          ),
                          child: Text(
                            'Simpan Laporan',
                            style: AppTextStyles.button.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      )
                    : SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _onSavePressed,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 2,
                          ),
                          child: Text(
                            'Setujui',
                            style: AppTextStyles.button.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
              ),
            )
          : null,
    );
  }
}
