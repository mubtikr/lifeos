import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the LifeOS theme from generated tokens only (Doc 01 §3/§8-1).
///
/// Every typographic role, colour, radius, elevation, state layer and control
/// height comes from `LifeOSTokens`; no widget needs ad-hoc styles. Dark
/// (Obsidian) and light (Warm Paper) are first-class; controls adapt to the
/// host platform (Windows shares the desktop radius with macOS) and to
/// Arabic leading (`locale` language code `ar` widens line height ~1.12×).
abstract final class LifeOsTheme {
  /// Dark (Obsidian) or light (Warm Paper) Material theme.
  ///
  /// [locale] applies the Arabic leading factor token when it is `ar`.
  static ThemeData build(Brightness brightness, {Locale? locale}) {
    final dark = brightness == Brightness.dark;
    final arabic = locale?.languageCode == 'ar';
    final canvas = dark
        ? LifeOSTokens.surfacesCanvasDark
        : LifeOSTokens.surfacesCanvasLight;
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final raised = dark
        ? LifeOSTokens.surfacesRaisedDark
        : LifeOSTokens.surfacesRaisedLight;
    final sunken = dark
        ? LifeOSTokens.surfacesSunkenDark
        : LifeOSTokens.surfacesSunkenLight;
    final overlay = dark
        ? LifeOSTokens.surfacesOverlayDark
        : LifeOSTokens.surfacesOverlayLight;
    final selected = dark
        ? LifeOSTokens.surfacesSelectedDark
        : LifeOSTokens.surfacesSelectedLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final textPrimary = dark
        ? LifeOSTokens.textPrimaryDark
        : LifeOSTokens.textPrimaryLight;
    final textSecondary = dark
        ? LifeOSTokens.textSecondaryDark
        : LifeOSTokens.textSecondaryLight;
    final textMuted = dark
        ? LifeOSTokens.textMutedDark
        : LifeOSTokens.textMutedLight;
    final disabledText = dark
        ? LifeOSTokens.textDisabledDark
        : LifeOSTokens.textDisabledLight;
    final destructive = dark
        ? LifeOSTokens.destructiveTextDark
        : LifeOSTokens.destructiveTextLight;
    final focusRing = dark
        ? LifeOSTokens.focusRingDark
        : LifeOSTokens.focusRingLight;
    final radius = cardRadiusForPlatform(defaultTargetPlatform);
    final controlRadius = BorderRadius.circular(LifeOSTokens.radiusControl);
    final controlHeight = controlHeightForPlatform(defaultTargetPlatform);

    final textTheme = _textTheme(
      brightness: brightness,
      arabic: arabic,
      primary: textPrimary,
    );

    final base = ThemeData(
      brightness: brightness,
      useMaterial3: true,
      // Doc 01 §4-1: Inter everywhere Latin, IBM Plex Sans Arabic for every
      // Arabic glyph through per-glyph fallback. Both families are tokens
      // (Doc 01 §8-1); the app bundles the binaries (TASK-009 finding 5).
      fontFamily: LifeOSTokens.typographyFontFamilyPrimary,
      fontFamilyFallback: const [LifeOSTokens.typographyFontFamilyArabic],
    );

    final scheme = ColorScheme(
      brightness: brightness,
      primary: LifeOSTokens.pillarHighlight,
      onPrimary: LifeOSTokens.textOnAccentDark,
      primaryContainer: selected,
      onPrimaryContainer: textPrimary,
      secondary: LifeOSTokens.pillarKnowledge,
      onSecondary: LifeOSTokens.textOnAccentDark,
      secondaryContainer: selected,
      onSecondaryContainer: textPrimary,
      tertiary: LifeOSTokens.pillarSpiritual,
      onTertiary: LifeOSTokens.textOnAccentDark,
      error: destructive,
      onError: dark
          ? LifeOSTokens.destructiveOnDark
          : LifeOSTokens.destructiveOnLight,
      errorContainer: dark
          ? LifeOSTokens.destructiveContainerDark
          : LifeOSTokens.destructiveContainerLight,
      onErrorContainer: destructive,
      surface: surface,
      onSurface: textPrimary,
      surfaceContainerLowest: canvas,
      surfaceContainerLow: sunken,
      surfaceContainer: surface,
      surfaceContainerHigh: raised,
      surfaceContainerHighest: overlay,
      onSurfaceVariant: textSecondary,
      outline: border,
      outlineVariant: border,
      shadow: LifeOSTokens.elevationShadow,
      scrim: LifeOSTokens.elevationShadow,
      surfaceTint: surface,
      inverseSurface: dark
          ? LifeOSTokens.surfacesCanvasLight
          : LifeOSTokens.surfacesCanvasDark,
      onInverseSurface: dark
          ? LifeOSTokens.textPrimaryLight
          : LifeOSTokens.textPrimaryDark,
      inversePrimary: LifeOSTokens.pillarHighlight,
    );

    return base.copyWith(
      scaffoldBackgroundColor: canvas,
      // Calm sanctuary motion: no sparkle shaders or flashy splash.
      splashFactory: NoSplash.splashFactory,
      colorScheme: scheme,
      textTheme: textTheme,
      primaryTextTheme: textTheme.apply(
        bodyColor: LifeOSTokens.textOnAccentDark,
        displayColor: LifeOSTokens.textOnAccentDark,
      ),
      // State layers: shared focus/hover/pressed overlays from tokens.
      focusColor: focusRing.withValues(alpha: LifeOSTokens.opacityFocus),
      hoverColor: textPrimary.withValues(alpha: LifeOSTokens.opacityHover),
      highlightColor: textPrimary.withValues(
        alpha: LifeOSTokens.opacityPressed,
      ),
      disabledColor: disabledText,
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: border),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? surfacesSelectedFor(brightness)
                : LifeOSTokens.pillarHighlight,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? textMuted
                : LifeOSTokens.textOnAccentDark,
          ),
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => LifeOSTokens.textOnAccentDark.withValues(
              alpha: states.contains(WidgetState.pressed)
                  ? LifeOSTokens.opacityPressed
                  : states.contains(WidgetState.hovered)
                  ? LifeOSTokens.opacityHover
                  : 0,
            ),
          ),
          minimumSize: WidgetStatePropertyAll(Size(0, controlHeight)),
          padding: const WidgetStatePropertyAll(
            EdgeInsetsDirectional.symmetric(
              horizontal: LifeOSTokens.spaceSm,
              vertical: LifeOSTokens.spaceXs,
            ),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: controlRadius),
          ),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? disabledText
                : textPrimary,
          ),
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => textPrimary.withValues(
              alpha: states.contains(WidgetState.pressed)
                  ? LifeOSTokens.opacityPressed
                  : states.contains(WidgetState.hovered)
                  ? LifeOSTokens.opacityHover
                  : 0,
            ),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: border)),
          minimumSize: WidgetStatePropertyAll(Size(0, controlHeight)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: controlRadius),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? disabledText
                : textPrimary,
          ),
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => textPrimary.withValues(
              alpha: states.contains(WidgetState.pressed)
                  ? LifeOSTokens.opacityPressed
                  : states.contains(WidgetState.hovered)
                  ? LifeOSTokens.opacityHover
                  : 0,
            ),
          ),
          minimumSize: WidgetStatePropertyAll(Size(0, controlHeight)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: controlRadius),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? disabledText
                : textSecondary,
          ),
          minimumSize: const WidgetStatePropertyAll(
            Size.square(LifeOSTokens.spaceTouchTarget),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: controlRadius),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: sunken,
        hintStyle: textTheme.bodyMd?.copyWith(color: textMuted),
        labelStyle: textTheme.bodyMd?.copyWith(color: textSecondary),
        helperStyle: textTheme.bodySm?.copyWith(color: textSecondary),
        errorStyle: textTheme.bodySm?.copyWith(color: destructive),
        prefixIconColor: textSecondary,
        suffixIconColor: textSecondary,
        border: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: focusRing, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: destructive),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: destructive, width: 2),
        ),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
          vertical: LifeOSTokens.spaceXs,
        ),
        constraints: const BoxConstraints(
          minHeight: LifeOSTokens.geometryControlHeightTouch,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return sunken;
            if (states.contains(WidgetState.selected)) return selected;
            return surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? disabledText
                : states.contains(WidgetState.selected)
                ? textPrimary
                : textSecondary,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: border)),
          minimumSize: const WidgetStatePropertyAll(
            Size(0, LifeOSTokens.geometryControlHeightTouch),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: controlRadius),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelMd),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          side: BorderSide(color: border),
        ),
        titleTextStyle: textTheme.titleLg,
        contentTextStyle: textTheme.bodyMd?.copyWith(color: textSecondary),
        barrierColor: LifeOSTokens.elevationShadow.withValues(
          alpha: LifeOSTokens.opacityScrim,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        modalBackgroundColor: surface,
        surfaceTintColor: surface,
        elevation: 0,
        modalElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadiusDirectional.vertical(
            top: Radius.circular(LifeOSTokens.radiusSheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? raised : textPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
        contentTextStyle: textTheme.bodyMd?.copyWith(
          color: dark
              ? LifeOSTokens.textPrimaryDark
              : LifeOSTokens.surfacesSurfaceLight,
        ),
        actionTextColor: LifeOSTokens.pillarHighlight,
        insetPadding: const EdgeInsets.all(LifeOSTokens.spaceSm),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: raised,
        selectedColor: selected,
        disabledColor: sunken,
        checkmarkColor: textPrimary,
        labelStyle: textTheme.labelMd?.copyWith(color: textPrimary),
        secondaryLabelStyle: textTheme.labelMd?.copyWith(color: textSecondary),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusPill),
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.space2xs,
        ),
        showCheckmark: false,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        elevation: 0,
        indicatorColor: selected,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusControl),
        ),
        selectedIconTheme: IconThemeData(color: textPrimary, size: 22),
        unselectedIconTheme: IconThemeData(color: textSecondary, size: 22),
        selectedLabelTextStyle: textTheme.labelMd?.copyWith(color: textPrimary),
        unselectedLabelTextStyle: textTheme.labelMd?.copyWith(
          color: textSecondary,
        ),
        minWidth: LifeOSTokens.geometryNavbarRailWidth,
        useIndicator: true,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: surface,
        indicatorColor: selected,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? textPrimary
                : textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => textTheme.labelSm?.copyWith(
            color: states.contains(WidgetState.selected)
                ? textPrimary
                : textSecondary,
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: textSecondary,
        textColor: textPrimary,
        titleTextStyle: textTheme.bodyLg,
        subtitleTextStyle: textTheme.bodyMd?.copyWith(color: textSecondary),
        selectedColor: textPrimary,
        selectedTileColor: selected,
        shape: RoundedRectangleBorder(borderRadius: controlRadius),
        minVerticalPadding: LifeOSTokens.spaceXs,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? LifeOSTokens.textOnAccentDark
              : textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? LifeOSTokens.pillarHighlight
              : sunken,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? LifeOSTokens.pillarHighlight
              : border,
        ),
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll(false),
        thickness: const WidgetStatePropertyAll(8),
        radius: const Radius.circular(LifeOSTokens.radiusPill),
        crossAxisMargin: 2,
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => textSecondary.withValues(
            alpha: states.contains(WidgetState.hovered)
                ? 0.85
                : LifeOSTokens.opacityScrim,
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: LifeOSTokens.pillarHighlight,
        linearTrackColor: selected,
        circularTrackColor: selected,
        linearMinHeight: LifeOSTokens.space2xs,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: dark ? overlay : textPrimary,
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusControlSmall),
          border: Border.all(color: border),
        ),
        textStyle: textTheme.bodySm?.copyWith(
          color: dark
              ? LifeOSTokens.textPrimaryDark
              : LifeOSTokens.surfacesSurfaceLight,
        ),
        waitDuration: LifeOSTokens.motionStandard,
      ),
      // Android/iOS keep platform page transitions, desktop fades calmly.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
    );
  }

  /// Card radius: 16 on mobile, 12 on macOS **and Windows** desktops
  /// (Doc 01 §4-7; fixes the old macOS-only branch that gave Windows 16).
  static double get cardRadius => cardRadiusForPlatform(defaultTargetPlatform);

  /// Platform-adaptive card radius.
  static double cardRadiusForPlatform(TargetPlatform platform) {
    switch (platform) {
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
        return LifeOSTokens.radiusCardDesktop;
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
      case TargetPlatform.linux:
        return LifeOSTokens.radiusCardMobile;
    }
  }

  /// Platform-adaptive control height: 48 touch on mobile, 40 dense desktop.
  static double controlHeightForPlatform(TargetPlatform platform) {
    switch (platform) {
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return LifeOSTokens.geometryControlHeightDesktop;
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        return LifeOSTokens.geometryControlHeightTouch;
    }
  }

  /// Selected container for the active brightness.
  static Color surfacesSelectedFor(Brightness brightness) =>
      brightness == Brightness.dark
      ? LifeOSTokens.surfacesSelectedDark
      : LifeOSTokens.surfacesSelectedLight;

  /// Primary text color for the active brightness.
  static Color primaryText(Brightness brightness) =>
      brightness == Brightness.dark
      ? LifeOSTokens.textPrimaryDark
      : LifeOSTokens.textPrimaryLight;

  /// Secondary text color for the active brightness.
  static Color secondaryText(Brightness brightness) =>
      brightness == Brightness.dark
      ? LifeOSTokens.textSecondaryDark
      : LifeOSTokens.textSecondaryLight;

  /// Muted text color for the active brightness (AA-verified ≥4.5:1).
  static Color mutedText(Brightness brightness) => brightness == Brightness.dark
      ? LifeOSTokens.textMutedDark
      : LifeOSTokens.textMutedLight;

  /// AA-verified destructive text/icon color for the active brightness.
  static Color destructiveText(Brightness brightness) =>
      brightness == Brightness.dark
      ? LifeOSTokens.textDestructiveDark
      : LifeOSTokens.textDestructiveLight;

  /// AA-verified info text/icon color for the active brightness.
  static Color infoText(Brightness brightness) => brightness == Brightness.dark
      ? LifeOSTokens.textInfoDark
      : LifeOSTokens.textInfoLight;

  /// Focus-visible ring color for the active brightness (≥3:1 non-text).
  static Color focusRing(Brightness brightness) => brightness == Brightness.dark
      ? LifeOSTokens.focusRingDark
      : LifeOSTokens.focusRingLight;

  /// Semantic status text colour, AA on both themes.
  static Color statusText(Brightness brightness, String status) {
    final dark = brightness == Brightness.dark;
    return switch (status) {
      'urgent' =>
        dark
            ? LifeOSTokens.statusTextUrgentDark
            : LifeOSTokens.statusTextUrgentLight,
      'warning' =>
        dark
            ? LifeOSTokens.statusTextWarningDark
            : LifeOSTokens.statusTextWarningLight,
      _ =>
        dark
            ? LifeOSTokens.statusTextPositiveDark
            : LifeOSTokens.statusTextPositiveLight,
    };
  }

  /// Pillar ink colour, AA on both themes (brand pillar in dark, deep ink in
  /// light where the bright brand hue fails AA on Warm Paper).
  static Color pillarInk(Brightness brightness, String pillar) {
    final dark = brightness == Brightness.dark;
    return switch (pillar) {
      'highlight' =>
        dark
            ? LifeOSTokens.pillarInkHighlightDark
            : LifeOSTokens.pillarInkHighlightLight,
      'spiritual' =>
        dark
            ? LifeOSTokens.pillarInkSpiritualDark
            : LifeOSTokens.pillarInkSpiritualLight,
      'health' =>
        dark
            ? LifeOSTokens.pillarInkHealthDark
            : LifeOSTokens.pillarInkHealthLight,
      'finance' =>
        dark
            ? LifeOSTokens.pillarInkFinanceDark
            : LifeOSTokens.pillarInkFinanceLight,
      'family' =>
        dark
            ? LifeOSTokens.pillarInkFamilyDark
            : LifeOSTokens.pillarInkFamilyLight,
      _ =>
        dark
            ? LifeOSTokens.pillarInkKnowledgeDark
            : LifeOSTokens.pillarInkKnowledgeLight,
    };
  }

  static TextTheme _textTheme({
    required Brightness brightness,
    required bool arabic,
    required Color primary,
  }) {
    TextStyle style({
      required double size,
      required double lineHeight,
      required int weight,
      required double tracking,
      Color? color,
      FontWeight? fontWeight,
    }) => TextStyle(
      fontFamily: LifeOSTokens.typographyFontFamilyPrimary,
      fontFamilyFallback: const [LifeOSTokens.typographyFontFamilyArabic],
      fontSize: size,
      height:
          (lineHeight / size) *
          (arabic ? LifeOSTokens.typographyArabicLineHeightFactor : 1),
      fontWeight: fontWeight ?? FontWeight.values[(weight ~/ 100) - 1],
      letterSpacing: tracking,
      color: color ?? primary,
    );

    final displayLg = style(
      size: LifeOSTokens.typeDisplayLgSize,
      lineHeight: LifeOSTokens.typeDisplayLgLineHeight,
      weight: LifeOSTokens.typeDisplayLgWeight,
      tracking: LifeOSTokens.typeDisplayLgTracking,
    );
    final displayMd = style(
      size: LifeOSTokens.typeDisplayMdSize,
      lineHeight: LifeOSTokens.typeDisplayMdLineHeight,
      weight: LifeOSTokens.typeDisplayMdWeight,
      tracking: LifeOSTokens.typeDisplayMdTracking,
    );
    final displaySm = style(
      size: LifeOSTokens.typeDisplaySmSize,
      lineHeight: LifeOSTokens.typeDisplaySmLineHeight,
      weight: LifeOSTokens.typeDisplaySmWeight,
      tracking: LifeOSTokens.typeDisplaySmTracking,
    );
    final headline = style(
      size: LifeOSTokens.typeHeadlineSize,
      lineHeight: LifeOSTokens.typeHeadlineLineHeight,
      weight: LifeOSTokens.typeHeadlineWeight,
      tracking: LifeOSTokens.typeHeadlineTracking,
    );
    final titleLg = style(
      size: LifeOSTokens.typeTitleLgSize,
      lineHeight: LifeOSTokens.typeTitleLgLineHeight,
      weight: LifeOSTokens.typeTitleLgWeight,
      tracking: LifeOSTokens.typeTitleLgTracking,
    );
    final titleMd = style(
      size: LifeOSTokens.typeTitleMdSize,
      lineHeight: LifeOSTokens.typeTitleMdLineHeight,
      weight: LifeOSTokens.typeTitleMdWeight,
      tracking: LifeOSTokens.typeTitleMdTracking,
    );
    final titleSm = style(
      size: LifeOSTokens.typeTitleSmSize,
      lineHeight: LifeOSTokens.typeTitleSmLineHeight,
      weight: LifeOSTokens.typeTitleSmWeight,
      tracking: LifeOSTokens.typeTitleSmTracking,
    );
    final bodyLg = style(
      size: LifeOSTokens.typeBodyLgSize,
      lineHeight: LifeOSTokens.typeBodyLgLineHeight,
      weight: LifeOSTokens.typeBodyLgWeight,
      tracking: LifeOSTokens.typeBodyLgTracking,
    );
    final bodyMd = style(
      size: LifeOSTokens.typeBodyMdSize,
      lineHeight: LifeOSTokens.typeBodyMdLineHeight,
      weight: LifeOSTokens.typeBodyMdWeight,
      tracking: LifeOSTokens.typeBodyMdTracking,
    );
    final bodySm = style(
      size: LifeOSTokens.typeBodySmSize,
      lineHeight: LifeOSTokens.typeBodySmLineHeight,
      weight: LifeOSTokens.typeBodySmWeight,
      tracking: LifeOSTokens.typeBodySmTracking,
    );
    final labelLg = style(
      size: LifeOSTokens.typeLabelLgSize,
      lineHeight: LifeOSTokens.typeLabelLgLineHeight,
      weight: LifeOSTokens.typeLabelLgWeight,
      tracking: LifeOSTokens.typeLabelLgTracking,
    );
    final labelMd = style(
      size: LifeOSTokens.typeLabelMdSize,
      lineHeight: LifeOSTokens.typeLabelMdLineHeight,
      weight: LifeOSTokens.typeLabelMdWeight,
      tracking: LifeOSTokens.typeLabelMdTracking,
    );
    final labelSm = style(
      size: LifeOSTokens.typeLabelSmSize,
      lineHeight: LifeOSTokens.typeLabelSmLineHeight,
      weight: LifeOSTokens.typeLabelSmWeight,
      tracking: LifeOSTokens.typeLabelSmTracking,
    );

    return TextTheme(
      displayLarge: displayLg,
      displayMedium: displayMd,
      displaySmall: displaySm,
      headlineLarge: headline,
      headlineMedium: headline,
      headlineSmall: headline,
      titleLarge: titleLg,
      titleMedium: titleMd,
      titleSmall: titleSm,
      bodyLarge: bodyLg,
      bodyMedium: bodyMd,
      bodySmall: bodySm,
      labelLarge: labelLg,
      labelMedium: labelMd,
      labelSmall: labelSm,
    );
  }
}

