import '../../../../core/utils/snackbar_utils.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/idr_formatter.dart';
import '../../../../core/utils/screen_size.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/global_card.dart';
import '../../domain/entities/client_milestone_entity.dart';
import '../../domain/entities/progress_entity.dart';
import '../../data/datasources/payment_remote_data_source.dart';
import 'payment_success_page.dart';

class MilestonePaymentPage extends StatefulWidget {
  final ClientMilestoneEntity milestone;
  final ProgressEntity? progress;
  final String projectName;
  final String professionalName;
  final String professionalAvatar;
  final int phaseNumber;

  const MilestonePaymentPage({
    super.key,
    required this.milestone,
    this.progress,
    required this.projectName,
    required this.professionalName,
    required this.professionalAvatar,
    required this.phaseNumber,
  });

  @override
  State<MilestonePaymentPage> createState() => _MilestonePaymentPageState();
}

class _MilestonePaymentPageState extends State<MilestonePaymentPage> with WidgetsBindingObserver {
  bool _isLoading = false;
  final PaymentRemoteDataSource _paymentDS = PaymentRemoteDataSource();
  bool _isPaymentLaunched = false;
  Uri? _lastPaymentUri;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isPaymentLaunched) {
      _isPaymentLaunched = false;
      _verifyPaymentStatus();
    }
  }

  Future<void> _processPayment() async {
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser == null) {
      SnackbarUtils.showError('Sesi tidak valid. Silakan login kembali.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final double paymentAmount = widget.progress != null
          ? widget.progress!.paymentAmount.toDouble()
          : widget.milestone.amountDue;

      final result = await _paymentDS.initiatePayment(
        milestoneId: widget.milestone.id,
        progressId: widget.progress?.id,
        projectId: widget.milestone.projectId,
        senderId: currentUser.id,
        amount: paymentAmount,
      );

      final redirectUrl = result['redirect_url'];
      if (redirectUrl != null) {
        final uri = Uri.parse(redirectUrl);
        _lastPaymentUri = uri;

        bool launched = false;
        try {
          launched = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
        } catch (_) {
          launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        }

        // Jika tidak berhasil terbuka dengan in-app, paksa dengan browser eksternal
        if (!launched) {
          launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        }

        if (!launched) {
          throw Exception(
            'Tidak dapat membuka halaman pembayaran di perangkat Anda.',
          );
        }

        // Simpan status bahwa pembayaran sudah dimulai
        if (mounted) {
          setState(() {
            _isPaymentLaunched = true;
            _isLoading = false;
          });
        }
      } else {
        throw Exception('Gagal mendapatkan tautan pembayaran.');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        SnackbarUtils.showError(
          'Gagal memproses pembayaran. Silakan coba lagi.',
        );
      }
    }
  }

  Future<void> _verifyPaymentStatus() async {
    setState(() {
      _isLoading = true;
    });

    final supabase = Supabase.instance.client;
    bool isPaid = false;

    // Lakukan polling status pembayaran sebanyak 5 kali dengan jeda 2 detik
    for (int i = 0; i < 5; i++) {
      await Future.delayed(const Duration(seconds: 2));
      try {
        if (widget.progress != null) {
          final response = await supabase
              .from('milestone_progresses')
              .select('payment_status')
              .eq('id', widget.progress!.id)
              .maybeSingle();

          if (response != null) {
            final paymentStatus =
                response['payment_status']?.toString().toUpperCase() ?? '';
            if (paymentStatus == 'LUNAS') {
              isPaid = true;
              break;
            }
          }
        } else {
          final response = await supabase
              .from('milestones')
              .select('payment_status')
              .eq('id', widget.milestone.id)
              .maybeSingle();

          if (response != null) {
            final paymentStatus =
                response['payment_status']?.toString().toUpperCase() ?? '';
            if (paymentStatus == 'LUNAS' || paymentStatus == 'SUCCESS') {
              isPaid = true;
              break;
            }
          }
        }
      } catch (e) {
        debugPrint('Error verifying payment status: $e');
      }
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      if (isPaid) {
        // Arahkan ke halaman sukses pembayaran
        final double finalAmount = widget.progress != null
            ? widget.progress!.paymentAmount.toDouble()
            : widget.milestone.amountDue;
        final String finalTitle = widget.progress != null
            ? widget.progress!.title
            : widget.milestone.title;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => PaymentSuccessPage(
              amount: finalAmount,
              projectName: widget.projectName,
              milestoneTitle: finalTitle,
            ),
          ),
          result: true,
        );
      } else {
        // Tampilkan pesan bahwa pembayaran masih diproses
        SnackbarUtils.showInfo(
          'Pembayaran Anda sedang diproses. Mohon periksa status timeline secara berkala.',
        );
        Navigator.pop(context, true); // Kembali dengan flag untuk refresh
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final double amount = widget.progress != null
        ? widget.progress!.paymentAmount.toDouble()
        : widget.milestone.amountDue;
    final double screenWidth = context.screenWidth;
    final double scale = (screenWidth / 375.0).clamp(0.85, 1.25);
    double ds(double value) => value * scale;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Pembayaran',
        showBackButton: true,
        backgroundColor: AppColors.surface,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.all(ds(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Project & Contractor Info Card
                  GlobalCard(
                    margin: EdgeInsets.zero,
                    padding: EdgeInsets.symmetric(
                      horizontal: ds(20),
                      vertical: ds(20),
                    ),
                    borderRadius: ds(16),
                    backgroundColor: const Color(
                      0xFFFFF2E2,
                    ), // Warm light peach/cream background
                    borderColor: AppColors.surfaceSoft,
                    child: Row(
                      children: [
                        Container(
                          width: ds(60),
                          height: ds(60),
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: widget.professionalAvatar.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(ds(30)),
                                  child: Image.network(
                                    widget.professionalAvatar,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Center(
                                      child: Icon(
                                        LucideIcons.user,
                                        color: Colors.white,
                                        size: ds(28),
                                      ),
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Icon(
                                    LucideIcons.user,
                                    color: Colors.white,
                                    size: ds(28),
                                  ),
                                ),
                        ),
                        SizedBox(width: ds(16)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.projectName,
                                style: AppTextStyles.heading3.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                  fontSize: ds(16),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: ds(4)),
                              Text(
                                widget.professionalName.isNotEmpty
                                    ? widget.professionalName
                                    : 'Mitra Profesional',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textDark,
                                  fontWeight: FontWeight.w500,
                                  fontSize: ds(12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: ds(16)),
        
                  // 3. Total Pembayaran Card (Focal Point)
                  GlobalCard(
                    margin: EdgeInsets.zero,
                    padding: EdgeInsets.symmetric(
                      vertical: ds(24),
                      horizontal: ds(16),
                    ),
                    borderRadius: ds(16),
                    backgroundColor: const Color(
                      0xFFFFF2E2,
                    ), // Very soft cream background
                    borderColor: AppColors.surfaceSoft,
                    child: Column(
                      children: [
                        Text(
                          'TOTAL PEMBAYARAN',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textDark,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            fontSize: ds(12),
                          ),
                        ),
                        SizedBox(height: ds(12)),
                        Text(
                          IdrFormatter.formatFull(amount),
                          style: AppTextStyles.heading1.copyWith(
                            color: AppColors.textBrown,
                            fontWeight: FontWeight.w900,
                            fontSize: ds(32),
                          ),
                        ),
                        SizedBox(height: ds(12)),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: ds(14),
                            vertical: ds(6),
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.successBackground,
                            borderRadius: BorderRadius.circular(ds(20)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.shieldCheck,
                                color: AppColors.success,
                                size: ds(14),
                              ),
                              SizedBox(width: ds(6)),
                              Text(
                                'Transaksi Escrow Aman',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.bold,
                                  fontSize: ds(11),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: ds(20)),
        
                  // 2. Card Fase Pembayaran
                  GlobalCard(
                    margin: EdgeInsets.zero,
                    padding: EdgeInsets.all(ds(20)),
                    borderRadius: ds(16),
                    borderColor: AppColors.primaryLight.withValues(alpha: 0.3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: ds(10),
                                vertical: ds(6),
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight.withValues(
                                  alpha: 0.2,
                                ),
                                borderRadius: BorderRadius.circular(ds(8)),
                              ),
                              child: Text(
                                'FASE ${widget.phaseNumber}',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.bold,
                                  fontSize: ds(11),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: ds(16)),
                        Text(
                          widget.progress != null
                              ? widget.progress!.title
                              : widget.milestone.title,
                          style: AppTextStyles.heading2.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            fontSize: ds(18),
                          ),
                        ),
                        SizedBox(height: ds(8)),
                        Text(
                          widget.progress != null
                              ? (widget.progress!.description ?? '')
                              : widget.milestone.description,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondaryDark,
                            height: 1.5,
                            fontSize: ds(13),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: ds(20)),
        
                  // 4. Pembayaran Anda Aman banner
                  GlobalCard(
                    margin: EdgeInsets.zero,
                    padding: EdgeInsets.all(ds(16)),
                    borderRadius: ds(16),
                    backgroundColor: AppColors.successBackground,
                    borderColor: AppColors.success.withValues(alpha: 0.2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          LucideIcons.shieldCheck,
                          color: AppColors.success,
                          size: ds(24),
                        ),
                        SizedBox(width: ds(12)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pembayaran Anda Aman',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.success,
                                  fontSize: ds(13),
                                ),
                              ),
                              SizedBox(height: ds(4)),
                              Text(
                                'Dana Anda ditahan di rekening bersama (escrow) dan hanya dilepaskan setelah Anda menyetujui setiap tahap pekerjaan.',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.success.withValues(alpha: 0.8),
                                  height: 1.4,
                                  fontSize: ds(12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: ds(28)),
        
                  // 5. Slide To Pay Button
                  SlideToPayButton(
                    text: 'Slide To Pay',
                    onSwipeSuccess: _processPayment,
                  ),
                  SizedBox(height: ds(20)),
                ],
              ),
            ),
            if (_isLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.5),
                child: Center(
                  child: GlobalCard(
                    width: ds(220),
                    padding: EdgeInsets.all(ds(24)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                        ),
                        SizedBox(height: ds(16)),
                        Text(
                          'Menghubungkan ke Midtrans...',
                          style: AppTextStyles.bodySmall.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: ds(12),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class SlideToPayButton extends StatefulWidget {
  final VoidCallback onSwipeSuccess;
  final String text;

  const SlideToPayButton({
    super.key,
    required this.onSwipeSuccess,
    this.text = 'Geser untuk Bayar',
  });

  @override
  State<SlideToPayButton> createState() => _SlideToPayButtonState();
}

class _SlideToPayButtonState extends State<SlideToPayButton> {
  double _dragPosition = 0.0;
  bool _isFinished = false;
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    final double screenWidth = context.screenWidth;
    final double scale = (screenWidth / 375.0).clamp(0.85, 1.25);
    double ds(double value) => value * scale;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double buttonWidth = ds(52);
        final double buttonHeight = ds(52);
        final double containerHeight = ds(60);
        final double maxDrag =
            constraints.maxWidth -
            buttonWidth -
            8; // 8 is padding (4 left + 4 right)

        return GestureDetector(
          onHorizontalDragStart: (details) {
            if (_isFinished) return;
            final double localX = details.localPosition.dx;
            // Hanya izinkan drag jika sentuhan dimulai di area sekitar tombol slider handle saat ini
            if (localX >= _dragPosition &&
                localX <= _dragPosition + buttonWidth + ds(20)) {
              _isDragging = true;
            } else {
              _isDragging = false;
            }
          },
          onHorizontalDragUpdate: (details) {
            if (_isFinished || !_isDragging) return;
            setState(() {
              _dragPosition = (_dragPosition + details.delta.dx).clamp(
                0.0,
                maxDrag,
              );
            });
          },
          onHorizontalDragEnd: (details) {
            if (!_isDragging || _isFinished) return;
            _isDragging = false;
            if (_dragPosition >= maxDrag * 0.9) {
              setState(() {
                _dragPosition = maxDrag;
                _isFinished = true;
              });
              widget.onSwipeSuccess();

              // Reset otomatis setelah beberapa detik jika tidak berpindah halaman
              Future.delayed(const Duration(seconds: 4), () {
                if (mounted) {
                  setState(() {
                    _dragPosition = 0.0;
                    _isFinished = false;
                  });
                }
              });
            } else {
              setState(() {
                _dragPosition = 0.0;
              });
            }
          },
          child: Container(
            width: double.infinity,
            height: containerHeight,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(ds(30)),
              border: Border.all(color: AppColors.border, width: ds(1.5)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: ds(10),
                  offset: Offset(0, ds(4)),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Track Text
                Center(
                  child: Text(
                    _isFinished ? 'Memproses...' : widget.text,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondaryDark,
                      fontSize: ds(14),
                    ),
                  ),
                ),
                // Drag progress indicator (area terisi di sebelah kiri handle)
                if (_dragPosition > 0)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: _dragPosition + (buttonWidth / 2) + 4,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(ds(30)),
                          bottomLeft: Radius.circular(ds(30)),
                          topRight: _dragPosition >= maxDrag
                              ? Radius.circular(ds(30))
                              : Radius.zero,
                          bottomRight: _dragPosition >= maxDrag
                              ? Radius.circular(ds(30))
                              : Radius.zero,
                        ),
                      ),
                    ),
                  ),
                // Handle Tombol Geser (visual non-interaktif, gestur ditangani oleh GestureDetector induk)
                Positioned(
                  left: _dragPosition + 4,
                  top: 4,
                  bottom: 4,
                  child: Container(
                    width: buttonWidth,
                    height: buttonHeight,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: ds(4),
                          offset: Offset(0, ds(2)),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        LucideIcons.chevronsRight,
                        color: Colors.white,
                        size: ds(24),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
