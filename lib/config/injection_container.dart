import 'package:buildmatch_mobile/features/architect/data/datasources/architect_milestone_remote_data_source.dart';
import 'package:buildmatch_mobile/features/architect/data/datasources/architect_project_detail_remote_data_source.dart';
import 'package:buildmatch_mobile/features/architect/data/datasources/architect_project_offer_remote_datasource.dart';
import 'package:buildmatch_mobile/features/architect/data/datasources/architect_project_request_remote_datasource.dart';
import 'package:buildmatch_mobile/features/architect/data/repositories/architect_milestone_repository_impl.dart';
import 'package:buildmatch_mobile/features/architect/data/repositories/architect_project_detail_repository_impl.dart';
import 'package:buildmatch_mobile/features/architect/data/repositories/architect_project_offer_repository_impl.dart';
import 'package:buildmatch_mobile/features/architect/data/repositories/architect_project_request_repository_impl.dart';
import 'package:buildmatch_mobile/features/architect/domain/repositories/architect_project_detail_repository.dart';
import 'package:buildmatch_mobile/features/architect/domain/repositories/architect_milestone_repository.dart';
import 'package:buildmatch_mobile/features/architect/domain/repositories/architect_project_offer_repository.dart';
import 'package:buildmatch_mobile/features/architect/domain/repositories/architect_project_request_repository.dart';
import 'package:buildmatch_mobile/features/architect/domain/usecases/get_architect_all_project.dart';
import 'package:buildmatch_mobile/features/architect/domain/usecases/get_architect_project_by_status.dart';
import 'package:buildmatch_mobile/features/architect/domain/usecases/get_architect_project_detail.dart';
import 'package:buildmatch_mobile/features/architect/domain/usecases/get_architect_project_offer_usecase.dart';
import 'package:buildmatch_mobile/features/architect/domain/usecases/get_architect_project_requests.dart';
import 'package:buildmatch_mobile/features/architect/domain/usecases/get_architect_publikasi_milestone_usecase.dart';
import 'package:buildmatch_mobile/features/architect/domain/usecases/get_architect_system_milestones_usecase.dart';
import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_project_detail_bloc.dart';
import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_project_offer_bloc.dart';
import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_project_request_bloc.dart';
import 'package:buildmatch_mobile/features/milestone/data/datasources/milestone_architect_remote_data_source.dart';
import 'package:buildmatch_mobile/features/milestone/data/repositories/milestone_architect_repository_impl.dart';
import 'package:buildmatch_mobile/features/milestone/domain/repositories/milestone_architect_repository.dart';
import 'package:buildmatch_mobile/features/milestone/domain/usecases/get_architect_milestones_usecase.dart';
import 'package:buildmatch_mobile/features/milestone/presentation/bloc/milestone_architect_bloc.dart';
import 'package:buildmatch_mobile/features/milestone/domain/usecases/save_milestone_proof_architect_usecase.dart';
import 'package:get_it/get_it.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:buildmatch_mobile/services/local_storage_service.dart';

// Profile Feature Clean Architecture Imports
import '../features/contractor/data/datasources/contractor_milestone_remote_data_source.dart';
import '../features/contractor/data/repositories/contractor_milestone_repository_impl.dart';
import '../features/contractor/domain/repositories/contractor_milestone_repository.dart';
import '../features/contractor/domain/usecases/contractor_get_system_milestones_usecase.dart';
import '../features/contractor/domain/usecases/contractor_publikasi_milestone_usecase.dart';

import '../features/profile/data/datasources/profile_local_data_source.dart';
import '../features/profile/data/datasources/profile_remote_data_source.dart';
import '../features/profile/data/repositories/profile_repository_impl.dart';
import '../features/profile/domain/repositories/profile_repository.dart';
import '../features/profile/domain/usecases/setup_profile_usecase.dart';
import '../features/profile/presentation/bloc/profile_bloc.dart';

import '../core/network/network_info.dart';

import '../features/auth/data/datasources/auth_remote_data_source.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/domain/usecases/login_usecase.dart';
import '../features/auth/domain/usecases/register_usecase.dart';
import '../features/auth/domain/usecases/logout_usecase.dart';
import '../features/auth/domain/usecases/login_with_google_usecase.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';

// Roles Feature Clean Architecture Imports
import '../features/auth/data/datasources/roles_local_data_source.dart';
import '../features/auth/data/repositories/roles_repository_impl.dart';
import '../features/auth/domain/repositories/roles_repository.dart';
import '../features/auth/domain/usecases/getdata_roles_usecase.dart';
import '../features/auth/presentation/bloc/roles_bloc.dart';

import '../features/onboarding/data/datasources/onboarding_local_data_source.dart';
import '../features/onboarding/data/repositories/onboarding_repository_impl.dart';
import '../features/onboarding/domain/repositories/onboarding_repository.dart';
import '../features/onboarding/domain/usecases/get_onboarding_pages.dart';
import '../features/onboarding/presentation/bloc/onboarding_bloc.dart';

