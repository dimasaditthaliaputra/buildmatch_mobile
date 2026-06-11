import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/screen_size.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/global_header_background.dart';
import '../../../../core/widgets/main_button.dart';
import '../widgets/profile_edit_field_widget.dart';

class SettingBankPage extends StatefulWidget {
  const SettingBankPage({super.key});

  @override
  State<SettingBankPage> createState() => _SettingBankPageState();
}

class _SettingBankPageState extends State<SettingBankPage> {
  final _formKey = GlobalKey<FormState>();
  final _bankNameCtrl = TextEditingController();
  final _accountNumberCtrl = TextEditingController();
  final _accountHolderCtrl = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  final List<String> _popularBanks = const [
    'Bank BCA',
    'Bank Mandiri',
    'Bank Rakyat Indonesia (BRI)',
    'Bank Negara Indonesia (BNI)',
    'Bank Syariah Indonesia (BSI)',
    'Bank CIMB Niaga',
    'Bank Permata',
    'Bank Danamon',
    'Bank BTN',
    'Bank Mega',
    'Bank BTPN / Jenius',
    'Bank OCBC NISP',
    'Bank Maybank',
    'Bank Panin',
    'Bank DKI',
    'Bank Jabar Banten (BJB)',
  ];

  // Local persistent mock data for offline/slicing testing
  static Map<String, dynamic> _mockBankData = {
    'bank_name': 'Bank BCA',
    'account_number': '8012345678',
    'account_holder': 'Budi Santoso',
  };

  @override
  void initState() {
    super.initState();
    _loadBankData();
  }

