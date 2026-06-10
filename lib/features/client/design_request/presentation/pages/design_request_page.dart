import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../../core/widgets/map_picker_page.dart';
import '../../../../../core/utils/geocoding_helper.dart';

import '../../../../../core/utils/date_formatter.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/snackbar_utils.dart';
import '../../../../../core/utils/screen_size.dart';
import '../../../../../core/widgets/global_app_bar.dart';
import '../../../../../core/widgets/global_text_field.dart';
import '../../../../../core/widgets/file_upload_widget.dart';
import '../../../../../core/widgets/main_button.dart';
import '../../../../../config/injection_container.dart';
import '../../domain/entities/design_request_entity.dart';
import '../bloc/design_request_bloc.dart';
import '../bloc/design_request_event.dart';
import '../bloc/design_request_state.dart';

class DesignRequestPageProvider extends StatelessWidget {
  const DesignRequestPageProvider({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<DesignRequestBloc>(),
      child: const DesignRequestPage(),
    );
  }
}

class DesignRequestPage extends StatefulWidget {
  const DesignRequestPage({super.key});

  @override
  State<DesignRequestPage> createState() => _DesignRequestPageState();
}

class _DesignRequestPageState extends State<DesignRequestPage> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _areaController = TextEditingController();
  final _heightController = TextEditingController();
  final _locationController = TextEditingController();
  final _budgetMinController = TextEditingController();
  final _budgetMaxController = TextEditingController();
  final FocusNode _budgetMinFocus = FocusNode();
  final FocusNode _budgetMaxFocus = FocusNode();

  double _budgetMin = 100000000.0; // default 100 million
  double _budgetMax = 2000000000.0; // default 2 billion
  double? _selectedLatitude;
  double? _selectedLongitude;
  String? _uploadedFileName;
  DateTime? _selectedDeadline;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _budgetMinController.text = _formatToRupiah(_budgetMin);
    _budgetMaxController.text = _formatToRupiah(_budgetMax);
    _budgetMinFocus.addListener(_onMinFocusLost);
    _budgetMaxFocus.addListener(_onMaxFocusLost);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _areaController.dispose();
    _heightController.dispose();
    _locationController.dispose();
    _budgetMinController.dispose();
    _budgetMaxController.dispose();
    _budgetMinFocus.removeListener(_onMinFocusLost);
    _budgetMaxFocus.removeListener(_onMaxFocusLost);
    _budgetMinFocus.dispose();
    _budgetMaxFocus.dispose();
    super.dispose();
  }

  double _sliderToBudget(double t) {
    if (t <= 0.3) {
      final ratio = t / 0.3;
      final val = 1000000.0 + (100000000.0 - 1000000.0) * ratio;
      return (val / 1000000).round() * 1000000.0;
    } else if (t <= 0.6) {
      final ratio = (t - 0.3) / 0.3;
      final val = 100000000.0 + (1000000000.0 - 100000000.0) * ratio;
      return (val / 10000000).round() * 10000000.0;
    } else {
      final ratio = (t - 0.6) / 0.4;
      final val = 1000000000.0 + (20000000000.0 - 1000000000.0) * ratio;
      return (val / 100000000).round() * 100000000.0;
    }
  }

  String _formatToRupiah(double value) {
    final formatter = NumberFormat.decimalPattern('id');
    return 'Rp ${formatter.format(value.toInt())}';
  }

  double _parseRupiah(String val) {
    final digits = val.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 0.0;
    return double.tryParse(digits) ?? 0.0;
  }

  void _onMinFocusLost() {
    if (!_budgetMinFocus.hasFocus) {
      _syncBudgetMin();
    }
  }

  void _onMaxFocusLost() {
    if (!_budgetMaxFocus.hasFocus) {
      _syncBudgetMax();
    }
  }

  void _syncBudgetMin() {
    double parsed = _parseRupiah(_budgetMinController.text);
    parsed = parsed.clamp(1000000.0, 20000000000.0);
    
    setState(() {
      _budgetMin = parsed;
      if (_budgetMin > _budgetMax) {
        _budgetMax = _budgetMin;
        _budgetMaxController.text = _formatToRupiah(_budgetMax);
      }
      _budgetMinController.text = _formatToRupiah(_budgetMin);
    });
  }

  void _syncBudgetMax() {
    double parsed = _parseRupiah(_budgetMaxController.text);
    parsed = parsed.clamp(1000000.0, 20000000000.0);
    
    setState(() {
      _budgetMax = parsed;
      if (_budgetMax < _budgetMin) {
        _budgetMin = _budgetMax;
        _budgetMinController.text = _formatToRupiah(_budgetMin);
      }
      _budgetMaxController.text = _formatToRupiah(_budgetMax);
    });
  }

  void _onBudgetMinChanged(String val) {
    final parsed = _parseRupiah(val);
    final formatted = _formatToRupiah(parsed);
    _budgetMinController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  void _onBudgetMaxChanged(String val) {
    final parsed = _parseRupiah(val);
    final formatted = _formatToRupiah(parsed);
    _budgetMaxController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  double _budgetToSlider(double budget) {
    if (budget <= 100000000.0) {
      final ratio = (budget - 1000000.0) / (100000000.0 - 1000000.0);
      return (ratio * 0.3).clamp(0.0, 0.3);
    } else if (budget <= 1000000000.0) {
      final ratio = (budget - 100000000.0) / (1000000000.0 - 100000000.0);
      return (0.3 + ratio * 0.3).clamp(0.3, 0.6);
    } else {
      final ratio = (budget - 1000000000.0) / (20000000000.0 - 1000000000.0);
      return (0.6 + ratio * 0.4).clamp(0.6, 1.0);
    }
  }

  String _getLocationDisplayText(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 'Lokasi belum ditentukan';
    if (trimmed.contains('(Lat:') && trimmed.contains('Lng:')) {
      final parts = trimmed.split(' (Lat:');
      final addr = parts[0].trim();
      if (addr.startsWith('Latitude:') || addr.isEmpty) {
        return '📍 Koordinat tersimpan';
      }
      return '📍 $addr';
    }
    if (trimmed.startsWith('Latitude:') || (trimmed.contains('Lat:') && trimmed.contains('Lng:'))) {
      return '📍 Koordinat tersimpan';
    }
    return '📍 $trimmed';
  }

  Future<void> _selectFromMap() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MapPickerPage(
          initialLatitude: _selectedLatitude,
          initialLongitude: _selectedLongitude,
        ),
      ),
    );

    if (!mounted) return;

    if (result != null && result is Map<String, dynamic>) {
      final double? lat = result['latitude'] as double?;
      final double? lng = result['longitude'] as double?;
      final String addr = result['address'] ?? '';

      setState(() {
        _selectedLatitude = lat;
        _selectedLongitude = lng;
        if (lat != null && lng != null) {
          if (addr.startsWith('Latitude:')) {
            _locationController.text = 'Latitude: ${lat.toStringAsFixed(6)}, Longitude: ${lng.toStringAsFixed(6)}';
          } else {
            _locationController.text = '$addr (Lat: ${lat.toStringAsFixed(6)}, Lng: ${lng.toStringAsFixed(6)})';
          }
        } else {
          _locationController.text = addr;
        }
      });
    }
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _isLocating = true;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        SnackbarUtils.showError('Layanan lokasi dinonaktifkan.');
        setState(() => _isLocating = false);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          SnackbarUtils.showError('Akses lokasi ditolak.');
          setState(() => _isLocating = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        SnackbarUtils.showError('Akses lokasi ditolak secara permanen. Buka pengaturan aplikasi.');
        await Geolocator.openAppSettings();
        setState(() => _isLocating = false);
        return;
      }

      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      if (!mounted) return;

      final double lat = position.latitude;
      final double lng = position.longitude;
      if (lat < -90.0 || lat > 90.0 || lng < -180.0 || lng > 180.0) {
        SnackbarUtils.showError('Koordinat GPS tidak valid.');
        setState(() => _isLocating = false);
        return;
      }

      final String result = await GeocodingHelper.reverseGeocode(lat, lng);
      if (!mounted) return;

      setState(() {
        _selectedLatitude = lat;
        _selectedLongitude = lng;
        if (result.startsWith('Latitude:')) {
          _locationController.text = 'Latitude: ${lat.toStringAsFixed(6)}, Longitude: ${lng.toStringAsFixed(6)}';
        } else {
          _locationController.text = '$result (Lat: ${lat.toStringAsFixed(6)}, Lng: ${lng.toStringAsFixed(6)})';
        }
      });
      SnackbarUtils.showSuccess('Lokasi berhasil diambil!');
    } catch (e) {
      if (!mounted) return;
      SnackbarUtils.showError('Gagal mendapatkan lokasi saat ini: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLocating = false;
        });
      }
    }
  }

  void _submit() {
    _syncBudgetMin();
    _syncBudgetMax();
    // Basic validation
    if (_titleController.text.trim().isEmpty ||
        _descriptionController.text.trim().isEmpty ||
        _areaController.text.trim().isEmpty ||
        _locationController.text.trim().isEmpty ||
        _selectedDeadline == null) {
      SnackbarUtils.showError('Mohon lengkapi semua kolom wajib');
      return;
    }

    if (_budgetMin > _budgetMax) {
      SnackbarUtils.showError('Budget minimum tidak boleh lebih besar dari budget maksimum');
      return;
    }

    final double? area = double.tryParse(_areaController.text.trim());
    final double? height = double.tryParse(_heightController.text.trim());

    if (area == null) {
      SnackbarUtils.showError('Format angka luas bangunan tidak valid');
      return;
    }

    final entity = DesignRequestEntity(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      buildingAreaM2: area,
      buildingHeight: height,
      location: _locationController.text.trim(),
      budgetMin: _budgetMin,
      budgetMax: _budgetMax,
      deadline: _selectedDeadline,
      referenceFileUrls: _uploadedFileName != null ? [_uploadedFileName!] : [],
    );

    context.read<DesignRequestBloc>().add(SubmitDesignRequestEvent(entity));
  }

  Future<void> _pickDeadline(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDeadline ?? now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 2)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: AppColors.surface,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDeadline = picked;
      });
    }
  }

  Widget _buildBudgetRangeSlider(bool isLoading) {
    final formatter = NumberFormat.decimalPattern('id');
    final minFormatted = formatter.format(_budgetMin.toInt());
    final maxFormatted = formatter.format(_budgetMax.toInt());
    final paddingVal = context.widthPct(0.04).clamp(12.0, 16.0);
    final spacingVal = context.heightPct(0.015).clamp(8.0, 12.0);

    // Guard slider values to prevent values.start > values.end crash assertions
    final double startVal = _budgetToSlider(_budgetMin);
    final double endVal = _budgetToSlider(_budgetMax);
    final double safeStart = startVal.clamp(0.0, 1.0);
    final double safeEnd = endVal.clamp(safeStart, 1.0);

    return Container(
      padding: EdgeInsets.all(paddingVal),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rentang Anggaran',
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: spacingVal),
          Center(
            child: Text(
              'Rp $minFormatted - Rp $maxFormatted',
              style: AppTextStyles.bodyLarge.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          SizedBox(height: spacingVal),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: context.heightPct(0.005).clamp(2.0, 4.0),
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.border,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withValues(alpha: 0.15),
              valueIndicatorColor: AppColors.primary,
            ),
            child: RangeSlider(
              values: RangeValues(safeStart, safeEnd),
              min: 0.0,
              max: 1.0,
              onChanged: isLoading
                  ? null
                  : (RangeValues values) {
                      setState(() {
                        _budgetMin = _sliderToBudget(values.start);
                        _budgetMax = _sliderToBudget(values.end);
                        
                        _budgetMinController.text = _formatToRupiah(_budgetMin);
                        _budgetMaxController.text = _formatToRupiah(_budgetMax);
                      });
                    },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Rp 1 Jt', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
              Text('Rp 1 M', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
              Text('Rp 20 Milyar', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Budget Minimum',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _budgetMinController,
                      focusNode: _budgetMinFocus,
                      keyboardType: TextInputType.number,
                      enabled: !isLoading,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: AppColors.primary),
                        ),
                      ),
                      style: AppTextStyles.bodyMedium,
                      onChanged: _onBudgetMinChanged,
                      onEditingComplete: _syncBudgetMin,
                      onSubmitted: (_) => _syncBudgetMin(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Budget Maximum',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _budgetMaxController,
                      focusNode: _budgetMaxFocus,
                      keyboardType: TextInputType.number,
                      enabled: !isLoading,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: AppColors.primary),
                        ),
                      ),
                      style: AppTextStyles.bodyMedium,
                      onChanged: _onBudgetMaxChanged,
                      onEditingComplete: _syncBudgetMax,
                      onSubmitted: (_) => _syncBudgetMax(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLocationSection(bool isLoading) {
    final paddingVal = context.widthPct(0.04).clamp(12.0, 16.0);
    final spacingVal = context.heightPct(0.015).clamp(8.0, 12.0);
    final iconSize = context.widthPct(0.06).clamp(18.0, 24.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(paddingVal),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.mapPin, color: AppColors.primary, size: iconSize),
              SizedBox(width: spacingVal),
              Expanded(
                child: Text(
                  _getLocationDisplayText(_locationController.text),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: _locationController.text.isNotEmpty
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: _locationController.text.isNotEmpty
                        ? FontWeight.w500
                        : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: spacingVal),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isLoading ? null : _selectFromMap,
                icon: Icon(LucideIcons.map, size: context.widthPct(0.05).clamp(14.0, 18.0)),
                label: const Text('Pilih di Peta'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                  padding: EdgeInsets.symmetric(vertical: context.heightPct(0.015).clamp(10.0, 14.0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            SizedBox(width: spacingVal),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isLoading || _isLocating ? null : _useCurrentLocation,
                icon: _isLocating
                    ? SizedBox(
                        width: context.widthPct(0.04).clamp(12.0, 16.0),
                        height: context.widthPct(0.04).clamp(12.0, 16.0),
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : Icon(LucideIcons.locate, size: context.widthPct(0.05).clamp(14.0, 18.0)),
                label: Text(_isLocating ? 'Memproses...' : 'Lokasi Saya'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                  padding: EdgeInsets.symmetric(vertical: context.heightPct(0.015).clamp(10.0, 14.0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLabel(String text, {bool isRequired = true}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, top: 16.0),
      child: RichText(
        text: TextSpan(
          text: text,
          style: AppTextStyles.bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          children: [
            if (isRequired)
              TextSpan(
                text: ' *',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.redAccent,
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    );

    final horizontalPadding = context.widthPct(0.05).clamp(16.0, 24.0);
    final elementSpacing = context.widthPct(0.04).clamp(12.0, 16.0);

    return BlocListener<DesignRequestBloc, DesignRequestState>(
      listener: (context, state) {
        if (state is DesignRequestSuccess) {
          SnackbarUtils.showSuccess('Permintaan desain berhasil dibuat!');
          context.pop();
        } else if (state is DesignRequestFailure) {
          SnackbarUtils.showError('Terjadi kesalahan');
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: const GlobalAppBar(
          title: 'Permintaan Desain Baru',
          showBackButton: true,
          centerTitle: true,
        ),
        body: SafeArea(
          child: BlocBuilder<DesignRequestBloc, DesignRequestState>(
            builder: (context, state) {
              final isLoading = state is DesignRequestLoading;

              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontalPadding,
                        vertical: 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Judul Proyek'),
                          GlobalTextField(
                            controller: _titleController,
                            hintText: 'Contoh: Desain Rumah Minimalis 2 Lantai',
                            enabled: !isLoading,
                            border: primaryBorder,
                          ),

                          _buildLabel('Deskripsi'),
                          GlobalTextField(
                            controller: _descriptionController,
                            hintText:
                                'Jelaskan kebutuhan desain Anda secara detail',
                            maxLines: 4,
                            enabled: !isLoading,
                            border: primaryBorder,
                          ),

                          _buildLabel('Lokasi Proyek'),
                          _buildLocationSection(isLoading),

                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Luas Bangunan (m2)'),
                                    GlobalTextField(
                                      controller: _areaController,
                                      hintText: '100',
                                      keyboardType: TextInputType.number,
                                      enabled: !isLoading,
                                      border: primaryBorder,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: elementSpacing),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel(
                                      'Tinggi Bangunan (m)',
                                      isRequired: false,
                                    ),
                                    GlobalTextField(
                                      controller: _heightController,
                                      hintText: '6',
                                      keyboardType: TextInputType.number,
                                      enabled: !isLoading,
                                      border: primaryBorder,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),
                          _buildBudgetRangeSlider(isLoading),

                          _buildLabel('Batas Waktu Pengerjaan'),
                          GestureDetector(
                            onTap: () => _pickDeadline(context),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.primary, width: 1.5),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    _selectedDeadline != null
                                        ? DateFormatter.formatDate(_selectedDeadline!)
                                        : 'Pilih Tanggal',
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: _selectedDeadline != null
                                          ? AppColors.textPrimary
                                          : AppColors.textPrimary.withOpacity(0.6),
                                      fontWeight: _selectedDeadline != null
                                          ? FontWeight.w500
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),
                          FileUploadWidget(
                            label: 'Dokumen Referensi / Sketsa',
                            fileName: _uploadedFileName,
                            isRequired: false,
                            onFileChanged: (val) {
                              setState(() {
                                _uploadedFileName = val;
                              });
                            },
                          ),
                          const SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Button Area
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontalPadding,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.shadowDark.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: isLoading
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                              ),
                            )
                          : MainButton(
                              text: 'Kirim Permintaan',
                              onPressed: _submit,
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    final numericString = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (numericString.isEmpty) return newValue.copyWith(text: '');

    final intValue = int.parse(numericString);

    final formatter = NumberFormat.decimalPattern('id');
    final String newText = formatter.format(intValue);

    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}
