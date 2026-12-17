
import 'package:flutter/material.dart';

import 'desktop_theme.dart';

class DesktopEmployeeBanner extends StatefulWidget {
  final VoidCallback onTap;

  final String title;

  final String subtitle;

  final String? backgroundAsset;

  final Widget? performanceContent;

  const DesktopEmployeeBanner({
    super.key,
    required this.onTap,

    this.title = 'Employee of the Month',

    this.subtitle =
        'View monthly performance rankings',

    this.backgroundAsset,

    this.performanceContent,
  });

  @override
  State<DesktopEmployeeBanner> createState() =>
      _DesktopEmployeeBannerState();
}

class _DesktopEmployeeBannerState
    extends State<DesktopEmployeeBanner> {

  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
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

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),

        decoration: BoxDecoration(
          gradient: DesktopTheme.employeeGradient,

          borderRadius: BorderRadius.circular(18),

          border: Border.all(
            color: _hovered
                ? DesktopTheme.primary
                    .withValues(alpha: 0.35)
                : Colors.white,
          ),

          boxShadow: _hovered
              ? DesktopTheme.hoverShadow
              : DesktopTheme.cardShadow,
        ),

        child: Material(
          color: Colors.transparent,

          borderRadius: BorderRadius.circular(18),

          clipBehavior: Clip.antiAlias,

          child: InkWell(
            onTap: widget.onTap,

            child: LayoutBuilder(
              builder: (context, constraints) {

                final compact =
                    constraints.maxWidth < 500;

                return Stack(
                  children: [

                    // ==========================================
                    // OPTIONAL AGRICULTURE BACKGROUND
                    // ==========================================

                    if (widget.backgroundAsset != null &&
                        !compact)

                      Positioned.fill(
                        child: Align(
                          alignment: Alignment.centerRight,

                          child: SizedBox(
                            width:
                                constraints.maxWidth * 0.48,

                            height: double.infinity,

                            child: Image.asset(
                              widget.backgroundAsset!,

                              fit: BoxFit.cover,

                              errorBuilder: (
                                context,
                                error,
                                stackTrace,
                              ) {
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                        ),
                      ),

                    // ==========================================
                    // TEXT READABILITY GRADIENT
                    // ==========================================

                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,

                            colors: [
                              const Color(0xFFF0F8EA),
                              const Color(0xFFE5F2DB),
                              const Color(0xFFE5F2DB)
                                  .withValues(alpha: 0.80),
                              const Color(0xFFE5F2DB)
                                  .withValues(alpha: 0.15),
                            ],

                            stops: const [
                              0.0,
                              0.45,
                              0.65,
                              1.0,
                            ],
                          ),
                        ),
                      ),
                    ),

                    // ==========================================
                    // BANNER CONTENT
                    // ==========================================

                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 14 : 24,
                        vertical: compact ? 16 : 20,
                      ),

                      child: Row(
                        children: [

                          _buildTrophy(compact),

                          SizedBox(
                            width: compact ? 12 : 20,
                          ),

                          if (!compact)

                            Container(
                              height: 60,
                              width: 1,
                              color: DesktopTheme.primary
                                  .withValues(alpha: 0.18),
                            ),

                          if (!compact)
                            const SizedBox(width: 20),

                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,

                              crossAxisAlignment:
                                  CrossAxisAlignment.start,

                              children: [

                                Text(
                                  widget.title,

                                  maxLines: 2,

                                  overflow:
                                      TextOverflow.ellipsis,

                                  style: TextStyle(
                                    fontSize:
                                        compact ? 17 : 22,

                                    fontWeight:
                                        FontWeight.w700,

                                    color:
                                        DesktopTheme.heading,
                                  ),
                                ),

                                const SizedBox(height: 6),

                                Text(
                                  widget.subtitle,

                                  maxLines: 2,

                                  overflow:
                                      TextOverflow.ellipsis,

                                  style:
                                      DesktopTheme.body.copyWith(
                                    fontSize:
                                        compact ? 12 : 14,

                                    color:
                                        DesktopTheme.secondaryText,
                                  ),
                                ),

                                if (widget.performanceContent !=
                                    null) ...[

                                  const SizedBox(height: 8),

                                  widget.performanceContent!,
                                ],
                              ],
                            ),
                          ),

                          const SizedBox(width: 12),

                          AnimatedContainer(
                            duration: const Duration(
                              milliseconds: 200,
                            ),

                            width: compact ? 32 : 42,

                            height: compact ? 32 : 42,

                            decoration: BoxDecoration(
                              shape: BoxShape.circle,

                              color: _hovered
                                  ? DesktopTheme.primary
                                  : Colors.white
                                      .withValues(alpha: 0.85),

                              boxShadow: DesktopTheme.cardShadow,
                            ),

                            child: Icon(
                              Icons.chevron_right_rounded,

                              color: _hovered
                                  ? Colors.white
                                  : DesktopTheme.primaryDark,

                              size: compact ? 20 : 26,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // TROPHY ICON
  // ==========================================================

  Widget _buildTrophy(bool compact) {
    return Container(
      width: compact ? 50 : 70,

      height: compact ? 50 : 70,

      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),

        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,

          colors: [
            Color(0xFFFFF9DD),
            Color(0xFFF8E8A6),
          ],
        ),
      ),

      child: Stack(
        alignment: Alignment.center,

        children: [

          Icon(
            Icons.emoji_events_rounded,

            size: compact ? 32 : 44,

            color: DesktopTheme.gold,
          ),

          const Positioned(
            top: 7,
            right: 7,

            child: Icon(
              Icons.auto_awesome,
              size: 12,
              color: Color(0xFFEAB308),
            ),
          ),
        ],
      ),
    );
  }
}
