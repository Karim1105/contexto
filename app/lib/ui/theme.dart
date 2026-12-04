import 'package:material_ui/material_ui.dart';

/// Visual identity, taken from Al-Andalus, where Arabic and Spanish met: lapis and saffron
/// on warm paper, the horseshoe arch as the mark. Kept quiet on purpose: hierarchy comes
/// from type and spacing, colour is used for meaning (lapis = the translation, saffron =
/// focus and highlights), and boxes only where they group something.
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
    required this.panel,
    required this.onPanel,
    required this.onPanelMuted,
    required this.success,
    required this.action,
    required this.onAction,
  });

  final Color paper, surface, surfaceAlt, line, ink, muted, lapis, saffron, terracotta;

  /// The translation pane.
  final Color panel, onPanel, onPanelMuted;
  final Color success;

  /// Fill for the primary button and selected controls.
  final Color action, onAction;

  static const light = Brand(
    paper: Color(0xFFF4EFE6),
    surface: Color(0xFFFFFCF7),
    surfaceAlt: Color(0xFFEBE4D7),
    line: Color(0xFFDDD4C4),
    ink: Color(0xFF1C1F2A),
    muted: Color(0xFF6F695E),
    lapis: Color(0xFF213F8C),
    saffron: Color(0xFFC98A12),
    terracotta: Color(0xFFAD4E2C),
    panel: Color(0xFF1E377D),
    onPanel: Color(0xFFFBF7EE),
    onPanelMuted: Color(0xFFB3BFE0),
    success: Color(0xFF2E7552),
    action: Color(0xFF213F8C),
    onAction: Color(0xFFFFFFFF),
  );

  static const dark = Brand(
    paper: Color(0xFF111421),
    surface: Color(0xFF181C2B),
    surfaceAlt: Color(0xFF212638),
    line: Color(0xFF2A3044),
    ink: Color(0xFFECE7DC),
    muted: Color(0xFF9A9AA8),
    lapis: Color(0xFFA7B9EE),
    saffron: Color(0xFFE8AE45),
    terracotta: Color(0xFFE08A6C),
    panel: Color(0xFF1B2656),
    onPanel: Color(0xFFF5F1E7),
    onPanelMuted: Color(0xFFA2AED6),
    success: Color(0xFF62C190),
    action: Color(0xFFE8AE45),
    onAction: Color(0xFF1E1505),
  );

  static Brand of(BuildContext context) => Theme.of(context).extension<Brand>()!;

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
      panel: l(panel, other.panel),
      onPanel: l(onPanel, other.onPanel),
      onPanelMuted: l(onPanelMuted, other.onPanelMuted),
      success: l(success, other.success),
      action: l(action, other.action),
      onAction: l(onAction, other.onAction),
    );
  }
}

/// Display serif (Latin) with a classical naskh fallback for Arabic. Used sparingly:
/// the wordmark, dictionary headwords and the welcome screen.
TextStyle serif(double size, {Color? color, FontStyle? style, double height = 1.1}) => TextStyle(
      fontFamily: 'Serif',
      fontFamilyFallback: const ['Amiri', 'Plex'],
      fontSize: size,
      height: height,
      letterSpacing: size > 30 ? -0.5 : 0,
      fontWeight: FontWeight.w400,
      fontStyle: style,
      color: color,
    );

/// Small group label ("Examples", "Today").
TextStyle labelStyle(BuildContext context, {Color? color}) =>
    TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color ?? Brand.of(context).muted);

const radius = 10.0, paneRadius = 14.0;

ThemeData buildTheme(Brightness brightness) {
  final b = brightness == Brightness.light ? Brand.light : Brand.dark;
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: b.action,
    onPrimary: b.onAction,
    primaryContainer: dark ? const Color(0xFF263160) : const Color(0xFFDDE3F3),
    onPrimaryContainer: dark ? const Color(0xFFDCE3FF) : const Color(0xFF0E1F52),
    secondary: b.saffron,
    onSecondary: const Color(0xFF2A1B00),
    secondaryContainer: dark ? const Color(0xFF3B2C0B) : const Color(0xFFF5E7C8),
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
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
  final input = OutlineInputBorder(borderRadius: BorderRadius.circular(radius), borderSide: BorderSide(color: b.line));
  const buttonText = TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w600, fontSize: 14);
  return base.copyWith(
    scaffoldBackgroundColor: b.paper,
    canvasColor: b.paper,
    extensions: [b],
    splashFactory: InkRipple.splashFactory,
    textTheme: text.copyWith(
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 20),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
    dividerTheme: DividerThemeData(color: b.line, thickness: 1, space: 1),
    cardTheme: CardThemeData(
      color: b.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(paneRadius), side: BorderSide(color: b.line)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: b.surface,
      hintStyle: TextStyle(color: b.muted),
      border: input,
      enabledBorder: input,
      focusedBorder: input.copyWith(borderSide: BorderSide(color: b.lapis, width: 1.4)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: rounded,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: rounded,
        side: BorderSide(color: b.line),
        foregroundColor: b.ink,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        foregroundColor: b.lapis,
        textStyle: buttonText,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
          foregroundColor: b.muted, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide(color: b.line),
      backgroundColor: b.surface,
      selectedColor: b.action,
      labelStyle: TextStyle(fontFamily: 'Plex', color: b.ink, fontSize: 13),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? b.onAction : b.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? b.action : b.surfaceAlt),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? b.action : b.line),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? b.action : b.muted),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: b.ink, borderRadius: BorderRadius.circular(6)),
      textStyle: TextStyle(fontFamily: 'Plex', color: b.paper, fontSize: 12),
      waitDuration: const Duration(milliseconds: 500),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: b.ink,
      contentTextStyle: TextStyle(fontFamily: 'Plex', color: b.paper),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      width: 280,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: b.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: Colors.black.withValues(alpha: 0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: BorderSide(color: b.line)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: b.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(paneRadius)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: b.saffron, linearTrackColor: Colors.transparent),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: b.saffron,
      selectionColor: b.saffron.withValues(alpha: 0.3),
      selectionHandleColor: b.saffron,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: WidgetStateProperty.all(5),
      radius: const Radius.circular(3),
      thumbColor: WidgetStateProperty.all(b.muted.withValues(alpha: 0.3)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        side: BorderSide(color: b.line),
        shape: rounded,
        selectedBackgroundColor: b.action,
        selectedForegroundColor: b.onAction,
        textStyle: const TextStyle(fontFamily: 'Plex', fontWeight: FontWeight.w600),
      ),
    ),
  );
}
