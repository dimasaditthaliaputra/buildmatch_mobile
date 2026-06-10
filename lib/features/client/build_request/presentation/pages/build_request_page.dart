import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:geolocator/geolocator.dart';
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
import '../../../../../core/widgets/map_picker_page.dart';
import '../../../../../config/injection_container.dart';
import '../../domain/entities/build_request_entity.dart';
import '../bloc/build_request_bloc.dart';
import '../bloc/build_request_event.dart';
import '../bloc/build_request_state.dart';

class BuildRequestPageProvider extends StatelessWidget {
  const BuildRequestPageProvider({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<BuildRequestBloc>(),
      child: const BuildRequestPage(),
    );
  }
}

class BuildRequestPage extends StatefulWidget {
  const BuildRequestPage({super.key});

  @override
  State<BuildRequestPage> createState() => _BuildRequestPageState();
}

class _BuildRequestPageState extends State<BuildRequestPage> {
  final PageController _pageController = PageController();
  int _currentStep = 0;

  // Step 1
  final _titleController = TextEditingController();
  final _budgetMinController = TextEditingController();
  final _budgetMaxController = TextEditingController();
  final FocusNode _budgetMinFocus = FocusNode();
  final FocusNode _budgetMaxFocus = FocusNode();
  double _budgetMin = 100000000.0; // default 100 million
  double _budgetMax = 2000000000.0; // default 2 billion
  final List<String> _designFiles = [];

  // Step 2
  final _locationController = TextEditingController();
  double? _selectedLatitude;
  double? _selectedLongitude;
  final _areaController = TextEditingController();
  final _heightController = TextEditingController();
  DateTime? _startDate;
  final _descriptionController = TextEditingController();
  final List<String> _permitFiles = [];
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
    _pageController.dispose();
    _titleController.dispose();
    _locationController.dispose();
    _areaController.dispose();
    _heightController.dispose();
    _descriptionController.dispose();
    _budgetMinController.dispose();
    _budgetMaxController.dispose();
    _budgetMinFocus.removeListener(_onMinFocusLost);
    _budgetMaxFocus.removeListener(_onMaxFocusLost);
    _budgetMinFocus.dispose();
    _budgetMaxFocus.dispose();
    super.dispose();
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