import '../features/contractor/data/datasources/contractor_project_request_remote_datasource.dart';
import '../features/contractor/domain/usecases/get_contractor_project_requests.dart';
import '../features/contractor/data/repositories/contractor_project_request_repository_impl.dart.dart';
import '../features/contractor/domain/repositories/contractor_project_request_repository.dart';
import '../features/contractor/presentation/bloc/contractor_project_request_bloc.dart';

import '../features/contractor/data/repositories/contractor_dashboard_repository_impl.dart';
import '../features/contractor/domain/repositories/contractor_dashboard_repository.dart';
import '../features/contractor/domain/usecases/get_contractor_dashboard_usecase.dart';
import '../features/contractor/presentation/bloc/contractor_dashboard_bloc.dart';
import '../features/contractor/data/datasources/contractor_dashboard_remote_datasource.dart';

import '../features/contractor/domain/usecases/get_contractor_project_offer_usecase.dart';
import '../features/contractor/domain/repositories/contractor_project_offer_repository.dart';
import '../features/contractor/data/repositories/contractor_project_offer_repository_impl.dart';
import '../features/contractor/presentation/bloc/contractor_project_offer_bloc.dart';
import '../features/contractor/data/datasources/contractor_project_offer_remote_datasource.dart';

import '../features/contractor/data/datasources/contractor_project_detail_data_source.dart';
import '../features/contractor/data/repositories/contractor_project_detail_repository_impl.dart';
import '../features/contractor/domain/repositories/contractor_project_detail_repository.dart';
import '../features/contractor/domain/usecases/get_contractor_project_detail.dart';
import '../features/contractor/presentation/bloc/contractor_project_detail_bloc.dart';

import '../features/contractor/data/datasources/contractor_project_list_datasource.dart';
import '../features/contractor/data/repositories/contractor_project_list_impl.dart';
import '../features/contractor/domain/repositories/contractor_project_list_repository.dart';
import '../features/contractor/domain/usecases/get_all_project.dart';
import '../features/contractor/domain/usecases/get_project_by_status.dart';
import '../features/contractor/presentation/bloc/contractor_project_list_bloc.dart';

import '../features/rating/data/datasources/form_rating_remote_data_source.dart';
import '../features/rating/data/repositories/form_rating_repository_impl.dart';
import '../features/rating/domain/repositories/form_rating_repository.dart';
import '../features/rating/domain/usecases/submit_form_rating.dart';
import '../features/rating/presentation/bloc/form_rating_bloc.dart';

import '../features/waiting_approval/data/datasources/waiting_approval_local_data_source.dart';
import '../features/waiting_approval/data/repositories/waiting_approval_repository_impl.dart';
import '../features/waiting_approval/domain/repositories/waiting_approval_repository.dart';
import '../features/waiting_approval/domain/usecases/get_verification_status_usecase.dart';
import '../features/waiting_approval/presentation/bloc/waiting_approval_bloc.dart';

import '../features/detail_portofolio/data/datasources/portofolio_remote_data_source.dart';
import '../features/detail_portofolio/data/repositories/portofolio_repository_impl.dart';
import '../features/detail_portofolio/domain/repositories/portofolio_repository.dart';
import '../features/detail_portofolio/domain/usecases/get_portofolio_usecase.dart';
import '../features/detail_portofolio/presentation/bloc/portofolio_bloc.dart';

import '../features/contractor/data/datasources/contractor_progres_local_data_source.dart';
import '../features/contractor/data/repositories/contractor_progres_repository_impl.dart';
import '../features/contractor/domain/repositories/contractor_progres_repository.dart';
import '../features/contractor/domain/usecases/get_contractor_progres_usecases.dart';
import '../features/contractor/presentation/bloc/contractor_add_progres_bloc.dart';

// Architect Dashboard Feature
import 'package:buildmatch_mobile/features/architect/data/datasources/architect_dashboard_remote_datasource.dart';
import 'package:buildmatch_mobile/features/architect/data/repositories/architect_dashboard_repository_impl.dart';
import 'package:buildmatch_mobile/features/architect/domain/repositories/architect_dashboard_repository.dart';
import 'package:buildmatch_mobile/features/architect/domain/usecases/get_architect_dashboard_usecase.dart';
import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_dashboard_bloc.dart';
// Architect Project List Feature
import 'package:buildmatch_mobile/features/architect/domain/repositories/architect_project_list_repository.dart';
import 'package:buildmatch_mobile/features/architect/data/datasources/architect_project_list_datasource.dart';
import 'package:buildmatch_mobile/features/architect/data/repositories/architect_project_list_impl.dart';
import 'package:buildmatch_mobile/features/architect/presentation/bloc/architect_project_list_bloc.dart';

// Client Dashboard Feature
import '../features/client/dashboard/data/datasources/client_dashboard_remote_data_source.dart';
import '../features/client/project/data/repositories/client_dashboard_repository_impl.dart';
import '../features/client/dashboard/domain/repositories/client_dashboard_repository.dart';
import '../features/client/dashboard/domain/usecase/get_client_dashboard_usecase.dart';
import '../features/client/dashboard/presentation/bloc/client_dashboard_bloc.dart';

