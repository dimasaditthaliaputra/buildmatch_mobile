import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/snackbar_utils.dart';
import '../utils/geocoding_helper.dart';
import 'global_app_bar.dart';
import 'main_button.dart';

class MapPickerPage extends StatefulWidget {
  final double? initialLatitude;
  final double? initialLongitude;

  const MapPickerPage({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
  });

  @override
  State<MapPickerPage> createState() => _MapPickerPageState();
}

class _MapPickerPageState extends State<MapPickerPage> {
  late double _latitude;
  late double _longitude;
  String _address = 'Memuat alamat...';
  bool _isLoading = false;
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Default Malang if null
    _latitude = widget.initialLatitude ?? -7.983908;
    _longitude = widget.initialLongitude ?? 112.621391;
    _reverseGeocode();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reverseGeocode() async {
    setState(() {
      _isLoading = true;
    });

    final String result = await GeocodingHelper.reverseGeocode(_latitude, _longitude);

    if (!mounted) return;

    setState(() {
      _address = result;
      _isLoading = false;
    });
  }

  Future<void> _searchLocation() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
    });

    try {
      final List<LocationResult> locations = await GeocodingHelper.searchLocation(query);
      if (!mounted) return;
      if (locations.isNotEmpty) {
        final loc = locations.first;
        setState(() {
          _latitude = loc.latitude;
          _longitude = loc.longitude;
        });
        await _reverseGeocode();
      } else {
        SnackbarUtils.showError('Lokasi tidak ditemukan');
      }
    } catch (e) {
      if (!mounted) return;
      SnackbarUtils.showError('Gagal mencari lokasi: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoading = true;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        SnackbarUtils.showError('Layanan lokasi dinonaktifkan.');
        setState(() => _isLoading = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          SnackbarUtils.showError('Akses lokasi ditolak.');
          setState(() => _isLoading = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        SnackbarUtils.showError('Akses lokasi ditolak secara permanen. Buka pengaturan aplikasi.');
        await Geolocator.openAppSettings();
        setState(() => _isLoading = false);
        return;
      }

      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      if (!mounted) return;

      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });

      await _reverseGeocode();
    } catch (e) {
      if (!mounted) return;
      SnackbarUtils.showError('Gagal mendapatkan lokasi saat ini: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Pilih di Peta',
        showBackButton: true,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // Styled Vector Map View (Interactive via gestures)
          GestureDetector(
            onPanUpdate: (details) {
              setState(() {
                // Adjust coords based on drag delta
                _latitude -= details.delta.dy * 0.00002;
                _longitude += details.delta.dx * 0.00002;
              });
            },
            onPanEnd: (details) {
              _reverseGeocode();
            },
            child: CustomPaint(
              size: Size.infinite,
              painter: MapGridPainter(
                latitude: _latitude,
                longitude: _longitude,
              ),
            ),
          ),

          // Central Map Marker (Static visual pin in center of screen)
          IgnorePointer(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    LucideIcons.mapPin,
                    color: AppColors.primary,
                    size: 40,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 12,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20), // offset pin center
                ],
              ),
            ),
          ),

          // Search Bar overlay at the top
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: AppTextStyles.bodyMedium,
                      decoration: InputDecoration(
                        hintText: 'Cari lokasi atau alamat...',
                        hintStyle: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _searchLocation(),
                    ),
                  ),
                  if (_isSearching)
                    const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else
                    IconButton(
                      icon: const Icon(LucideIcons.search, color: AppColors.primary),
                      onPressed: _searchLocation,
                    ),
                ],
              ),
            ),
          ),

          // Floating Action Buttons (Current Location)
          Positioned(
            bottom: 210,
            right: 16,
            child: FloatingActionButton(
              onPressed: _getCurrentLocation,
              backgroundColor: AppColors.surface,
              mini: true,
              child: const Icon(
                LucideIcons.locate,
                color: AppColors.primary,
              ),
            ),
          ),

          // Details Panel at bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(LucideIcons.mapPin, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Lokasi Terpilih',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 50,
                    child: _isLoading
                        ? const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            ),
                          )
                        : Text(
                            _address,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              height: 1.4,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: MainButton(
                      text: 'Pilih Lokasi Ini',
                      onPressed: () {
                        final addressToReturn = (_address == 'Memuat alamat...' || _address.isEmpty)
                            ? 'Latitude: ${_latitude.toStringAsFixed(6)}, Longitude: ${_longitude.toStringAsFixed(6)}'
                            : _address;
                        Navigator.of(context).pop({
                          'latitude': _latitude,
                          'longitude': _longitude,
                          'address': addressToReturn,
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MapGridPainter extends CustomPainter {
  final double latitude;
  final double longitude;

  MapGridPainter({
    required this.latitude,
    required this.longitude,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Fill background with light styled land color (e.g. HSL soft cream/white)
    final Paint bgPaint = Paint()..color = const Color(0xFFF7F9FB);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final Paint gridPaint = Paint()
      ..color = const Color(0xFFE5E9EE)
      ..strokeWidth = 1.0;

    // Draw styled grid representing coordinates
    const double step = 60.0;
    
    // Offset grid based on coordinates to make it feel "moving"
    final double offsetX = (longitude * 50000) % step;
    final double offsetY = (-latitude * 50000) % step;

    for (double x = offsetX; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = offsetY; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Draw stylized design map graphics like rivers or green areas using coordinates
    final Paint riverPaint = Paint()
      ..color = const Color(0xFFD3E5FF)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final Path riverPath = Path();
    // Simulate river flowing
    riverPath.moveTo(-50 + offsetX, size.height * 0.3 + offsetY);
    riverPath.quadraticBezierTo(
      size.width * 0.4 + offsetX,
      size.height * 0.2 + offsetY,
      size.width + 50 + offsetX,
      size.height * 0.6 + offsetY,
    );
    canvas.drawPath(riverPath, riverPaint);

    // Draw some stylized park circles
    final Paint parkPaint = Paint()
      ..color = const Color(0xFFE2F0D9)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.2 + offsetX, size.height * 0.7 + offsetY),
      80,
      parkPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.85 + offsetX, size.height * 0.15 + offsetY),
      60,
      parkPaint,
    );

    // Draw some grid road paths
    final Paint roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Horizontal roads
    canvas.drawLine(
      Offset(0, size.height * 0.5 + offsetY),
      Offset(size.width, size.height * 0.5 + offsetY),
      roadPaint,
    );
    
    // Vertical roads
    canvas.drawLine(
      Offset(size.width * 0.55 + offsetX, 0),
      Offset(size.width * 0.55 + offsetX, size.height),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant MapGridPainter oldDelegate) {
    return oldDelegate.latitude != latitude || oldDelegate.longitude != longitude;
  }
}
