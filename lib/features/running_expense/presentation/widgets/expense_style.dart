import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ExpenseStyle {

  static const primary = Color(0xFF217C53);
  static const dark = Color(0xFF133B30);
  static const background = Color(0xFFF4F7F5);
  static const ink = Color(0xFF19372C);
  static const muted = Color(0xFF667B70);
  static const border = Color(0xFFE2EAE5);
  static const soft = Color(0xFFE5F5EB);
  static const amber = Color(0xFF9A6417);
  static const red = Color(0xFFB94D59);

  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      dark,
      Color(0xFF267052),
    ],
  );

  static String currency(double value) {

    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    ).format(value);
  }

  static String titleCase(String value) {

    return value
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .map(
          (word) =>
              word[0].toUpperCase() + word.substring(1),
        )
        .join(' ');
  }

  static BoxDecoration cardDecoration({
    double radius = 20,
  }) {

    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.025),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  static InputDecoration inputDecoration(
    String hint, {
    IconData? icon,
    Widget? suffix,
  }) {

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 12,
        color: muted,
      ),
      prefixIcon: icon == null
          ? null
          : Icon(icon, color: primary),
      suffixIcon: suffix,
      filled: true,
      fillColor: background,
      contentPadding: const EdgeInsets.all(14),

      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: border),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: primary),
      ),
    );
  }

  static IconData categoryIcon(String name) {

    final value = name.trim().toLowerCase();

    if (value.contains('insurance')) {
      return Icons.verified_user_outlined;
    }

    if (value.contains('service') ||
        value.contains('repair')) {
      return Icons.build_outlined;
    }

    if (value.contains('petrol') ||
        value.contains('diesel') ||
        value.contains('fuel')) {
      return Icons.local_gas_station_outlined;
    }

    if (value.contains('cng')) {
      return Icons.propane_tank_outlined;
    }

    if (value.contains('hotel') ||
        value.contains('lodge')) {
      return Icons.bed_outlined;
    }

    if (value.contains('mobile') ||
        value.contains('phone')) {
      return Icons.smartphone_outlined;
    }

    if (value.contains('travel')) {
      return Icons.route_outlined;
    }

    if (value.contains('auto') ||
        value.contains('car')) {
      return Icons.directions_car_outlined;
    }

    if (value.contains('food')) {
      return Icons.restaurant_outlined;
    }

    if (value.contains('office')) {
      return Icons.business_center_outlined;
    }

    if (value.contains('toll')) {
      return Icons.toll_outlined;
    }

    return Icons.grid_view_rounded;
  }
}