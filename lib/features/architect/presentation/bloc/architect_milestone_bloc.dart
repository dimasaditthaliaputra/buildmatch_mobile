import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/architect_milestone_entity.dart';
import '../../domain/usecases/get_architect_system_milestones_usecase.dart';
import '../../domain/usecases/get_architect_publikasi_milestone_usecase.dart';
import 'architect_milestone_event.dart';
import 'architect_milestone_state.dart';

class ArchitectMilestoneBloc
    extends Bloc<ArchitectMilestoneEvent, ArchitectMilestoneState> {
  final ArchitectGetSystemMilestonesUseCase getSystemMilestones;
  final ArchitectPublikasiMilestoneUseCase publikasiMilestone;
  double totalNilaiKontrak;
  final String projectId;

  final _uuid = Uuid();

  ArchitectMilestoneBloc({
    required this.getSystemMilestones,
    required this.publikasiMilestone,
    required this.totalNilaiKontrak,
    required this.projectId,
  }) : super(const ArchitectMilestoneInitial()) {
    on<ArchitectMilestoneInputModeChanged>(_onInputModeChanged);
    on<ArchitectMilestoneLoadSystem>(_onLoadSystem);
    on<ArchitectMilestoneAdded>(_onAdded);
    on<ArchitectMilestoneUpdated>(_onUpdated);
    on<ArchitectMilestoneDeleted>(_onDeleted);
    on<ArchitectMilestoneReordered>(_onReordered);
    on<ArchitectMilestoneSystemDeadlineUpdated>(_onSystemDeadlineUpdated);
    on<ArchitectMilestonePublished>(_onPublished);
    on<ArchitectMilestoneSaveTotalNilai>(_onSaveTotalNilai);

    // Boot: start on "Dari Sistem"
    add(ArchitectMilestoneInputModeChanged(MilestoneInputMode.dariSistem));
  }

  // ─── handlers ───────────────────────────────────────────────────────────

  void _onInputModeChanged(
    ArchitectMilestoneInputModeChanged event,
    Emitter<ArchitectMilestoneState> emit,
  ) {
    if (event.mode == MilestoneInputMode.dariSistem) {
      if (totalNilaiKontrak > 0) {
        add(ArchitectMilestoneLoadSystem(totalNilaiKontrak));
      } else {
        emit(
          ArchitectMilestoneLoaded(
            inputMode: MilestoneInputMode.dariSistem,
            milestones: const [],
            totalNilaiKontrak: 0.0,
            isTotalNilaiSaved: false,
          ),
        );
      }
    } else {
      // Switch to manual — keep existing manual list if already there
      final currentList =
          (state is ArchitectMilestoneLoaded &&
              (state as ArchitectMilestoneLoaded).inputMode ==
                  MilestoneInputMode.manual)
          ? (state as ArchitectMilestoneLoaded).milestones
          : <ArchitectMilestoneEntity>[];

      final isSaved = state is ArchitectMilestoneLoaded
          ? (state as ArchitectMilestoneLoaded).isTotalNilaiSaved
          : (totalNilaiKontrak > 0);

      emit(
        ArchitectMilestoneLoaded(
          inputMode: MilestoneInputMode.manual,
          milestones: currentList,
          totalNilaiKontrak: totalNilaiKontrak,
          isTotalNilaiSaved: isSaved,
        ),
      );
    }
  }

  Future<void> _onLoadSystem(
    ArchitectMilestoneLoadSystem event,
    Emitter<ArchitectMilestoneState> emit,
  ) async {
    emit(const ArchitectMilestoneLoading());
    try {
      final milestones = await getSystemMilestones(event.totalNilaiKontrak);
      emit(
        ArchitectMilestoneLoaded(
          inputMode: MilestoneInputMode.dariSistem,
          milestones: milestones,
          totalNilaiKontrak: event.totalNilaiKontrak,
          isTotalNilaiSaved: event.totalNilaiKontrak > 0,
        ),
      );
    } catch (e) {
      emit(ArchitectMilestoneError(e.toString()));
    }
  }

  Future<void> _onSaveTotalNilai(
    ArchitectMilestoneSaveTotalNilai event,
    Emitter<ArchitectMilestoneState> emit,
  ) async {
    if (state is! ArchitectMilestoneLoaded) return;
    final current = state as ArchitectMilestoneLoaded;

    totalNilaiKontrak = event.totalNilaiKontrak;

    if (current.inputMode == MilestoneInputMode.dariSistem) {
      emit(const ArchitectMilestoneLoading());
      try {
        final milestones = await getSystemMilestones(event.totalNilaiKontrak);
        emit(
          ArchitectMilestoneLoaded(
            inputMode: MilestoneInputMode.dariSistem,
            milestones: milestones,
            totalNilaiKontrak: event.totalNilaiKontrak,
            isTotalNilaiSaved: true,
          ),
        );
      } catch (e) {
        emit(ArchitectMilestoneError(e.toString()));
      }
    } else {
      emit(
        current.copyWith(
          totalNilaiKontrak: event.totalNilaiKontrak,
          isTotalNilaiSaved: true,
        ),
      );
    }
  }

  void _onAdded(
    ArchitectMilestoneAdded event,
    Emitter<ArchitectMilestoneState> emit,
  ) {
    if (state is! ArchitectMilestoneLoaded) return;
    final current = state as ArchitectMilestoneLoaded;
    if (current.totalAlokasi >= 1.0) return;

    final newItem = ArchitectMilestoneEntity(
      id: _uuid.v4(),
      nama: 'Initial Milestone',
      persentase: 0.0,
      jumlahUang: 0.0,
      tipe: MilestoneTipe.nonPembangunan,
    );

    emit(current.copyWith(milestones: [...current.milestones, newItem]));
  }

  void _onUpdated(
    ArchitectMilestoneUpdated event,
    Emitter<ArchitectMilestoneState> emit,
  ) {
    if (state is! ArchitectMilestoneLoaded) return;
    final current = state as ArchitectMilestoneLoaded;
    final updated = current.milestones
        .map((m) => m.id == event.milestone.id ? event.milestone : m)
        .toList();
    emit(current.copyWith(milestones: updated));
  }

  void _onDeleted(
    ArchitectMilestoneDeleted event,
    Emitter<ArchitectMilestoneState> emit,
  ) {
    if (state is! ArchitectMilestoneLoaded) return;
    final current = state as ArchitectMilestoneLoaded;
    emit(
      current.copyWith(
        milestones: current.milestones
            .where((m) => m.id != event.milestoneId)
            .toList(),
      ),
    );
  }

  void _onReordered(
    ArchitectMilestoneReordered event,
    Emitter<ArchitectMilestoneState> emit,
  ) {
    if (state is! ArchitectMilestoneLoaded) return;
    final current = state as ArchitectMilestoneLoaded;
    final list = List<ArchitectMilestoneEntity>.from(current.milestones);
    final item = list.removeAt(event.oldIndex);
    final insertIdx = event.newIndex > event.oldIndex
        ? event.newIndex - 1
        : event.newIndex;
    list.insert(insertIdx, item);
    emit(current.copyWith(milestones: list));
  }

  void _onSystemDeadlineUpdated(
    ArchitectMilestoneSystemDeadlineUpdated event,
    Emitter<ArchitectMilestoneState> emit,
  ) {
    if (state is! ArchitectMilestoneLoaded) return;
    final current = state as ArchitectMilestoneLoaded;
    final updated = current.milestones
        .map(
          (m) => m.id == event.milestoneId
              ? m.copyWith(deadline: event.deadline)
              : m,
        )
        .toList();
    emit(current.copyWith(milestones: updated));
  }

  Future<void> _onPublished(
    ArchitectMilestonePublished event,
    Emitter<ArchitectMilestoneState> emit,
  ) async {
    if (state is! ArchitectMilestoneLoaded) return;
    final current = state as ArchitectMilestoneLoaded;

    // 1. Validasi projectId
    if (projectId.isEmpty) {
      emit(const ArchitectMilestoneError('ID Proyek tidak ditemukan atau kosong.'));
      return;
    }

    // 2. Validasi list tidak kosong
    if (current.milestones.isEmpty) {
      emit(const ArchitectMilestoneError('Daftar milestone tidak boleh kosong.'));
      return;
    }

    // 3. Validasi nama milestone wajib diisi
    for (final m in current.milestones) {
      if (m.nama.trim().isEmpty || m.nama == 'Initial Milestone') {
        emit(const ArchitectMilestoneError('Nama milestone wajib diisi.'));
        return;
      }
      // 4. Validasi deadline wajib diisi
      if (m.deadline == null) {
        emit(const ArchitectMilestoneError('Tanggal deadline wajib diisi untuk semua milestone.'));
        return;
      }
      // 5. Validasi persentase
      if (m.persentase < 0.0) {
        emit(const ArchitectMilestoneError('Persentase alokasi tidak boleh negatif.'));
        return;
      }
    }

    // 6. Validasi total alokasi harus mencapai 100%
    final totalAlokasi = current.totalAlokasi;
    if ((totalAlokasi - 1.0).abs() > 0.001) {
      if (totalAlokasi > 1.001) {
        emit(const ArchitectMilestoneError('Total alokasi milestone tidak boleh melebihi 100%.'));
      } else {
        emit(const ArchitectMilestoneError('Total alokasi milestone harus tepat 100%.'));
      }
      return;
    }

    emit(const ArchitectMilestonePublishing());
    try {
      await publikasiMilestone(
        ArchitectPublikasiMilestoneParams(
          projectId: projectId,
          milestones: current.milestones,
        ),
      );
      emit(const ArchitectMilestonePublishSuccess());
    } catch (e) {
      emit(ArchitectMilestoneError(e.toString()));
    }
  }
}
