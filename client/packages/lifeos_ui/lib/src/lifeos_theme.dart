import 'package:flutter/foundation.dart';
import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Builds the LifeOS theme from generated tokens only (Doc 01 §3/§8-1).
abstract final class LifeOsTheme {
  /// Dark (Obsidian) or light (Warm Paper) Material theme.
  static ThemeData build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final canvas = dark
        ? LifeOSTokens.surfacesCanvasDark
        : LifeOSTokens.surfacesCanvasLight;
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final textPrimary = dark
        ? LifeOSTokens.textPrimaryDark
        : LifeOSTokens.textPrimaryLight;
    final base = ThemeData(
      brightness: brightness,
      useMaterial3: true,
      // Doc 01 §4-1: Inter everywhere Latin, IBM Plex Sans Arabic for every
      // Arabic glyph through per-glyph fallback. Both families are tokens
      // (Doc 01 §8-1); the app bundles the binaries (TASK-009 finding 5).
      fontFamily: LifeOSTokens.typographyFontFamilyPrimary,
      fontFamilyFallback: const [
        LifeOSTokens.typographyFontFamilyArabic,
      ],
    );
    return base.copyWith(
      scaffoldBackgroundColor: canvas,
      // Calm sanctuary motion: no sparkle shaders or flashy splash.
      splashFactory: NoSplash.splashFactory,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: LifeOSTokens.pillarHighlight,
        onPrimary: LifeOSTokens.textOnAccentDark,
        secondary: LifeOSTokens.pillarKnowledge,
        onSecondary: LifeOSTokens.textOnAccentDark,
        error: LifeOSTokens.statusUrgent,
        onError: LifeOSTokens.textPrimaryDark,
        surface: surface,
        onSurface: textPrimary,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: textPrimary,
        displayColor: textPrimary,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
    );
  }

  /// 16px radius on iPhone, 12px on macOS (Doc 01 §4-7).
  static double get cardRadius => defaultTargetPlatform == TargetPlatform.macOS
      ? LifeOSTokens.radiusCardMacos
      : LifeOSTokens.radiusCardIos;

  /// Secondary text color for the active brightness.
  static Color secondaryText(Brightness brightness) =>
      brightness == Brightness.dark
      ? LifeOSTokens.textSecondaryDark
      : LifeOSTokens.textSecondaryLight;

  /// Muted text color for the active brightness.
  static Color mutedText(Brightness brightness) => brightness == Brightness.dark
      ? LifeOSTokens.textMutedDark
      : LifeOSTokens.textMutedLight;
}
