
import 'package:flutter/material.dart';

import 'responsive_breakpoints.dart';

class ResponsiveNavItem {
  final String label;
  final IconData icon;

  const ResponsiveNavItem({
    required this.label,
    required this.icon,
  });
}

class ResponsiveNavigation extends StatelessWidget {
  final Widget body;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<ResponsiveNavItem> items;

  const ResponsiveNavigation({
    super.key,
    required this.body,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {

        final width = constraints.maxWidth;

        final isMobile =
            width < ResponsiveBreakpoints.mobile;

        final isDesktop =
            width >= ResponsiveBreakpoints.desktop;

        final extended = width >= 1200;

        return Scaffold(

          // MOBILE BOTTOM NAVIGATION
          bottomNavigationBar: isMobile
              ? NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected:
                      onDestinationSelected,
                  destinations: items.map((item) {
                    return NavigationDestination(
                      icon: Icon(item.icon),
                      label: item.label,
                    );
                  }).toList(),
                )
              : null,

          body: Row(
            children: [

              // TABLET AND DESKTOP SIDEBAR
              if (!isMobile) ...[

                NavigationRail(
                  extended: isDesktop && extended,

                  minWidth: 72,

                  minExtendedWidth: 235,

                  selectedIndex: selectedIndex,

                  onDestinationSelected:
                      onDestinationSelected,

                  labelType: isDesktop && extended
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.selected,

                  leading: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 20,
                    ),
                    child: Image.asset(
                      'assets/icons/logo.png',
                      width: 45,
                      height: 45,
                      errorBuilder: (_, __, ___) {
                        return const Icon(
                          Icons.agriculture,
                          size: 35,
                        );
                      },
                    ),
                  ),

                  destinations: items.map((item) {
                    return NavigationRailDestination(
                      icon: Icon(item.icon),
                      label: Text(item.label),
                    );
                  }).toList(),
                ),

                const VerticalDivider(
                  thickness: 1,
                  width: 1,
                ),
              ],

              // COMMON SCREEN CONTENT
              Expanded(
                child: body,
              ),
            ],
          ),
        );
      },
    );
  }
}
