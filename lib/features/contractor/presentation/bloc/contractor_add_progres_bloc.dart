import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/contractor_progres_entity.dart';
import '../../domain/usecases/get_contractor_progres_usecases.dart';

part 'contractor_add_progres_event.dart';
part 'contractor_add_progres_state.dart';

class ContractorAddProgresBloc
    extends Bloc<ContractorAddProgresEvent, ContractorAddProgresState> {
  final GetJenisPekerjaanUseCase getJenisPekerjaanUseCase;
  final SimpanProgresUseCase simpanProgresUseCase;

  static const double _stepPersentase = 0.05;

  ContractorAddProgresBloc({
    required this.getJenisPekerjaanUseCase,
    required this.simpanProgresUseCase,
  }) : super(const ContractorAddProgresState()) {
    on<TambahProgresInitialized>(_onInitialized);
    on<TambahProgresJenisPekerjaanDipilih>(_onJenisPekerjaanDipilih);
    on<TambahProgresJenisPekerjaanManualChanged>(_onJenisPekerjaanManualChanged);
    on<TambahProgresPersentaseDitambah>(_onPersentaseDitambah);
    on<TambahProgresPersentaseDikurangi>(_onPersentaseDikurangi);
    on<TambahProgresPersentaseDiubah>(_onPersentaseDiubah);
    on<TambahProgresPaymentAmountDiubah>(_onPaymentAmountDiubah);
    on<TambahProgresDiSimpan>(_onDiSimpan);
  }

  Future<void> _onInitialized(
    TambahProgresInitialized event,
    Emitter<ContractorAddProgresState> emit,
  ) async {
    emit(state.copyWith(
      isLoadingJenisPekerjaan: true,
      clearError: true,
      milestone_id: event.milestone_id,
      progresSebelumnya: event.progresSebelumnya,
      persentaseAktif: event.progresSebelumnya,
      paymentAmount: event.paymentAmount,
      isConstruction: event.isConstruction,
    ));
    try {
      final list = await getJenisPekerjaanUseCase();
      // Tambahkan item "Lainnya" di akhir list
      final modifiedList = List<JenisPekerjaanEntity>.from(list);
      modifiedList.add(const JenisPekerjaanEntity(
        id: 'manual',
        nama: 'Lainnya (Input Manual)',
        persentase_otomatis: 0.0,
      ));
      
      emit(state.copyWith(
        daftarJenisPekerjaan: modifiedList,
        isLoadingJenisPekerjaan: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoadingJenisPekerjaan: false,
        errorMessage: 'Gagal memuat data jenis pekerjaan.',
      ));
    }
  }

  void _onJenisPekerjaanDipilih(
    TambahProgresJenisPekerjaanDipilih event,
    Emitter<ContractorAddProgresState> emit,
  ) {
    if (event.jenisPekerjaan.id == 'manual') {
      emit(state.copyWith(
        selectedJenisPekerjaan: event.jenisPekerjaan,
      ));
    } else {
      // Auto-fill persentase
      double newPersentase = event.jenisPekerjaan.persentase_otomatis.clamp(state.progresSebelumnya, 1.0);
      // Auto-fill tagihan
      int newPayment = (state.paymentAmount * (newPersentase - state.progresSebelumnya)).round();
      if (newPayment < 0) newPayment = 0;

      emit(state.copyWith(
        selectedJenisPekerjaan: event.jenisPekerjaan,
        persentaseAktif: newPersentase,
        paymentAmountProgres: newPayment,
      ));
    }
  }

  void _onJenisPekerjaanManualChanged(
    TambahProgresJenisPekerjaanManualChanged event,
    Emitter<ContractorAddProgresState> emit,
  ) {
    emit(state.copyWith(jenisPekerjaanManual: event.nilai));
  }

  void _onPersentaseDitambah(
    TambahProgresPersentaseDitambah event,
    Emitter<ContractorAddProgresState> emit,
  ) {
    final newVal = (state.persentaseAktif + _stepPersentase).clamp(state.progresSebelumnya, 1.0);
    emit(state.copyWith(persentaseAktif: newVal));
  }

  void _onPersentaseDikurangi(
    TambahProgresPersentaseDikurangi event,
    Emitter<ContractorAddProgresState> emit,
  ) {
    final newVal = (state.persentaseAktif - _stepPersentase).clamp(state.progresSebelumnya, 1.0);
    emit(state.copyWith(persentaseAktif: newVal));
  }

  void _onPersentaseDiubah(
    TambahProgresPersentaseDiubah event,
    Emitter<ContractorAddProgresState> emit,
  ) {
    final newVal = event.nilai.clamp(state.progresSebelumnya, 1.0);
    emit(state.copyWith(persentaseAktif: newVal));
  }

  void _onPaymentAmountDiubah(
    TambahProgresPaymentAmountDiubah event,
    Emitter<ContractorAddProgresState> emit,
  ) {
    if (state.isConstruction && state.paymentAmount > 0) {
      double addedPersentase = event.nilai / state.paymentAmount;
      double newPersentase = (state.progresSebelumnya + addedPersentase).clamp(state.progresSebelumnya, 1.0);
      emit(state.copyWith(
        paymentAmountProgres: event.nilai,
        persentaseAktif: newPersentase,
      ));
    } else {
      emit(state.copyWith(paymentAmountProgres: event.nilai));
    }
  }

  Future<void> _onDiSimpan(
    TambahProgresDiSimpan event,
    Emitter<ContractorAddProgresState> emit,
  ) async {
    if (!state.canSimpan) return;
    emit(state.copyWith(isSimpanLoading: true, clearError: true));
    try {
      final progres = ContractorProgressEntity(
        milestone_id: state.milestone_id,
        jenis_pekerjaan_id: state.isModeManual
            ? 'manual'
            : state.selectedJenisPekerjaan!.id,
        jenis_pekerjaan_nama: state.isModeManual
            ? state.jenisPekerjaanManual
            : state.selectedJenisPekerjaan!.nama,
        persentase: state.persentaseAktif,
        is_dari_sistem: !state.isModeManual,
        paymentAmount: state.effectivePaymentAmountProgres,
      );
      await simpanProgresUseCase(progres);
      emit(state.copyWith(isSimpanLoading: false, isSimpanSuccess: true));
    } catch (e) {
      emit(state.copyWith(
        isSimpanLoading: false,
        errorMessage: 'Gagal: ${e.toString()}',
      ));
    }
  }
}