// Client Project Feature
import '../features/client/project/data/datasources/client_project_remote_data_source.dart';
import '../features/client/project/data/repositories/client_project_repository_impl.dart';
import '../features/client/project/domain/repositories/client_project_repository.dart';
import '../features/client/project/domain/usecases/get_client_projects_usecase.dart';
import '../features/client/project/presentation/bloc/client_project_bloc.dart';
import '../features/client/project/presentation/bloc/client_project_detail_bloc.dart';
import '../features/client/project/domain/usecases/get_client_project_detail_usecase.dart';

// milestone contractor
import '../features/milestone/data/datasources/milestone_contractor_remote_data_source.dart';
import '../features/milestone/data/repositories/milestone_contractor_repository_impl.dart';
import '../features/milestone/domain/repositories/milestone_contractor_repository.dart';
import '../features/milestone/domain/usecases/get_architect_milestones_usecase.dart';
import '../features/milestone/domain/usecases/save_milestone_proof_architect_usecase.dart';
import '../features/milestone/domain/usecases/mark_milestone_revision_completed_architect_usecase.dart';
import '../features/milestone/domain/usecases/mark_progress_revision_completed_architect_usecase.dart';
import '../features/milestone/presentation/bloc/milestone_architect_bloc.dart';
import '../features/milestone/domain/usecases/get_milestones_contractor_usecase.dart';
import '../features/milestone/domain/usecases/save_milestone_proof_contractor_usecase.dart';
import '../features/milestone/domain/usecases/mark_milestone_revision_completed_contractor_usecase.dart';
import '../features/milestone/domain/usecases/mark_progress_revision_completed_contractor_usecase.dart';
import '../features/milestone/presentation/bloc/milestone_contractor_bloc.dart';

// Project Offers Feature
import '../features/client/project_offers/data/datasources/project_offers_remote_data_source.dart';
import '../features/client/project_offers/data/repositories/project_offers_repository_impl.dart';
import '../features/client/project_offers/domain/repositories/project_offers_repository.dart';
import '../features/client/project_offers/domain/usecases/project_offers_usecases.dart';
import '../features/client/project_offers/presentation/bloc/project_offers_bloc.dart';

// Notifications Feature
import '../features/notifications/data/datasources/notification_remote_data_source.dart';
import '../features/notifications/data/repositories/notification_repository_impl.dart';
import '../features/notifications/domain/repositories/notification_repository.dart';
import '../features/notifications/presentation/bloc/notification_bloc.dart';

// Inbox Feature
import '../features/inbox/data/datasources/inbox_remote_data_source.dart';
import '../features/inbox/data/datasources/inbox_local_data_source.dart';
import '../features/inbox/data/repositories/inbox_repository_impl.dart';
import '../features/inbox/domain/repositories/inbox_repository.dart';
import '../features/inbox/domain/usecases/get_consultation_rooms_usecase.dart';
import '../features/inbox/domain/usecases/get_chat_messages_usecase.dart';
import '../features/inbox/domain/usecases/send_message_usecase.dart';
import '../features/inbox/domain/usecases/edit_message_usecase.dart';
import '../features/inbox/domain/usecases/get_or_create_chat_room_usecase.dart';
import '../features/inbox/domain/usecases/mark_messages_as_read_usecase.dart';
import '../features/inbox/presentation/bloc/inbox_list_bloc.dart';
import '../features/inbox/presentation/bloc/chat_room_bloc.dart';

// Setting Feature
import '../features/setting/data/datasources/setting_remote_data_source.dart';
import '../features/setting/data/repositories/setting_repository_impl.dart';
import '../features/setting/domain/repositories/setting_repository.dart';
import '../features/setting/domain/usecases/get_user_profile_usecase.dart';
import '../features/setting/domain/usecases/update_user_profile_usecase.dart';
import '../features/setting/presentation/bloc/setting_bloc.dart';

// Rating Feature
import '../features/rating/data/datasources/rating_remote_data_source.dart';
import '../features/rating/data/repositories/rating_repository_impl.dart';
import '../features/rating/domain/repositories/rating_repository.dart';
import '../features/rating/domain/usecases/get_rating_stats_usecase.dart';
import '../features/rating/domain/usecases/get_reviews_usecase.dart';
import '../features/rating/presentation/bloc/rating_bloc.dart';

import '../features/reference_crud/data/datasources/category_remote_data_source.dart';
import '../features/reference_crud/data/repositories/category_repository_impl.dart';
import '../features/reference_crud/domain/repositories/category_repository.dart';
import '../features/reference_crud/domain/usecases/category_usecases.dart';
import '../features/reference_crud/presentation/bloc/category_bloc.dart';

