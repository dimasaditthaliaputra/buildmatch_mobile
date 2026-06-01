import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/portofolio_entity.dart';
import '../../domain/usecases/get_portofolio_usecase.dart';

part 'portofolio_event.dart';
part 'portofolio_state.dart';

class PortofolioBloc extends Bloc<PortofolioEvent, PortofolioState> {
  final GetPortofoliosUsecase getPortofoliosUsecase;
  final GetLatestPortofolioUsecase getLatestPortofolioUsecase;
  final GetUserRoleUsecase getUserRoleUsecase;
  final TambahPortofolioUsecase tambahPortofolioUsecase;
  final EditPortofolioUsecase editPortofolioUsecase;
  final HapusPortofolioUsecase hapusPortofolioUsecase;

  PortofolioBloc({
    required this.getPortofoliosUsecase,
    required this.getLatestPortofolioUsecase,
    required this.getUserRoleUsecase,
    required this.tambahPortofolioUsecase,
    required this.editPortofolioUsecase,
    required this.hapusPortofolioUsecase,
  }) : super(PortofolioState.initial()) {
    on<LoadPortofolios>(_onLoadPortofolios);
    on<LoadLatestPortofolio>(_onLoadLatestPortofolio);
    on<SetFormInitialValues>(_onSetFormInitialValues);
    on<JudulChanged>(_onJudulChanged);
    on<DeskripsiChanged>(_onDeskripsiChanged);
    on<ImagesAdded>(_onImagesAdded);
    on<ImageRemoved>(_onImageRemoved);
    on<PortofolioSubmitted>(_onPortofolioSubmitted);
    on<DeletePortofolioRequested>(_onDeletePortofolioRequested);
    on<PortofolioReset>(_onPortofolioReset);
  }

