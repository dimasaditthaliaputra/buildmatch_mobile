import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_map/flutter_map.dart';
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

class _MapPickerPageState extends State<MapPickerPage> with TickerProviderStateMixin {
  late double _latitude;
  late double _longitude;
  String _address = 'Memuat alamat...';
  bool _isLoading = false;
  bool _isSearching = false;
  bool _isAutocompleteLoading = false;
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();
  
  Timer? _debounceTimer;
  List<LocationResult> _suggestions = [];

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
    _debounceTimer?.cancel();
    _searchController.dispose();
    _mapController.dispose();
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

  void _onSearchChanged(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();

    if (query.trim().isEmpty) {
      setState(() {
        _suggestions = [];
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 400), () async {
      setState(() {
        _isAutocompleteLoading = true;
      });
      try {
        final results = await GeocodingHelper.searchLocation(query);
        if (!mounted) return;
        setState(() {
          _suggestions = results;
        });
      } catch (e) {
        debugPrint('Autocomplete search error: $e');
      } finally {
        if (mounted) {
          setState(() {
            _isAutocompleteLoading = false;
          });
        }
      }
    });
  }

  Future<void> _searchLocation() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _suggestions = []; // Clear suggestions list on submit
    });

    try {
      final List<LocationResult> locations = await GeocodingHelper.searchLocation(query);
      if (!mounted) return;
      if (locations.isNotEmpty) {
        final loc = locations.first;
        final target = LatLng(loc.latitude, loc.longitude);
        setState(() {
          _latitude = loc.latitude;
          _longitude = loc.longitude;
        });
        _animatedMapMove(target, 16.0);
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

  void _selectSuggestion(LocationResult loc) {
    final target = LatLng(loc.latitude, loc.longitude);
    setState(() {
      _latitude = loc.latitude;
      _longitude = loc.longitude;
      _address = loc.displayName;
      _searchController.text = loc.displayName;
      _suggestions = [];
    });
    _animatedMapMove(target, 16.0);
    _reverseGeocode();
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

      final target = LatLng(position.latitude, position.longitude);
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });

      _animatedMapMove(target, 16.0);
      await _reverseGeocode();
    } catch (e) {
      if (!mounted) return;
      SnackbarUtils.showError('Gagal mendapatkan lokasi saat ini: $e');
      setState(() => _isLoading = false);
    }
  }

  void _updateLocation(LatLng point) {
    setState(() {
      _latitude = point.latitude;
      _longitude = point.longitude;
    });
    _reverseGeocode();
  }

  void _animatedMapMove(LatLng destLocation, double destZoom) {
    final latTween = Tween<double>(begin: _latitude, end: destLocation.latitude);
    final lngTween = Tween<double>(begin: _longitude, end: destLocation.longitude);
    final zoomTween = Tween<double>(begin: _mapController.camera.zoom, end: destZoom);

    final controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    final Animation<double> animation = CurvedAnimation(
      parent: controller,
      curve: Curves.fastOutSlowIn,
    );

    controller.addListener(() {
      if (!mounted) return;
      _mapController.move(
        LatLng(latTween.evaluate(animation), lngTween.evaluate(animation)),
        zoomTween.evaluate(animation),
      );
    });

    animation.addStatusListener((status) {
      if (status == AnimationStatus.completed || status == AnimationStatus.dismissed) {
        controller.dispose();
      }
    });

    controller.forward();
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
      body: SafeArea(
        child: Stack(
          children: [
            // Interactive OSM Map View
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: LatLng(_latitude, _longitude),
                initialZoom: 16.0,
                minZoom: 3.0,
                maxZoom: 19.0,
                onTap: (tapPosition, point) {
                  _updateLocation(point);
                },
                onLongPress: (tapPosition, point) {
                  _updateLocation(point);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.buildmatch.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(_latitude, _longitude),
                      width: 50.0,
                      height: 50.0,
                      alignment: Alignment.topCenter,
                      child: const Icon(
                        LucideIcons.mapPin,
                        color: AppColors.primary,
                        size: 40,
                      ),
                    ),
                  ],
                ),
              ],
            ),
        
            // Search Bar overlay at the top with debounced suggestions dropdown
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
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
                            onChanged: _onSearchChanged,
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
                        if (_isSearching || _isAutocompleteLoading)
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
                  if (_suggestions.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      constraints: const BoxConstraints(maxHeight: 250),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _suggestions.length,
                        separatorBuilder: (context, index) => const Divider(
                          height: 1,
                          color: AppColors.border,
                        ),
                        itemBuilder: (context, index) {
                          final suggestion = _suggestions[index];
                          return ListTile(
                            leading: const Icon(
                              LucideIcons.mapPin,
                              color: AppColors.primary,
                              size: 18,
                            ),
                            title: Text(
                              suggestion.displayName,
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            dense: true,
                            onTap: () => _selectSuggestion(suggestion),
                          );
                        },
                      ),
                    ),
                ],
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
        
            // Details Panel at bottom with live coordinate readings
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
                      height: 60,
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
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    _address,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textPrimary,
                                      height: 1.4,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Lat: ${_latitude.toStringAsFixed(6)}, Lng: ${_longitude.toStringAsFixed(6)}',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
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
      ),
    );
  }
}
