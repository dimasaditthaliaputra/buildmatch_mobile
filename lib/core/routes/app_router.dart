import 'package:buildmatch_mobile/features/architect/domain/entities/Architect_project_detail_entity.dart';
import 'package:buildmatch_mobile/features/architect/domain/entities/architect_project_list_entity.dart';
import '../../features/contractor/domain/entities/contractor_project_detail_entity.dart';
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:buildmatch_mobile/config/injection_container.dart';
import 'package:buildmatch_mobile/services/local_storage_service.dart';
import 'package:buildmatch_mobile/services/push_notification_service.dart';
import 'package:buildmatch_mobile/features/setting/domain/repositories/setting_repository.dart';
import 'package:buildmatch_mobile/features/waiting_approval/domain/repositories/waiting_approval_repository.dart';
import 'package:buildmatch_mobile/features/auth/presentation/pages/choose_roles_page.dart';
import 'package:buildmatch_mobile/features/auth/presentation/pages/otp_page.dart';
import 'package:buildmatch_mobile/features/milestone/presentation/pages/milestone_architect_page.dart';

import '../../features/contractor/presentation/pages/contractor_milestone_form_page.dart';
import 'package:buildmatch_mobile/features/architect/presentation/pages/architect_milestone_form_page.dart';
import '../../features/client/project_offers/presentation/pages/offering_project_page.dart';
import '../../features/detail_portofolio/presentation/pages/detail_portofolio_page.dart';
import '../../features/detail_portofolio/presentation/pages/portofolio_list_page.dart';
import '../../features/detail_portofolio/domain/entities/portofolio_entity.dart';
import '../../features/rating/presentation/pages/form_rating_page.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// Dynamic Bottom Navigation Shell
import 'package:buildmatch_mobile/core/widgets/global_bottom_navigation/main_layout_shell.dart';
import 'package:buildmatch_mobile/core/widgets/global_bottom_navigation/navigation_menu_config.dart';

// Features - Client Projects
import '../../features/client/design_request/presentation/pages/design_request_page.dart';
import '../../features/client/build_request/presentation/pages/build_request_page.dart';
import '../../features/client/project/presentation/pages/client_project_detail_page.dart';

// Core Widgets / Common Pages
import '../widgets/no_connection_page.dart';

// Features - Splash & Onboarding
import '../../features/splash/presentation/pages/splash_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';

// Features - Auth
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/profile/presentation/pages/profile_user_page.dart';

// Features - Contractor Role
import '../../features/contractor/presentation/pages/contractor_project_requests_page.dart';
import '../../features/contractor/presentation/pages/project_detail_page.dart';
import '../../features/contractor/presentation/pages/contractor_project_offer_page.dart';
import '../../features/contractor/presentation/pages/contractor_add_progres_page.dart';

// Features - Architect Role
import '../../features/architect/presentation/pages/architect_project_detail_page.dart';
import 'package:buildmatch_mobile/features/architect/presentation/pages/architect_project_offer.dart';
import '../../features/architect/presentation/pages/architect_project_list.dart';
import 'package:buildmatch_mobile/features/architect/presentation/pages/architect_project_requests_page.dart';

// Features - Waiting Approval (Contractor Verification)
import '../../features/waiting_approval/presentation/pages/verif_contractor_page.dart';

// Features - Milestone
import '../../features/milestone/presentation/pages/milestone_contractor_page.dart';
import '../../features/milestone/presentation/pages/milestone_document_page.dart';
import '../../features/contractor/domain/entities/contractor_project_list_entity.dart';

// Features - Notifications
import '../../features/notifications/presentation/pages/list_notification_page.dart';

// Features - Inbox
import '../../features/inbox/presentation/pages/list_contact_chat_page.dart';
import '../../features/inbox/presentation/pages/room_chat_page.dart';
import '../../features/inbox/domain/entities/consultation_room_entity.dart';

