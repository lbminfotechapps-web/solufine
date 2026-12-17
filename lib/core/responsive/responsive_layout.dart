import 'package:flutter/material.dart';

class ResponsivePage extends StatelessWidget {
  final Widget child;

  const ResponsivePage({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        final padding = width < 600
            ? 10.0
            : width < 1024
                ? 16.0
                : 24.0;

        return SingleChildScrollView(
          padding: EdgeInsets.all(padding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 1440,
              ),
              child: SizedBox(
                width: double.infinity,
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

class ResponsivePair extends StatelessWidget {
  final Widget first;
  final Widget second;
  final double breakpoint;
  final double spacing;

  const ResponsivePair({
    super.key,
    required this.first,
    required this.second,
    this.breakpoint = 600,
    this.spacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >= breakpoint;

        final itemWidth = wide
            ? (constraints.maxWidth - spacing) / 2
            : constraints.maxWidth;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(
              width: itemWidth,
              child: first,
            ),
            SizedBox(
              width: itemWidth,
              child: second,
            ),
          ],
        );
      },
    );
  }
}