part of 'contractor_add_progres_bloc.dart';

enum InputMode { dariSistem, manual }

class ContractorAddProgresState extends Equatable {
  final String milestone_id;
  final InputMode inputMode;
  final List<JenisPekerjaanEntity> daftarJenisPekerjaan;
  final JenisPekerjaanEntity? selectedJenisPekerjaan;
  final String jenisPekerjaanManual;
  final double persentaseManual;
  final double progresSebelumnya;
  final bool isLoadingJenisPekerjaan;
  final bool isSimpanLoading;
  final bool isSimpanSuccess;
  final String? errorMessage;
  final double paymentAmount;
  final bool isConstruction;

  const ContractorAddProgresState({
    this.milestone_id = '',
    this.inputMode = InputMode.dariSistem,
    this.daftarJenisPekerjaan = const [],
    this.selectedJenisPekerjaan,
    this.jenisPekerjaanManual = '',
    this.persentaseManual = 0.0,
    this.progresSebelumnya = 0.0, 
    this.isLoadingJenisPekerjaan = false,
    this.isSimpanLoading = false,
    this.isSimpanSuccess = false,
    this.errorMessage,
    this.paymentAmount = 0.0,
    this.isConstruction = false,
  });

  double get persentaseAktif {
    if (inputMode == InputMode.dariSistem) {
      return selectedJenisPekerjaan?.persentase_otomatis ?? 0.0;
    }
    return persentaseManual;
  }

  double get sisaDana => paymentAmount * (1.0 - persentaseAktif);

  bool get canSimpan {
    if (inputMode == InputMode.dariSistem) {
      return selectedJenisPekerjaan != null;
    }
    return jenisPekerjaanManual.trim().isNotEmpty;
  }

  ContractorAddProgresState copyWith({
    String? milestone_id,
    InputMode? inputMode,
    List<JenisPekerjaanEntity>? daftarJenisPekerjaan,
    JenisPekerjaanEntity? selectedJenisPekerjaan,
    bool clearSelected = false,
    String? jenisPekerjaanManual,
    double? persentaseManual,
    double? progresSebelumnya,
    bool? isLoadingJenisPekerjaan,
    bool? isSimpanLoading,
    bool? isSimpanSuccess,
    String? errorMessage,
    bool clearError = false,
    double? paymentAmount,
    bool? isConstruction,
  }) {
    return ContractorAddProgresState(
      milestone_id: milestone_id ?? this.milestone_id,
      inputMode: inputMode ?? this.inputMode,
      daftarJenisPekerjaan: daftarJenisPekerjaan ?? this.daftarJenisPekerjaan,
      selectedJenisPekerjaan: clearSelected
          ? null
          : selectedJenisPekerjaan ?? this.selectedJenisPekerjaan,
      jenisPekerjaanManual: jenisPekerjaanManual ?? this.jenisPekerjaanManual,
      persentaseManual: persentaseManual ?? this.persentaseManual,
      progresSebelumnya: progresSebelumnya ?? this.progresSebelumnya,
      isLoadingJenisPekerjaan: isLoadingJenisPekerjaan ?? this.isLoadingJenisPekerjaan,
      isSimpanLoading: isSimpanLoading ?? this.isSimpanLoading,
      isSimpanSuccess: isSimpanSuccess ?? this.isSimpanSuccess,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      paymentAmount: paymentAmount ?? this.paymentAmount,
      isConstruction: isConstruction ?? this.isConstruction,
    );
  }

  @override
  List<Object?> get props => [
        milestone_id,
        inputMode,
        daftarJenisPekerjaan,
        selectedJenisPekerjaan,
        jenisPekerjaanManual,
        persentaseManual,
        progresSebelumnya,
        isLoadingJenisPekerjaan,
        isSimpanLoading,
        isSimpanSuccess,
        errorMessage,
        paymentAmount,
        isConstruction,
      ];
}