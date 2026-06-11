import 'package:buildmatch_mobile/features/setting/domain/entities/setting_user_entity.dart';
import '../../../../config/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/screen_size.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/widgets/global_header_background.dart';
import '../../../../core/widgets/global_alert_dialog.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/setting_bloc.dart';
import '../bloc/setting_event.dart';
import '../bloc/setting_state.dart';
import '../widgets/customer_service_banner_widget.dart';
import '../widgets/setting_menu_card_widget.dart';
import '../widgets/setting_profile_header_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:buildmatch_mobile/features/inbox/data/models/consultation_room_model.dart';

class SettingPageProvider extends StatelessWidget {
  const SettingPageProvider({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SettingBloc>(
          create: (_) => sl<SettingBloc>()..add(const LoadUserProfileEvent()),
        ),
        BlocProvider<AuthBloc>(
          create: (_) => sl<AuthBloc>(),
        ),
      ],
      child: const SettingPage(),
    );
  }
}

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> with WidgetsBindingObserver {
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
    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        context.read<SettingBloc>().add(const LoadUserProfileEvent());
      }
    }
  }

  Future<void> _handleCustomerServiceTap(BuildContext context) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          color: AppColors.primaryOrange,
        ),
      ),
    );

    try {
      final supabase = Supabase.instance.client;
      final currentUserId = supabase.auth.currentUser?.id;
      if (currentUserId == null) {
        throw Exception('User tidak terautentikasi.');
      }

      final userRoleRes = await supabase
          .from('users')
          .select('role_id')
          .eq('id', currentUserId)
          .single();
      final roleId = userRoleRes['role_id'] as int;
      final isClient = roleId == 2;

      final adminRes = await supabase
          .from('users')
          .select('id, full_name, avatar_url')
          .eq('role_id', 1)
          .limit(1)
          .maybeSingle();
      
      if (adminRes == null) {
        throw Exception('Admin BuildMatch tidak ditemukan.');
      }
      final adminId = adminRes['id'] as String;

      final String checkClientId = isClient ? currentUserId : adminId;
      final String checkProfId = isClient ? adminId : currentUserId;

      final existingRoom = await supabase
          .from('consultation_rooms')
          .select('''
            *,
            client:users!client_id(full_name, avatar_url),
            professional:users!professional_id(full_name, avatar_url)
          ''')
          .eq('client_id', checkClientId)
          .eq('professional_id', checkProfId)
          .filter('project_id', 'is', null)
          .maybeSingle();

      Map<String, dynamic> roomJson;
      if (existingRoom != null) {
        roomJson = Map<String, dynamic>.from(existingRoom);
      } else {
        final newRoom = await supabase
            .from('consultation_rooms')
            .insert({
              'client_id': checkClientId,
              'professional_id': checkProfId,
              'project_id': null,
              'status': 'active',
            })
            .select('''
              *,
              client:users!client_id(full_name, avatar_url),
              professional:users!professional_id(full_name, avatar_url)
            ''')
            .single();
        roomJson = Map<String, dynamic>.from(newRoom);
      }

      final otherUser = isClient ? roomJson['professional'] : roomJson['client'];
      roomJson['other_user_name'] = otherUser?['full_name'];
      roomJson['other_user_avatar_url'] = otherUser?['avatar_url'];

      final roomModel = ConsultationRoomModel.fromJson(roomJson);

      if (context.mounted) {
        Navigator.pop(context);
        context.push('/inbox/${roomModel.id}', extra: roomModel);
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        SnackbarUtils.showError('Gagal membuat room chat: ${e.toString()}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<SettingBloc, SettingState>(
          listener: (context, state) {
            if (state is SettingUpdateSuccess) {
              SnackbarUtils.showSuccess('Profil berhasil diperbarui.');
              context.read<SettingBloc>().add(const LoadUserProfileEvent());
            } else if (state is SettingUpdateError) {
              SnackbarUtils.showError(state.message);
            } else if (state is SettingError) {
              SnackbarUtils.showError(state.message);
            }
          },
        ),
        BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthLoggedOut) {
              SnackbarUtils.showSuccess('Berhasil keluar akun.');
              context.go('/auth');
            } else if (state is AuthError) {
              SnackbarUtils.showError(state.message);
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: BlocBuilder<SettingBloc, SettingState>(
          builder: (context, state) {
            if (state is SettingLoading) {
              return const _LoadingView();
            }

            final SettingUserEntity user;
            final bool notifEnabled;
            final int? roleId;

            if (state is SettingLoaded) {
              user = state.user;
              notifEnabled = state.notificationEnabled;
              roleId = user.roleId;
            } else if (state is SettingUpdateLoading) {
              user = state.user;
              notifEnabled = true;
              roleId = user.roleId;
            } else if (state is SettingUpdateSuccess) {
              user = state.user;
              notifEnabled = true;
              roleId = user.roleId;
            } else if (state is SettingUpdateError) {
              user = state.user;
              notifEnabled = true;
              roleId = user.roleId;
            } else {
              // SettingError or SettingInitial: Show beautiful default placeholder view
              user = const SettingUserEntity(
                id: 'default-user',
                email: 'tamu@buildmatch.co.id',
                fullName: 'Tamu BuildMatch',
                avatarUrl: null,
                phoneNumber: '-',
                address: '-',
                roleId: 2,
                roleName: 'client',
              );
              notifEnabled = true;
              roleId = 2;
            }

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _SettingHeader(
                    avatarUrl: user.avatarUrl,
                    displayName: user.fullName ?? user.email,
                    roleId: roleId,
                  ),
                ),

                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    context.widthPct(0.05),
                    20,
                    context.widthPct(0.05),
                    100,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _SectionLabel(label: 'Bantuan & Dukungan'),
                      const SizedBox(height: 10),
                      CustomerServiceBannerWidget(
                        onTap: () => _handleCustomerServiceTap(context),
                      ),
                      const SizedBox(height: 24),

                      _SectionLabel(label: 'Profil Saya'),
                      const SizedBox(height: 10),
                      SettingMenuCardWidget(children: [
                        SettingMenuItemWidget(
                          icon: LucideIcons.userRoundPen,
                          title: 'Informasi Pribadi',
                          subtitle: 'Nama, email, nomor telepon',
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondaryDark,
                          ),
                          onTap: () async {
                            final didUpdate = await context.push<bool>(
                              '/setting-edit-profile',
                              extra: user,
                            );
                            if (didUpdate == true && context.mounted) {
                              context.read<SettingBloc>().add(const LoadUserProfileEvent());
                            }
                          },
                        ),
                        SettingMenuItemWidget(
                          icon: LucideIcons.landmark,
                          title: 'Rekening Bank',
                          subtitle: 'Informasi rekening bank penerima payout',
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondaryDark,
                          ),
                          onTap: () => context.push('/setting-bank'),
                        ),
                        if (roleId != 2 &&
                            roleId != null) ...[
                          SettingMenuItemWidget(
                            icon: LucideIcons.wallet,
                            title: 'Keuangan',
                            subtitle: 'History pencairan dana & transaksi',
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textSecondaryDark,
                            ),
                            onTap: () => context.push('/setting-finance'),
                          ),
                          SettingMenuItemWidget(
                            icon: LucideIcons.folderOpen,
                            title: 'Portofolio',
                            subtitle: 'Deskripsi proyek, foto',
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textSecondaryDark,
                            ),
                            onTap: () => context.push(
                              '/detail-portofolio?professionalId=${user.id}&role=${user.roleName}',
                            ),
                          ),
                          SettingMenuItemWidget(
                            icon: LucideIcons.star,
                            title: 'Ulasan & Rating',
                            subtitle: 'Rating dan Ulasan yang diberikan Klien',
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textSecondaryDark,
                            ),
                            onTap: () => context.push('/ulasan-rating'),
                          ),
                        ],
                      ]),
                      const SizedBox(height: 24),

                      // ---- Pengaturan Aplikasi ----
                      _SectionLabel(label: 'Pengaturan Aplikasi'),
                      const SizedBox(height: 10),
                      SettingMenuCardWidget(children: [
                        SettingMenuItemWidget(
                          icon: LucideIcons.bell,
                          title: 'Notifikasi',
                          subtitle: 'Push, email & SMS',
                          trailing: Switch.adaptive(
                            value: notifEnabled,
                            activeThumbColor: Colors.white,
                            activeTrackColor: AppColors.primaryOrange,
                            onChanged: (val) => context
                                .read<SettingBloc>()
                                .add(ToggleNotificationEvent(isEnabled: val)),
                          ),
                        ),
                        SettingMenuItemWidget(
                          icon: LucideIcons.settings,
                          title: 'Syarat & Ketentuan',
                          subtitle: 'Kebijakan privasi & layanan',
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondaryDark,
                          ),
                          onTap: () => context.push('/terms-conditions'),
                        ),
                      ]),
                      const SizedBox(height: 24),

                      // ---- Sesi ----
                      _SectionLabel(label: 'Sesi'),
                      const SizedBox(height: 10),
                      SettingMenuCardWidget(children: [
                        SettingMenuItemWidget(
                          icon: LucideIcons.logOut,
                          iconColor: AppColors.error,
                          iconBackgroundColor: AppColors.error.withValues(alpha: 0.1),
                          title: 'Keluar Akun',
                          titleColor: AppColors.error,
                          subtitle: 'Keluar dari aplikasi BuildMatch',
                          onTap: () {
                            GlobalAlertDialog.show(
                              context: context,
                              title: 'Keluar Akun',
                              message: 'Apakah Anda yakin ingin keluar dari akun BuildMatch Anda?',
                              confirmText: 'Keluar',
                              cancelText: 'Batal',
                              isDangerous: true,
                              icon: LucideIcons.logOut,
                              onConfirm: () {
                                context.read<AuthBloc>().add(AuthLogoutRequested());
                              },
                            );
                          },
                        ),
                      ]),
                      const SizedBox(height: 32),

                      // ---- App Version ----
                      Center(
                        child: Text(
                          'Versi Aplikasi 2.4.1 · Build 241',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondaryDark,
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// Private sub-widgets
// ──────────────────────────────────────────────

class _SettingHeader extends StatelessWidget {
  final String? avatarUrl;
  final String displayName;
  final int? roleId;

  const _SettingHeader({
    required this.avatarUrl,
    required this.displayName,
    required this.roleId,
  });

  @override
  Widget build(BuildContext context) {
    final double avatarRadius = context.widthPct(0.15).clamp(48.0, 72.0);
    final double topPadding = MediaQuery.of(context).padding.top;
    final double backgroundHeight = topPadding + 52 + avatarRadius;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GlobalHeaderBackground(
          height: backgroundHeight,
          curveHeight: 48,
        ),
        Container(
          width: double.infinity,
          margin: EdgeInsets.only(top: topPadding + 32, bottom: 24),
          child: SettingProfileHeaderWidget(
            avatarUrl: avatarUrl,
            displayName: displayName,
            roleId: roleId,
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTextStyles.bodyMedium.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondaryDark,
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(
        color: AppColors.primary,
        strokeWidth: 2.5,
      ),
    );
  }
}
