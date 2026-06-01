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
  final Function(
    List<String> photos,
    Map<String, LocationMetadata> locations,
    String reportNote,
    List<PlatformFile> files,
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

  @override
  void initState() {
    super.initState();
    _localPhotos = List<String>.from(widget.initialLocalPhotos);
    _photoLocations = Map<String, LocationMetadata>.from(
      widget.initialPhotoLocations,
    );
    _uploadedFiles = List<PlatformFile>.from(widget.initialUploadedFiles);
    _isReadOnly = widget.milestone.status == 'SELESAI';

    // Set a default mock value for report note if it's completed and initially empty,
    // to provide a completed feel.
    String note = widget.initialReportNote;
    if (_isReadOnly && note.isEmpty) {
      note =
          'Laporan pengerjaan fase ${widget.milestone.title} telah selesai dilakukan dan diverifikasi di lokasi proyek.';
    }
    _noteController = TextEditingController(text: note);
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    if (!photo.startsWith('assets/') && !_isReadOnly) ...[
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

  void _onSavePressed() {
    widget.onSave(
      _localPhotos,
      _photoLocations,
      _noteController.text.trim(),
      _uploadedFiles,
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
            ] else
              FileUploadWidget(
                label: 'Dokumen Pendukung',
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
              hintText: 'Tuliskan catatan kemajuan progres pekerjaan atau kendala di sini...',
              maxLines: 4,
              enabled: !_isReadOnly,
              fillColor: _isReadOnly
                  ? AppColors.primaryLightGrey.withValues(alpha: 0.2)
                  : AppColors.primaryLightGrey.withValues(alpha: 0.4),
              keyboardType: TextInputType.multiline,
            ),
            const SizedBox(height: 40),

            // Simpan Button
            if (!_isReadOnly)
              SizedBox(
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
              ),
          ],
        ),
      ),
    );
  }
}
