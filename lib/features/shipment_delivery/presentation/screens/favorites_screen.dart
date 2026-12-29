import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_screen_header.dart';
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
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<DeliveryTask> get _visible {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _items;
    return _items
        .where(
          (t) => [
            t.trackingNumber,
            t.recipientName,
            t.recipientPhone,
            t.senderName ?? '',
            t.senderPhone ?? '',
            t.receiverBranchName ?? '',
          ].any((v) => v.toLowerCase().contains(q)),
        )
        .toList();
  }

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
      appBar: AppScreenHeader(
        title: l10n.favoritesTitle,
        decorativeIcon: Icons.star_outline,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'ابحث برقم الشحنة أو الاسم أو الهاتف',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'مسح البحث',
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(child: _buildBody(l10n)),
        ],
      ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    final visible = _visible;
    return _loading
        ? const AppLoading()
        : _error != null && _items.isEmpty
        ? AppErrorView(message: _error!, onRetry: _load)
        : visible.isEmpty
        ? RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              children: [
                const SizedBox(height: 120),
                AppEmptyView(
                  icon: Icons.star_border,
                  message: _query.trim().isEmpty
                      ? l10n.favoritesEmpty
                      : 'لا توجد نتائج مطابقة لبحثك',
                ),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: visible.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) => TaskCard(
                task: visible[index],
                store: _store,
                onTap: () => _openTask(visible[index]),
                onFavoriteChanged: () =>
                    setState(() => _items = _favoriteTasks(_items)),
              ),
            ),
          );
  }
}