  @override
  void dispose() {
    _bankNameCtrl.dispose();
    _accountNumberCtrl.dispose();
    _accountHolderCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic>? _parseBankData(dynamic raw) {
    if (raw == null) return null;
    if (raw is List) {
      if (raw.isEmpty) return null;
      return _parseBankData(raw.first);
    }
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    return null;
  }

  Future<void> _loadBankData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;

      if (user == null) {
        // Fallback mock data
        _bankNameCtrl.text = _mockBankData['bank_name'] ?? '';
        _accountNumberCtrl.text = _mockBankData['account_number'] ?? '';
        _accountHolderCtrl.text = _mockBankData['account_holder'] ?? '';
      } else {
        final response = await client
            .from('professional_profiles')
            .select('bank_accounts')
            .eq('id', user.id)
            .maybeSingle();

        if (response != null && response['bank_accounts'] != null) {
          final bankData = _parseBankData(response['bank_accounts']);
          if (bankData != null) {
            _bankNameCtrl.text = bankData['bank_name']?.toString() ?? '';
            _accountNumberCtrl.text = bankData['account_number']?.toString() ?? '';
            _accountHolderCtrl.text = bankData['account_holder']?.toString() ?? '';
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading bank data: $e');
      SnackbarUtils.showError('Gagal memuat data rekening bank.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveBankData() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
    });

    final bankName = _bankNameCtrl.text.trim();
    final accountNumber = _accountNumberCtrl.text.trim();
    final accountHolder = _accountHolderCtrl.text.trim();

    final bankData = {
      'bank_name': bankName,
      'account_number': accountNumber,
      'account_holder': accountHolder,
    };

    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;

      if (user == null) {
        // Mock save
        _mockBankData = bankData;
        await Future.delayed(const Duration(milliseconds: 600));
        SnackbarUtils.showSuccess('Data rekening berhasil disimpan!');
        if (mounted && context.canPop()) {
          context.pop();
        }
      } else {
        // We write it as [bankData] because the database stores it as a List/array
        final listBankData = [bankData];

        // Try updating first to avoid overwriting or violating constraints of other columns
        final updateResponse = await client
            .from('professional_profiles')
            .update({
              'bank_accounts': listBankData,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', user.id)
            .select();

        // If no row was updated, insert a new row
        if (updateResponse.isEmpty) {
          await client.from('professional_profiles').insert({
            'id': user.id,
            'bank_accounts': listBankData,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          });
        }

        SnackbarUtils.showSuccess('Data rekening berhasil disimpan!');
        if (mounted && context.canPop()) {
          context.pop();
        }
      }
    } catch (e) {
      debugPrint('Error saving bank data: $e');
      SnackbarUtils.showError('Gagal menyimpan data rekening bank.');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showBankPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _BankPickerBottomSheet(
          banks: _popularBanks,
          onBankSelected: (selectedBank) {
            setState(() {
              _bankNameCtrl.text = selectedBank;
            });
          },
        );
      },
    );
  }

  Widget _buildBankSelectorField(FormFieldState<String> state) {
    final hasError = state.hasError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nama Bank',
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondaryDark,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: _isSaving ? null : _showBankPicker,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surfacePale,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasError ? AppColors.error : Colors.transparent,
                width: hasError ? 1.5 : 0,
              ),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.building, color: AppColors.primaryOrange, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _bankNameCtrl.text.isEmpty ? 'Pilih Bank' : _bankNameCtrl.text,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: _bankNameCtrl.text.isEmpty
                          ? AppColors.textSecondaryDark.withValues(alpha: 0.5)
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textSecondaryDark,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              state.errorText ?? '',
              style: AppTextStyles.caption.copyWith(color: AppColors.error, fontSize: 11),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final double topPadding = MediaQuery.of(context).padding.top;
    final double backgroundHeight = topPadding + 175;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 2.5,
              ),
            )
          : Stack(
              children: [
                Positioned.fill(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        // ---- Orange Header ----
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            GlobalHeaderBackground(
                              height: backgroundHeight,
                              curveHeight: 48,
                            ),
                            Container(
                              width: double.infinity,
                              margin: EdgeInsets.only(top: topPadding + 20, bottom: 24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      LucideIcons.landmark,
                                      color: Colors.white,
                                      size: 32,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Rekening Bank',
                                    style: AppTextStyles.heading2.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Kelola rekening untuk pencairan dana proyek',
                                    style: AppTextStyles.caption.copyWith(
                                      color: Colors.white.withValues(alpha: 0.8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // ---- Form Body ----
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: context.widthPct(0.05),
                            vertical: 16,
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Informasi Rekening',
                                  style: AppTextStyles.heading3.copyWith(
                                    color: AppColors.primaryOrange,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 16),

                                FormField<String>(
                                  validator: (_) {
                                    if (_bankNameCtrl.text.trim().isEmpty) {
                                      return 'Nama bank wajib dipilih';
                                    }
                                    return null;
                                  },
                                  builder: (state) => _buildBankSelectorField(state),
                                ),
                                const SizedBox(height: 16),

                                ProfileEditFieldWidget(
                                  controller: _accountNumberCtrl,
                                  label: 'Nomor Rekening',
                                  leadingIcon: LucideIcons.creditCard,
                                  keyboardType: TextInputType.number,
                                  enabled: !_isSaving,
                                  validator: (v) =>
                                      Validators.required(v, 'Nomor rekening'),
                                ),
                                const SizedBox(height: 16),

                                ProfileEditFieldWidget(
                                  controller: _accountHolderCtrl,
                                  label: 'Nama Pemilik Rekening',
                                  leadingIcon: LucideIcons.user,
                                  enabled: !_isSaving,
                                  validator: (v) =>
                                      Validators.required(v, 'Nama pemilik rekening'),
                                ),
                                const SizedBox(height: 140), // Spacer for bottom button
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ---- Back Button ----
                Positioned(
                  top: MediaQuery.of(context).padding.top + 12,
                  left: 16,
                  child: GestureDetector(
                    onTap: () {
                      if (context.canPop()) context.pop();
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),

                // ---- Bottom Save Button Bar ----
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                      24,
                      12,
                      24,
                      MediaQuery.of(context).padding.bottom + 16,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: _isSaving
                          ? const Center(
                              child: SizedBox(
                                height: 48,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                    strokeWidth: 2.5,
                                  ),
                                ),
                              ),
                            )
                          : MainButton(
                              text: 'Simpan Rekening',
                              onPressed: _saveBankData,
                              borderRadius: 32,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _BankPickerBottomSheet extends StatefulWidget {
  final List<String> banks;
  final ValueChanged<String> onBankSelected;

  const _BankPickerBottomSheet({
    required this.banks,
    required this.onBankSelected,
  });

  @override
  State<_BankPickerBottomSheet> createState() => _BankPickerBottomSheetState();
}

class _BankPickerBottomSheetState extends State<_BankPickerBottomSheet> {
  late List<String> _filteredBanks;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredBanks = widget.banks;
    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchCtrl.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredBanks = widget.banks;
      } else {
        _filteredBanks = widget.banks
            .where((bank) => bank.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final keyboardPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(20, 20, 20, keyboardPadding + 20),
      child: MainThreadAbsorber(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Pilih Bank',
                  style: AppTextStyles.heading3.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  color: AppColors.textSecondaryDark,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Search Bar
            TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.surfacePale,
                hintText: 'Cari nama bank...',
                hintStyle: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondaryDark.withValues(alpha: 0.5),
                ),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primaryOrange),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              ),
            ),
            const SizedBox(height: 16),

            // List of banks
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.45,
              ),
              child: _filteredBanks.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(LucideIcons.searchCode, size: 48, color: Colors.grey.shade300),
                          const SizedBox(height: 12),
                          Text(
                            'Bank tidak ditemukan',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondaryDark,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: _filteredBanks.length,
                      separatorBuilder: (context, index) =>
                          Divider(height: 1, color: Colors.grey.shade100),
                      itemBuilder: (context, index) {
                        final bank = _filteredBanks[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceCream,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              LucideIcons.building,
                              color: AppColors.primaryOrange,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            bank,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondaryDark,
                            size: 20,
                          ),
                          onTap: () {
                            widget.onBankSelected(bank);
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class MainThreadAbsorber extends StatelessWidget {
  final Widget child;
  const MainThreadAbsorber({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return child;
  }
}
