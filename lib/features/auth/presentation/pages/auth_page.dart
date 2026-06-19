import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import '../../../../config/injection_container.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_state.dart';
import '../bloc/auth_event.dart';
import '../../domain/entities/user_entity.dart';
import '../../../../core/widgets/global_background.dart';
import '../widgets/auth/login_options_view.dart';
import '../widgets/auth/email_login_form_view.dart';
import '../widgets/auth/register_form_view.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/theme/app_colors.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool _showEmailForm = false;
  bool _showRegisterForm = false;

  Future<void> _checkUserSuspensionAndRedirect(
      BuildContext context, UserEntity user) async {
    debugPrint('[AUTH PAGE] _checkUserSuspensionAndRedirect: userId=${user.id} | email=${user.email}');
    try {
      // 1. Check direct status in users table
      // Note: retry up to 2x to handle race condition with new Google Sign-In
      // where the DB trigger (handle_new_user) may not have completed yet.
      Map<String, dynamic>? userRes;
      for (int attempt = 1; attempt <= 3; attempt++) {
        userRes = await Supabase.instance.client
            .from('users')
            .select('status')
            .eq('id', user.id)
            .maybeSingle();

        debugPrint('[AUTH PAGE] Query public.users attempt $attempt: ${userRes != null ? "found" : "null"}');

        if (userRes != null) break;

        if (attempt < 3) {
          // Wait for DB trigger to complete before retrying
          debugPrint('[AUTH PAGE] public.users row not found yet, waiting 1s before retry...');
          await Future.delayed(const Duration(seconds: 1));
        }
      }

      final status = userRes?['status'] as String? ?? 'active';
      debugPrint('[AUTH PAGE] User Status: $status');

      bool isSuspended = (status == 'suspended');
      String suspensionReason = 'Akun Anda sedang ditangguhkan.';
      String? suspensionDetails;

      // 2. Check dynamic suspension in user_suspensions table
      final suspensionRes = await Supabase.instance.client
          .from('user_suspensions')
          .select('reason, duration_days, created_at')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      debugPrint('[AUTH PAGE] Suspension record: ${suspensionRes != null ? "found" : "none"}');

      if (suspensionRes != null) {
        final reason = suspensionRes['reason'] as String? ?? 'Tidak ada alasan.';
        final durationDays = suspensionRes['duration_days'] as int?;
        final createdAtStr = suspensionRes['created_at'] as String;
        final createdAt = DateTime.parse(createdAtStr);

        if (durationDays == null) {
          isSuspended = true;
          suspensionReason = 'Akun Anda sedang ditangguhkan secara permanen.';
          suspensionDetails = 'Alasan: $reason';
        } else {
          final expirationTime = createdAt.add(Duration(days: durationDays));
          if (expirationTime.isAfter(DateTime.now())) {
            isSuspended = true;
            final formatter = expirationTime.toLocal().toString().substring(0, 16);
            suspensionReason = 'Akun Anda sedang ditangguhkan.';
            suspensionDetails = 'Alasan: $reason\nBerlaku hingga: $formatter';
          }
        }
      }

      if (isSuspended) {
        debugPrint('[AUTH PAGE] Suspended User Detected');
        if (context.mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (BuildContext dialogContext) {
              return PopScope(
                canPop: false,
                child: Dialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24.0),
                  ),
                  elevation: 10,
                  backgroundColor: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16.0),
                          decoration: BoxDecoration(
                            color: AppColors.error.withAlpha(25),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lock_person_rounded,
                            color: AppColors.error,
                            size: 48,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Akun Ditangguhkan',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          suspensionReason,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            suspensionDetails ?? "Silakan hubungi administrator untuk informasi lebih lanjut.",
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: AppColors.gray,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(dialogContext).pop();
                              debugPrint('[AUTH PAGE] Redirect To Login after suspension');
                              if (context.mounted) {
                                context.read<AuthBloc>().add(AuthLogoutRequested());
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryDark,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'OK',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        }
        return;
      }
    } catch (e) {
      debugPrint('[AUTH PAGE] Error loading user status: $e');
    }

    // If not suspended, proceed to regular route destination
    debugPrint('[AUTH PAGE] Proceeding to getHomeRouteForCurrentUser()');
    AppRouter.getHomeRouteForCurrentUser().then((destination) {
      debugPrint('[AUTH PAGE] Navigating to: $destination');
      if (context.mounted) {
        context.go(destination);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AuthBloc>(),
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthSuccess) {
              _checkUserSuspensionAndRedirect(context, state.user);
            } else if (state is AuthRegisterSuccess) {
              context.go('/otp', extra: state.user.email);
            } else if (state is AuthRegisterTemporarySuccess) {
              final Map<String, dynamic> tempData = {
                'email': state.email,
                'password': state.password,
                'name': state.name,
              };
              context.go('/choose-roles', extra: tempData);
            } else if (state is AuthGoogleRegisterSuccess) {
              context.go('/choose-roles');
            } else if (state is AuthError) {
              SnackbarUtils.showAuthError(state.message);
            }
          },
          child: GlobalBackground(
            showSecondaryDecoration: _showEmailForm,
            child: SafeArea(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.0, 0.05),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: _showRegisterForm
                    ? RegisterFormView(
                        key: const ValueKey('register_form'),
                        onBackPressed: () => setState(() {
                          _showRegisterForm = false;
                        }),
                        onLoginTapped: () => setState(() {
                          _showRegisterForm = false;
                          _showEmailForm = true;
                        }),
                      )
                    : _showEmailForm
                    ? EmailLoginFormView(
                        key: const ValueKey('email_form'),
                        onBackPressed: () =>
                            setState(() => _showEmailForm = false),
                        onRegisterTapped: () => setState(() {
                          _showEmailForm = false;
                          _showRegisterForm = true;
                        }),
                      )
                    : LoginOptionsView(
                        key: const ValueKey('login_options'),
                        onEmailLoginTapped: () =>
                            setState(() => _showEmailForm = true),
                        onRegisterTapped: () =>
                            setState(() => _showRegisterForm = true),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