// Features - Setting
import '../../features/setting/domain/entities/setting_user_entity.dart';
import '../../features/setting/presentation/pages/setting_page.dart';
import '../../features/setting/presentation/pages/setting_profile_page.dart';
import '../../features/setting/presentation/pages/terms_conditions_page.dart';
// Features - Rating
import '../../features/rating/presentation/pages/list_rating_page.dart';

// Features - Reference CRUD
import '../../features/reference_crud/presentation/pages/category_list_page.dart';
import '../../features/reference_crud/presentation/pages/category_detail_page.dart';
import '../../features/reference_crud/presentation/pages/category_form_page.dart';
import '../../features/reference_crud/domain/entities/category_entity.dart';

// Features - Mitra Profile
import '../../features/client/mitra_profile/presentation/pages/mitra_profile_detail_page.dart';

// Features - Mitra Portfolio
import '../../features/client/mitra_portfolio/presentation/pages/portfolio_list_page.dart';
import '../../features/client/mitra_portfolio/presentation/pages/portfolio_detail_page.dart';

// Features - Client Milestone
import '../../features/milestone/presentation/pages/client_milestone_page.dart';
import '../../features/milestone/presentation/pages/client_milestone_timeline_page.dart';
import '../../features/milestone/presentation/pages/milestone_report_page.dart';
import '../../features/milestone/domain/entities/client_milestone_entity.dart';

class AppRouter {
  AppRouter._();

  static Future<String> getHomeRouteForCurrentUser() async {
    debugPrint(
      '=== ROUTER DIAGNOSTIC: getHomeRouteForCurrentUser() called ===',
    );
    final currentUser = Supabase.instance.client.auth.currentUser;
    debugPrint(
      'Current Auth User: ${currentUser?.id} | Email: ${currentUser?.email}',
    );
    if (currentUser == null) {
      final hasShownOnboarding =
          sl<LocalStorageService>().getBool('has_shown_onboarding') ?? false;
      return hasShownOnboarding ? '/auth' : '/onboarding';
    }

    // Set OneSignal user ID for push notification routing mapping
    PushNotificationService.setUserId(currentUser.id);

    final settingRepository = sl<SettingRepository>();
    final profileResult = await settingRepository.getUserProfile();

    return profileResult.fold(
      (failure) {
        debugPrint('Profile Result: Left (Failure) -> ${failure.message}');
        final cachedProfileJson = sl<LocalStorageService>().getString(
          'cached_user_profile',
        );
        debugPrint('Cached Profile fallback: $cachedProfileJson');
        if (cachedProfileJson != null && cachedProfileJson.isNotEmpty) {
          try {
            final Map<String, dynamic> jsonMap = jsonDecode(cachedProfileJson);
            final roleId = jsonMap['role_id'] as int?;
            debugPrint('Parsed Cached roleId: $roleId');
            if (roleId == null) {
              return '/choose-roles';
            }
            if (roleId == 4) {
              // contractor_vendor
              if (jsonMap['status'] == 'pending_verification') {
                return '/verif-contractor';
              }
              return '/contractor-dashboard';
            } else if (roleId == 3) {
              // architect
              return '/architect-dashboard';
            } else if (roleId == 2) {
              // client
              return '/client-dashboard';
            }
          } catch (e) {
            debugPrint('Error parsing cached profile: $e');
          }
        }
        return '/auth';
      },
      (userProfile) async {
        debugPrint('Profile Result: Right (Success)');
        final roleId = userProfile.roleId;
        debugPrint(
          'Fetched User Profile roleId: $roleId | Name: ${userProfile.fullName}',
        );

        if (roleId == null) {
          debugPrint(
            'Redirecting to /choose-roles because roleId is null in database!',
          );
          return '/choose-roles';
        }

        final isNewUserWithoutProfile =
            (roleId == 2 || roleId == 3) &&
            (userProfile.phoneNumber == null ||
                userProfile.phoneNumber!.isEmpty) &&
            (userProfile.address == null || userProfile.address!.isEmpty);

        if (isNewUserWithoutProfile) {
          debugPrint(
            'Redirecting to /choose-roles because this is a new user without completed profile setup!',
          );
          return '/choose-roles';
        }

        if (roleId == 4) {
          // contractor_vendor
          final waitingRepo = sl<WaitingApprovalRepository>();
          final verifResult = await waitingRepo.getVerificationStatus();
          bool isApproved = false;
          verifResult.fold(
            (failure) => isApproved = false,
            (status) => isApproved = status.status.toLowerCase() == 'approved',
          );

          if (!isApproved) {
            final cachedProfileJson = sl<LocalStorageService>().getString(
              'cached_user_profile',
            );
            if (cachedProfileJson != null) {
              try {
                final Map<String, dynamic> jsonMap = jsonDecode(
                  cachedProfileJson,
                );
                jsonMap['status'] = 'pending_verification';
                await sl<LocalStorageService>().setString(
                  'cached_user_profile',
                  jsonEncode(jsonMap),
                );
              } catch (_) {}
            }
            return '/verif-contractor';
          } else {
            final cachedProfileJson = sl<LocalStorageService>().getString(
              'cached_user_profile',
            );
            if (cachedProfileJson != null) {
              try {
                final Map<String, dynamic> jsonMap = jsonDecode(
                  cachedProfileJson,
                );
                jsonMap['status'] = 'active';
                await sl<LocalStorageService>().setString(
                  'cached_user_profile',
                  jsonEncode(jsonMap),
                );
              } catch (_) {}
            }
            return '/contractor-dashboard';
          }
        } else if (roleId == 3) {
          // architect
          return '/architect-dashboard';
        } else if (roleId == 2) {
          // client
          return '/client-dashboard';
        } else {
          return '/choose-roles';
        }
      },
    );
  }

  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final location = state.uri.toString();
      debugPrint('=== GoRouter redirect triggered ===');
      debugPrint('Location: $location');

