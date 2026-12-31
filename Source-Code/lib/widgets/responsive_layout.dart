import 'package:material_ui/material_ui.dart';

abstract final class ResponsiveLayout {
  static const double mobileBreakpoint = 640;
  static const double desktopBreakpoint = 1024;
  static const double maxContentWidth = 1280;

  static bool isMobile(double width) => width < mobileBreakpoint;
  static bool isTablet(double width) =>
      width >= mobileBreakpoint && width < desktopBreakpoint;
  static bool isDesktop(double width) => width >= desktopBreakpoint;

  static double horizontalPadding(double width) {
    if (width >= desktopBreakpoint) return 36;
    if (width >= mobileBreakpoint) return 24;
    return 16;
  }

  static int gridColumns(double width) {
    if (width >= 1120) return 3;
    if (width >= 660) return 2;
    return 1;
  }
}

class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = ResponsiveLayout.maxContentWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
