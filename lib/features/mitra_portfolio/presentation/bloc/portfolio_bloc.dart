import 'package:flutter_bloc/flutter_bloc.dart';
import 'portfolio_event.dart';
import 'portfolio_state.dart';
import '../../domain/usecases/get_portfolios_usecase.dart';
import '../../domain/usecases/get_portfolio_detail_usecase.dart';

class PortfolioBloc extends Bloc<PortfolioEvent, PortfolioState> {
  final GetPortfoliosUseCase getPortfoliosUseCase;
  final GetPortfolioDetailUseCase getPortfolioDetailUseCase;
  
  static const int _limit = 10;
  int _offset = 0;

  PortfolioBloc({
    required this.getPortfoliosUseCase,
    required this.getPortfolioDetailUseCase,
  }) : super(PortfolioInitial()) {
    on<LoadPortfolios>(_onLoadPortfolios);
    on<LoadMorePortfolios>(_onLoadMorePortfolios);
    on<LoadPortfolioDetail>(_onLoadPortfolioDetail);
  }

  Future<void> _onLoadPortfolios(
    LoadPortfolios event,
    Emitter<PortfolioState> emit,
  ) async {
    if (event.isRefresh) {
      _offset = 0;
    } else {
      emit(PortfolioLoading());
      _offset = 0;
    }

    final result = await getPortfoliosUseCase.execute(
      event.professionalId,
      limit: _limit,
      offset: _offset,
    );

    result.fold(
      (failure) => emit(PortfolioError(failure.message)),
      (portfolios) {
        final hasReachedMax = portfolios.length < _limit;
        _offset += portfolios.length;
        emit(PortfolioLoaded(
          portfolios: portfolios,
          hasReachedMax: hasReachedMax,
        ));
      },
    );
  }

  Future<void> _onLoadMorePortfolios(
    LoadMorePortfolios event,
    Emitter<PortfolioState> emit,
  ) async {
    if (state is PortfolioLoaded) {
      final currentState = state as PortfolioLoaded;
      if (currentState.hasReachedMax) return;

      final result = await getPortfoliosUseCase.execute(
        event.professionalId,
        limit: _limit,
        offset: _offset,
      );

      result.fold(
        (failure) => emit(PortfolioError(failure.message)),
        (newPortfolios) {
          final hasReachedMax = newPortfolios.length < _limit;
          _offset += newPortfolios.length;
          emit(currentState.copyWith(
            portfolios: List.of(currentState.portfolios)..addAll(newPortfolios),
            hasReachedMax: hasReachedMax,
          ));
        },
      );
    }
  }

  Future<void> _onLoadPortfolioDetail(
    LoadPortfolioDetail event,
    Emitter<PortfolioState> emit,
  ) async {
    emit(PortfolioDetailLoading());

    final result = await getPortfolioDetailUseCase.execute(event.portfolioId);

    result.fold(
      (failure) => emit(PortfolioDetailError(failure.message)),
      (portfolio) => emit(PortfolioDetailLoaded(portfolio)),
    );
  }
}
