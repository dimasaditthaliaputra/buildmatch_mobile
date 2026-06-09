import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
  final _minBudgetController = TextEditingController();
  final _maxBudgetController = TextEditingController();
  final List<String> _designFiles = [];

  // Step 2
  final _locationController = TextEditingController();
  final _areaController = TextEditingController();
  final _heightController = TextEditingController();
  DateTime? _startDate;
  final _descriptionController = TextEditingController();
  final List<String> _permitFiles = [];

  @override
  void dispose() {
    _pageController.dispose();
    _titleController.dispose();
    _minBudgetController.dispose();
    _maxBudgetController.dispose();
    _locationController.dispose();
    _areaController.dispose();
    _heightController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_titleController.text.trim().isEmpty ||
        _minBudgetController.text.trim().isEmpty ||
        _maxBudgetController.text.trim().isEmpty) {
      SnackbarUtils.showError('Lengkapi judul proyek dan rentang budget');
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

    final entity = _buildEntity();
    context.read<BuildRequestBloc>().add(SubmitBuildRequestEvent(entity));
  }

  BuildRequestEntity _buildEntity() {
    final budgetMin = double.tryParse(_minBudgetController.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    final budgetMax = double.tryParse(_maxBudgetController.text.replaceAll(RegExp(r'\D'), '')) ?? 0;
    final area = double.tryParse(_areaController.text);
    final height = double.tryParse(_heightController.text);

    return BuildRequestEntity(
      title: _titleController.text.trim(),
      budgetMin: budgetMin,
      budgetMax: budgetMax,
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

  Widget _buildStep1(bool isLoading, InputBorder primaryBorder) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.05), vertical: 20),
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
          const SizedBox(height: 8),
          Text(
            'Punya draft atau blueprint yang sudah jadi? Bagikan file Anda agar tim kami dapat menganalisis kebutuhan teknis proyek Anda dengan presisi.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          
          Container(
            padding: const EdgeInsets.all(20),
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
                
                _buildLabel('Pilih Rentang Budget'),
                Row(
                  children: [
                    Expanded(
                      child: GlobalTextField(
                        controller: _minBudgetController,
                        hintText: 'Minimal',
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        enabled: !isLoading,
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        inputFormatters: [RupiahInputFormatter()],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12.0),
                      child: Text('——', style: TextStyle(color: AppColors.textSecondaryDark)),
                    ),
                    Expanded(
                      child: GlobalTextField(
                        controller: _maxBudgetController,
                        hintText: 'Maksimal',
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        enabled: !isLoading,
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        inputFormatters: [RupiahInputFormatter()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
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
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildStep2(bool isLoading, InputBorder primaryBorder) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: context.widthPct(0.05), vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel('Lokasi Proyek'),
          GlobalTextField(
            controller: _locationController,
            hintText: 'Ketik alamat...',
            enabled: !isLoading,
            border: primaryBorder,
            prefixIcon: const Icon(LucideIcons.mapPin, color: AppColors.primary),
          ),
          
          _buildLabel('Luas Bangunan (m2)'),
          GlobalTextField(
            controller: _areaController,
            hintText: '0',
            keyboardType: TextInputType.number,
            enabled: !isLoading,
            border: primaryBorder,
            suffixIcon: Padding(
              padding: const EdgeInsets.all(12.0),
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
              padding: const EdgeInsets.all(12.0),
              child: Text('m²', style: AppTextStyles.bodyMedium),
            ),
          ),
          
          _buildLabel('Target Mulai'),
          GestureDetector(
            onTap: () => _pickStartDate(context),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.calendar, size: 20, color: AppColors.textSecondary),
                  const SizedBox(width: 12),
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
          
          const SizedBox(height: 16),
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
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Uploaded Files', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
                Text('${_designFiles.length} FILES', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _designFiles.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final fileUrl = _designFiles[index];
                  final isImg = _isImage(fileUrl);

                  if (isImg) {
                    return Container(
                      width: 140,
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
                      width: 140,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            LucideIcons.fileText,
                            size: 28,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 8),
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
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed: _prevStep,
                icon: const Icon(LucideIcons.edit2, size: 16, color: AppColors.primary),
                label: Text('Edit Files', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
          
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(LucideIcons.info, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tinjauan Arsitek Tersedia',
                        style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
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
          const SizedBox(height: 40),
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
