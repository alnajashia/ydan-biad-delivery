import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/courier_shell_scope.dart';
import '../../../notifications/presentation/cubit/notifications_cubit.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../shipment_delivery/presentation/screens/assigned_tasks_screen.dart';
import '../../../shipment_delivery/presentation/screens/courier_home_screen.dart';
import '../../../shipment_delivery/presentation/screens/favorites_screen.dart';

/// The signed-in courier's shell: home / assigned tasks /
/// notifications behind the customer app's bottom navigation
/// (pill tabs at the far right, circular favorites button at
/// the far left — Ahmed, 2026-12-31).
///
/// The profile tab is gone by design (برومبت الموصّل): the
/// assigned-tasks tab takes its place. Logout lives on the
/// home screen body.
class CourierShell extends StatefulWidget {
  const CourierShell({super.key});

  @override
  State<CourierShell> createState() => _CourierShellState();
}

class _CourierShellState extends State<CourierShell> {
  int _index = 0;
  int _unread = 0;
  bool _openingFavorites = false;

  /// Bumped when a flow finishes and sends the courier home, so the
  /// home and assigned-tasks tabs reload fresh instead of showing
  /// the just-completed task as still pending.
  int _epoch = 0;

  void _goHome() {
    setState(() {
      _index = 0;
      _epoch++;
    });
    _loadUnread();
  }

  /// Bell / tab badge count, read through a throwaway cubit so
  /// the count is real without owning the notifications tab's
  /// own cubit. Entering notifications marks all read (customer
  /// behaviour), so the badge clears on that tab.
  Future<void> _loadUnread() async {
    if (!sl.isRegistered<NotificationsCubit>()) return;
    final cubit = sl<NotificationsCubit>();
    final count = await cubit.peekUnreadCount();
    if (mounted) setState(() => _unread = count);
    await cubit.close();
  }

  void _select(int i) {
    setState(() {
      _index = i;
      if (i == 2) _unread = 0;
    });
    if (i == 0) _loadUnread();
  }

  Future<void> _openFavorites() async {
    if (_openingFavorites) return;
    _openingFavorites = true;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const FavoritesScreen()));
    _openingFavorites = false;
  }

  @override
  void initState() {
    super.initState();
    CourierShellScope.register(_goHome);
    _loadUnread();
  }

  @override
  void dispose() {
    CourierShellScope.unregister(_goHome);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = [
      CourierHomeScreen(
        key: ValueKey('home-$_epoch'),
        onShowAllTasks: () => _select(1),
        onShowNotifications: () => _select(2),
        unreadNotifications: _unread,
      ),
      AssignedTasksScreen(key: ValueKey('tasks-$_epoch')),
      NotificationsScreen(active: _index == 2),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: _select,
        items: [
          (
            l10n.navHome,
            'assets/icons/nav/house.svg',
            'assets/icons/nav/house-fill.svg',
          ),
          (
            l10n.navAssignedTasks,
            'assets/icons/nav/clipboard-text.svg',
            'assets/icons/nav/clipboard-text-fill.svg',
          ),
          (
            l10n.navNotifications,
            'assets/icons/nav/bell.svg',
            'assets/icons/nav/bell-fill.svg',
          ),
        ],
        actionIcon: Icons.star_outline,
        actionTooltip: l10n.favoritesTitle,
        onAction: _openFavorites,
        badges: {2: _unread},
      ),
    );
  }
}
