
import 'package:flutter/material.dart';

class DesktopTheme {
  DesktopTheme._();

  // ==========================================================
  // PRIMARY BRAND COLORS
  // ==========================================================

  static const Color primary = Color(0xFF16803C);
  static const Color primaryDark = Color(0xFF0D542E);
  static const Color primaryLight = Color(0xFFE2F0DF);

  // ==========================================================
  // SIDEBAR COLORS
  // ==========================================================

  static const Color sidebar = Color(0xFF103B2C);
  static const Color sidebarDark = Color(0xFF08291D);
  static const Color sidebarSelected = Color(0xFF286449);
  static const Color sidebarText = Color(0xFFD6E8DC);
  static const Color sidebarHover = Color(0xFF20553D);

  // ==========================================================
  // BACKGROUND AND SURFACE COLORS
  // ==========================================================

  static const Color background = Color(0xFFF2F6F3);
  static const Color card = Colors.white;
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE5EAE7);
  static const Color divider = Color(0xFFEDF1EE);
  static const Color accent = Color(0xFFE2F0DF);

  // ==========================================================
  // TEXT COLORS
  // ==========================================================

  static const Color heading = Color(0xFF123C2C);
  static const Color text = Color(0xFF334155);
  static const Color secondaryText = Color(0xFF64748B);
  static const Color mutedText = Color(0xFF94A3B8);

  // ==========================================================
  // STATUS COLORS
  // ==========================================================

  static const Color success = Color(0xFF16803C);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
  static const Color info = Color(0xFF2563EB);
  static const Color purple = Color(0xFF7C3AED);
  static const Color gold = Color(0xFFCA8A04);
  static const Color teal = Color(0xFF0D9488);

  // Compatibility aliases
  static const Color pending = warning;
  static const Color dealer = info;

  // ==========================================================
  // CHART COLORS
  // ==========================================================

  static const Color dealerChart = Color(0xFF16803C);
  static const Color farmerChart = Color(0xFF9BD797);
  static const Color chartGrid = Color(0xFFE5EAE7);

  // ==========================================================
  // RESPONSIVE BREAKPOINTS
  // ==========================================================

  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 900;
  static const double desktopBreakpoint = 1200;

  // ==========================================================
  // DIMENSIONS AND SPACING
  // ==========================================================

  static const double sidebarWidth = 240;
  static const double collapsedSidebarWidth = 76;

  static const double headerHeight = 68;

  static const double pagePadding = 24;
  static const double cardPadding = 18;

  static const double cardRadius = 18;
  static const double buttonRadius = 12;
  static const double iconRadius = 12;

  static const double cardSpacing = 16;
  static const double sectionSpacing = 24;

  static const double maxContentWidth = 1600;

  // ==========================================================
  // ANIMATION DURATIONS
  // ==========================================================

  static const Duration animationDuration =
      Duration(milliseconds: 200);

  static const Duration sidebarAnimationDuration =
      Duration(milliseconds: 250);

  // ==========================================================
  // SIDEBAR GRADIENT
  // ==========================================================

  static const LinearGradient sidebarGradient =
      LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF164E35),
      Color(0xFF103B2C),
      Color(0xFF08291D),
    ],
  );

  // ==========================================================
  // SELECTED SIDEBAR MENU GRADIENT
  // ==========================================================

  static const LinearGradient selectedMenuGradient =
      LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF438C4F),
      Color(0xFF205C3B),
    ],
  );

  // ==========================================================
  // PRIMARY BUTTON GRADIENT
  // ==========================================================

  static const LinearGradient primaryGradient =
      LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF24984D),
      Color(0xFF0D6C31),
    ],
  );

  // ==========================================================
  // WELCOME SECTION GRADIENT
  // ==========================================================

  static const LinearGradient welcomeGradient =
      LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFFF8FBF7),
      Color(0xFFE8F3E4),
      Color(0xFFDDEFD7),
    ],
  );

  // ==========================================================
  // EMPLOYEE BANNER GRADIENT
  // ==========================================================

  static const LinearGradient employeeGradient =
      LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFFF0F8EA),
      Color(0xFFE0F0D7),
      Color(0xFFC5E4BE),
    ],
  );

  // ==========================================================
  // DEALER CHART GRADIENT
  // ==========================================================

  static const LinearGradient dealerChartGradient =
      LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF24984D),
      Color(0xFF087C2C),
    ],
  );

  // ==========================================================
  // FARMER CHART GRADIENT
  // ==========================================================

  static const LinearGradient farmerChartGradient =
      LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFBAE8AE),
      Color(0xFF87CD81),
    ],
  );

  // ==========================================================
  // CARD SHADOW
  // ==========================================================

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.045),
          blurRadius: 20,
          spreadRadius: 0,
          offset: const Offset(0, 6),
        ),
      ];

  // ==========================================================
  // MOUSE HOVER SHADOW
  // ==========================================================

  static List<BoxShadow> get hoverShadow => [
        BoxShadow(
          color: primary.withValues(alpha: 0.10),
          blurRadius: 24,
          spreadRadius: 0,
          offset: const Offset(0, 8),
        ),
      ];

  // ==========================================================
  // BUTTON SHADOW
  // ==========================================================

  static List<BoxShadow> get buttonShadow => [
        BoxShadow(
          color: primary.withValues(alpha: 0.20),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  // ==========================================================
  // COMMON CARD DECORATION
  // ==========================================================

  static BoxDecoration cardDecoration({
    Color backgroundColor = card,
    double radius = cardRadius,
    bool hovered = false,
  }) {
    return BoxDecoration(
      color: backgroundColor,

      borderRadius: BorderRadius.circular(radius),

      border: Border.all(
        color: hovered
            ? primary.withValues(alpha: 0.35)
            : border,
        width: 1,
      ),

      boxShadow: hovered
          ? hoverShadow
          : cardShadow,
    );
  }

  // ==========================================================
  // ICON CONTAINER DECORATION
  // ==========================================================

  static BoxDecoration iconDecoration(
    Color color, {
    double radius = iconRadius,
    bool hovered = false,
  }) {
    return BoxDecoration(
      color: color.withValues(
        alpha: hovered ? 0.18 : 0.10,
      ),

      borderRadius: BorderRadius.circular(radius),
    );
  }

  // ==========================================================
  // SIDEBAR MENU DECORATION
  // ==========================================================

  static BoxDecoration sidebarMenuDecoration({
    bool selected = false,
    bool hovered = false,
  }) {
    return BoxDecoration(
      gradient: selected
          ? selectedMenuGradient
          : null,

      color: selected
          ? null
          : hovered
              ? sidebarHover
              : Colors.transparent,

      borderRadius: BorderRadius.circular(12),

      border: selected
          ? Border.all(
              color: Colors.white.withValues(
                alpha: 0.12,
              ),
            )
          : null,
    );
  }

  // ==========================================================
  // TYPOGRAPHY: PAGE TITLE
  // ==========================================================

  static const TextStyle pageTitle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: heading,
    height: 1.2,
    letterSpacing: -0.5,
  );

  // ==========================================================
  // DASHBOARD HEADER TITLE
  // ==========================================================

  static const TextStyle headerTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: heading,
  );

  // ==========================================================
  // SECTION TITLE
  // ==========================================================

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    color: heading,
  );

  // ==========================================================
  // STATISTIC CARD TITLE
  // ==========================================================

  static const TextStyle cardTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: secondaryText,
  );

  // ==========================================================
  // STATISTIC CARD VALUE
  // ==========================================================

  static const TextStyle cardValue = TextStyle(
    fontSize: 27,
    fontWeight: FontWeight.w700,
    color: heading,
    letterSpacing: -0.4,
  );

  // ==========================================================
  // NORMAL BODY TEXT
  // ==========================================================

  static const TextStyle body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: text,
    height: 1.4,
  );

  // ==========================================================
  // CAPTION
  // ==========================================================

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: secondaryText,
    height: 1.3,
  );

  // ==========================================================
  // TABLE TEXT
  // ==========================================================

  static const TextStyle tableHeader = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: heading,
  );

  static const TextStyle tableCell = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: text,
  );

  // ==========================================================
  // SIDEBAR TEXT
  // ==========================================================

  static const TextStyle sidebarMenuText = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: sidebarText,
  );

  static const TextStyle sidebarSelectedText = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  // ==========================================================
  // RESPONSIVE PAGE PADDING
  // ==========================================================

  static double responsivePadding(double width) {
    if (width >= 1200) return 24;
    if (width >= 768) return 18;
    return 12;
  }

  // ==========================================================
  // RESPONSIVE STATISTIC CARD COLUMNS
  // ==========================================================

  static int statColumns(double width) {
    if (width >= 950) return 4;
    if (width >= 440) return 2;
    return 1;
  }

  // ==========================================================
  // RESPONSIVE QUICK ACCESS COLUMNS
  // ==========================================================

  static int menuColumns(double width) {
    if (width >= 1200) return 6;
    if (width >= 1000) return 5;
    if (width >= 750) return 4;
    if (width >= 500) return 3;
    if (width >= 280) return 2;
    return 1;
  }

  // ==========================================================
  // RESPONSIVE REPORT LAYOUT
  // ==========================================================

  static bool showReportsSideBySide(double width) {
    return width >= 850;
  }

  static bool showSidebar(double width) {
    return width >= tabletBreakpoint;
  }

  static bool useCompactSidebar(double width) {
    return width < desktopBreakpoint;
  }

  // ==========================================================
  // PRIMARY BUTTON STYLE
  // ==========================================================

  static ButtonStyle get primaryButtonStyle {
    return ElevatedButton.styleFrom(
      backgroundColor: primary,

      foregroundColor: Colors.white,

      elevation: 0,

      minimumSize: const Size(0, 44),

      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 14,
      ),

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          buttonRadius,
        ),
      ),

      textStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  // ==========================================================
  // OUTLINED BUTTON STYLE
  // ==========================================================

  static ButtonStyle get outlinedButtonStyle {
    return OutlinedButton.styleFrom(
      foregroundColor: primary,

      minimumSize: const Size(0, 42),

      side: const BorderSide(
        color: border,
      ),

      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 12,
      ),

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          buttonRadius,
        ),
      ),
    );
  }

  // ==========================================================
  // INPUT FIELD DECORATION
  // ==========================================================

  static InputDecoration inputDecoration({
    required String hintText,
    IconData? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,

      hintStyle: caption,

      filled: true,

      fillColor: Colors.white,

      prefixIcon: prefixIcon == null
          ? null
          : Icon(
              prefixIcon,
              color: secondaryText,
              size: 20,
            ),

      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: border,
        ),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: primary,
          width: 1.5,
        ),
      ),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  // ==========================================================
  // QUICK ACCESS MENU ACCENT COLORS
  // ==========================================================

  static const List<Color> menuColors = [
    primary,
    info,
    warning,
    purple,
    teal,
    danger,
    Color(0xFF0891B2),
    Color(0xFF4F46E5),
  ];

  static Color menuColor(int index) {
    return menuColors[index % menuColors.length];
  }
}