// Mitra Profile Feature
import '../features/client/mitra_profile/data/datasources/mitra_profile_remote_data_source.dart';
import '../features/client/mitra_profile/data/repositories/mitra_profile_repository_impl.dart';
import '../features/client/mitra_profile/domain/repositories/mitra_profile_repository.dart';
import '../features/client/mitra_profile/domain/usecases/get_mitra_profile_detail_usecase.dart';
import '../features/client/mitra_profile/domain/usecases/get_mitra_portfolios_usecase.dart';
import '../features/client/mitra_profile/domain/usecases/get_mitra_reviews_usecase.dart';
import '../features/client/mitra_profile/presentation/bloc/mitra_profile_bloc.dart';

// Mitra Portfolio Feature
import '../features/client/mitra_portfolio/data/datasources/portfolio_remote_datasource.dart';
import '../features/client/mitra_portfolio/data/repositories/portfolio_repository_impl.dart';
import '../features/client/mitra_portfolio/domain/repositories/portfolio_repository.dart';
import '../features/client/mitra_portfolio/domain/usecases/get_portfolios_usecase.dart';
import '../features/client/mitra_portfolio/domain/usecases/get_portfolio_detail_usecase.dart';
import '../features/client/mitra_portfolio/presentation/bloc/portfolio_bloc.dart';

// Client Milestone Feature
import '../features/milestone/data/datasources/client_milestone_remote_data_source.dart';
import '../features/milestone/data/repositories/client_milestone_repository_impl.dart';
import '../features/milestone/domain/repositories/client_milestone_repository.dart';
import '../features/milestone/domain/usecases/get_client_milestones_usecase.dart';
import '../features/milestone/presentation/bloc/client_milestone_bloc.dart';

// Client Design Request Feature
import '../features/client/design_request/data/datasources/design_request_remote_datasource.dart';
import '../features/client/design_request/data/repositories/design_request_repository_impl.dart';
import '../features/client/design_request/domain/repositories/design_request_repository.dart';
import '../features/client/design_request/domain/usecases/submit_design_request_usecase.dart';
import '../features/client/design_request/presentation/bloc/design_request_bloc.dart';

// Client Build Request Feature
import '../features/client/build_request/data/datasources/build_request_remote_datasource.dart';
import '../features/client/build_request/data/repositories/build_request_repository_impl.dart';
import '../features/client/build_request/domain/repositories/build_request_repository.dart';
import '../features/client/build_request/domain/usecases/submit_build_request_usecase.dart';
import '../features/client/build_request/presentation/bloc/build_request_bloc.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Local Storage Service
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton(() => sharedPreferences);
  sl.registerLazySingleton(() => LocalStorageService(sl()));

  sl.registerFactory(
    () => AuthBloc(
      loginUseCase: sl(),
      registerUseCase: sl(),
      logoutUseCase: sl(),
      loginWithGoogleUseCase: sl(),
    ),
  );

  // Roles Feature
  sl.registerFactory(() => RolesBloc(getRolesDataUseCase: sl()));
  sl.registerLazySingleton(() => GetRolesDataUseCase(sl()));
  sl.registerLazySingleton<RolesRepository>(
    () => RolesRepositoryImpl(localDataSource: sl()),
  );
  sl.registerLazySingleton<RolesLocalDataSource>(
    () => RolesLocalDataSourceImpl(),
  );

  sl.registerFactory(() => OnboardingBloc(sl()));
  sl.registerLazySingleton(() => GetOnboardingPages(sl()));
  sl.registerLazySingleton<OnboardingRepository>(
    () => OnboardingRepositoryImpl(localDataSource: sl()),
  );
  sl.registerLazySingleton<OnboardingLocalDataSource>(
    () => OnboardingLocalDataSourceImpl(),
  );

  sl.registerLazySingleton(() => LoginUseCase(sl()));
  sl.registerLazySingleton(() => RegisterUseCase(sl()));
  sl.registerLazySingleton(() => LogoutUseCase(sl()));
  sl.registerLazySingleton(() => LoginWithGoogleUseCase(sl()));

  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(),
  );

  sl.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl(sl()));
  sl.registerLazySingleton(() => Connectivity());

  initContractorDashboard();
  initContractorProjectDetail();
  initContractorProjectRequest();
  initFormRating();
  initDetailPortofolio();
  initProjectContractorList();
  initContractorMilestone();
  initMilestoneContractorPage();

  initProfileSetup();
  initWaitingApproval();
  initClientDashboard();
  initClientProject();
  initContractorProgres();
  initContractorProjectOffer();

  initArchitectDashboard();
  initArchitectProjectList();
  initArchitectProjectDetail();
  initArchitectProjectRequest();
  initArchitectProjectOffer();
  initArchitectMilestone();
  initMilestoneArchitectPage();
  initProjectOffers();
  initNotifications();
  initInbox();
  initSetting();
  initRating();
  initReferenceCrud();
  initMitraProfile();
  initMitraPortfolio();
  initClientMilestone();
  initDesignRequest();
  initBuildRequest();
}