  Future<String> _resolveProfessionalId() async {
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      return currentUser.id;
    }
    // Jika tidak login, kita selalu gunakan mock professional ID agar sinkron dengan mock mode di repository
    return '00000000-0000-0000-0000-000000000000';
  }

  Future<void> _onLoadPortofolios(
    LoadPortofolios event,
    Emitter<PortofolioState> emit,
  ) async {
    emit(state.copyWith(loadListStatus: PortofolioLoadStatus.loading));

    final professionalId = event.professionalId ?? await _resolveProfessionalId();
    
    // 1. Dapatkan role pengguna (gunakan dari event jika ada, jika tidak cari dinamis)
    String activeRole = event.role ?? 'arsitek';
    if (event.role == null) {
      final roleResult = await getUserRoleUsecase(professionalId);
      roleResult.fold((_) {}, (role) => activeRole = role);
    }

    // 2. Dapatkan daftar portofolio
    final result = await getPortofoliosUsecase(professionalId);

    result.fold(
      (failure) => emit(state.copyWith(
        loadListStatus: PortofolioLoadStatus.failure,
        roleName: activeRole,
        errorMessage: failure.message,
      )),
      (portfolios) => emit(state.copyWith(
        loadListStatus: PortofolioLoadStatus.success,
        roleName: activeRole,
        portfolios: portfolios,
        clearError: true,
      )),
    );
  }

  Future<void> _onLoadLatestPortofolio(
    LoadLatestPortofolio event,
    Emitter<PortofolioState> emit,
  ) async {
    emit(state.copyWith(loadStatus: PortofolioLoadStatus.loading));

    final professionalId = event.professionalId ?? await _resolveProfessionalId();
    
    // Dapatkan role pengguna (gunakan dari event jika ada, jika tidak cari dinamis)
    String activeRole = event.role ?? 'arsitek';
    if (event.role == null) {
      final roleResult = await getUserRoleUsecase(professionalId);
      roleResult.fold((_) {}, (role) => activeRole = role);
    }

    final result = await getLatestPortofolioUsecase(professionalId);

    result.fold(
      (failure) => emit(state.copyWith(
        loadStatus: PortofolioLoadStatus.failure,
        roleName: activeRole,
        errorMessage: failure.message,
      )),
      (portfolio) {
        if (portfolio != null) {
          emit(state.copyWith(
            loadStatus: PortofolioLoadStatus.success,
            existingPortfolio: portfolio,
            roleName: activeRole,
            judul: portfolio.judul,
            deskripsi: portfolio.deskripsi,
            imagePaths: portfolio.imagePaths,
            clearError: true,
          ));
        } else {
          emit(state.copyWith(
            loadStatus: PortofolioLoadStatus.success,
            roleName: activeRole,
            clearExistingPortfolio: true,
            clearError: true,
          ));
        }
      },
    );
  }

  Future<void> _onSetFormInitialValues(
    SetFormInitialValues event,
    Emitter<PortofolioState> emit,
  ) async {
    final professionalId = await _resolveProfessionalId();
    
    // Memuat secara dinamis peran aktif agar formulir mengadaptasi skema warna/brand yang tepat
    String activeRole = 'arsitek';
    final roleResult = await getUserRoleUsecase(professionalId);
    roleResult.fold((_) {}, (role) => activeRole = role);

    if (event.portfolio == null) {
      emit(state.copyWith(
        judul: '',
        deskripsi: '',
        imagePaths: const [],
        clearExistingPortfolio: true,
        roleName: activeRole,
        clearError: true,
      ));
    } else {
      emit(state.copyWith(
        existingPortfolio: event.portfolio,
        judul: event.portfolio!.judul,
        deskripsi: event.portfolio!.deskripsi,
        imagePaths: event.portfolio!.imagePaths,
        roleName: activeRole,
        clearError: true,
      ));
    }
  }

  void _onJudulChanged(JudulChanged event, Emitter<PortofolioState> emit) {
    emit(state.copyWith(judul: event.value, clearError: true));
  }

  void _onDeskripsiChanged(
    DeskripsiChanged event,
    Emitter<PortofolioState> emit,
  ) {
    emit(state.copyWith(deskripsi: event.value, clearError: true));
  }

  void _onImagesAdded(ImagesAdded event, Emitter<PortofolioState> emit) {
    emit(
      state.copyWith(
        imagePaths: [...state.imagePaths, ...event.paths],
        clearError: true,
      ),
    );
  }

  void _onImageRemoved(ImageRemoved event, Emitter<PortofolioState> emit) {
    final updated = List<String>.from(state.imagePaths)..removeAt(event.index);
    emit(state.copyWith(imagePaths: updated));
  }

  Future<void> _onPortofolioSubmitted(
    PortofolioSubmitted event,
    Emitter<PortofolioState> emit,
  ) async {
    if (!state.isFormValid || state.isLoading) return;

    emit(state.copyWith(submitStatus: PortofolioSubmitStatus.loading));

    final professionalId = await _resolveProfessionalId();

    if (state.existingPortfolio == null) {
      final result = await tambahPortofolioUsecase(
        TambahPortofolioParams(
          judul: state.judul.trim(),
          deskripsi: state.deskripsi.trim(),
          imagePaths: state.imagePaths,
          professionalId: professionalId,
        ),
      );

      result.fold(
        (failure) => emit(state.copyWith(
          submitStatus: PortofolioSubmitStatus.failure,
          errorMessage: failure.message,
        )),
        (portfolio) => emit(state.copyWith(
          submitStatus: PortofolioSubmitStatus.success,
          existingPortfolio: portfolio,
          clearError: true,
        )),
      );
    } else {
      final result = await editPortofolioUsecase(
        EditPortofolioParams(
          id: state.existingPortfolio!.id,
          judul: state.judul.trim(),
          deskripsi: state.deskripsi.trim(),
          imagePaths: state.imagePaths,
        ),
      );

      result.fold(
        (failure) => emit(state.copyWith(
          submitStatus: PortofolioSubmitStatus.failure,
          errorMessage: failure.message,
        )),
        (portfolio) => emit(state.copyWith(
          submitStatus: PortofolioSubmitStatus.success,
          existingPortfolio: portfolio,
          clearError: true,
        )),
      );
    }
  }

  Future<void> _onDeletePortofolioRequested(
    DeletePortofolioRequested event,
    Emitter<PortofolioState> emit,
  ) async {
    if (state.existingPortfolio == null || state.isLoading) return;

    emit(state.copyWith(deleteStatus: PortofolioDeleteStatus.loading));

    final result = await hapusPortofolioUsecase(state.existingPortfolio!.id);

    result.fold(
      (failure) => emit(state.copyWith(
        deleteStatus: PortofolioDeleteStatus.failure,
        errorMessage: failure.message,
      )),
      (_) => emit(state.copyWith(
        deleteStatus: PortofolioDeleteStatus.success,
        judul: '',
        deskripsi: '',
        imagePaths: const [],
        clearExistingPortfolio: true,
        clearError: true,
      )),
    );
  }

  void _onPortofolioReset(
    PortofolioReset event,
    Emitter<PortofolioState> emit,
  ) {
    emit(PortofolioState.initial());
  }
}
