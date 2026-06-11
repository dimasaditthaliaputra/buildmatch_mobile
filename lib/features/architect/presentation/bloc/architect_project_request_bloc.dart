import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/architect_project_request_entity.dart';
import '../../domain/usecases/get_architect_project_requests.dart';
import 'architect_project_request_event.dart';
import 'architect_project_request_state.dart';

class ArchitectProjectRequestBloc extends Bloc<ArchitectProjectRequestEvent, ArchitectProjectRequestState> {
  final GetArchitectProjectRequests getArchitectProjectRequests;

  ArchitectProjectRequestBloc(this.getArchitectProjectRequests) : super(const ArchitectProjectRequestState()) {
    on<LoadArchitectProjectRequests>((event, emit) async {
      emit(state.copyWith(isLoading: true));
      final result = await getArchitectProjectRequests.execute();
      result.fold(
        (failure) {
          print('DEBUG: ArchitectProjectRequestBloc Load failed: ${failure.message}');
          emit(state.copyWith(
            isLoading: false,
            allRequests: [],
            filteredRequests: [],
          ));
        },
        (requests) {
          final filtered = requests
              .where((r) => r.status == ProjectRequestStatus.offering)
              .toList();
          emit(state.copyWith(
            isLoading: false,
            allRequests: requests,
            filteredRequests: filtered,
            selectedStatus: ProjectRequestStatus.offering,
          ));
        },
      );
    });

    on<FilterArchitectProjectRequestsByStatus>((event, emit) {
      final filtered = state.allRequests
          .where((r) => r.status == event.status)
          .toList();
      emit(state.copyWith(
        filteredRequests: filtered,
        selectedStatus: event.status,
      ));
    });

    on<SearchArchitectProjectRequests>((event, emit) {
      final query = event.query.toLowerCase();
      final filtered = state.allRequests.where((r) {
        final matchesStatus = r.status == state.selectedStatus;
        final matchesQuery = r.title.toLowerCase().contains(query) ||
            r.category.toLowerCase().contains(query) ||
            r.city.toLowerCase().contains(query) ||
            r.location.toLowerCase().contains(query);
        return matchesStatus && matchesQuery;
      }).toList();
      emit(state.copyWith(filteredRequests: filtered));
    });

    on<ApplyArchitectProjectFilter>((event, emit) {
      final filtered = state.allRequests.where((r) {
        if (r.status != state.selectedStatus) return false;

        final minPrice = _parsePriceToRupiah(r.budgetMin);
        final maxPrice = _parsePriceToRupiah(r.budgetMax);

        if (event.minBudget != null && maxPrice < event.minBudget!) {
          return false;
        }
        if (event.maxBudget != null && minPrice > event.maxBudget!) {
          return false;
        }

        if (event.location.isNotEmpty) {
          final query = event.location.toLowerCase();
          final matchesLocation = r.location.toLowerCase().contains(query) ||
              r.city.toLowerCase().contains(query);
          if (!matchesLocation) return false;
        }

        return true;
      }).toList();

      if (event.sortOption == 'Budget Tertinggi') {
        filtered.sort((a, b) {
          final bMax = _parsePriceToRupiah(b.budgetMax);
          final aMax = _parsePriceToRupiah(a.budgetMax);
          return bMax.compareTo(aMax);
        });
      } else if (event.sortOption == 'Terbaru') {
        filtered.sort((a, b) {
          if (a.isNew && !b.isNew) return -1;
          if (!a.isNew && b.isNew) return 1;
          return 0;
        });
      }

      emit(state.copyWith(filteredRequests: filtered));
    });
  }

  int _parsePriceToRupiah(String priceStr) {
    final cleaned = priceStr.replaceAll(RegExp(r'\D'), '');
    final val = int.tryParse(cleaned) ?? 0;
    if (val == 0) return 0;
    if (val < 100000) {
      return val * 1000000;
    }
    return val;
  }
}