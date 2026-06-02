import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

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
  final _minBudgetController = TextEditingController();
  final _maxBudgetController = TextEditingController();
  final _locationController = TextEditingController();

  String? _uploadedFileName;
  DateTime? _selectedDeadline;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _areaController.dispose();
    _heightController.dispose();
    _minBudgetController.dispose();
    _maxBudgetController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _submit() {
    // Basic validation
    if (_titleController.text.trim().isEmpty ||
        _descriptionController.text.trim().isEmpty ||
        _areaController.text.trim().isEmpty ||
        _minBudgetController.text.trim().isEmpty ||
        _maxBudgetController.text.trim().isEmpty ||
        _locationController.text.trim().isEmpty ||
        _selectedDeadline == null) {
      SnackbarUtils.showError('Mohon lengkapi semua kolom wajib');
      return;
    }

    final double? area = double.tryParse(_areaController.text.trim());
    final double? height = double.tryParse(_heightController.text.trim());
    final double? budgetMin = double.tryParse(_minBudgetController.text.trim().replaceAll(RegExp(r'\D'), ''));
    final double? budgetMax = double.tryParse(_maxBudgetController.text.trim().replaceAll(RegExp(r'\D'), ''));

    if (area == null || budgetMin == null || budgetMax == null) {
      SnackbarUtils.showError('Format angka tidak valid');
      return;
    }

    final entity = DesignRequestEntity(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      buildingAreaM2: area,
      buildingHeight: height,
      location: _locationController.text.trim(),
      budgetMin: budgetMin,
      budgetMax: budgetMax,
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
                          GlobalTextField(
                            controller: _locationController,
                            hintText: 'Contoh: Jakarta Selatan',
                            enabled: !isLoading,
                            border: primaryBorder,
                          ),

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

                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Budget Minimal'),
                                    GlobalTextField(
                                      controller: _minBudgetController,
                                      hintText: 'Rp 10.000',
                                      keyboardType: TextInputType.number,
                                      enabled: !isLoading,
                                      border: primaryBorder,
                                      inputFormatters: [RupiahInputFormatter()],
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: elementSpacing),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLabel('Budget Maksimal'),
                                    GlobalTextField(
                                      controller: _maxBudgetController,
                                      hintText: 'Rp 100.000',
                                      keyboardType: TextInputType.number,
                                      enabled: !isLoading,
                                      border: primaryBorder,
                                      inputFormatters: [RupiahInputFormatter()],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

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
