import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../router/app_router.dart';

/// Доод навигацитай үндсэн хүрээ.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  static const _tabs = [
    (
      path: Routes.home,
      icon: Icons.home_outlined,
      active: Icons.home,
      label: 'Нүүр',
    ),
    (
      path: Routes.explore,
      icon: Icons.explore_outlined,
      active: Icons.explore,
      label: 'Хайх',
    ),
    (
      path: Routes.ranking,
      icon: Icons.leaderboard_outlined,
      active: Icons.leaderboard,
      label: 'Шилдэг',
    ),
    (
      path: Routes.favorites,
      icon: Icons.favorite_outline,
      active: Icons.favorite,
      label: 'Хадгалсан',
    ),
    (
      path: Routes.profile,
      icon: Icons.person_outline,
      active: Icons.person,
      label: 'Профайл',
    ),
  ];

  int _indexOf(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final index = _tabs.indexWhere((t) => t.path == location);
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context) {
    final index = _indexOf(context);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => context.go(_tabs[i].path),
        destinations: [
          for (final tab in _tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.active),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}
