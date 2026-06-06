part of 'portofolio_bloc.dart';

enum PortofolioSubmitStatus { initial, loading, success, failure }
enum PortofolioLoadStatus { initial, loading, success, failure }
enum PortofolioDeleteStatus { initial, loading, success, failure }

class PortofolioState extends Equatable {
  final String judul;
  final String deskripsi;
  final List<String> imagePaths;
  final List<PortofolioEntity> portfolios;
  final PortofolioSubmitStatus submitStatus;
  final PortofolioLoadStatus loadStatus;
  final PortofolioLoadStatus loadListStatus;
  final PortofolioDeleteStatus deleteStatus;
  final PortofolioEntity? existingPortfolio;
  final String roleName; // 'arsitek', 'kontraktor', 'client'
  final String? errorMessage;

  const PortofolioState({
    this.judul = '',
    this.deskripsi = '',
    this.imagePaths = const [],
    this.portfolios = const [],
    this.submitStatus = PortofolioSubmitStatus.initial,
    this.loadStatus = PortofolioLoadStatus.initial,
    this.loadListStatus = PortofolioLoadStatus.initial,
    this.deleteStatus = PortofolioDeleteStatus.initial,
    this.existingPortfolio,
    this.roleName = 'arsitek', // Default role arsitek
    this.errorMessage,
  });

  factory PortofolioState.initial() => const PortofolioState();

  PortofolioState copyWith({
    String? judul,
    String? deskripsi,
    List<String>? imagePaths,
    List<PortofolioEntity>? portfolios,
    PortofolioSubmitStatus? submitStatus,
    PortofolioLoadStatus? loadStatus,
    PortofolioLoadStatus? loadListStatus,
    PortofolioDeleteStatus? deleteStatus,
    PortofolioEntity? existingPortfolio,
    bool clearExistingPortfolio = false,
    String? roleName,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PortofolioState(
      judul: judul ?? this.judul,
      deskripsi: deskripsi ?? this.deskripsi,
      imagePaths: imagePaths ?? this.imagePaths,
      portfolios: portfolios ?? this.portfolios,
      submitStatus: submitStatus ?? this.submitStatus,
      loadStatus: loadStatus ?? this.loadStatus,
      loadListStatus: loadListStatus ?? this.loadListStatus,
      deleteStatus: deleteStatus ?? this.deleteStatus,
      existingPortfolio: clearExistingPortfolio ? null : (existingPortfolio ?? this.existingPortfolio),
      roleName: roleName ?? this.roleName,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  bool get isFormValid {
    final judulOk = judul.trim().isNotEmpty;
    final deskripsiOk = deskripsi.trim().length >= 10;
    final imagesOk = imagePaths.isNotEmpty;
    return judulOk && deskripsiOk && imagesOk;
  }

  bool get isLoading => 
      submitStatus == PortofolioSubmitStatus.loading ||
      loadStatus == PortofolioLoadStatus.loading ||
      loadListStatus == PortofolioLoadStatus.loading ||
      deleteStatus == PortofolioDeleteStatus.loading;

  @override
  List<Object?> get props => [
        judul,
        deskripsi,
        imagePaths,
        portfolios,
        submitStatus,
        loadStatus,
        loadListStatus,
        deleteStatus,
        existingPortfolio,
        roleName,
        errorMessage,
      ];
}
