import 'package:material_ui/material_ui.dart';

/// Visual identity: "Al-Andalus" — where Arabic and Spanish met.
/// Lapis blue and saffron gold on warm paper, an eight-point star tile motif,
/// a serif display face (Instrument Serif / Amiri) and IBM Plex Sans Arabic for text.
@immutable
class Brand extends ThemeExtension<Brand> {
  const Brand({
    required this.paper,
    required this.surface,
    required this.surfaceAlt,
    required this.line,
    required this.ink,
    required this.muted,
    required this.lapis,
    required this.saffron,
    required this.terracotta,
    required this.panelTop,
    required this.panelBottom,
    required this.onPanel,
    required this.onPanelMuted,
    required this.success,
    required this.action,
    required this.onAction,
    required this.actionIcon,
  });

  final Color paper, surface, surfaceAlt, line, ink, muted, lapis, saffron, terracotta;
  final Color panelTop, panelBottom, onPanel, onPanelMuted, success;

  /// Fill for primary buttons and selected controls (lapis by day, saffron by night).
  final Color action, onAction, actionIcon;

  static const light = Brand(
    paper: Color(0xFFF5EFE3),
    surface: Color(0xFFFFFBF4),
    surfaceAlt: Color(0xFFEDE4D3),
    line: Color(0xFFE0D4BE),
    ink: Color(0xFF1A1E2C),
    muted: Color(0xFF6E6759),
    lapis: Color(0xFF1F3C88),
    saffron: Color(0xFFD4951A),
    terracotta: Color(0xFFB4512F),
    panelTop: Color(0xFF1A3278),
    panelBottom: Color(0xFF274A9A),
    onPanel: Color(0xFFFBF6EA),
    onPanelMuted: Color(0xFFB9C4E6),
    success: Color(0xFF2E7D5B),
    action: Color(0xFF1F3C88),
    onAction: Color(0xFFFFFFFF),
    actionIcon: Color(0xFFF2B544),
  );

  static const dark = Brand(
    paper: Color(0xFF0C1020),
    surface: Color(0xFF141A2D),
    surfaceAlt: Color(0xFF1B2239),
    line: Color(0xFF263050),
    ink: Color(0xFFEEE8DA),
    muted: Color(0xFF9799AE),
    lapis: Color(0xFF9DB4F6),
    saffron: Color(0xFFF2B544),
    terracotta: Color(0xFFE5876A),
    panelTop: Color(0xFF16215A),
    panelBottom: Color(0xFF223577),
    onPanel: Color(0xFFF7F2E5),
    onPanelMuted: Color(0xFFA9B5DD),
    success: Color(0xFF5CC596),
    action: Color(0xFFEDB14A),
    onAction: Color(0xFF1E1505),
    actionIcon: Color(0xFF1E1505),
  );

  static Brand of(BuildContext context) => Theme.of(context).extension<Brand>()!;

  LinearGradient get panel =>
      LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [panelTop, panelBottom]);

  @override
  Brand copyWith() => this;

  @override
  Brand lerp(Brand? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Brand(
      paper: l(paper, other.paper),
      surface: l(surface, other.surface),
      surfaceAlt: l(surfaceAlt, other.surfaceAlt),
      line: l(line, other.line),
      ink: l(ink, other.ink),
      muted: l(muted, other.muted),
      lapis: l(lapis, other.lapis),
      saffron: l(saffron, other.saffron),
      terracotta: l(terracotta, other.terracotta),
      panelTop: l(panelTop, other.panelTop),
      panelBottom: l(panelBottom, other.panelBottom),
      onPanel: l(onPanel, other.onPanel),
      onPanelMuted: l(onPanelMuted, other.onPanelMuted),
      success: l(success, other.success),
      action: l(action, other.action),
      onAction: l(onAction, other.onAction),
      actionIcon: l(actionIcon, other.actionIcon),
    );
  }
}

/// Display serif (Latin) with a classical naskh fallback for Arabic.
TextStyle serif(double size, {Color? color, FontStyle? style, double height = 1.1}) => TextStyle(
      fontFamily: 'Serif',
      fontFamilyFallback: const ['Amiri', 'Plex'],
      fontSize: size,
      height: height,
      letterSpacing: size > 30 ? -0.6 : -0.2,
      fontWeight: FontWeight.w400,
      fontStyle: style,
      color: color,
    );

