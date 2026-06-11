import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/screen_size.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/global_header_background.dart';

class SettingFinancePage extends StatefulWidget {
  const SettingFinancePage({super.key});

  @override
  State<SettingFinancePage> createState() => _SettingFinancePageState();
}

class _SettingFinancePageState extends State<SettingFinancePage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _payouts = [];
  Map<String, dynamic>? _bankAccount;
  int _activeTab = 0; // 0: Semua, 1: Berhasil, 2: Menunggu

  double _totalDisbursed = 0.0;
  double _totalPending = 0.0;

  @override
  void initState() {
    super.initState();
    _fetchFinanceData();
  }

  Future<void> _fetchFinanceData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;

      if (user == null) {
        SnackbarUtils.showError('Sesi berakhir. Silakan login kembali.');
        return;
      }

      // 1. Fetch Payouts joined with transactions, projects, and milestones
      final payoutsResponse = await client
          .from('payouts')
          .select('*, transactions(*, projects(*), milestones(*))')
          .eq('recipient_id', user.id)
          .order('created_at', ascending: false);

      final payoutsList = List<Map<String, dynamic>>.from(payoutsResponse as List);

      // 2. Fetch Professional Bank Account Details
      final profileResponse = await client
          .from('professional_profiles')
          .select('bank_accounts')
          .eq('id', user.id)
          .maybeSingle();

      Map<String, dynamic>? bankData;
      if (profileResponse != null && profileResponse['bank_accounts'] != null) {
        final rawBank = profileResponse['bank_accounts'];
        if (rawBank is Map) {
          bankData = rawBank.map((k, v) => MapEntry(k.toString(), v));
        }
      }

      // Calculate totals
      double disbursed = 0.0;
      double pending = 0.0;

      for (var p in payoutsList) {
        final amount = (p['amount'] as num? ?? 0.0).toDouble();
        final status = (p['status'] as String? ?? 'pending').toLowerCase();
        if (status == 'processed') {
          disbursed += amount;
        } else if (status == 'pending') {
          pending += amount;
        }
      }

      if (mounted) {
        setState(() {
          _payouts = payoutsList;
          _bankAccount = bankData;
          _totalDisbursed = disbursed;
          _totalPending = pending;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching finance data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        SnackbarUtils.showError('Gagal memuat data transaksi keuangan.');
      }
    }
  }

  List<Map<String, dynamic>> get _filteredPayouts {
    if (_activeTab == 0) return _payouts;
    if (_activeTab == 1) {
      return _payouts.where((p) {
        final status = (p['status'] as String? ?? 'pending').toLowerCase();
        return status == 'processed';
      }).toList();
    }
    // _activeTab == 2 (Pending)
    return _payouts.where((p) {
      final status = (p['status'] as String? ?? 'pending').toLowerCase();
      return status == 'pending';
    }).toList();
  }

  String _formatCurrency(double val) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(val);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Content
          Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                          strokeWidth: 2.5,
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _fetchFinanceData,
                        color: AppColors.primary,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: context.widthPct(0.05),
                              vertical: 16,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSummaryCards(),
                                const SizedBox(height: 24),
                                _buildTabFilters(),
                                const SizedBox(height: 16),
                                _buildTransactionList(),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),

          // Floating Back Button
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16,
            child: _buildBackButton(context),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final double topPadding = MediaQuery.of(context).padding.top;
    final double backgroundHeight = topPadding + 80;

    return Stack(
      children: [
        GlobalHeaderBackground(
          height: backgroundHeight,
          curveHeight: 32,
        ),
        Container(
          width: double.infinity,
          height: backgroundHeight,
          alignment: Alignment.center,
          padding: EdgeInsets.only(top: topPadding),
          child: Text(
            'Keuangan Saya',
            style: AppTextStyles.heading2.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return GestureDetector(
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
    );
  }

  Widget _buildSummaryCards() {
    return Row(
      children: [
        // Card Cair
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.successBackground,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.arrowDownLeft,
                    color: AppColors.success,
                    size: 18,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Sudah Cair',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondaryDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _formatCurrency(_totalDisbursed),
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        // Card Belum Cair
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.clock,
                    color: Color(0xFFF97316),
                    size: 18,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Belum Cair',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondaryDark,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _formatCurrency(_totalPending),
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: const Color(0xFFF97316),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTabFilters() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE8E8E8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildTabButton(0, 'Semua'),
          _buildTabButton(1, 'Berhasil'),
          _buildTabButton(2, 'Menunggu'),
        ],
      ),
    );
  }

  Widget _buildTabButton(int index, String label) {
    final isActive = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _activeTab = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    )
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              color: isActive ? AppColors.primaryOrange : AppColors.textSecondaryDark,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionList() {
    final list = _filteredPayouts;

    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 60.0),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.wallet,
                  color: AppColors.primaryGrey,
                  size: 40,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Belum Ada Transaksi',
                style: AppTextStyles.heading3.copyWith(
                  color: AppColors.textSecondaryDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Riwayat pencairan dana Anda akan muncul di sini.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final p = list[index];
        final amount = (p['amount'] as num? ?? 0.0).toDouble();
        final status = (p['status'] as String? ?? 'pending').toLowerCase();
        final createdAtStr = p['created_at'] as String? ?? '';
        final createdAt = DateTime.tryParse(createdAtStr) ?? DateTime.now();
        final formattedDate = DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(createdAt);

        final tx = p['transactions'] as Map<String, dynamic>?;
        final project = tx?['projects'] as Map<String, dynamic>?;
        final milestone = tx?['milestones'] as Map<String, dynamic>?;

        final projectTitle = project?['title'] as String? ?? 'Proyek Tanpa Nama';
        final milestoneTitle = milestone?['title'] as String? ?? 'Milestone Tanpa Nama';

        final isSuccess = status == 'processed';
        final isFailed = status == 'failed';

        Color statusColor;
        Widget leadingIcon;
        String statusLabel;
        Color statusBgColor;

        if (isSuccess) {
          statusColor = AppColors.success;
          statusBgColor = AppColors.successBackground;
          leadingIcon = const Icon(LucideIcons.arrowDownLeft, color: AppColors.success, size: 20);
          statusLabel = 'Cair';
        } else if (isFailed) {
          statusColor = AppColors.error;
          statusBgColor = AppColors.error.withValues(alpha: 0.1);
          leadingIcon = const Icon(LucideIcons.circleAlert, color: AppColors.error, size: 20);
          statusLabel = 'Gagal';
        } else {
          statusColor = const Color(0xFFF97316);
          statusBgColor = const Color(0xFFFFF3E0);
          leadingIcon = const Icon(LucideIcons.clock, color: Color(0xFFF97316), size: 20);
          statusLabel = 'Proses';
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: statusBgColor,
                shape: BoxShape.circle,
              ),
              child: leadingIcon,
            ),
            title: Text(
              milestoneTitle,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  projectTitle,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondaryDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  formattedDate,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatCurrency(amount),
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    statusLabel,
                    style: AppTextStyles.caption.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            onTap: () => _showPayoutDetail(p),
          ),
        );
      },
    );
  }

  void _showPayoutDetail(Map<String, dynamic> payout) {
    final amount = (payout['amount'] as num? ?? 0.0).toDouble();
    final status = (payout['status'] as String? ?? 'pending').toLowerCase();
    final isSuccess = status == 'processed';
    final isFailed = status == 'failed';

    Color statusColor;
    String statusLabelDetail;
    Color statusBgColor;

    if (isSuccess) {
      statusColor = AppColors.success;
      statusBgColor = AppColors.successBackground;
      statusLabelDetail = 'Selesai';
    } else if (isFailed) {
      statusColor = AppColors.error;
      statusBgColor = AppColors.error.withValues(alpha: 0.1);
      statusLabelDetail = 'Gagal';
    } else {
      statusColor = const Color(0xFFF97316);
      statusBgColor = const Color(0xFFFFF3E0);
      statusLabelDetail = 'Pending';
    }
    final payoutId = payout['id'] as String? ?? '-';
    final createdAtStr = payout['created_at'] as String? ?? '';
    final createdAt = DateTime.tryParse(createdAtStr) ?? DateTime.now();
    final formattedDate = DateFormat('dd MMMM yyyy, HH:mm', 'id_ID').format(createdAt);

    final tx = payout['transactions'] as Map<String, dynamic>?;
    final project = tx?['projects'] as Map<String, dynamic>?;
    final milestone = tx?['milestones'] as Map<String, dynamic>?;

    final projectTitle = project?['title'] as String? ?? 'Proyek Tanpa Nama';
    final milestoneTitle = milestone?['title'] as String? ?? 'Milestone Tanpa Nama';

    // Bank Account Details from profile or fallback
    final bankName = _bankAccount?['bank_name']?.toString() ?? 'Belum Diatur';
    final accountNumber = _bankAccount?['account_number']?.toString() ?? '-';
    final accountHolder = _bankAccount?['account_holder']?.toString() ?? '-';

    // Dynamic checks for proof file path if any in database json
    final proofUrl = payout['proof_url'] ?? payout['bukti_url'] ?? payout['bukti_file'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            24,
            16,
            24,
            MediaQuery.of(context).padding.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Pull Bar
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
              const SizedBox(height: 24),

              // Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Detail Pencairan',
                    style: AppTextStyles.heading3.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusBgColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusLabelDetail,
                      style: AppTextStyles.caption.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Receipt Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    Text(
                      'NOMINAL PENCAIRAN',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textSecondaryDark,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatCurrency(amount),
                      style: AppTextStyles.heading1.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 24,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 12),
                    _buildReceiptRow('Nama Proyek', projectTitle),
                    const SizedBox(height: 8),
                    _buildReceiptRow('Milestone', milestoneTitle),
                    const SizedBox(height: 8),
                    _buildReceiptRow('No. Referensi', payoutId.split('-').first.toUpperCase()),
                    const SizedBox(height: 8),
                    _buildReceiptRow('Waktu', formattedDate),
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 12),
                    _buildReceiptRow('Pengirim', 'BuildMatch Escrow (BCA)'),
                    const SizedBox(height: 8),
                    _buildReceiptRow(
                      'Penerima',
                      '$bankName\n$accountNumber\na/n $accountHolder',
                      alignRight: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Proof Image View
              if (isSuccess) ...[
                if (proofUrl != null && proofUrl.toString().isNotEmpty) ...[
                  Text(
                    'Bukti Transfer:',
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      proofUrl.toString(),
                      width: double.infinity,
                      height: 180,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: double.infinity,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Gagal memuat gambar bukti transfer',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondaryDark,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                ] else ...[
                  // If completed but no physical file upload in DB yet, show beautiful e-receipt badge
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.successBackground,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.checkCircle2,
                          color: AppColors.success,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Pencairan dana telah berhasil diproses ke rekening Anda.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ] else if (isFailed) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.circleAlert,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Pencairan dana gagal diproses. Silakan hubungi Customer Service.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.clock,
                        color: Color(0xFFF97316),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Pencairan dana sedang diproses oleh admin.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: Color(0xFFF97316),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Close Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryOrange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(32),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    elevation: 0,
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Tutup',
                    style: AppTextStyles.button,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReceiptRow(String label, String value, {bool alignRight = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondaryDark,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: alignRight ? TextAlign.right : TextAlign.right,
          ),
        ),
      ],
    );
  }
}
