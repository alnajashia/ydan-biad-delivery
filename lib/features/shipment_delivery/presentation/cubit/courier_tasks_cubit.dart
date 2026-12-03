import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_enums.dart';
import '../../domain/entities/delivery_task.dart';
import '../../domain/repositories/courier_repository.dart';

part 'courier_tasks_state.dart';

/// Loads the signed-in courier's tasks for the home tabs
/// (pickups / deliveries), straight from GET /courier/tasks —
/// there is no local or sample data behind this list.
class CourierTasksCubit extends Cubit<CourierTasksState> {
  CourierTasksCubit(this._repository)
    : super(const CourierTasksLoading(CourierTaskKind.pickup));

  final CourierRepository _repository;

  CourierTaskKind get kind => state.kind;

  Future<void> load([CourierTaskKind kind = CourierTaskKind.pickup]) async {
    emit(CourierTasksLoading(kind));
    final result = await _repository.tasks(kind: kind);
    result.fold(
      (failure) => emit(CourierTasksError(kind, failure.message)),
      (page) => emit(
        CourierTasksLoaded(kind, items: page.items, counts: page.counts),
      ),
    );
  }

  /// Pull-to-refresh / retry: reloads the current tab, keeping the
  /// current content visible until the new page arrives.
  Future<void> refresh() async {
    final current = state;
    final result = await _repository.tasks(kind: current.kind);
    result.fold(
      (failure) {
        if (current is! CourierTasksLoaded) {
          emit(CourierTasksError(current.kind, failure.message));
        }
      },
      (page) => emit(
        CourierTasksLoaded(
          current.kind,
          items: page.items,
          counts: page.counts,
        ),
      ),
    );
  }

  void selectKind(CourierTaskKind kind) {
    if (kind != state.kind) load(kind);
  }
}
