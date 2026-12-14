/// Brightness-aware token lookups shared by the new TASK-103B surfaces.
///
/// `LifeOSTokens` exposes paired dark/light statics, so each surface picks its
/// side from the ambient theme exactly as `LifeOsTheme` does — no hex, no
/// magic numbers (Doc 01 §8-1).
library;

import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The card/sheet surface color for the current brightness.
Color surfaceColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? LifeOSTokens.surfacesSurfaceDark
    : LifeOSTokens.surfacesSurfaceLight;

/// The raised (FAB, pill) surface color for the current brightness.
Color elevatedColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? LifeOSTokens.surfacesElevatedDark
    : LifeOSTokens.surfacesElevatedLight;

/// The subtle border/divider color for the current brightness.
Color borderColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? LifeOSTokens.surfacesBorderSubtleDark
    : LifeOSTokens.surfacesBorderSubtleLight;

/// The primary text color for the current brightness.
Color primaryTextColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? LifeOSTokens.textPrimaryDark
    : LifeOSTokens.textPrimaryLight;
