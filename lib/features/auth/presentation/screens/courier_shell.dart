import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../shipment_delivery/presentation/screens/courier_home_screen.dart';
import 'profile_screen.dart';

/// The signed-in courier's shell: tasks / notifications / profile
/// behind the shared bottom navigation.
class CourierShell extends StatefulWidget {
  const CourierShell({super.key});

  @override
  State<CourierShell> createState() => _CourierShellState();
}

class _CourierShellState extends State<CourierShell> {
  int _index = 0;

  static const _pages = [
    CourierHomeScreen(),
    NotificationsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: [
          (Icons.local_shipping_outlined, l10n.navTasks),
          (Icons.notifications_outlined, l10n.navNotifications),
          (Icons.person_outline, l10n.navProfile),
        ],
      ),
    );
  }
}
