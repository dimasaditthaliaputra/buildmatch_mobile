import 'dart:async';
import 'package:buildmatch_mobile/core/utils/snackbar_utils.dart';
import 'package:buildmatch_mobile/core/widgets/global_app_bar.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../services/supabase_service.dart';
import '../widgets/otp/otp_input_field.dart';

class OtpPage extends StatefulWidget {
  final String email;

  const OtpPage({super.key, required this.email});

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  String otpCode = '';
  Timer? _timer;
  int _remainingSeconds = 480;
  bool _canResend = false;
  bool _hasError = false;
  bool _isLoading = false;
  static const String _endTimeKey = 'otp_end_time';

  @override
  void initState() {
    super.initState();
    _initTimer();
  }

  Future<void> _initTimer() async {
    final prefs = await SharedPreferences.getInstance();
    final endTimeMillis = prefs.getInt(_endTimeKey);
    final now = DateTime.now().millisecondsSinceEpoch;

    if (endTimeMillis == null || endTimeMillis < now) {
      _startNewTimer(prefs);
    } else {
      setState(() {
        _remainingSeconds = ((endTimeMillis - now) / 1000).round();
        _canResend = false;
      });
      _startTimer();
    }
  }

  void _startNewTimer(SharedPreferences prefs) {
    final endTime = DateTime.now().add(const Duration(seconds: 480));
    prefs.setInt(_endTimeKey, endTime.millisecondsSinceEpoch);
    setState(() {
      _remainingSeconds = 480;
      _canResend = false;
    });
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        setState(() => _canResend = true);
        timer.cancel();
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_endTimeKey);
      }
    });
  }

  Future<void> _resendCode() async {
    if (!_canResend) return;
    try {
      await SupabaseService.client.auth.resend(
        type: OtpType.signup,
        email: widget.email,
      );
      final prefs = await SharedPreferences.getInstance();
      _startNewTimer(prefs);
      SnackbarUtils.showSuccess('Kode OTP telah dikirim ulang ke ${widget.email}');
    } catch (e) {
      SnackbarUtils.showError('Gagal mengirim ulang kode: ${e.toString()}');
    }
  }

  Future<void> _verifyOtp() async {
    if (otpCode.length != 6) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    try {
      await SupabaseService.client.auth.verifyOTP(
        type: OtpType.signup,
        email: widget.email,
        token: otpCode,
      );
      if (mounted) {
        context.go('/choose-roles');
      }
    } on AuthException catch (e) {
      setState(() => _hasError = true);
      SnackbarUtils.showError(e.message);
    } catch (e) {
      setState(() => _hasError = true);
      SnackbarUtils.showError('Verifikasi gagal. Coba lagi.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _formattedTime {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Masking email: john.doe@gmail.com → joh*****@gmail.com
  String get _maskedEmail {
    if (widget.email.isEmpty) return '...';
    final parts = widget.email.split('@');
    if (parts.length != 2) return widget.email;
    final name = parts[0];
    final domain = parts[1];
    final visible = name.length > 3 ? name.substring(0, 3) : name;
    return '$visible*****@$domain';
  }

  @override
  Widget build(BuildContext context) {
    final bool canVerify = otpCode.length == 6 && !_isLoading;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: const GlobalAppBar(
        title: 'Verifikasi',
        centerTitle: true,
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 24.0,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 48,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),
                      Text(
                        'Masukan kode verifikasi\nanda',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.heading1,
                      ),
                      const SizedBox(height: 40),
                      OtpInputField(
                        length: 6,
                        hasError: _hasError,
                        onChanged: (code) {
                          setState(() {
                            otpCode = code;
                            _hasError = false;
                          });
                        },
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _formattedTime,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.heading3.copyWith(
                          color: _canResend
                              ? AppColors.textSecondary
                              : AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 32),
                      RichText(
                        text: TextSpan(
                          style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
                          children: [
                            const TextSpan(
                              text:
                                  'Kami mengirimkan kode verifikasi ke email Anda di ',
                            ),
                            TextSpan(
                              text: '$_maskedEmail. ',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.primaryMedium,
                                height: 1.5,
                              ),
                            ),
                            const TextSpan(
                              text: 'Anda dapat memeriksa kotak masuk email Anda.',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      RichText(
                        text: TextSpan(
                          style: AppTextStyles.bodyMedium,
                          children: [
                            const TextSpan(
                              text: 'Saya belum menerima kodenya? ',
                            ),
                            TextSpan(
                              text: 'Kirim lagi.',
                              style: AppTextStyles.bodyMedium.copyWith(
                                color: _canResend
                                    ? AppColors.primaryMedium
                                    : AppColors.textSecondary,
                                decoration: TextDecoration.underline,
                                decorationColor: _canResend
                                    ? AppColors.primaryMedium
                                    : AppColors.textSecondary,
                              ),
                              recognizer: TapGestureRecognizer()
                                ..onTap = _resendCode,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton(
                          onPressed: canVerify ? _verifyOtp : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            disabledBackgroundColor: AppColors.primaryLight,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Verifikasi',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                        ),
                      ),
                      const Spacer(),
                      const FooterText(),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class FooterText extends StatelessWidget {
  const FooterText({super.key});

  @override
  Widget build(BuildContext context) {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: AppTextStyles.caption.copyWith(height: 1.5),
        children: [
          const TextSpan(text: 'Dengan mendaftar, Anda menyetujui '),
          TextSpan(
            text: 'Ketentuan',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
            recognizer: TapGestureRecognizer()..onTap = () {},
          ),
          const TextSpan(text: ' & \n'),
          TextSpan(
            text: 'Kebijakan',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
            recognizer: TapGestureRecognizer()..onTap = () {},
          ),
          const TextSpan(text: ' kami.'),
        ],
      ),
    );
  }
}
