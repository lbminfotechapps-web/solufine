
import 'package:flutter/material.dart';

class DesktopDashboardHeader extends StatelessWidget {
  final String username;
  final bool isLoggedIn;
  final VoidCallback onMenuTap;
  final VoidCallback onProfile;
  final VoidCallback onLogin;

  const DesktopDashboardHeader({
    super.key,
    required this.username,
    required this.isLoggedIn,
    required this.onMenuTap,
    required this.onProfile,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,

      padding: const EdgeInsets.symmetric(
        horizontal: 20,
      ),

      decoration: const BoxDecoration(
        color: Colors.white,

        border: Border(
          bottom: BorderSide(
            color: Color(0xFFE5EAE7),
          ),
        ),
      ),

      child: Row(
        children: [

          IconButton(
            onPressed: onMenuTap,
            icon: const Icon(Icons.menu_rounded),
          ),

          const SizedBox(width: 8),

          const Expanded(
            child: Text(
              'Dashboard',
              overflow: TextOverflow.ellipsis,

              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                color: Color(0xFF123C2C),
              ),
            ),
          ),

          if (isLoggedIn)

            Flexible(
              child: TextButton.icon(
                onPressed: onProfile,

                icon: const CircleAvatar(
                  radius: 16,
                  backgroundColor: Color(0xFFE2F0E6),

                  child: Icon(
                    Icons.person_outline,
                    color: Color(0xFF16803C),
                    size: 19,
                  ),
                ),

                label: Text(
                  username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )

          else

            TextButton.icon(
              onPressed: onLogin,
              icon: const Icon(Icons.login),
              label: const Text('Login'),
            ),
        ],
      ),
    );
  }
}
