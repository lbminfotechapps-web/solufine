
import 'package:flutter/material.dart';

import 'desktop_theme.dart';

class DesktopNavigationSidebar extends StatelessWidget {
  final bool collapsed;
  final int selectedIndex;
  final bool isLoggedIn;
  final String username;

  final ValueChanged<int> onTabSelected;

  final VoidCallback onAiTap;
  final VoidCallback onToggle;
  final VoidCallback onProfile;
  final VoidCallback onLogin;
  final VoidCallback onLogout;
  final VoidCallback onFertilizer;

  const DesktopNavigationSidebar({
    super.key,
    required this.collapsed,
    required this.selectedIndex,
    required this.isLoggedIn,
    required this.username,
    required this.onTabSelected,
    required this.onAiTap,
    required this.onToggle,
    required this.onProfile,
    required this.onLogin,
    required this.onLogout,
    required this.onFertilizer,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: DesktopTheme.sidebarAnimationDuration,

      curve: Curves.easeInOut,

      width: collapsed
          ? DesktopTheme.collapsedSidebarWidth
          : DesktopTheme.sidebarWidth,

      decoration: const BoxDecoration(
        gradient: DesktopTheme.sidebarGradient,
      ),

      child: SafeArea(
        child: Column(
          children: [

            // ==========================================
            // SOLUFINE LOGO
            // ==========================================

            _buildLogo(),

            const Divider(
              height: 1,
              color: Colors.white12,
            ),

            // ==========================================
            // MAIN MENU
            // ==========================================

            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(10),

                children: [

                  const SizedBox(height: 10),

                  _sectionTitle('MAIN MENU'),

                  // HOME
                  _menu(
                    title: 'Dashboard',
                    icon: Icons.dashboard_outlined,
                    selected: selectedIndex == 0,
                    onTap: () => onTabSelected(0),
                  ),

                  // FOLLOW-UP
                  if (isLoggedIn)
                    _menu(
                      title: 'Follow-ups',
                      icon: Icons.assignment_outlined,
                      selected: selectedIndex == 1,
                      onTap: () => onTabSelected(1),
                    ),

                  // PRODUCTS
                  _menu(
                    title: 'Products',
                    icon: Icons.inventory_2_outlined,
                    selected: selectedIndex == 3,
                    onTap: () => onTabSelected(3),
                  ),

                  // REPORTS
                  if (isLoggedIn)
                    _menu(
                      title: 'Reports',
                      icon: Icons.bar_chart_rounded,
                      selected: selectedIndex == 2,
                      onTap: () => onTabSelected(2),
                    ),

                  const SizedBox(height: 16),

                  const Divider(
                    color: Colors.white12,
                  ),

                  _sectionTitle('SMART TOOLS'),

                  // ======================================
                  // AI ASSISTANT
                  // ======================================

                  if (isLoggedIn)
                    _menu(
                      title: 'AI Assistant',
                      icon: Icons.auto_awesome_rounded,
                      selected: selectedIndex == 4,
                      onTap: onAiTap,
                    ),

                  _menu(
                    title: 'Fertilizer Calc',
                    icon: Icons.calculate_outlined,
                    onTap: onFertilizer,
                  ),

                  const SizedBox(height: 16),

                  const Divider(
                    color: Colors.white12,
                  ),

                  _sectionTitle('ACCOUNT'),

                  if (isLoggedIn)
                    _menu(
                      title: 'Profile',
                      icon: Icons.person_outline,
                      onTap: onProfile,
                    ),

                  if (!isLoggedIn)
                    _menu(
                      title: 'Login',
                      icon: Icons.login_rounded,
                      onTap: onLogin,
                    ),
                ],
              ),
            ),

            // ==========================================
            // COLLAPSE SIDEBAR
            // ==========================================

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
              ),

              child: _menu(
                title: 'Collapse menu',

                icon: collapsed
                    ? Icons.keyboard_double_arrow_right
                    : Icons.keyboard_double_arrow_left,

                onTap: onToggle,
              ),
            ),

            const Divider(
              color: Colors.white12,
            ),

            // ==========================================
            // LOGGED-IN USER
            // ==========================================

            if (isLoggedIn && !collapsed)

              Padding(
                padding: const EdgeInsets.all(14),

                child: Row(
                  children: [

                    const CircleAvatar(
                      radius: 18,

                      backgroundColor:
                          Color(0xFF286449),

                      child: Icon(
                        Icons.person_outline,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [

                          Text(
                            username,

                            maxLines: 1,

                            overflow:
                                TextOverflow.ellipsis,

                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight:
                                  FontWeight.w600,
                            ),
                          ),

                          const SizedBox(height: 4),

                          const Text(
                            'Logged in',

                            style: TextStyle(
                              color: DesktopTheme.sidebarText,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // ==========================================
            // LOGOUT
            // ==========================================

            if (isLoggedIn)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  10,
                  0,
                  10,
                  12,
                ),

                child: _menu(
                  title: 'Logout',
                  icon: Icons.logout_rounded,
                  onTap: onLogout,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // BRAND LOGO
  // ==========================================================

  Widget _buildLogo() {
    return SizedBox(
      height: DesktopTheme.headerHeight,

      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
        ),

        child: Row(
          mainAxisAlignment: collapsed
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,

          children: [

            SizedBox(
              width: 36,
              height: 36,

              child: Image.asset(
                'assets/icons/logo.png',

                errorBuilder: (_, __, ___) {
                  return const Icon(
                    Icons.eco_outlined,
                    color: Colors.white,
                    size: 30,
                  );
                },
              ),
            ),

            if (!collapsed) ...[

              const SizedBox(width: 12),

              const Expanded(
                child: Column(
                  mainAxisAlignment:
                      MainAxisAlignment.center,

                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    Text(
                      'SOLUFINE',

                      maxLines: 1,

                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),

                    Text(
                      'AGRITECH CRM',

                      maxLines: 1,

                      style: TextStyle(
                        color: DesktopTheme.sidebarText,
                        fontSize: 9,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // SECTION HEADING
  // ==========================================================

  Widget _sectionTitle(String title) {
    if (collapsed) {
      return const SizedBox(height: 8);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        12,
        10,
        8,
        10,
      ),

      child: Text(
        title,

        style: const TextStyle(
          color: DesktopTheme.sidebarText,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
        ),
      ),
    );
  }

  // ==========================================================
  // SIDEBAR MENU
  // ==========================================================

  Widget _menu({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    bool selected = false,
  }) {
    return _DesktopNavigationItem(
      title: title,
      icon: icon,
      onTap: onTap,
      selected: selected,
      collapsed: collapsed,
    );
  }
}

// ============================================================
// HOVERABLE NAVIGATION MENU
// ============================================================

class _DesktopNavigationItem extends StatefulWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;
  final bool collapsed;

  const _DesktopNavigationItem({
    required this.title,
    required this.icon,
    required this.onTap,
    required this.selected,
    required this.collapsed,
  });

  @override
  State<_DesktopNavigationItem> createState() =>
      _DesktopNavigationItemState();
}

class _DesktopNavigationItemState
    extends State<_DesktopNavigationItem> {

  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.title,

      child: MouseRegion(
        cursor: SystemMouseCursors.click,

        onEnter: (_) {
          setState(() {
            _hovered = true;
          });
        },

        onExit: (_) {
          setState(() {
            _hovered = false;
          });
        },

        child: Padding(
          padding: const EdgeInsets.only(bottom: 5),

          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),

            decoration: DesktopTheme.sidebarMenuDecoration(
              selected: widget.selected,
              hovered: _hovered,
            ),

            child: Material(
              color: Colors.transparent,

              child: InkWell(
                borderRadius: BorderRadius.circular(12),

                onTap: widget.onTap,

                child: SizedBox(
                  height: 46,

                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal:
                          widget.collapsed ? 4 : 12,
                    ),

                    child: Row(
                      mainAxisAlignment: widget.collapsed
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,

                      children: [

                        Icon(
                          widget.icon,

                          size: 21,

                          color: widget.selected
                              ? Colors.white
                              : DesktopTheme.sidebarText,
                        ),

                        if (!widget.collapsed) ...[

                          const SizedBox(width: 12),

                          Expanded(
                            child: Text(
                              widget.title,

                              maxLines: 1,

                              overflow:
                                  TextOverflow.ellipsis,

                              style: widget.selected

                                  ? DesktopTheme
                                      .sidebarSelectedText

                                  : DesktopTheme
                                      .sidebarMenuText,
                            ),
                          ),

                          if (widget.selected)
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: Colors.white,
                              size: 17,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