/// Semantic typography role accessors over the Material [TextTheme].
///
/// The shared components read roles by their design names (`displayLg`,
/// `titleMd`, `bodySm`, `labelMd`, `data`) so call sites stay token-driven.
extension LifeOsTextRoles on TextTheme {
  /// Display large role (32/40/700).
  TextStyle? get displayLg => displayLarge;

  /// Display medium role (28/36/700).
  TextStyle? get displayMd => displayMedium;

  /// Display small role (24/32/700).
  TextStyle? get displaySm => displaySmall;

  /// Headline role (24/32/700).
  TextStyle? get headline => headlineLarge;

  /// Title large role (18/24/600).
  TextStyle? get titleLg => titleLarge;

  /// Title medium role (16/22/600).
  TextStyle? get titleMd => titleMedium;

  /// Title small role (14/20/600).
  TextStyle? get titleSm => titleSmall;

  /// Body large role (16/24/400).
  TextStyle? get bodyLg => bodyLarge;

  /// Body medium role (14/20/400).
  TextStyle? get bodyMd => bodyMedium;

  /// Body small role (12/16/400).
  TextStyle? get bodySm => bodySmall;

  /// Label large role (14/20/500).
  TextStyle? get labelLg => labelLarge;

  /// Label medium role (13/18/500).
  TextStyle? get labelMd => labelMedium;

