import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../localization/app_localizations.dart';
import '../theme/app_text_styles.dart';
import '../theme/theme_extensions.dart';

/// Bottom padding a tab's scroll view needs to clear the floating bar.
const navBarClearance = 108.0;

/// The four tabs under a floating dark bar.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell, this.hiddenTabs = const {}});

  final StatefulNavigationShell shell;

  /// Tabs (branch indexes) switched off; the first tab shows instead.
  final Set<int> hiddenTabs;

  static const _tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'tab_home'),
    (Icons.menu_book_outlined, Icons.menu_book_rounded, 'tab_library'),
    (
      Icons.notifications_none_rounded,
      Icons.notifications_rounded,
      'tab_reminders',
    ),
    (Icons.bar_chart_rounded, Icons.bar_chart_rounded, 'tab_journey'),
  ];

  void _go(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (hiddenTabs.contains(shell.currentIndex)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => shell.goBranch(0));
    }
    return PopScope(
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(0);
      },
      child: Scaffold(
        extendBody: true,
        body: shell,
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: c.navBackground,
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  if (!hiddenTabs.contains(i))
                    _NavItem(
                      icon: _tabs[i].$1,
                      activeIcon: _tabs[i].$2,
                      label: context.tr(_tabs[i].$3),
                      selected: shell.currentIndex == i,
                      onTap: () => _go(i),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? c.navActive : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: Container(
              height: 48,
              constraints: const BoxConstraints(minWidth: 48),
              padding: EdgeInsets.symmetric(horizontal: selected ? 16 : 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected ? activeIcon : icon,
                    size: 22,
                    color: selected ? c.onNavActive : c.navInactive,
                  ),
                  if (selected) ...[
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: AppTextStyles.label.copyWith(
                        fontSize: 14,
                        color: c.onNavActive,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