void initDesignRequest() {
  sl.registerFactory(() => DesignRequestBloc(submitDesignRequestUseCase: sl()));
  sl.registerLazySingleton(() => SubmitDesignRequestUseCase(sl()));
  sl.registerLazySingleton<DesignRequestRepository>(
    () => DesignRequestRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<DesignRequestRemoteDataSource>(
    () => DesignRequestRemoteDataSourceImpl(),
  );
}

void initContractorDashboard() {
  sl.registerFactory(() => ContractorDashboardBloc(getDashboardUseCase: sl()));
  sl.registerLazySingleton(
    () => GetContractorDashboardUseCase(repository: sl()),
  );
  sl.registerLazySingleton<ContractorDashboardRepository>(
    () => ContractorDashboardRepositoryImpl(
      remoteDataSource: sl(),
      localStorageService: sl(),
    ),
  );
  sl.registerLazySingleton<ContractorDashboardRemoteDataSource>(
    () => ContractorDashboardRemoteDataSourceImpl(),
  );
}

void initContractorProjectDetail() {
  sl.registerFactory(() => ContractorProjectDetailBloc(sl()));
  sl.registerLazySingleton(() => GetContractorProjectDetailUseCase(sl()));
  sl.registerLazySingleton<ContractorProjectDetailRepository>(
    () => ContractorProjectDetailRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ContractorProjectDetailRemoteDataSource>(
    () => ContractorProjectDetailRemoteDataSourceImpl(),
  );
}

void initContractorProjectRequest() {
  sl.registerFactory(() => ContractorProjectRequestBloc(sl()));
  sl.registerLazySingleton(() => GetContractorProjectRequests(sl()));
  sl.registerLazySingleton<ContractorProjectRequestRepository>(
    () => ContractorProjectRequestRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ContractorProjectRequestRemoteDataSource>(
    () => ContractorProjectRequestRemoteDataSourceImpl(),
  );
}

void initContractorProjectOffer() {
  sl.registerFactory(
    () => ContractorProjectOfferBloc(getPenawaranUseCase: sl()),
  );
  sl.registerLazySingleton(() => GetContractorProjectOfferUsecase(sl()));
  sl.registerLazySingleton<ContractorProjectOfferRepository>(
    () => ContractorProjectOfferRepositoryImpl(
      remoteDataSource: sl(),
      networkInfo: sl(),
    ),
  );
  sl.registerLazySingleton<ContractorProjectOfferRemoteDataSource>(
    () => PenawaranRemoteDataSourceImpl(),
  );
}

void initFormRating() {
  sl.registerFactory(
    () => FormRatingBloc(
      submitFormRating: sl(),
      localStorageService: sl(),
      settingRepository: sl(),
    ),
  );
  sl.registerLazySingleton(() => SubmitFormRating(sl()));
  sl.registerLazySingleton<FormRatingRepository>(
    () => FormRatingRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<FormRatingRemoteDataSource>(
    () => FormRatingRemoteDataSourceImpl(),
  );
}

void initDetailPortofolio() {
  sl.registerFactory(
    () => PortofolioBloc(
      getPortofoliosUsecase: sl(),
      getLatestPortofolioUsecase: sl(),
      getUserRoleUsecase: sl(),
      tambahPortofolioUsecase: sl(),
      editPortofolioUsecase: sl(),
      hapusPortofolioUsecase: sl(),
    ),
  );
  sl.registerLazySingleton(() => GetPortofoliosUsecase(sl()));
  sl.registerLazySingleton(() => GetLatestPortofolioUsecase(sl()));
  sl.registerLazySingleton(() => GetUserRoleUsecase(sl()));
  sl.registerLazySingleton(() => TambahPortofolioUsecase(sl()));
  sl.registerLazySingleton(() => EditPortofolioUsecase(sl()));
  sl.registerLazySingleton(() => HapusPortofolioUsecase(sl()));
  sl.registerLazySingleton<PortofolioRepository>(
    () => PortofolioRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<PortofolioRemoteDataSource>(
    () => PortofolioRemoteDataSourceImpl(),
  );
}

void initProjectContractorList() {
  sl.registerFactory(
    () => ContractorProjectListBloc(
      getAllProjects: sl(),
      getProjectsByStatus: sl(),
    ),
  );
  sl.registerLazySingleton(() => GetAllProjects(sl()));
  sl.registerLazySingleton(() => GetProjectsByStatus(sl()));
  sl.registerLazySingleton<ContractorProjectListRepository>(
    () => ContractorProjectListRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ContractorProjectListRemoteDataSource>(
    () => ContractorProjectRemoteDataSourceImpl(),
  );
}

void initProfileSetup() {
  sl.registerFactory(
    () => ProfileBloc(
      setupProfileUseCase: sl(),
      registerUseCase: sl(),
      loginUseCase: sl(),
    ),
  );
  sl.registerLazySingleton(() => SetupProfileUseCase(sl()));
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(localDataSource: sl(), remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ProfileLocalDataSource>(
    () => ProfileLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<ProfileRemoteDataSource>(
    () => ProfileRemoteDataSourceImpl(),
  );
}

void initWaitingApproval() {
  sl.registerFactory(() => WaitingApprovalBloc(getVerificationStatus: sl()));
  sl.registerLazySingleton(() => GetVerificationStatusUseCase(sl()));
  sl.registerLazySingleton<WaitingApprovalRepository>(
    () => WaitingApprovalRepositoryImpl(localDataSource: sl()),
  );
  sl.registerLazySingleton<WaitingApprovalLocalDataSource>(
    () => WaitingApprovalLocalDataSourceImpl(),
  );
}

void initArchitectProjectDetail() {
  sl.registerFactory(() => ArchitectProjectDetailBloc(sl()));
  sl.registerLazySingleton(() => GetArchitectProjectDetail(sl()));
 sl.registerLazySingleton<ArchitectProjectDetailRepository>(
  () => ArchitectProjectDetailRepositoryImpl(sl()), 
  
);
  sl.registerLazySingleton<ArchitectProjectDetailRemoteDataSource>(
    () => ArchitectProjectDetailRemoteDataSourceImpl(),
  );
}

void initArchitectProjectOffer() {
  sl.registerFactory(
    () => ArchitectProjectOfferBloc(getPenawaranUseCase: sl()),
  );
  sl.registerLazySingleton(() => GetArchitectProjectOfferUsecase(sl()));
  sl.registerLazySingleton<ArchitectProjectOfferRepository>(
    () => ArchitectProjectOfferRepositoryImpl(
      remoteDataSource: sl(),
      networkInfo: sl(),
    ),
  );
 sl.registerLazySingleton<ArchitectProjectOfferRemoteDataSource>(
  () => ArchitectPenawaranRemoteDataSourceImpl(),
);
}

void initArchitectProjectRequest() {
  sl.registerFactory(() => ArchitectProjectRequestBloc(sl()));
  sl.registerLazySingleton(() => GetArchitectProjectRequests(sl()));
  sl.registerLazySingleton<ArchitectProjectRequestRepository>(
  () => ArchitectProjectRequestRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ArchitectProjectRequestRemoteDataSource>(
    () => ArchitectProjectRequestRemoteDataSourceImpl(),
  );
}

void initArchitectProjectList() {
  sl.registerFactory(
    () => ArchitectProjectListBloc(
      getAllProjects: sl(),
      getProjectsByStatus: sl(),
    ),
  );
  sl.registerLazySingleton(() => ArchitectGetAllProjects(sl()));
  sl.registerLazySingleton(() => ArchitectGetProjectsByStatus(sl()));
  sl.registerLazySingleton<ArchitectProjectListRepository>(
    () => ArchitectProjectListRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ArchitectProjectListRemoteDataSource>(
    () => ArchitectProjectRemoteDataSourceImpl(),
  );
}

void initArchitectMilestone() {
  sl.registerLazySingleton<ArchitectMilestoneRemoteDataSource>(
    () => ArchitectMilestoneRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<ArchitectMilestoneRepository>(
    () => ArchitectMilestoneRepositoryImpl(
      remoteDataSource: sl(),
    ),
  );
  sl.registerLazySingleton(
    () =>
        ArchitectGetSystemMilestonesUseCase(sl<ArchitectMilestoneRepository>()),
  );
  sl.registerLazySingleton(
    () =>
        ArchitectPublikasiMilestoneUseCase(sl<ArchitectMilestoneRepository>()),
  );
}

void initClientDashboard() {
  sl.registerFactory(() => ClientDashboardBloc(getDashboardUseCase: sl()));
  sl.registerLazySingleton(() => GetClientDashboardUseCase(repository: sl()));
  sl.registerLazySingleton<ClientDashboardRepository>(
    () => ClientDashboardRepositoryImpl(
      remoteDataSource: sl(),
      localStorageService: sl(),
    ),
  );
  sl.registerLazySingleton<ClientDashboardRemoteDataSource>(
    () => ClientDashboardRemoteDataSourceImpl(),
  );
}

void initClientProject() {
  sl.registerFactory(
    () => ClientProjectBloc(
      getPenawaranUseCase: sl(),
      getAllProjectsUseCase: sl(),
    ),
  );
  sl.registerFactory(() => ClientProjectDetailBloc(getDetailUseCase: sl()));
  sl.registerLazySingleton(() => GetClientProjectDetailUseCase(repository: sl()));
  sl.registerLazySingleton(() => GetClientPenawaranUseCase(repository: sl()));
  sl.registerLazySingleton(() => GetClientAllProjectsUseCase(repository: sl()));
  sl.registerLazySingleton<ClientProjectRepository>(
    () => ClientProjectRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ClientProjectRemoteDataSource>(
    () => ClientProjectRemoteDataSourceImpl(),
  );
}

void initContractorProgres() {
  sl.registerFactory(
    () => ContractorAddProgresBloc(
      getJenisPekerjaanUseCase: sl(),
      simpanProgresUseCase: sl(),
    ),
  );
  sl.registerLazySingleton(() => GetJenisPekerjaanUseCase(sl()));
  sl.registerLazySingleton(() => SimpanProgresUseCase(sl()));
  sl.registerLazySingleton<ContractorProgressRepository>(
    () => ContractorProgresRepositoryImpl(localDataSource: sl()),
  );
  sl.registerLazySingleton<ContractorProgresLocalDataSource>(
    () => ProgresLocalDataSourceImpl(),
  );
}

void initContractorMilestone() {
  sl.registerLazySingleton<ContractorMilestoneRemoteDataSource>(
    () => ContractorMilestoneRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<ContractorMilestoneRepository>(
    () => ContractorMilestoneRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton(
    () => ContractorGetSystemMilestonesUseCase(
      sl<ContractorMilestoneRepository>(),
    ),
  );
  sl.registerLazySingleton(
    () => ContractorPublikasiMilestoneUseCase(
      sl<ContractorMilestoneRepository>(),
    ),
  );
}

void initArchitectDashboard() {
  sl.registerFactory(() => ArchitectDashboardBloc(getDashboardUseCase: sl()));
  sl.registerLazySingleton(
    () => GetArchitectDashboardUseCase(repository: sl()),
  );
  sl.registerLazySingleton<ArchitectDashboardRepository>(
    () => ArchitectDashboardRepositoryImpl(
      remoteDataSource: sl(),
      localStorageService: sl(),
    ),
  );
  sl.registerLazySingleton<ArchitectDashboardRemoteDataSource>(
    () => ArchitectDashboardRemoteDataSourceImpl(),
  );
}

void initMilestoneContractorPage() {
  sl.registerFactory(() => MilestoneContractorBloc(
        getMilestonesUseCase: sl(),
        saveMilestoneProofUseCase: sl(),
        markMilestoneRevisionCompletedUseCase: sl(),
        markProgressRevisionCompletedUseCase: sl(),
      ));
  sl.registerLazySingleton(() => GetMilestonesUseCase(sl()));
  sl.registerLazySingleton(() => SaveMilestoneProofContractorUseCase(sl()));
  sl.registerLazySingleton(() => MarkMilestoneRevisionCompletedUseCase(repository: sl()));
  sl.registerLazySingleton(() => MarkProgressRevisionCompletedUseCase(repository: sl()));
  sl.registerLazySingleton<MilestoneContractorRepository>(
    () => MilestoneContractorRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<MilestoneContractorRemoteDataSource>(
    () => MilestoneContractorRemoteDataSourceImpl(),
  );
}

void initClientMilestone() {
  sl.registerFactory(() => ClientMilestoneBloc(
        getMilestonesUseCase: sl(),
        getProjectDetailUseCase: sl(),
      ));
  sl.registerLazySingleton(() => GetClientMilestonesUseCase(sl()));
  sl.registerLazySingleton<ClientMilestoneRepository>(
    () => ClientMilestoneRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ClientMilestoneRemoteDataSource>(
    () => ClientMilestoneRemoteDataSourceImpl(),
  );
}

void initMilestoneArchitectPage() {
  sl.registerFactory(() => MilestoneArchitectBloc(
        getMilestonesUseCase: sl(),
        saveMilestoneProofUseCase: sl(),
        markMilestoneRevisionCompletedUseCase: sl(),
        markProgressRevisionCompletedUseCase: sl(),
      ));
  sl.registerLazySingleton(() => GetArchitectMilestonesUseCase(sl()));
  sl.registerLazySingleton(() => SaveMilestoneProofArchitectUseCase(sl()));
  sl.registerLazySingleton(() => MarkMilestoneRevisionCompletedArchitectUseCase(repository: sl()));
  sl.registerLazySingleton(() => MarkProgressRevisionCompletedArchitectUseCase(repository: sl()));
  sl.registerLazySingleton<MilestoneArchitectRepository>(
    () => MilestoneArchitectRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<MilestoneArchitectRemoteDataSource>(
    () => MilestoneArchitectRemoteDataSourceImpl(),
  );
}

void initProjectOffers() {
  sl.registerFactory(
    () => ProjectOffersBloc(
      getProjectOffersUseCase: sl(),
      acceptBidUseCase: sl(),
      getOrCreateChatRoomUseCase: sl(),
    ),
  );
  sl.registerLazySingleton(() => GetProjectOffersUseCase(sl()));
  sl.registerLazySingleton(() => AcceptBidUseCase(sl()));
  sl.registerLazySingleton<ProjectOffersRepository>(
    () => ProjectOffersRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<ProjectOffersRemoteDataSource>(
    () => ProjectOffersRemoteDataSourceImpl(),
  );
}

void initNotifications() {
  sl.registerLazySingleton(() => NotificationBloc(repository: sl()));
  sl.registerLazySingleton<NotificationRepository>(
    () => NotificationRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<NotificationRemoteDataSource>(
    () => NotificationRemoteDataSourceImpl(),
  );
}

void initInbox() {
  // BLoCs
  sl.registerFactory(() => InboxListBloc(getConsultationRoomsUseCase: sl()));
  sl.registerFactory(
    () => ChatRoomBloc(
      getChatMessagesUseCase: sl(),
      streamChatMessagesUseCase: sl(),
      sendMessageUseCase: sl(),
      editMessageUseCase: sl(),
      markMessagesAsReadUseCase: sl(),
    ),
  );
  // Use Cases
  sl.registerLazySingleton(() => GetConsultationRoomsUseCase(sl()));
  sl.registerLazySingleton(() => GetChatMessagesUseCase(sl()));
  sl.registerLazySingleton(() => StreamChatMessagesUseCase(sl()));
  sl.registerLazySingleton(() => SendMessageUseCase(sl()));
  sl.registerLazySingleton(() => EditMessageUseCase(sl()));
  sl.registerLazySingleton(() => GetOrCreateChatRoomUseCase(sl()));
  sl.registerLazySingleton(() => MarkMessagesAsReadUseCase(sl()));
  // Repository
  sl.registerLazySingleton<InboxRepository>(
    () => InboxRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );
  // Data Sources
  sl.registerLazySingleton<InboxRemoteDataSource>(
    () => InboxRemoteDataSourceImpl(),
  );
  sl.registerLazySingleton<InboxLocalDataSource>(
    () => InboxLocalDataSourceImpl(),
  );
}

void initSetting() {
  // BLoC — registered as Factory so each page/tab gets its own instance.
  sl.registerFactory(
    () => SettingBloc(
      getUserProfileUseCase: sl(),
      updateUserProfileUseCase: sl(),
    ),
  );
  // Use Cases
  sl.registerLazySingleton(() => GetUserProfileUseCase(sl()));
  sl.registerLazySingleton(() => UpdateUserProfileUseCase(sl()));
  // Repository
  sl.registerLazySingleton<SettingRepository>(
    () => SettingRepositoryImpl(
      remoteDataSource: sl(),
      localStorageService: sl(),
    ),
  );
  // Data Source
  sl.registerLazySingleton<SettingRemoteDataSource>(
    () => SettingRemoteDataSourceImpl(),
  );
}

void initRating() {
  sl.registerFactory(
    () => RatingBloc(getRatingStatsUseCase: sl(), getReviewsUseCase: sl()),
  );
  sl.registerLazySingleton(() => GetRatingStatsUseCase(sl()));
  sl.registerLazySingleton(() => GetReviewsUseCase(sl()));
  sl.registerLazySingleton<RatingRepository>(
    () => RatingRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<RatingRemoteDataSource>(
    () => RatingRemoteDataSourceImpl(),
  );
}

void initReferenceCrud() {
  sl.registerFactory(
    () => CategoryBloc(
      getCategoriesUseCase: sl(),
      getCategoryDetailUseCase: sl(),
      createCategoryUseCase: sl(),
      updateCategoryUseCase: sl(),
      deleteCategoryUseCase: sl(),
    ),
  );

  sl.registerLazySingleton(() => GetCategoriesUseCase(sl()));
  sl.registerLazySingleton(() => GetCategoryDetailUseCase(sl()));
  sl.registerLazySingleton(() => CreateCategoryUseCase(sl()));
  sl.registerLazySingleton(() => UpdateCategoryUseCase(sl()));
  sl.registerLazySingleton(() => DeleteCategoryUseCase(sl()));

  sl.registerLazySingleton<CategoryRepository>(
    () => CategoryRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<CategoryRemoteDataSource>(
    () => CategoryRemoteDataSourceImpl(),
  );
}

void initMitraProfile() {
  sl.registerFactory(
    () => MitraProfileBloc(
      getProfileDetail: sl(),
      getPortfolios: sl(),
      getReviews: sl(),
      acceptBidUseCase: sl(),
      getOrCreateChatRoomUseCase: sl(),
    ),
  );

  sl.registerLazySingleton(() => GetMitraProfileDetailUseCase(sl()));
  sl.registerLazySingleton(() => GetMitraPortfoliosUseCase(sl()));
  sl.registerLazySingleton(() => GetMitraReviewsUseCase(sl()));

  sl.registerLazySingleton<MitraProfileRepository>(
    () => MitraProfileRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<MitraProfileRemoteDataSource>(
    () => MitraProfileRemoteDataSourceImpl(),
  );
}

void initMitraPortfolio() {
  sl.registerFactory(
    () => PortfolioBloc(
      getPortfoliosUseCase: sl(),
      getPortfolioDetailUseCase: sl(),
    ),
  );

  sl.registerLazySingleton(() => GetPortfoliosUseCase(sl()));
  sl.registerLazySingleton(() => GetPortfolioDetailUseCase(sl()));

  sl.registerLazySingleton<PortfolioRepository>(
    () => PortfolioRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<PortfolioRemoteDataSource>(
    () => PortfolioRemoteDataSourceImpl(),
  );
}

void initBuildRequest() {
  sl.registerFactory(() => BuildRequestBloc(submitUseCase: sl()));
  sl.registerLazySingleton(() => SubmitBuildRequestUseCase(sl()));
  sl.registerLazySingleton<BuildRequestRepository>(
    () => BuildRequestRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<BuildRequestRemoteDataSource>(
    () => BuildRequestRemoteDataSourceImpl(),
  );
}
