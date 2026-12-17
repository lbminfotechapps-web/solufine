
import 'package:flutter/material.dart';

// ============================================================
// DESKTOP QUICK ACCESS
// ============================================================

class DesktopQuickAccess<T> extends StatelessWidget {
  final List<T> menus;

  final String Function(T menu) titleBuilder;

  final IconData Function(T menu) iconBuilder;

  final void Function(T menu) onMenuTap;

  final bool Function(T menu)? enabledBuilder;

  final Widget Function(T menu)? imageBuilder;

  const DesktopQuickAccess({
    super.key,
    required this.menus,
    required this.titleBuilder,
    required this.iconBuilder,
    required this.onMenuTap,
    this.enabledBuilder,
    this.imageBuilder,
  });

  static const List<Color> _colors = [
    Color(0xFF16803C),
    Color(0xFF2563EB),
    Color(0xFFD97706),
    Color(0xFF7C3AED),
    Color(0xFF0D9488),
    Color(0xFFDC2626),
    Color(0xFF0891B2),
    Color(0xFF4F46E5),
  ];

  @override
  Widget build(BuildContext context) {
    if (menus.isEmpty) {
      return const _EmptyQuickAccess();
    }

    return LayoutBuilder(
      builder: (context, constraints) {

        final width = constraints.maxWidth;

        // ========================================
        // RESPONSIVE GRID COLUMN COUNT
        // ========================================

        final columns = width >= 1200
            ? 6
            : width >= 1000
                ? 5
                : width >= 750
                    ? 4
                    : width >= 500
                        ? 3
                        : width >= 280
                            ? 2
                            : 1;

        return Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [

            // SECTION SUBTITLE AND MODULE COUNT
            Row(
              children: [

                const Expanded(
                  child: Text(
                    'Access your business activities',

                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),

                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F3EB),

                    borderRadius:
                        BorderRadius.circular(20),
                  ),

                  child: Text(
                    '${menus.length} Modules',

                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF16803C),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // ====================================
            // RESPONSIVE MENU GRID
            // ====================================

            GridView.builder(

              shrinkWrap: true,

              primary: false,

              physics:
                  const NeverScrollableScrollPhysics(),

              padding: EdgeInsets.zero,

              itemCount: menus.length,

              gridDelegate:
                  SliverGridDelegateWithFixedCrossAxisCount(

                crossAxisCount: columns,

                crossAxisSpacing: 12,

                mainAxisSpacing: 12,

                mainAxisExtent: 132,
              ),

              itemBuilder: (context, index) {

                final menu = menus[index];

                final color =
                    _colors[index % _colors.length];

                final enabled =
                    enabledBuilder?.call(menu) ?? true;

                return DesktopQuickAccessCard(

                  title: titleBuilder(menu),

                  icon: iconBuilder(menu),

                  color: color,

                  enabled: enabled,

                  image: imageBuilder?.call(menu),

                  onTap: () {
                    onMenuTap(menu);
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }
}

// ============================================================
// INDIVIDUAL MENU CARD
// ============================================================

class DesktopQuickAccessCard extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color color;
  final bool enabled;
  final Widget? image;
  final VoidCallback onTap;

  const DesktopQuickAccessCard({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
    this.enabled = true,
    this.image,
  });

  @override
  State<DesktopQuickAccessCard> createState() =>
      _DesktopQuickAccessCardState();
}

class _DesktopQuickAccessCardState
    extends State<DesktopQuickAccessCard> {

  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {

    final hovered =
        _isHovered && widget.enabled;

    return Tooltip(
      message: widget.title,

      child: MouseRegion(

        cursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,

        onEnter: (_) {
          setState(() {
            _isHovered = true;
          });
        },

        onExit: (_) {
          setState(() {
            _isHovered = false;
          });
        },

        child: AnimatedContainer(

          duration:
              const Duration(milliseconds: 180),

          curve: Curves.easeOut,

          decoration: BoxDecoration(

            color: hovered
                ? widget.color.withValues(alpha: 0.04)
                : Colors.white,

            borderRadius:
                BorderRadius.circular(14),

            border: Border.all(

              color: hovered
                  ? widget.color
                      .withValues(alpha: 0.55)
                  : const Color(0xFFE5EAE7),

              width: 1,
            ),

            boxShadow: [

              BoxShadow(

                color: Colors.black.withValues(
                  alpha: hovered ? 0.07 : 0.025,
                ),

                blurRadius: hovered ? 14 : 5,

                offset: Offset(
                  0,
                  hovered ? 5 : 2,
                ),
              ),
            ],
          ),

          child: Material(
            color: Colors.transparent,

            borderRadius:
                BorderRadius.circular(14),

            clipBehavior: Clip.antiAlias,

            child: InkWell(

              onTap: widget.enabled
                  ? widget.onTap
                  : null,

              borderRadius:
                  BorderRadius.circular(14),

              child: Opacity(

                opacity:
                    widget.enabled ? 1.0 : 0.45,

                child: Padding(
                  padding:
                      const EdgeInsets.all(12),

                  child: Column(

                    mainAxisAlignment:
                        MainAxisAlignment.center,

                    children: [

                      // ==========================
                      // MENU ICON
                      // ==========================

                      AnimatedContainer(

                        duration: const Duration(
                          milliseconds: 180,
                        ),

                        width: 46,
                        height: 46,

                        decoration: BoxDecoration(

                          color: widget.color
                              .withValues(
                            alpha:
                                hovered ? 0.18 : 0.10,
                          ),

                          borderRadius:
                              BorderRadius.circular(12),
                        ),

                        child: Center(
                          child: widget.image != null

                              ? SizedBox(
                                  width: 27,
                                  height: 27,
                                  child: widget.image,
                                )

                              : Icon(
                                  widget.icon,
                                  color: widget.color,
                                  size: 25,
                                ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // ==========================
                      // MENU NAME
                      // ==========================

                      Text(

                        widget.title,

                        maxLines: 2,

                        overflow:
                            TextOverflow.ellipsis,

                        textAlign: TextAlign.center,

                        style: TextStyle(

                          fontSize: 13,

                          fontWeight: FontWeight.w600,

                          color: hovered
                              ? widget.color
                              : const Color(
                                  0xFF334155,
                                ),

                          height: 1.3,
                        ),
                      ),

                      if (!widget.enabled) ...[

                        const SizedBox(height: 4),

                        const Icon(
                          Icons.lock_outline,
                          size: 12,
                          color: Color(0xFF64748B),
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
    );
  }
}

// ============================================================
// EMPTY STATE
// ============================================================

class _EmptyQuickAccess extends StatelessWidget {
  const _EmptyQuickAccess();

  @override
  Widget build(BuildContext context) {
    return Container(

      padding: const EdgeInsets.all(30),

      alignment: Alignment.center,

      child: const Column(

        mainAxisSize: MainAxisSize.min,

        children: [

          Icon(
            Icons.apps_outlined,
            size: 44,
            color: Color(0xFF94A3B8),
          ),

          SizedBox(height: 12),

          Text(
            'No activities available',

            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),

          SizedBox(height: 6),

          Text(
            'Please check your connection or permissions.',

            textAlign: TextAlign.center,

            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MENU ICON MAPPING
// ============================================================

class DesktopMenuIcons {
  DesktopMenuIcons._();

  static IconData fromName(String name) {

    final title = name.toLowerCase().trim();

    if (title.contains('fertilizer')) {
      return Icons.calculate_outlined;
    }

    if (title.contains('plant doctor') ||
        title.contains('disease')) {
      return Icons.local_florist_outlined;
    }

    if (title.contains('dealer')) {
      return Icons.storefront_outlined;
    }

    if (title.contains('farmer')) {
      return Icons.groups_outlined;
    }

    if (title.contains('expense')) {
      return Icons.account_balance_wallet_outlined;
    }

    if (title.contains('attendance') ||
        title.contains('punch')) {
      return Icons.fingerprint;
    }

    if (title.contains('product')) {
      return Icons.inventory_2_outlined;
    }

    if (title.contains('sales') ||
        title.contains('report') ||
        title.contains('analysis')) {
      return Icons.bar_chart_rounded;
    }

    if (title.contains('follow')) {
      return Icons.assignment_outlined;
    }

    if (title.contains('notification')) {
      return Icons.notifications_none_rounded;
    }

    if (title.contains('gallery')) {
      return Icons.photo_library_outlined;
    }

    if (title.contains('crop') ||
        title.contains('schedule')) {
      return Icons.calendar_month_outlined;
    }

    if (title.contains('order')) {
      return Icons.shopping_cart_outlined;
    }

    if (title.contains('collection') ||
        title.contains('payment')) {
      return Icons.payments_outlined;
    }

    if (title.contains('employee')) {
      return Icons.badge_outlined;
    }

    if (title.contains('meeting')) {
      return Icons.groups_2_outlined;
    }

    if (title.contains('task')) {
      return Icons.task_alt_outlined;
    }

    if (title.contains('complaint')) {
      return Icons.support_agent_outlined;
    }

    if (title.contains('contact')) {
      return Icons.contact_phone_outlined;
    }

    if (title.contains('setting')) {
      return Icons.settings_outlined;
    }

    if (title.contains('profile')) {
      return Icons.person_outline;
    }

    if (title.contains('guide')) {
      return Icons.menu_book_outlined;
    }

    if (title.contains('about')) {
      return Icons.info_outline;
    }

    if (title.contains('social')) {
      return Icons.share_outlined;
    }

    return Icons.apps_rounded;
  }
}
