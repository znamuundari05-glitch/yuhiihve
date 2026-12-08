import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../router/app_router.dart';

/// Доод навигацитай үндсэн хүрээ.
///
/// Табууд нь MonLok-ийнхтэй адил дараалалтай: нүүр, хадгалсан, газрын зураг,
/// ангилал, профайл. "Шилдэг" нь тусдаа таб биш — нүүр хуудасны гарын
/// авлагын картаас нээгдэнэ.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  static const _tabs = [
    (
      path: Routes.home,
      icon: Icons.home_outlined,
      active: Icons.home_rounded,
      label: 'Нүүр',
    ),
    (
      path: Routes.favorites,
      icon: Icons.bookmark_border_rounded,
      active: Icons.bookmark_rounded,
      label: 'Хадгалсан',
    ),
    (
      path: Routes.map,
      icon: Icons.map_outlined,
      active: Icons.map_rounded,
      label: 'Газрын зураг',
    ),
    (
      path: Routes.explore,
      icon: Icons.grid_view_outlined,
      active: Icons.grid_view_rounded,
      label: 'Ангилал',
    ),
    (
      path: Routes.profile,
      icon: Icons.person_outline_rounded,
      active: Icons.person_rounded,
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
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: child,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: NavigationBar(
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
      ),
    );
  }
}
