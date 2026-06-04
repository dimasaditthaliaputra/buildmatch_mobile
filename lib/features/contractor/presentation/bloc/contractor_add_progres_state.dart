part of 'contractor_add_progres_bloc.dart';

class ContractorAddProgresState extends Equatable {
  final String milestone_id;
  final List<JenisPekerjaanEntity> daftarJenisPekerjaan;
  final JenisPekerjaanEntity? selectedJenisPekerjaan;
  final String jenisPekerjaanManual;
  final double persentaseAktif;
  final double progresSebelumnya;
  final bool isLoadingJenisPekerjaan;
  final bool isSimpanLoading;
  final bool isSimpanSuccess;
  final String? errorMessage;
  final double paymentAmount;
  final bool isConstruction;
  final int paymentAmountProgres;

  const ContractorAddProgresState({
    this.milestone_id = '',
    this.daftarJenisPekerjaan = const [],
    this.selectedJenisPekerjaan,
    this.jenisPekerjaanManual = '',
    this.persentaseAktif = 0.0,
    this.progresSebelumnya = 0.0, 
    this.isLoadingJenisPekerjaan = false,
    this.isSimpanLoading = false,
    this.isSimpanSuccess = false,
    this.errorMessage,
    this.paymentAmount = 0.0,
    this.isConstruction = false,
    this.paymentAmountProgres = 0,
  });

  bool get isModeManual => selectedJenisPekerjaan?.id == 'manual';

  double get sisaDana => paymentAmount * (1.0 - persentaseAktif);

  int get effectivePaymentAmountProgres => paymentAmountProgres;

  bool get canSimpan {
    if (isModeManual) {
      return jenisPekerjaanManual.trim().isNotEmpty;
    }
    return selectedJenisPekerjaan != null;
  }

  ContractorAddProgresState copyWith({
    String? milestone_id,
    List<JenisPekerjaanEntity>? daftarJenisPekerjaan,
    JenisPekerjaanEntity? selectedJenisPekerjaan,
    bool clearSelected = false,
    String? jenisPekerjaanManual,
    double? persentaseAktif,
    double? progresSebelumnya,
    bool? isLoadingJenisPekerjaan,
    bool? isSimpanLoading,
    bool? isSimpanSuccess,
    String? errorMessage,
    bool clearError = false,
    double? paymentAmount,
    bool? isConstruction,
    int? paymentAmountProgres,
  }) {
    return ContractorAddProgresState(
      milestone_id: milestone_id ?? this.milestone_id,
      daftarJenisPekerjaan: daftarJenisPekerjaan ?? this.daftarJenisPekerjaan,
      selectedJenisPekerjaan: clearSelected
          ? null
          : selectedJenisPekerjaan ?? this.selectedJenisPekerjaan,
      jenisPekerjaanManual: jenisPekerjaanManual ?? this.jenisPekerjaanManual,
      persentaseAktif: persentaseAktif ?? this.persentaseAktif,
      progresSebelumnya: progresSebelumnya ?? this.progresSebelumnya,
      isLoadingJenisPekerjaan: isLoadingJenisPekerjaan ?? this.isLoadingJenisPekerjaan,
      isSimpanLoading: isSimpanLoading ?? this.isSimpanLoading,
      isSimpanSuccess: isSimpanSuccess ?? this.isSimpanSuccess,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      paymentAmount: paymentAmount ?? this.paymentAmount,
      isConstruction: isConstruction ?? this.isConstruction,
      paymentAmountProgres: paymentAmountProgres ?? this.paymentAmountProgres,
    );
  }

  @override
  List<Object?> get props => [
        milestone_id,
        daftarJenisPekerjaan,
        selectedJenisPekerjaan,
        jenisPekerjaanManual,
        persentaseAktif,
        progresSebelumnya,
        isLoadingJenisPekerjaan,
        isSimpanLoading,
        isSimpanSuccess,
        errorMessage,
        paymentAmount,
        isConstruction,
        paymentAmountProgres,
      ];
}