  /// Label small role (11/16/500).
  TextStyle? get labelSm => labelSmall;

  /// Numeric data role (20/28/600, tabular figures).
  TextStyle? get data => _tabular(
    titleLarge,
    size: LifeOSTokens.typeDataSize,
    lineHeight: LifeOSTokens.typeDataLineHeight,
    weight: LifeOSTokens.typeDataWeight,
    tracking: LifeOSTokens.typeDataTracking,
  );

  /// Small numeric data role (16/22/600, tabular figures).
  TextStyle? get dataSm => _tabular(
    titleMedium,
    size: LifeOSTokens.typeDataSmSize,
    lineHeight: LifeOSTokens.typeDataSmLineHeight,
    weight: LifeOSTokens.typeDataSmWeight,
    tracking: LifeOSTokens.typeDataSmTracking,
  );

  static TextStyle? _tabular(
    TextStyle? base, {
    required double size,
    required double lineHeight,
    required int weight,
    required double tracking,
  }) => base?.copyWith(
    fontSize: size,
    height: lineHeight / size,
    fontWeight: FontWeight.values[(weight ~/ 100) - 1],
    letterSpacing: tracking,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// Reduced-motion aware timing helpers (Doc 01 §8-8).
abstract final class LifeOsMotion {
  /// Whether the platform/OS asks for reduced motion.
  static bool reducedOf(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [preferred] unless reduced motion is on, in which case zero.
  static Duration durationOf(BuildContext context, Duration preferred) =>
      reducedOf(context) ? Duration.zero : preferred;

  /// Fast state change (120 ms) unless reduced motion is on.
  static Duration fastOf(BuildContext context) =>
      durationOf(context, LifeOSTokens.motionFast);

  /// Standard state change (220 ms) unless reduced motion is on.
  static Duration standardOf(BuildContext context) =>
      durationOf(context, LifeOSTokens.motionStandard);

  /// Slow / entrance change (320 ms) unless reduced motion is on.
  static Duration slowOf(BuildContext context) =>
      durationOf(context, LifeOSTokens.motionSlow);
}
