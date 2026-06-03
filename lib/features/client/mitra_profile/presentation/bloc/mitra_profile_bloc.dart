import 'dart:developer' as developer;
import 'package:buildmatch_mobile/features/inbox/domain/usecases/get_or_create_chat_room_usecase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'mitra_profile_event.dart';
import 'mitra_profile_state.dart';
import '../../domain/usecases/get_mitra_profile_detail_usecase.dart';
import '../../domain/usecases/get_mitra_portfolios_usecase.dart';
import '../../domain/usecases/get_mitra_reviews_usecase.dart';
import '../../../project_offers/domain/usecases/project_offers_usecases.dart';
import '../../../project_offers/domain/entities/project_offer_entity.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MitraProfileBloc extends Bloc<MitraProfileEvent, MitraProfileState> {
  final GetMitraProfileDetailUseCase getProfileDetail;
  final GetMitraPortfoliosUseCase getPortfolios;
  final GetMitraReviewsUseCase getReviews;
  final AcceptBidUseCase acceptBidUseCase;
  final GetOrCreateChatRoomUseCase getOrCreateChatRoomUseCase;

  MitraProfileBloc({
    required this.getProfileDetail,
    required this.getPortfolios,
    required this.getReviews,
    required this.acceptBidUseCase,
    required this.getOrCreateChatRoomUseCase,
  }) : super(MitraProfileInitial()) {
    on<LoadMitraProfileDetail>(_onLoadMitraProfileDetail);
    on<AcceptMitraBid>(_onAcceptMitraBid);
  }

  Future<void> _onLoadMitraProfileDetail(
    LoadMitraProfileDetail event,
    Emitter<MitraProfileState> emit,
  ) async {
    emit(MitraProfileLoading());

    final profileResult = await getProfileDetail.execute(event.professionalId);
    
    await profileResult.fold(
      (failure) async {
        developer.log(
          'Failed to load profile detail',
          error: failure.message,
        );
        emit(const MitraProfileError('Terjadi kesalahan'));
      },
      (profile) async {
        final portfoliosResult = await getPortfolios.execute(event.professionalId);
        final reviewsResult = await getReviews.execute(event.professionalId);

        portfoliosResult.fold(
          (failure) {
            developer.log(
              'Failed to load portfolios',
              error: failure.message,
            );
            emit(const MitraProfileError('Terjadi kesalahan'));
          },
          (portfolios) {
            reviewsResult.fold(
              (failure) {
                developer.log(
                  'Failed to load reviews',
                  error: failure.message,
                );
                emit(const MitraProfileError('Terjadi kesalahan'));
              },
              (reviews) {
                emit(MitraProfileLoaded(
                  profile: profile,
                  portfolios: portfolios,
                  reviews: reviews,
                ));
              },
            );
          },
        );
      },
    );
  }

  Future<void> _onAcceptMitraBid(
    AcceptMitraBid event,
    Emitter<MitraProfileState> emit,
  ) async {
    final currentState = state;
    if (currentState is MitraProfileLoaded) {
      emit(MitraBidChoosing(
        profile: currentState.profile,
        portfolios: currentState.portfolios,
        reviews: currentState.reviews,
      ));

      final roleEnum = event.role.toLowerCase() == 'arsitek'
          ? ProjectOfferRole.architect
          : ProjectOfferRole.contractor;

      try {
        await acceptBidUseCase(
          bidId: event.bidId,
          projectId: event.projectId,
          professionalId: event.professionalId,
          role: roleEnum,
        );

        // Generate Chat Room
        final currentUser = Supabase.instance.client.auth.currentUser;
        if (currentUser != null) {
          await getOrCreateChatRoomUseCase(
            clientId: currentUser.id,
            professionalId: event.professionalId,
            projectId: event.projectId,
          );
        }

        emit(MitraBidAccepted());
      } catch (e, stackTrace) {
        developer.log(
          'Failed to accept mitra bid',
          error: e,
          stackTrace: stackTrace,
        );
        emit(const MitraProfileError('Terjadi kesalahan'));
        // Restore loaded state so user can retry
        emit(MitraProfileLoaded(
          profile: currentState.profile,
          portfolios: currentState.portfolios,
          reviews: currentState.reviews,
        ));
      }
    }
  }
}