      final isSplash = location == '/splash';
      final isOnboarding = location == '/onboarding';
      final isNoConnection = location == '/no-connection';

      final currentUser = Supabase.instance.client.auth.currentUser;
      debugPrint('Current Auth User in GoRouter: ${currentUser?.id}');

      if (currentUser == null) {
        if (isSplash || isOnboarding || isNoConnection) {
          return null;
        }

        final isAuthPage =
            location == '/auth' ||
            location.startsWith('/otp') ||
            location.startsWith('/choose-roles') ||
            location.startsWith('/setup-profile');
        if (!isAuthPage) {
          final hasShownOnboarding =
              sl<LocalStorageService>().getBool('has_shown_onboarding') ??
              false;
          return hasShownOnboarding ? '/auth' : '/onboarding';
        }
        return null;
      } else {
        if (isSplash || isOnboarding || location == '/auth') {
          final cachedProfileJson = sl<LocalStorageService>().getString(
            'cached_user_profile',
          );
          debugPrint('GoRouter checking cached profile: $cachedProfileJson');
          if (cachedProfileJson != null) {
            try {
              final Map<String, dynamic> jsonMap = jsonDecode(
                cachedProfileJson,
              );
              final roleId = jsonMap['role_id'] as int?;
              debugPrint('GoRouter found cached roleId: $roleId');

              if (roleId == null) {
                debugPrint(
                  'GoRouter redirecting to /choose-roles due to null cached roleId',
                );
                return '/choose-roles';
              }

              final phoneNumber = jsonMap['phone_number'] as String?;
              final address = jsonMap['address'] as String?;

              final isNewUserWithoutProfile =
                  (roleId == 2 || roleId == 3) &&
                  (phoneNumber == null || phoneNumber.isEmpty) &&
                  (address == null || address.isEmpty);

              if (isNewUserWithoutProfile) {
                debugPrint(
                  'GoRouter redirecting to /choose-roles because cached profile is incomplete',
                );
                return '/choose-roles';
              }

              if (roleId == 4) {
                // contractor_vendor
                if (jsonMap['status'] == 'pending_verification') {
                  return '/verif-contractor';
                } else {
                  return '/contractor-dashboard';
                }
              } else if (roleId == 3) {
                // architect
                return '/architect-dashboard';
              } else if (roleId == 2) {
                // client
                return '/client-dashboard';
              }
            } catch (e) {
              debugPrint('GoRouter cache decode error: $e');
            }
          }
          debugPrint('GoRouter returned null, proceeding to $location');
          return null;
        }

        if (location == '/contractor-dashboard') {
          final cachedProfileJson = sl<LocalStorageService>().getString(
            'cached_user_profile',
          );
          if (cachedProfileJson != null) {
            try {
              final Map<String, dynamic> jsonMap = jsonDecode(
                cachedProfileJson,
              );
              final roleId = jsonMap['role_id'] as int?;
              if (roleId == 4) {
                // contractor_vendor
                if (jsonMap['status'] == 'pending_verification') {
                  return '/verif-contractor';
                }
              }
            } catch (_) {}
          }
        }

        return null;
      }
    },
    routes: [
      // 1. COMMON / GLOBAL ROUTES
      GoRoute(
        path: '/splash',
        name: 'splash',
        pageBuilder: (context, state) => buildFadeTransitionPage(
          key: state.pageKey,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: '/no-connection',
        name: 'no-connection',
        builder: (context, state) => const NoConnectionPage(),
      ),
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        pageBuilder: (context, state) => buildFadeTransitionPage(
          key: state.pageKey,
          child: const OnboardingPage(),
        ),
      ),

      // 2. AUTHENTICATION ROUTES
      GoRoute(
        path: '/auth',
        name: 'auth',
        builder: (context, state) {
          return const AuthPage();
        },
      ),
      GoRoute(
        path: '/otp',
        name: 'otp',
        builder: (context, state) {
          final email = state.extra as String? ?? '';
          return OtpPage(email: email);
        },
      ),
      GoRoute(
        path: '/choose-roles',
        name: 'choose-roles',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return ChooseRolesPage(tempData: extra);
        },
      ),
      GoRoute(
        path: '/setup-profile',
        name: 'setup-profile',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final roleId = extra['roleId'] as int?;

          String roleStr = 'client';
          if (roleId == 4)
            roleStr = 'contractor';
          else if (roleId == 3)
            roleStr = 'architect';

          return SetupProfilePage(role: roleStr, tempData: extra);
        },
      ),
      GoRoute(
        path: '/verif-contractor',
        name: 'verif-contractor',
        builder: (context, state) => const VerifContractorProvider(),
      ),

      // 3. CLIENT / HOME ROUTES
      GoRoute(
        path: '/client-dashboard',
        name: 'client-dashboard',
        builder: (context, state) {
          final tabStr = state.uri.queryParameters['tab'];
          final initialTab = tabStr != null ? int.tryParse(tabStr) ?? 0 : 0;
          return MainLayoutShell(role: UserRole.client, initialTab: initialTab);
        },
      ),
      GoRoute(
        path: '/client-proyek',
        name: 'client-proyek',
        builder: (context, state) {
          final tabStr = state.uri.queryParameters['tab'];
          final status = state.uri.queryParameters['status'];
          final category = state.uri.queryParameters['category'];

          final initialTab = tabStr != null ? int.tryParse(tabStr) ?? 1 : 1;

          final extraData = state.extra as Map<String, dynamic>? ?? {};
          final finalStatus = extraData['status'] as String? ?? status;
          final finalCategory = extraData['category'] as String? ?? category;

          return MainLayoutShell(
            role: UserRole.client,
            initialTab: initialTab,
            innerTab: int.tryParse(
              state.uri.queryParameters['innerTab'] ?? '0',
            ),
            statusFilter: finalStatus,
          );
        },
      ),
      GoRoute(
        path: '/penawaran-project/:projectId',
        name: 'penawaran-project',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          return PenawaranProjectPageWrapper(projectId: projectId);
        },
      ),
      GoRoute(
        path: '/client-project-detail/:projectId',
        name: 'client-project-detail',
        builder: (context, state) {
          final projectId = state.pathParameters['projectId'] ?? '';
          return ClientProjectDetailPage(projectId: projectId);
        },
      ),
      GoRoute(
        path: '/client-milestone/:projectId',
        name: 'client-milestone',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final projectId = state.pathParameters['projectId'] ?? '';
          return ClientMilestonePageProvider(
            projectId: projectId,
            projectName: extra['projectName'] as String? ?? '',
            projectLocation: extra['projectLocation'] as String? ?? '',
          );
        },
      ),
      GoRoute(
        path: '/client-milestone-timeline',
        name: 'client-milestone-timeline',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final milestones =
              extra['milestones'] as List<ClientMilestoneEntity>? ?? [];
          return ClientMilestoneTimelinePage(
            projectId: extra['projectId'] as String? ?? '',
            projectName: extra['projectName'] as String? ?? '',
            projectLocation: extra['projectLocation'] as String? ?? '',
            milestones: milestones,
          );
        },
      ),
      GoRoute(
        path: '/client-milestone-report',
        name: 'client-milestone-report',
        builder: (context, state) {
          final milestone = state.extra as ClientMilestoneEntity;
          return ClientMilestoneReportPage(milestone: milestone);
        },
      ),

      // 4. CONTRACTOR ROLE ROUTES
      GoRoute(
        path: '/contractor-dashboard',
        name: 'contractor-dashboard',
        builder: (context, state) {
          final tabStr = state.uri.queryParameters['tab'];
          final initialTab = tabStr != null ? int.tryParse(tabStr) ?? 0 : 0;
          return MainLayoutShell(
            role: UserRole.contractor,
            initialTab: initialTab,
          );
        },
      ),
      GoRoute(
        path: '/contractor-proyek-requests',
        name: 'contractor-proyek-requests',
        builder: (context, state) =>
            const ContractorProjectRequestsPageProvider(),
      ),
      GoRoute(
        path: '/contractor-proyek-offer',
        name: 'contractor-proyek-offer',
        builder: (context, state) {
          final project = state.extra as ContractorProjectDetailEntity;
          return ContractorProjectOfferPageProvider(project: project);
        },
      ),
      GoRoute(
        path: '/proyek-detail/:id',
        name: 'proyek-detail',
        pageBuilder: (context, state) {
          final String id = state.pathParameters['id'] ?? '0';
          final bool isFromRequest = state.extra as bool? ?? true;
          return buildFadeTransitionPage(
            key: state.pageKey,
            child: ProjectDetailPage(
              projectId: id,
              isFromRequest: isFromRequest,
            ),
          );
        },
      ),
      GoRoute(
        path: '/contractor-project-list',
        name: 'contractor-project-list',
        builder: (context, state) =>
            const MainLayoutShell(role: UserRole.contractor, initialTab: 1),
      ),
      GoRoute(
        path: '/contractor-add-progres',
        name: 'contractor-add-progres',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final milestone_id = extra['milestone_id'] as String? ?? '';
          final progresSebelumnya = (extra['progresSebelumnya'] as num? ?? 0.0)
              .toDouble();
          final paymentAmount = (extra['paymentAmount'] as num? ?? 0.0)
              .toDouble();
          final isConstruction = extra['isConstruction'] as bool? ?? false;
          return ContractorAddProgresPageWrapper(
            milestone_id: milestone_id,
            progresSebelumnya: progresSebelumnya,
            paymentAmount: paymentAmount,
            isConstruction: isConstruction,
          );
        },
      ),
      GoRoute(
        path: '/contractor-milestone-form',
        name: 'contractor-milestone-form',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final double totalNilai =
              extra['totalNilaiKontrak'] as double? ?? 0.0;
          final String projectId = extra['projectId'] as String? ?? '';
          return ContractorMilestoneFormPage(
            totalNilaiKontrak: totalNilai,
            projectId: projectId,
          );
        },
      ),
      GoRoute(
        path: '/milestone-contractor',
        name: 'milestone-contractor',
        builder: (context, state) {
          final project = state.extra as ContractorProjectListEntity?;
          return MilestoneContractorProvider(project: project);
        },
      ),
      GoRoute(
        path: '/milestone-document',
        name: 'milestone-document',
        builder: (context, state) {
          final projectId = state.extra as String? ?? '';
          return MilestoneDocumentPage(projectId: projectId);
        },
      ),

      // 5. ARCHITECT ROLE ROUTES
      GoRoute(
        path: '/architect-dashboard',
        name: 'architect-dashboard',
        builder: (context, state) {
          final tabStr = state.uri.queryParameters['tab'];
          final initialTab = tabStr != null ? int.tryParse(tabStr) ?? 0 : 0;
          return MainLayoutShell(
            role: UserRole.architect,
            initialTab: initialTab,
          );
        },
      ),

      GoRoute(
        path: '/architect-project-detail/:id',
        name: 'architect-project-detail',
        pageBuilder: (context, state) {
          final String id = state.pathParameters['id'] ?? '0';
          final bool isFromRequest = state.extra as bool? ?? false;
        
          return buildFadeTransitionPage(
            key: state.pageKey,
            child: ArchitectProjectDetailPage(
              projectId: id,
              isFromRequest: isFromRequest,
),
    );
  },
),
    GoRoute(
      path: '/architect-proyek-requests',
      name: 'architect-proyek-requests',
      builder: (context, state) => 
            const ArchitectProjectRequestsPageProvider(),
    ),
      GoRoute(
        path: '/architect-project-offer',
        name: 'architect-project-offer',
        builder: (context, state) {
          final project = state.extra as ArchitectProjectDetailEntity;
          return ArchitectProjectOfferPageProvider(project: project);
        },
      ),

      GoRoute(
        path: '/architect-project-list',
        name: 'architect-project-list',
        builder: (context, state) => const ProjectArchitectListPageWrapper(),
      ),

      GoRoute(
        path: '/architect-milestone-form',
        name: 'architect-milestone-form',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final double totalNilai =
              (extra['totalNilaiKontrak'] as num? ?? 0.0).toDouble();
          final String projectId = extra['projectId'] as String? ?? '';
          return ArchitectMilestoneFormPage(
            projectId: projectId,
            totalNilaiKontrak: totalNilai,
          );
        },
      ),

      GoRoute(
        path: '/milestone-architect',
        name: 'milestone-architect',
        builder: (context, state) {
          final project = state.extra as ArchitectProjectListEntity?;
          return MilestoneArchitectProvider(project: project);
        },
      ),

      // 6. GLOBAL FUNCTION
      GoRoute(
        path: '/rating',
        name: 'rating',
        builder: (context, state) {
          final Map<String, dynamic>? extra =
              state.extra as Map<String, dynamic>?;
          final String clientId = extra?['clientId'] as String? ?? '';
          final String clientName = extra?['clientName'] as String? ?? '';
          final String? clientImageUrl = extra?['clientImageUrl'] as String?;
          final String? role =
              state.uri.queryParameters['role'] ?? extra?['role'] as String?;
          return FormRatingPage(
            clientId: clientId,
            clientName: clientName,
            clientImageUrl: clientImageUrl,
            role: role,
          );
        },
      ),
      GoRoute(
        path: '/detail-portofolio',
        name: 'detail-portofolio',
        builder: (context, state) {
          final professionalId = state.uri.queryParameters['professionalId'];
          final role = state.uri.queryParameters['role'];
          return PortofolioListPageProvider(
            professionalId: professionalId,
            role: role,
          );
        },
        routes: [
          GoRoute(
            path: 'form',
            name: 'detail-portofolio-form',
            builder: (context, state) => DetailPortofolioPageProvider(
              portfolio: state.extra as PortofolioEntity?,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/notifications',
        name: 'notifications',
        builder: (context, state) => const ListNotificationPage(),
      ),

      // 7. INBOX ROUTES
      GoRoute(
        path: '/inbox',
        name: 'inbox',
        builder: (context, state) => const ListContactChatPage(),
      ),
      GoRoute(
        path: '/inbox/:roomId',
        name: 'room-chat',
        builder: (context, state) {
          final roomId = state.pathParameters['roomId'] ?? '';
          final room = state.extra as ConsultationRoomEntity?;
          return RoomChatPage(roomId: roomId, room: room);
        },
      ),
      // 8. SETTING ROUTES
      GoRoute(
        path: '/setting',
        name: 'setting',
        builder: (context, state) => const SettingPageProvider(),
      ),
      GoRoute(
        path: '/setting-edit-profile',
        name: 'setting-edit-profile',
        builder: (context, state) {
          final user = state.extra as SettingUserEntity?;
          return SettingProfilePageProvider(initialUser: user);
        },
      ),
      GoRoute(
        path: '/terms-conditions',
        name: 'terms-conditions',
        builder: (context, state) => const TermsConditionsPage(),
      ),
      GoRoute(
        path: '/ulasan-rating',
        name: 'ulasan-rating',
        builder: (context, state) => const ListRatingPageProvider(),
      ),
      GoRoute(
        path: '/mitra-profile/:professionalId',
        name: 'mitra-profile',
        builder: (context, state) {
          final id = state.pathParameters['professionalId'] ?? '';
          final projectId = state.uri.queryParameters['projectId'];
          final bidId = state.uri.queryParameters['bidId'];
          return MitraProfileDetailPageProvider(
            professionalId: id,
            projectId: projectId,
            bidId: bidId,
          );
        },
      ),
      GoRoute(
        path: '/mitra-portfolio/:professionalId',
        name: 'portfolio-list',
        builder: (context, state) {
          final id = state.pathParameters['professionalId'] ?? '';
          return PortfolioListPageProvider(professionalId: id);
        },
      ),
      GoRoute(
        path: '/portfolio-detail/:portfolioId',
        name: 'portfolio-detail',
        builder: (context, state) {
          final id = state.pathParameters['portfolioId'] ?? '';
          return PortfolioDetailPageProvider(portfolioId: id);
        },
      ),

      GoRoute(
        path: '/design-request',
        name: 'design-request',
        builder: (context, state) => const DesignRequestPageProvider(),
      ),

      GoRoute(
        path: '/build-request',
        name: 'build-request',
        builder: (context, state) => const BuildRequestPageProvider(),
      ),

      // Contoh CRUD
      GoRoute(
        path: '/reference-crud',
        name: 'reference-crud',
        builder: (context, state) => const CategoryListPageProvider(),
      ),
      GoRoute(
        path: '/reference-crud/detail/:id',
        name: 'reference-crud-detail',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return CategoryDetailPageProvider(categoryId: id);
        },
      ),
      GoRoute(
        path: '/reference-crud/form',
        name: 'reference-crud-form',
        builder: (context, state) {
          final category = state.extra as CategoryEntity?;
          return CategoryFormPageProvider(category: category);
        },
      ),
    ],
  );
}

CustomTransitionPage<void> buildFadeTransitionPage({
  required LocalKey key,
  required Widget child,
  Duration duration = const Duration(milliseconds: 1000),
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
        child: child,
      );
    },
  );
}
