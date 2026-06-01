part of 'portofolio_bloc.dart';

abstract class PortofolioEvent extends Equatable {
  const PortofolioEvent();

  @override
  List<Object?> get props => [];
}

class LoadPortofolios extends PortofolioEvent {
  final String? professionalId;
  final String? role;
  const LoadPortofolios({this.professionalId, this.role});

  @override
  List<Object?> get props => [professionalId, role];
}

class LoadLatestPortofolio extends PortofolioEvent {
  final String? professionalId;
  final String? role;
  const LoadLatestPortofolio({this.professionalId, this.role});

  @override
  List<Object?> get props => [professionalId, role];
}

class SetFormInitialValues extends PortofolioEvent {
  final PortofolioEntity? portfolio;
  const SetFormInitialValues(this.portfolio);

  @override
  List<Object?> get props => [portfolio];
}

class JudulChanged extends PortofolioEvent {
  final String value;
  const JudulChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class DeskripsiChanged extends PortofolioEvent {
  final String value;
  const DeskripsiChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class ImagesAdded extends PortofolioEvent {
  final List<String> paths;
  const ImagesAdded(this.paths);

  @override
  List<Object?> get props => [paths];
}

class ImageRemoved extends PortofolioEvent {
  final int index;
  const ImageRemoved(this.index);

  @override
  List<Object?> get props => [index];
}

class PortofolioSubmitted extends PortofolioEvent {
  const PortofolioSubmitted();
}

class DeletePortofolioRequested extends PortofolioEvent {
  const DeletePortofolioRequested();
}

class PortofolioReset extends PortofolioEvent {
  const PortofolioReset();
}
