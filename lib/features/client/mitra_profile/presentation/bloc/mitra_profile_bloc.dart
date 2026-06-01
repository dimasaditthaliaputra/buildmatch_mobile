import 'package:flutter_bloc/flutter_bloc.dart';
import 'mitra_profile_event.dart';
import 'mitra_profile_state.dart';
import '../../domain/usecases/get_mitra_profile_detail_usecase.dart';
import '../../domain/usecases/get_mitra_portfolios_usecase.dart';
import '../../domain/usecases/get_mitra_reviews_usecase.dart';

class MitraProfileBloc extends Bloc<MitraProfileEvent, MitraProfileState> {
  final GetMitraProfileDetailUseCase getProfileDetail;
  final GetMitraPortfoliosUseCase getPortfolios;
  final GetMitraReviewsUseCase getReviews;

  MitraProfileBloc({
    required this.getProfileDetail,
    required this.getPortfolios,
    required this.getReviews,
  }) : super(MitraProfileInitial()) {
    on<LoadMitraProfileDetail>(_onLoadMitraProfileDetail);
  }

  Future<void> _onLoadMitraProfileDetail(
    LoadMitraProfileDetail event,
    Emitter<MitraProfileState> emit,
  ) async {
    emit(MitraProfileLoading());

    final profileResult = await getProfileDetail.execute(event.professionalId);
    
    await profileResult.fold(
      (failure) async => emit(MitraProfileError(failure.message)),
      (profile) async {
        final portfoliosResult = await getPortfolios.execute(event.professionalId);
        final reviewsResult = await getReviews.execute(event.professionalId);

        portfoliosResult.fold(
          (failure) => emit(MitraProfileError(failure.message)),
          (portfolios) {
            reviewsResult.fold(
              (failure) => emit(MitraProfileError(failure.message)),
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
}
