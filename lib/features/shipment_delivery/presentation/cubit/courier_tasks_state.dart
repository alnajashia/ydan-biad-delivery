part of 'courier_tasks_cubit.dart';

/// State of the courier's task home (one tab = one task kind).
sealed class CourierTasksState extends Equatable {
  const CourierTasksState(this.kind);

  /// The tab this state belongs to.
  final CourierTaskKind kind;

  @override
  List<Object?> get props => [kind];
}

class CourierTasksLoading extends CourierTasksState {
  const CourierTasksLoading(super.kind);
}

class CourierTasksLoaded extends CourierTasksState {
  const CourierTasksLoaded(
    super.kind, {
    required this.items,
    required this.counts,
  });

  final List<DeliveryTask> items;
  final Map<String, int> counts;

  int get pickupCount => counts['pickup'] ?? 0;
  int get deliveryCount => counts['delivery'] ?? 0;

  @override
  List<Object?> get props => [kind, items, counts];
}

class CourierTasksError extends CourierTasksState {
  const CourierTasksError(super.kind, this.message);

  final String message;

  @override
  List<Object?> get props => [kind, message];
}
