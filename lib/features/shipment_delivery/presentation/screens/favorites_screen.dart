import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_states.dart';
import '../../data/datasources/courier_task_store.dart';
import '../../domain/entities/delivery_task.dart';
import '../../domain/repositories/courier_repository.dart';
import '../widgets/task_card.dart';
import 'delivery_task_details_screen.dart';

/// The courier's favorite tasks — reachable from the home screen's
/// star button and favorites card. Favorites persist locally in
/// [CourierTaskStore]; the list itself is built from real API data
/// (live tasks merged with the on-device cache of seen tasks).
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key, this.repository, this.store});

  /// Injectable for tests; defaults to the DI-registered repository.
  final CourierRepository? repository;

  /// Injectable for tests; defaults to the DI-registered store.
  final CourierTaskStore? store;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late final CourierRepository _repository =
      widget.repository ?? sl<CourierRepository>();
  late final CourierTaskStore _store = widget.store ?? sl<CourierTaskStore>();

  bool _loading = true;
  bool _opening = false;
  String? _error;
  List<DeliveryTask> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _store.load();
    final result = await _repository.tasks();
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _loading = false;
        _error = failure.message;
        _items = _favoriteTasks(_store.cachedTasks);
      }),
      (page) async {
        await _store.cacheTasks(page.items);
        if (!mounted) return;
        setState(() {
          _items = _favoriteTasks(
            _store.mergedWith(
              page.items,
              liveIsComplete:
                  page.total <= page.items.length + page.transferTrips.length,
            ),
          );
          _loading = false;
        });
      },
    );
  }

  List<DeliveryTask> _favoriteTasks(List<DeliveryTask> tasks) =>
      tasks.where((t) => _store.isFavorite(t.id)).toList();

  Future<void> _openTask(DeliveryTask task) async {
    if (_opening) return;
    _opening = true;
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DeliveryTaskDetailsScreen(
          task: task,
          repository: widget.repository,
          store: _store,
        ),
      ),
    );
    _opening = false;
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.favoritesTitle), centerTitle: true),
      body: _loading
          ? const AppLoading()
          : _error != null && _items.isEmpty
          ? AppErrorView(message: _error!, onRetry: _load)
          : _items.isEmpty
          ? RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                children: [
                  const SizedBox(height: 120),
                  AppEmptyView(
                    icon: Icons.star_border,
                    message: l10n.favoritesEmpty,
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: _items.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) => TaskCard(
                  task: _items[index],
                  store: _store,
                  onTap: () => _openTask(_items[index]),
                  onFavoriteChanged: () =>
                      setState(() => _items = _favoriteTasks(_items)),
                ),
              ),
            ),
    );
  }
}
