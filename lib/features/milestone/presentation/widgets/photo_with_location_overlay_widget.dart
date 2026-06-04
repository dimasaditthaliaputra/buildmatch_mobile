import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';

class LocationMetadata {
  final String latitude;
  final String longitude;
  final String jalan;
  final String kelurahan;
  final String kecamatan;
  final String kabupaten;
  final String provinsi;
  final String negara;

  const LocationMetadata({
    required this.latitude,
    required this.longitude,
    required this.jalan,
    required this.kelurahan,
    required this.kecamatan,
    required this.kabupaten,
    required this.provinsi,
    required this.negara,
  });

  String get formattedCoordinates => 'Lat: $latitude, Lng: $longitude';
  String get formattedAddress =>
      '$jalan, Kel. $kelurahan, Kec. $kecamatan, Kab/Kota. $kabupaten, Prov. $provinsi, $negara';
}

class PhotoWithLocationOverlayWidget extends StatelessWidget {
  final String photoPath;
  final LocationMetadata? location;
  final double width;
  final double height;
  final bool isThumbnail;
  final VoidCallback? onTap;

  const PhotoWithLocationOverlayWidget({
    super.key,
    required this.photoPath,
    this.location,
    required this.width,
    required this.height,
    this.isThumbnail = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAsset = photoPath.startsWith('assets/');
    bool isNetwork = photoPath.startsWith('http://') || photoPath.startsWith('https://');
    String finalPath = photoPath;

    // If it's not an asset, not a full network URL, and not an absolute local path,
    // we assume it's a Supabase storage path (e.g. 'milestone_proofs/...').
    if (!isAsset && !isNetwork && !photoPath.startsWith('/')) {
      try {
        finalPath = Supabase.instance.client.storage.from('storage_public').getPublicUrl(photoPath);
        isNetwork = true;
      } catch (e) {
        debugPrint('Error getting public URL: $e');
      }
    }

    Widget imageWidget;
    
    if (isAsset) {
      imageWidget = Image.asset(
        finalPath,
        width: width,
        height: height,
        fit: isThumbnail ? BoxFit.cover : BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Container(
          width: width,
          height: height,
          color: AppColors.primary,
          child: const Icon(Icons.broken_image, color: Colors.white),
        ),
      );
    } else if (isNetwork) {
      imageWidget = Image.network(
        finalPath,
        width: width,
        height: height,
        fit: isThumbnail ? BoxFit.cover : BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Container(
          width: width,
          height: height,
          color: AppColors.primary,
          child: const Icon(Icons.broken_image, color: Colors.white),
        ),
      );
    } else {
      imageWidget = Image.file(
        File(finalPath),
        width: width,
        height: height,
        fit: isThumbnail ? BoxFit.cover : BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => Container(
          width: width,
          height: height,
          color: AppColors.primary,
          child: const Icon(Icons.broken_image, color: Colors.white),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          children: [
            imageWidget,
            if (location != null)
              isThumbnail
                  ? _buildThumbnailOverlay()
                  : _buildFullWatermarkOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnailOverlay() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.8),
            ],
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_on,
              color: Colors.redAccent,
              size: 10,
            ),
            SizedBox(width: 1),
            Text(
              'GPS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 8,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullWatermarkOverlay() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.85),
            ],
          ),
        ),
        padding: const EdgeInsets.all(8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.location_on,
                color: Colors.redAccent,
                size: 18,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    location!.formattedCoordinates,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(color: Colors.black, blurRadius: 2),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    location!.formattedAddress,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 9,
                      height: 1.3,
                      shadows: [
                        Shadow(color: Colors.black, blurRadius: 2),
                      ],
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
