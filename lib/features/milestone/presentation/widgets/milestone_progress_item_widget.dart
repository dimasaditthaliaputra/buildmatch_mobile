import 'dart:io' as io;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:buildmatch_mobile/core/utils/file_utils.dart';
import '../../../../core/constants/supabase_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/idr_formatter.dart';
import '../../../../core/widgets/badge_widget.dart';
import '../../../../core/widgets/global_card.dart';
import '../../domain/entities/progress_entity.dart';
import '../../domain/entities/milestone_entity.dart';
import 'photo_with_location_overlay_widget.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../pages/milestone_proof_page.dart';

class MilestoneProgressItemWidget extends StatefulWidget {
  final ProgressEntity progress;
  final String? projectLocation;
  final double incrementPercentage;
  final Function(
    List<String> photos,
    String note,
    double percentage,
    LocationMetadata? location,
  )? onSaveProof;

  const MilestoneProgressItemWidget({
    super.key,
    required this.progress,
    this.projectLocation,
    required this.incrementPercentage,
    this.onSaveProof,
  });

  @override
  State<MilestoneProgressItemWidget> createState() =>
      _MilestoneProgressItemWidgetState();
}

class _MilestoneProgressItemWidgetState
    extends State<MilestoneProgressItemWidget> {
  late List<String> _localPhotos;
  final Map<String, LocationMetadata> _photoLocations = {};
  bool _isLocating = false;
  String _reportNote = '';
  final List<PlatformFile> _uploadedFiles = [];

  @override
  void initState() {
    super.initState();
    _parseAttachments(widget.progress.evidencePhotos);
    _reportNote = widget.progress.reportNote;
  }

  @override
  void didUpdateWidget(covariant MilestoneProgressItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress.evidencePhotos != widget.progress.evidencePhotos) {
      _parseAttachments(widget.progress.evidencePhotos);
    }
    if (oldWidget.progress.reportNote != widget.progress.reportNote) {
      _reportNote = widget.progress.reportNote;
    }
  }

  void _parseAttachments(List<String> attachments) {
    _localPhotos = [];
    _uploadedFiles.clear();
    _photoLocations.clear();

    LocationMetadata? dbLocation;
    if (widget.progress.latitude != null && widget.progress.longitude != null) {
      dbLocation = LocationMetadata(
        latitude: widget.progress.latitude.toString(),
        longitude: widget.progress.longitude.toString(),
        jalan: widget.progress.uploadAddress ?? 'Koordinat Terdeteksi',
        kelurahan: '',
        kecamatan: '',
        kabupaten: '',
        provinsi: '',
        negara: '',
      );
    }

    for (var attachment in attachments) {
      final ext = attachment.toLowerCase();
      if (ext.endsWith('.pdf') ||
          ext.endsWith('.doc') ||
          ext.endsWith('.docx') ||
          ext.endsWith('.xls') ||
          ext.endsWith('.xlsx')) {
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
        _uploadedFiles.add(
          PlatformFile(name: decodedName, size: 0, path: attachment),
        );
      } else {
        _localPhotos.add(attachment);
        if (dbLocation != null) {
          _photoLocations[attachment] = dbLocation;
        }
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
              'Foto bukti progres berhasil diambil!\nKoordinat: Lat: ${coords.latitude}, Lng: ${coords.longitude}',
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
    return GlobalCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.zero,
      backgroundColor: AppColors.surface,
      borderRadius: 12.0,
      borderColor: AppColors.primaryUltraGrey,
      borderWidth: 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Progress
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.progress.title,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.progress.description,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(widget.incrementPercentage * 100).round()}%',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, color: AppColors.primaryLightGrey),

          // Bukti Foto / Upload Area
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.progress.percentage > 0) ...[
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final photoCount = _localPhotos.length;
                      final fileCount = _uploadedFiles.length;

                      String summaryText = 'Belum ada bukti';
                      if (photoCount > 0 && fileCount > 0) {
                        summaryText =
                            '$photoCount Foto, $fileCount Dokumen terlampir';
                      } else if (photoCount > 0) {
                        summaryText = '$photoCount Foto terlampir';
                      } else if (fileCount > 0) {
                        summaryText = '$fileCount Dokumen terlampir';
                      } else if (_reportNote.trim().isNotEmpty) {
                        summaryText = 'Terdapat catatan laporan';
                      }

                      final isSelesai =
                          widget.progress.paymentStatus == 'LUNAS';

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
                              final milestoneFromProgress = MilestoneEntity(
                                id: widget.progress.id,
                                title: widget.progress.title,
                                description: widget.progress.description,
                                status: isSelesai ? 'SELESAI' : 'MENUNGGU',
                                isConstruction: false,
                                paymentAmount: widget.progress.paymentAmount,
                                paymentStatus: widget.progress.paymentStatus,
                                evidencePhotos: widget.progress.evidencePhotos,
                                completionPercentage:
                                    widget.progress.percentage,
                              );
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MilestoneProofPage(
                                    milestone: milestoneFromProgress,
                                    projectLocation: widget.projectLocation,
                                    initialLocalPhotos: _localPhotos,
                                    initialPhotoLocations: _photoLocations,
                                    initialReportNote: _reportNote,
                                    initialUploadedFiles: _uploadedFiles,
                                    isReadOnly: isSelesai,
                                    isFromProgress: true,
                                    onSave:
                                        (
                                          updatedPhotos,
                                          updatedLocations,
                                          note,
                                          files,
                                          percentage,
                                        ) async {
                                          if (isSelesai) return;

                                          setState(() {
                                            _localPhotos = List<String>.from(
                                              updatedPhotos,
                                            );
                                            _photoLocations.clear();
                                            _photoLocations.addAll(
                                              updatedLocations,
                                            );
                                            _reportNote = note;
                                            _uploadedFiles.clear();
                                            _uploadedFiles.addAll(files);
                                          });

                                          // Simpan ke database Supabase
                                          try {
                                            final supabaseClient =
                                                Supabase.instance.client;
                                            // adminClient removed
                                            List<String> combinedEvidence =
                                                List<String>.from(
                                                  updatedPhotos,
                                                );
                                            for (var file in files) {
                                              combinedEvidence.add(
                                                file.path ?? file.name,
                                              );
                                            }


                                            final uploadedUrls = <String>[];
                                            for (var path in combinedEvidence) {
                                              if (!path.startsWith('http://') &&
                                                  !path.startsWith(
                                                    'https://',
                                                  ) &&
                                                  path.startsWith('/')) {
                                                final file = io.File(path);
                                                if (file.existsSync()) {
                                                  if (file.lengthSync() >
                                                      2 * 1024 * 1024) {
                                                    if (context.mounted) {
                                                      ScaffoldMessenger.of(
                                                        context,
                                                      ).showSnackBar(
                                                        const SnackBar(
                                                          content: Text(
                                                            'Gagal: Ukuran file/foto tidak boleh melebihi 2MB.',
                                                          ),
                                                          backgroundColor:
                                                              Colors.redAccent,
                                                        ),
                                                      );
                                                    }
                                                    return;
                                                  }
                                                  final fileName =
                                                      generateFormattedFileName(
                                                        path,
                                                      );
                                                  final storagePath =
                                                      'milestone_proofs/$fileName';
                                                  await supabaseClient.storage
                                                      .from('storage_public')
                                                      .upload(
                                                        storagePath,
                                                        file,
                                                      );
                                                  uploadedUrls.add(storagePath);
                                                } else {
                                                  uploadedUrls.add(path);
                                                }
                                              } else {
                                                uploadedUrls.add(path);
                                              }
                                            }

                                            final firstPhotoLocation =
                                                updatedLocations
                                                    .values
                                                    .firstOrNull;
                                            final currentUserId = supabaseClient
                                                .auth
                                                .currentUser
                                                ?.id;

                                            final result = await supabaseClient
                                                .from('milestone_progresses')
                                                .update({
                                                  'evidence_photos':
                                                      uploadedUrls,
                                                  'report_notes': note,
                                                  'latitude':
                                                      firstPhotoLocation
                                                              ?.latitude !=
                                                          null
                                                      ? double.tryParse(
                                                          firstPhotoLocation!
                                                              .latitude,
                                                        )
                                                      : null,
                                                  'longitude':
                                                      firstPhotoLocation
                                                              ?.longitude !=
                                                          null
                                                      ? double.tryParse(
                                                          firstPhotoLocation!
                                                              .longitude,
                                                        )
                                                      : null,
                                                  'upload_address':
                                                      firstPhotoLocation
                                                          ?.formattedAddress,
                                                  'status': 'under_review',
                                                  'payment_status': 'MENUNGGU',
                                                  if (currentUserId != null)
                                                    'reported_by':
                                                        currentUserId,
                                                  'updated_at': DateTime.now()
                                                      .toUtc()
                                                      .toIso8601String(),
                                                })
                                                .eq('id', widget.progress.id)
                                                .select();
                                                
                                            debugPrint('UPDATE RESULT: $result');
                                            
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(
                                                  content: Text('Bukti progres berhasil disimpan!'),
                                                  backgroundColor: Colors.green,
                                                ),
                                              );
                                              // Call the callback to trigger bloc reload
                                              widget.onSaveProof?.call(
                                                uploadedUrls,
                                                note,
                                                widget.progress.percentage,
                                                firstPhotoLocation,
                                              );
                                            }
                                          } catch (e) {
                                            debugPrint(
                                              'Gagal menyimpan bukti progres: $e',
                                            );
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(
                                                  content: Text('Gagal menyimpan bukti progres: $e'),
                                                  backgroundColor: Colors.redAccent,
                                                ),
                                              );
                                            }
                                          }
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
                                  isSelesai
                                      ? 'Lihat Bukti Pengerjaan'
                                      : 'Update Progres',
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
                    },
                  ),
                ],
              ],
            ),
          ),

          // Pembayaran & Edit Button
          Container(
            width: double.infinity,
            color: AppColors.surfaceCream,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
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
                                  'Pembayaran ${widget.progress.title}',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              BadgeWidget(
                                text: widget.progress.paymentStatus,
                                textColor:
                                    widget.progress.paymentStatus == 'LUNAS'
                                    ? AppColors.success
                                    : AppColors.textLight,
                                backgroundColor:
                                    widget.progress.paymentStatus == 'LUNAS'
                                    ? AppColors.successBackground
                                    : AppColors.primaryLight,
                                borderColor: Colors.transparent,
                                fontSize: 9,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            IdrFormatter.formatFull(
                              widget.progress.paymentAmount.toDouble(),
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
              ],
            ),
          ),
        ],
      ),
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
                      'Detail Bukti Foto Progres',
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

              // Action buttons (Delete if not lunas/completed)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    if (!photo.startsWith('assets/') &&
                        widget.progress.paymentStatus != 'LUNAS') ...[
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
                                content: Text(
                                  'Foto bukti progres berhasil dihapus',
                                ),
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
}
