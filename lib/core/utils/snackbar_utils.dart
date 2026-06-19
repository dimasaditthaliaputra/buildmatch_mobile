import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class SnackbarUtils {
  SnackbarUtils._();

  static bool suppressSnackbars = false;

  static void showError(String message) {
    _showSnackbar(
      title: 'Gagal',
      message: message,
      bgColor: AppColors.error,
      icon: LucideIcons.circleAlert,
    );
  }

  static void showAuthError(String rawMessage) {
    showError(getFriendlyAuthErrorMessage(rawMessage));
  }

  static String getFriendlyAuthErrorMessage(String rawMessage) {
    final String cleanMessage = rawMessage.toLowerCase();

    if (cleanMessage.contains('network error') ||
        cleanMessage.contains('socketexception') ||
        cleanMessage.contains('failed host') ||
        cleanMessage.contains('handshake failed') ||
        cleanMessage.contains('connection failed') ||
        cleanMessage.contains('connect') ||
        cleanMessage.contains('network_error')) {
      return 'Tidak dapat terhubung ke server.\nPeriksa koneksi internet Anda.';
    }

    if (cleanMessage.contains('too many requests') ||
        cleanMessage.contains('too_many_requests') ||
        cleanMessage.contains('rate limit')) {
      return 'Terlalu banyak percobaan login.\nSilakan coba beberapa saat lagi.';
    }

    // User truly not found / not registered in the system
    if (cleanMessage.contains('akun belum terdaftar') ||
        cleanMessage.contains('user not found') ||
        cleanMessage.contains('email tidak ditemukan') ||
        cleanMessage.contains('user_not_found')) {
      return 'Akun belum terdaftar. Silakan daftar terlebih dahulu.';
    }

    if (cleanMessage.contains('email not confirmed') ||
        cleanMessage.contains('email not verified') ||
        cleanMessage.contains('belum dikonfirmasi') ||
        cleanMessage.contains('email belum terverifikasi') ||
        cleanMessage.contains('email belum diverifikasi') ||
        cleanMessage.contains('email_not_confirmed')) {
      return 'Email belum diverifikasi.\nSilakan cek email Anda terlebih dahulu.';
    }

    // Wrong email or password (note: 'invalid login credentials' is moved here, NOT to 'not registered')
    if (cleanMessage.contains('password salah') ||
        cleanMessage.contains('invalid login credentials') ||
        cleanMessage.contains('invalid credential') ||
        cleanMessage.contains('kredensial login tidak valid') ||
        cleanMessage.contains('kredensial tidak valid') ||
        cleanMessage.contains('email atau kata sandi salah') ||
        cleanMessage.contains('email/password salah') ||
        cleanMessage.contains('password is incorrect') ||
        cleanMessage.contains('invalid_credentials') ||
        cleanMessage.contains('incorrect password')) {
      return 'Email atau password yang Anda masukkan salah.';
    }

    if (cleanMessage.contains('already registered') ||
        cleanMessage.contains('already exists') ||
        cleanMessage.contains('email already in use') ||
        cleanMessage.contains('signup_email_exists') ||
        cleanMessage.contains('user already registered') ||
        cleanMessage.contains('akun sudah terdaftar')) {
      return 'Akun sudah terdaftar.';
    }

    if (cleanMessage.contains('invalid otp') ||
        cleanMessage.contains('token has expired') ||
        cleanMessage.contains('invalid token') ||
        cleanMessage.contains('expired token') ||
        cleanMessage.contains('token has expired or is invalid') ||
        cleanMessage.contains('kode verifikasi salah') ||
        cleanMessage.contains('otp salah')) {
      return 'Kode verifikasi salah atau kedaluwarsa.';
    }

    if (cleanMessage.contains('otp expired') ||
        cleanMessage.contains('kode verifikasi kedaluwarsa') ||
        cleanMessage.contains('otp kedaluwarsa')) {
      return 'Kode verifikasi telah kedaluwarsa.';
    }

    if (cleanMessage.contains('cancelled') ||
        cleanMessage.contains('canceled') ||
        cleanMessage.contains('dibatalkan')) {
      return 'Proses masuk dibatalkan.';
    }

    // Default fallback to rawMessage if it has a value, otherwise show generic message
    if (rawMessage.trim().isNotEmpty) {
      return rawMessage;
    }

    return 'Terjadi kesalahan pada server.';
  }

  static void showSuccess(String message) {
    _showSnackbar(
      title: 'Berhasil',
      message: message,
      bgColor: AppColors.success,
      icon: LucideIcons.circleCheck,
    );
  }

  static void showInfo(String message) {
    _showSnackbar(
      title: 'Informasi',
      message: message,
      bgColor: AppColors.primary,
      icon: LucideIcons.info,
    );
  }

  static void showNotification({required String title, required String message}) {
    _showSnackbar(
      title: title,
      message: message,
      bgColor: AppColors.primary,
      icon: LucideIcons.bell,
    );
  }

  static void _showSnackbar({
    required String title,
    required String message,
    required Color bgColor,
    required IconData icon,
  }) {
    if (suppressSnackbars) return;

    final messenger = scaffoldMessengerKey.currentState;
    if (messenger == null) return;

    final view = PlatformDispatcher.instance.views.first;
    final double safeAreaBottom = MediaQueryData.fromView(view).padding.bottom;
        
    final double bottomMargin = safeAreaBottom + 86.0;

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.only(left: 16, right: 16, bottom: bottomMargin),
        duration: const Duration(seconds: 4),
        content: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: bgColor.withValues(alpha: 0.5),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: bgColor.withValues(alpha: 0.2),
                blurRadius: 16,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  // Left Accent border (White looks clean on solid vibrant colors)
                  Container(
                    width: 6,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                  const SizedBox(width: 16),

                  // Refined Status Icon with soft white background circle
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Message Text and Header
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            message,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Close button
                  GestureDetector(
                    onTap: () {
                      scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
                    },
                    child: Container(
                      color: Colors.transparent,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      alignment: Alignment.center,
                      child: Icon(
                        LucideIcons.x,
                        color: Colors.white.withValues(alpha: 0.7),
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