  void _nextStep() {
    _syncBudgetMin();
    _syncBudgetMax();
    if (_titleController.text.trim().isEmpty) {
      SnackbarUtils.showError('Lengkapi judul proyek');
      return;
    }
    if (_budgetMin > _budgetMax) {
      SnackbarUtils.showError('Budget minimum tidak boleh lebih besar dari budget maksimum');
      return;
    }
    setState(() => _currentStep = 1);
    _pageController.animateToPage(
      1,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _prevStep() {
    setState(() => _currentStep = 0);
    _pageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _saveDraft() {
    _syncBudgetMin();
    _syncBudgetMax();
    if (_budgetMin > _budgetMax) {
      SnackbarUtils.showError('Budget minimum tidak boleh lebih besar dari budget maksimum');
      return;
    }
    final entity = _buildEntity();
    context.read<BuildRequestBloc>().add(SaveDraftBuildRequestEvent(entity));
  }

  void _submit() {
    if (_locationController.text.trim().isEmpty ||
        _areaController.text.trim().isEmpty ||
        _startDate == null) {
      SnackbarUtils.showError('Lengkapi lokasi, luas, dan tanggal mulai');
      return;
    }
    if (_budgetMin > _budgetMax) {
      SnackbarUtils.showError('Budget minimum tidak boleh lebih besar dari budget maksimum');
      return;
    }

    final entity = _buildEntity();
    context.read<BuildRequestBloc>().add(SubmitBuildRequestEvent(entity));
  }

  BuildRequestEntity _buildEntity() {
    final area = double.tryParse(_areaController.text);
    final height = double.tryParse(_heightController.text);

    return BuildRequestEntity(
      title: _titleController.text.trim(),
      budgetMin: _budgetMin,
      budgetMax: _budgetMax,
      referenceFileUrls: [..._designFiles, ..._permitFiles],
      location: _locationController.text.trim(),
      buildingAreaM2: area,
      buildingHeight: height,
      startDate: _startDate,
      description: _descriptionController.text.trim(),
    );
  }

  Future<void> _pickStartDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now.add(const Duration(days: 7)),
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
            dialogTheme: DialogThemeData(
              backgroundColor: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _startDate = picked);
    }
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

  bool _isImage(String url) {
    final path = url.toLowerCase();
    return path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png') ||
        path.endsWith('.webp') ||
        path.endsWith('.gif');
  }

  Widget _buildFileChips(List<String> files, void Function(int) onRemove) {
    if (files.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12.0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: List.generate(files.length, (index) {
          final url = files[index];
          final decoded = Uri.decodeFull(url.split('/').last);
          final underscoreIndex = decoded.indexOf('_');
          final fileName = underscoreIndex != -1 && underscoreIndex < decoded.length - 1
              ? decoded.substring(underscoreIndex + 1)
              : decoded;

          final isImg = _isImage(url);
          final chipIcon = isImg ? LucideIcons.image : LucideIcons.fileText;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(chipIcon, size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    fileName,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => onRemove(index),
                  child: const Icon(LucideIcons.x, size: 16, color: Colors.redAccent),
                ),
              ],
            ),
          );
        }),
      ),
    );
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

  Widget _buildStep1(bool isLoading, InputBorder primaryBorder) {
    final paddingVal = context.widthPct(0.04).clamp(12.0, 16.0);
    final spacingVal = context.heightPct(0.015).clamp(8.0, 12.0);
    final headingSpacing = context.heightPct(0.03).clamp(18.0, 24.0);

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: context.widthPct(0.05),
        vertical: context.heightPct(0.025).clamp(16.0, 24.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Upload Desain Anda',
            style: AppTextStyles.heading2.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: spacingVal),
          Text(
            'Punya draft atau blueprint yang sudah jadi? Bagikan file Anda agar tim kami dapat menganalisis kebutuhan teknis proyek Anda dengan presisi.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          SizedBox(height: headingSpacing),
          
          Container(
            padding: EdgeInsets.all(paddingVal),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabel('Judul Proyek'),
                GlobalTextField(
                  controller: _titleController,
                  hintText: 'Contoh: Rumah Minimalis 2 Lantai',
                  enabled: !isLoading,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: spacingVal),
          _buildBudgetRangeSlider(isLoading),
          
          SizedBox(height: headingSpacing),
          _buildLabel('Upload File', isRequired: false),
          FileUploadWidget(
            label: '',
            fileName: null,
            fileExtension: 'mixed',
            isRequired: false,
            onFileChanged: (val) {
              if (val != null) {
                setState(() => _designFiles.add(val));
              }
            },
          ),
          _buildFileChips(_designFiles, (index) {
            setState(() => _designFiles.removeAt(index));
          }),
          SizedBox(height: context.heightPct(0.05).clamp(32.0, 48.0)),
        ],
      ),
    );
  }

  Widget _buildStep2(bool isLoading, InputBorder primaryBorder) {
    final paddingVal = context.widthPct(0.04).clamp(12.0, 16.0);
    final spacingVal = context.heightPct(0.015).clamp(8.0, 12.0);
    final elementSpacing = context.widthPct(0.04).clamp(12.0, 16.0);
    final iconSize = context.widthPct(0.06).clamp(18.0, 24.0);

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: context.widthPct(0.05),
        vertical: context.heightPct(0.025).clamp(16.0, 24.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel('Lokasi Proyek'),
          _buildLocationSection(isLoading),
          
          _buildLabel('Luas Bangunan (m2)'),
          GlobalTextField(
            controller: _areaController,
            hintText: '0',
            keyboardType: TextInputType.number,
            enabled: !isLoading,
            border: primaryBorder,
            suffixIcon: Padding(
              padding: EdgeInsets.all(context.widthPct(0.03).clamp(8.0, 12.0)),
              child: Text('m²', style: AppTextStyles.bodyMedium),
            ),
          ),
          
          _buildLabel('Tinggi Bangunan (m2)', isRequired: false),
          GlobalTextField(
            controller: _heightController,
            hintText: '0',
            keyboardType: TextInputType.number,
            enabled: !isLoading,
            border: primaryBorder,
            suffixIcon: Padding(
              padding: EdgeInsets.all(context.widthPct(0.03).clamp(8.0, 12.0)),
              child: Text('m²', style: AppTextStyles.bodyMedium),
            ),
          ),
          
          _buildLabel('Target Mulai'),
          GestureDetector(
            onTap: () => _pickStartDate(context),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: context.widthPct(0.04).clamp(12.0, 16.0),
                vertical: context.heightPct(0.018).clamp(10.0, 14.0),
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 1.5),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.calendar, size: context.widthPct(0.05).clamp(16.0, 20.0), color: AppColors.textSecondary),
                  SizedBox(width: spacingVal),
                  Text(
                    _startDate != null ? DateFormatter.formatDate(_startDate!) : 'mm/dd/yyyy',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: _startDate != null ? AppColors.textPrimary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          SizedBox(height: spacingVal),
          _buildLabel('Upload File Perizinan', isRequired: false),
          FileUploadWidget(
            label: '',
            fileName: null,
            fileExtension: 'mixed',
            isRequired: false,
            onFileChanged: (val) {
              if (val != null) {
                setState(() => _permitFiles.add(val));
              }
            },
          ),
          _buildFileChips(_permitFiles, (index) {
            setState(() => _permitFiles.removeAt(index));
          }),
          
          _buildLabel('Deskripsi Tambahan', isRequired: false),
          GlobalTextField(
            controller: _descriptionController,
            hintText: 'Sebutkan bahan-bahan spesifik, gaya yang disukai, atau batasan lokasi...',
            maxLines: 4,
            enabled: !isLoading,
            border: primaryBorder,
          ),
          
          if (_designFiles.isNotEmpty) ...[
            SizedBox(height: context.heightPct(0.03).clamp(16.0, 24.0)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Uploaded Files', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
                Text('${_designFiles.length} FILES', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ],
            ),
            SizedBox(height: spacingVal),
            SizedBox(
              height: context.heightPct(0.12).clamp(80.0, 100.0),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _designFiles.length,
                separatorBuilder: (context, index) => SizedBox(width: spacingVal),
                itemBuilder: (context, index) {
                  final fileUrl = _designFiles[index];
                  final isImg = _isImage(fileUrl);

                  if (isImg) {
                    return Container(
                      width: context.widthPct(0.35).clamp(110.0, 140.0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        image: DecorationImage(
                          image: NetworkImage(fileUrl),
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  } else {
                    final decoded = Uri.decodeFull(fileUrl.split('/').last);
                    final underscoreIndex = decoded.indexOf('_');
                    final fileName = underscoreIndex != -1 && underscoreIndex < decoded.length - 1
                        ? decoded.substring(underscoreIndex + 1)
                        : decoded;

                    return Container(
                      width: context.widthPct(0.35).clamp(110.0, 140.0),
                      padding: EdgeInsets.all(context.widthPct(0.02).clamp(6.0, 8.0)),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            LucideIcons.fileText,
                            size: context.widthPct(0.08).clamp(24.0, 32.0),
                            color: AppColors.primary,
                          ),
                          SizedBox(height: context.heightPct(0.01).clamp(4.0, 8.0)),
                          Text(
                            fileName,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primary,
                              fontSize: 10,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  }
                },
              ),
            ),
            SizedBox(height: spacingVal),
            Center(
              child: TextButton.icon(
                onPressed: _prevStep,
                icon: Icon(LucideIcons.edit2, size: context.widthPct(0.04).clamp(12.0, 16.0), color: AppColors.primary),
                label: Text('Edit Files', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
          
          SizedBox(height: context.heightPct(0.03).clamp(16.0, 24.0)),
          Container(
            padding: EdgeInsets.all(paddingVal),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.info, color: AppColors.primary, size: iconSize),
                SizedBox(width: spacingVal),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tinjauan Arsitek Tersedia',
                        style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: context.heightPct(0.008).clamp(4.0, 6.0)),
                      Text(
                        'Desain yang Anda berikan akan diverifikasi kelayakan strukturalnya kepada kontraktor.',
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.textPrimary, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: context.heightPct(0.05).clamp(32.0, 48.0)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColors.border, width: 1.5),
    );

    return BlocListener<BuildRequestBloc, BuildRequestState>(
      listener: (context, state) {
        if (state is BuildRequestSuccess) {
          SnackbarUtils.showSuccess('Permintaan pembangunan berhasil dibuat!');
          context.pop();
        } else if (state is BuildRequestDraftSaved) {
          SnackbarUtils.showSuccess('Draft berhasil disimpan!');
        } else if (state is BuildRequestFailure) {
          SnackbarUtils.showError('Terjadi kesalahan');
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: GlobalAppBar(
          title: 'Permintaan Pembangunan',
          showBackButton: true,
          centerTitle: false,
          onBackPressed: _currentStep == 1 ? _prevStep : () => context.pop(),
        ),
        body: SafeArea(
          child: BlocBuilder<BuildRequestBloc, BuildRequestState>(
            builder: (context, state) {
              final isLoading = state is BuildRequestLoading || state is BuildRequestSubmitting || state is BuildRequestDraftSaving;

              return Column(
                children: [
                  // Progress Bar Header
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.05), vertical: 16),
                    color: AppColors.surface,
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            RichText(
                              text: TextSpan(
                                text: 'STEP 0${_currentStep + 1} ',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                                children: [
                                  TextSpan(
                                    text: '/ 02',
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              _currentStep == 0 ? 'Informasi Desain' : 'Detail Konstruksi',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.textSecondaryDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: _currentStep == 0 ? 0.5 : 1.0,
                          backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                          borderRadius: BorderRadius.circular(4),
                          minHeight: 6,
                        ),
                      ],
                    ),
                  ),

                  // Page View for Steps
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildStep1(isLoading, primaryBorder),
                        _buildStep2(isLoading, primaryBorder),
                      ],
                    ),
                  ),

                  // Bottom Button Area
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: context.widthPct(0.05),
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
                    child: isLoading
                        ? const Center(
                            child: CircularProgressIndicator(color: AppColors.primary),
                          )
                        : Row(
                            children: [
                              TextButton.icon(
                                onPressed: _saveDraft,
                                icon: const Icon(LucideIcons.save, color: AppColors.textSecondaryDark),
                                label: Text(
                                  'Draft',
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.textSecondaryDark,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              SizedBox(
                                width: context.widthPct(0.50),
                                child: MainButton(
                                  text: _currentStep == 0 ? 'Selanjutnya' : 'Kirim Permintaan',
                                  fontSize: (context.screenWidth * 0.05).clamp(12, 15),
                                  onPressed: _currentStep == 0 ? _nextStep : _submit,
                                ),
                              ),
                            ],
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
