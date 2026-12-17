
import 'package:flutter/material.dart';

class DesktopSidebar extends StatelessWidget {
  final bool collapsed;
  final String username;
  final bool isLoggedIn;

  final VoidCallback onDashboard;
  final VoidCallback onQuickAccess;
  final VoidCallback onReports;
  final VoidCallback onProfile;
  final VoidCallback onFertilizer;
  final VoidCallback onLogin;
  final VoidCallback onLogout;

  const DesktopSidebar({
    super.key,
    required this.collapsed,
    required this.username,
    required this.isLoggedIn,
    required this.onDashboard,
    required this.onQuickAccess,
    required this.onReports,
    required this.onProfile,
    required this.onFertilizer,
    required this.onLogin,
    required this.onLogout,
  });

  static const background = Color(0xFF123C2C);

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),

      width: collapsed ? 76 : 240,

      color: background,

      child: SafeArea(
        child: Column(
          children: [

            Padding(
              padding: const EdgeInsets.all(16),

              child: Row(
                children: [

                  Image.asset(
                    'assets/icons/logo.png',
                    width: 36,
                    height: 36,
                  ),

                  if (!collapsed) ...[

                    const SizedBox(width: 12),

                    const Expanded(
                      child: Text(
                        'SOLUFINE',
                        overflow: TextOverflow.ellipsis,

                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const Divider(color: Colors.white24),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(8),

                children: [

                  _menu(
                    'Dashboard',
                    Icons.dashboard_outlined,
                    onDashboard,
                  ),

                  _menu(
                    'Quick Access',
                    Icons.apps_rounded,
                    onQuickAccess,
                  ),

                  if (isLoggedIn)
                    _menu(
                      'Reports',
                      Icons.bar_chart_rounded,
                      onReports,
                    ),

                  _menu(
                    'Fertilizer Calc',
                    Icons.calculate_outlined,
                    onFertilizer,
                  ),

                  if (isLoggedIn)
                    _menu(
                      'Profile',
                      Icons.person_outline,
                      onProfile,
                    ),
                ],
              ),
            ),

            const Divider(color: Colors.white24),

            _menu(
              isLoggedIn ? 'Logout' : 'Login',
              isLoggedIn
                  ? Icons.logout_rounded
                  : Icons.login_rounded,
              isLoggedIn ? onLogout : onLogin,
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _menu(
    String title,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),

      child: Tooltip(
        message: title,

        child: InkWell(
          onTap: onTap,

          borderRadius: BorderRadius.circular(10),

          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),

            child: Row(
              children: [

                Icon(
                  icon,
                  size: 21,
                  color: const Color(0xFFB6D3C2),
                ),

                if (!collapsed) ...[

                  const SizedBox(width: 12),

                  Expanded(
                    child: Text(
                      title,

                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