/// Small uppercase label above a group ("TONE", "FROM").
TextStyle eyebrow(BuildContext context, {Color? color}) => TextStyle(
      fontFamily: 'Plex',
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.6,
      color: color ?? Brand.of(context).muted,
    );

ThemeData buildTheme(Brightness brightness) {
  final b = brightness == Brightness.light ? Brand.light : Brand.dark;
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: b.action,
    onPrimary: b.onAction,
    primaryContainer: dark ? const Color(0xFF22306A) : const Color(0xFFDCE3F6),
    onPrimaryContainer: dark ? const Color(0xFFDCE3FF) : const Color(0xFF0E1F52),
    secondary: b.saffron,
    onSecondary: const Color(0xFF2A1B00),
    secondaryContainer: dark ? const Color(0xFF3B2C0B) : const Color(0xFFF7E6C2),
    onSecondaryContainer: dark ? const Color(0xFFFFE1A6) : const Color(0xFF3A2700),
    tertiary: b.terracotta,
    onTertiary: Colors.white,
    error: dark ? const Color(0xFFFF8A80) : const Color(0xFFB3261E),
    onError: Colors.white,
    surface: b.surface,
    onSurface: b.ink,
    onSurfaceVariant: b.muted,
    surfaceContainerLowest: b.surface,
    surfaceContainerLow: b.surface,
    surfaceContainer: b.surfaceAlt,
    surfaceContainerHigh: b.surfaceAlt,
    surfaceContainerHighest: b.surfaceAlt,
    outline: b.line,
    outlineVariant: b.line,
    inverseSurface: b.ink,
    onInverseSurface: b.paper,
    shadow: Colors.black,
  );
  final base = ThemeData(brightness: brightness, colorScheme: scheme, fontFamily: 'Plex', useMaterial3: true);
  final text = base.textTheme.apply(bodyColor: b.ink, displayColor: b.ink, fontFamily: 'Plex');
  const stadium = StadiumBorder();
  final roundInput = OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: b.line));
  return base.copyWith(
    scaffoldBackgroundColor: b.paper,
    canvasColor: b.paper,
    extensions: [b],
    textTheme: text.copyWith(
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 20),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.2),
    ),
    dividerTheme: DividerThemeData(color: b.line, thickness: 1, space: 1),
    cardTheme: CardThemeData(
      color: b.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: b.line)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: b.surface,
      hintStyle: TextStyle(color: b.muted),
      border: roundInput,
      enabledBorder: roundInput,
      focusedBorder: roundInput.copyWith(borderSide: BorderSide(color: b.action, width: 1.6)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: stadium,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        textStyle: const TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: stadium,
        side: BorderSide(color: b.line),
        foregroundColor: b.ink,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        textStyle: const TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: stadium,
        textStyle: const TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: b.muted)),
    chipTheme: ChipThemeData(
      shape: stadium,
      side: BorderSide(color: b.line),
      backgroundColor: b.surface,
      selectedColor: b.action,
      checkmarkColor: scheme.onPrimary,
      labelStyle: TextStyle(fontFamily: 'Plex', color: b.ink, fontWeight: FontWeight.w500, fontSize: 13.5),
      secondaryLabelStyle: TextStyle(fontFamily: 'Plex', color: scheme.onPrimary, fontWeight: FontWeight.w600),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? scheme.onPrimary : b.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? b.action : b.surfaceAlt),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? b.action : b.line),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: b.ink, borderRadius: BorderRadius.circular(8)),
      textStyle: TextStyle(fontFamily: 'Plex', color: b.paper, fontSize: 12),
      waitDuration: const Duration(milliseconds: 400),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: b.ink,
      contentTextStyle: TextStyle(fontFamily: 'Plex', color: b.paper),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      width: 320,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: b.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shadowColor: Colors.black.withValues(alpha: 0.25),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: b.line)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: b.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: b.saffron, linearTrackColor: Colors.transparent),
    scrollbarTheme: ScrollbarThemeData(
      thickness: WidgetStateProperty.all(6),
      radius: const Radius.circular(3),
      thumbColor: WidgetStateProperty.all(b.muted.withValues(alpha: 0.35)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        side: BorderSide(color: b.line),
        selectedBackgroundColor: b.action,
        selectedForegroundColor: scheme.onPrimary,
        textStyle: const TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w600),
      ),
    ),
  );
}
