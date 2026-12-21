import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../../core/widgets/courier_shell_scope.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../shipment_delivery/presentation/screens/assigned_tasks_screen.dart';
import '../../../shipment_delivery/presentation/screens/courier_home_screen.dart';

/// The signed-in courier's shell: home / assigned tasks /
/// notifications behind the shared bottom navigation.
///
/// The profile tab is gone by design (برومبت الموصّل): the
/// assigned-tasks tab takes its place. Logout lives on the home
/// screen's app bar.
class CourierShell extends StatefulWidget {
  const CourierShell({super.key});

  @override
  State<CourierShell> createState() => _CourierShellState();
}

class _CourierShellState extends State<CourierShell> {
  int _index = 0;

  /// Bumped when a flow finishes and sends the courier home, so the
  /// home and assigned-tasks tabs reload fresh instead of showing
  /// the just-completed task as still pending.
  int _epoch = 0;

  void _goHome() => setState(() {
    _index = 0;
    _epoch++;
  });

  @override
  void initState() {
    super.initState();
    CourierShellScope.register(_goHome);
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
        onShowAllTasks: () => setState(() => _index = 1),
      ),
      AssignedTasksScreen(key: ValueKey('tasks-$_epoch')),
      const NotificationsScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: [
          (Icons.home_outlined, l10n.navHome),
          (Icons.assignment_outlined, l10n.navAssignedTasks),
          (Icons.notifications_outlined, l10n.navNotifications),
        ],
      ),
    );
  }
}
