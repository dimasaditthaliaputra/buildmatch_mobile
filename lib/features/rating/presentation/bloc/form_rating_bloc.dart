import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/supabase_constants.dart';
import '../../domain/entities/form_rating_entity.dart';
import '../../domain/usecases/submit_form_rating.dart';
import 'form_rating_event.dart';
import 'form_rating_state.dart';

import 'package:buildmatch_mobile/services/local_storage_service.dart';
import 'package:buildmatch_mobile/features/setting/domain/repositories/setting_repository.dart';

class FormRatingBloc extends Bloc<FormRatingEvent, FormRatingState> {
  final SubmitFormRating submitFormRating;
  final LocalStorageService localStorageService;
  final SettingRepository settingRepository;

  FormRatingBloc({
    required this.submitFormRating,
    required this.localStorageService,
    required this.settingRepository,
  }) : super(const FormRatingState()) {
    on<LoadFormRatingData>(_onLoadData);
    on<FormRatingStarSelected>(_onStarSelected);
    on<FormRatingDescriptionChanged>(_onDescriptionChanged);
    on<FormRatingFileUrlChanged>(_onFileUrlChanged);
    on<SubmitFormRatingRequested>(_onSubmit);
  }

  Future<void> _onLoadData(
    LoadFormRatingData event,
    Emitter<FormRatingState> emit,
  ) async {
    emit(state.copyWith(
      clientId: event.clientId,
      clientName: event.clientName,
      clientImageUrl: event.clientImageUrl,
      status: FormRatingStatus.loading,
    ));

    String reviewerRole = 'client';

    final cachedProfileJson = localStorageService.getString('cached_user_profile');
    if (cachedProfileJson != null && cachedProfileJson.isNotEmpty) {
      try {
        final Map<String, dynamic> jsonMap = jsonDecode(cachedProfileJson);
        final roleId = jsonMap['role_id'] as int?;
        if (roleId != null) {
          reviewerRole = _mapRoleIdToRoleString(roleId) ?? 'client';
        }
      } catch (e) {
        debugPrint('Error parsing cached profile in Bloc: $e');
      }
    } else {
      final profileResult = await settingRepository.getUserProfile();
      profileResult.fold(
        (failure) => reviewerRole = 'client',
        (userProfile) {
          reviewerRole = _mapRoleIdToRoleString(userProfile.roleId) ?? 
                       userProfile.roleName ?? 
                       'client';
        },
      );
    }

    String targetRole = event.role ?? '';
    if (targetRole.isEmpty || targetRole.toLowerCase() == 'unknown') {
      if (reviewerRole == 'client') {
        targetRole = 'contractor'; 
      } else {
        targetRole = 'client';
      }
    }

    String? clientImageUrl = event.clientImageUrl;
    String clientName = event.clientName;

    try {
      final adminClient = SupabaseClient(
        SupabaseConstants.url,
        SupabaseConstants.anonKey,
      );

      final projectRes = await adminClient
          .from('projects')
          .select('client_id, architect_id, contractor_id')
          .eq('id', event.clientId)
          .single();

      final String? projClientId = projectRes['client_id'] as String?;
      final String? projArchitectId = projectRes['architect_id'] as String?;
      final String? projContractorId = projectRes['contractor_id'] as String?;

      String? revieweeId;
      final target = targetRole.toLowerCase();
      if (target == 'client') {
        revieweeId = projClientId;
      } else if (target == 'architect' || target == 'arsitek') {
        revieweeId = projArchitectId;
      } else if (target == 'contractor' || target == 'kontraktor') {
        revieweeId = projContractorId;
      }

      if (revieweeId != null) {
        final userRes = await adminClient
            .from('users')
            .select('full_name, avatar_url')
            .eq('id', revieweeId)
            .single();

        clientName = userRes['full_name'] as String? ?? clientName;
        clientImageUrl = userRes['avatar_url'] as String? ?? clientImageUrl;
      }
    } catch (e) {
      debugPrint('Error fetching reviewee profile in FormRatingBloc: $e');
    }

    emit(state.copyWith(
      role: targetRole,
      reviewerRole: reviewerRole,
      clientName: clientName,
      clientImageUrl: clientImageUrl,
      status: FormRatingStatus.initial,
    ));
  }

  void _onStarSelected(
    FormRatingStarSelected event,
    Emitter<FormRatingState> emit,
  ) {
    emit(state.copyWith(selectedRating: event.rating));
  }

  void _onDescriptionChanged(
    FormRatingDescriptionChanged event,
    Emitter<FormRatingState> emit,
  ) {
    emit(state.copyWith(description: event.description));
  }

  void _onFileUrlChanged(
    FormRatingFileUrlChanged event,
    Emitter<FormRatingState> emit,
  ) {
    emit(state.copyWith(
      fileUrl: event.fileUrl,
      nullifyFileUrl: event.fileUrl == null,
    ));
  }

  Future<void> _onSubmit(
    SubmitFormRatingRequested event,
    Emitter<FormRatingState> emit,
  ) async {
    if (state.selectedRating == 0) {
      emit(state.copyWith(
        status: FormRatingStatus.failure,
        errorMessage: 'Pilih rating terlebih dahulu.',
      ));
      return;
    }

    emit(state.copyWith(status: FormRatingStatus.loading));

    final entity = FormRatingEntity(
      clientId: state.clientId,
      clientName: state.clientName,
      clientImageUrl: state.clientImageUrl,
      rating: state.selectedRating,
      description: state.description,
      fileUrl: state.fileUrl,
      targetRole: state.role,
    );

    final result = await submitFormRating.execute(entity);

    result.fold(
      (failure) => emit(state.copyWith(
        status: FormRatingStatus.failure,
        errorMessage: failure.message,
      )),
      (_) => emit(state.copyWith(status: FormRatingStatus.success)),
    );
  }

  String? _mapRoleIdToRoleString(int? roleId) {
    if (roleId == 4) return 'contractor';
    if (roleId == 3) return 'architect';
    if (roleId == 2) return 'client';
    return null;
  }
}