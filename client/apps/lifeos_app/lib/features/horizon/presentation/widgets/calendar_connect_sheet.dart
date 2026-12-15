/// Calm permission pre-prompt sheet for connecting a calendar (TASK-205B).
///
/// Doc 07 §6.1: progressive permission pre-prompts — never a cold OS popup.
/// Google Calendar (backend OAuth connector) is available everywhere; the
/// Apple EventKit CTA is gated by [platformCapabilitiesProvider] so it only
/// renders on iOS where the Pigeon host is registered.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Theme-aware sheet surface: Warm Paper Light in light mode, Obsidian Dark
/// in dark mode (Doc 01 §3-A, §8-15 contrast in both themes).
Color calendarConnectSheetBackground(Brightness brightness) =>
    brightness == Brightness.dark
    ? LifeOSTokens.surfacesSurfaceDark
    : LifeOSTokens.surfacesSurfaceLight;

/// Opens the connect-calendar sheet from the Empty state CTA.
Future<void> showCalendarConnectSheet(BuildContext context) {
  final brightness = Theme.of(context).brightness;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: calendarConnectSheetBackground(brightness),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
    ),
    builder: (_) => const CalendarConnectSheet(),
  );
}

/// Permission pre-prompt with Google + Apple Calendar actions.
class CalendarConnectSheet extends ConsumerStatefulWidget {
  /// Creates the sheet.
  const CalendarConnectSheet({super.key});

  @override
  ConsumerState<CalendarConnectSheet> createState() =>
      _CalendarConnectSheetState();
}

class _CalendarConnectSheetState extends ConsumerState<CalendarConnectSheet> {
  String? _googleUrl;
  String? _googleMessage;
  String? _appleMessage;

  Future<void> _connectGoogle() async {
    final l10n = AppLocalizations.of(context);
    final url = await ref
        .read(horizonControllerProvider.notifier)
        .googleAuthorizeUrl();
    if (!mounted) return;
    setState(() {
      _googleUrl = url;
      _googleMessage = url == null ? l10n.horizonGoogleConnectFailed : null;
    });
  }

  Future<void> _allowApple() async {
    final l10n = AppLocalizations.of(context);
    final granted = await ref
        .read(horizonControllerProvider.notifier)
        .allowAppleCalendar();
    if (!mounted) return;
    setState(() {
      _appleMessage = granted
          ? l10n.horizonAppleAllowed
          : l10n.horizonAppleDenied;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final caps = ref.watch(platformCapabilitiesProvider);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: LifeOsTheme.secondaryText(theme.brightness),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.horizonConnectTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Text(l10n.horizonGoogleNotConnected, style: muted),
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTextButton(
              label: l10n.horizonGoogleConnect,
              onPressed: _connectGoogle,
            ),
            if (_googleMessage != null)
              Text(_googleMessage!, style: muted)
            else if (_googleUrl != null) ...[
              Text(l10n.horizonGoogleNotConnected, style: muted),
              const SizedBox(height: LifeOSTokens.spaceXs),
              SelectableText(_googleUrl!),
            ],
            if (caps.canUseAppleCalendar) ...[
              const SizedBox(height: LifeOSTokens.spaceSm),
              Text(l10n.horizonAppleAllow, style: muted),
              const SizedBox(height: LifeOSTokens.spaceXs),
              LifeOsTextButton(
                label: l10n.horizonAppleAllow,
                onPressed: _allowApple,
              ),
              if (_appleMessage != null) Text(_appleMessage!, style: muted),
            ] else ...[
              const SizedBox(height: LifeOSTokens.spaceSm),
              Text(l10n.horizonAppleUnavailable, style: muted),
            ],
            const SizedBox(height: LifeOSTokens.spaceSm),
            LifeOsTextButton(
              label: l10n.horizonClose,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    );
  }
}
