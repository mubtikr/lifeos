import 'package:lifeos_app/features/auth/l10n/auth_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Anti-phishing confirmation sheet shown on the phone before it signs a Mac
/// in (TASK-010 AC2 / Edit 1; T-W1-03): names the Mac, names the account,
/// states the consequence, one primary CTA, plus busy and inline error states
/// for callers that confirm without dismissing the sheet.
class PairingConfirmSheet extends StatelessWidget {
  /// Creates the confirm sheet content.
  const PairingConfirmSheet({
    required this.deviceName,
    required this.onConfirm,
    required this.onCancel,
    this.accountEmail,
    this.isBusy = false,
    this.errorText,
    super.key,
  });

  /// The Mac's display name parsed from the scanned QR.
  final String deviceName;

  /// The signed-in account email, when known on this device.
  final String? accountEmail;

  /// Proceeds with `POST /api/v1/devices/pair/confirm`.
  final VoidCallback onConfirm;

  /// Dismisses without granting anything.
  final VoidCallback onCancel;

  /// Whether a confirm request is in flight; disables both actions and swaps
  /// the primary label to a busy state.
  final bool isBusy;

  /// Inline error copy shown above the actions when confirm fails.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final strings = AuthStrings.of(context);
    final theme = Theme.of(context);
    final handleColor = theme.brightness == Brightness.dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: LifeOSTokens.spaceXl,
                height: LifeOSTokens.spaceXs / 2,
                decoration: BoxDecoration(
                  color: handleColor,
                  borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs),
                ),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Semantics(
              header: true,
              child: Text(
                strings.confirmPairingTitle,
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.confirmPairingBody(deviceName),
              style: theme.textTheme.bodyLarge,
            ),
            if (accountEmail != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.confirmPairingAccount(accountEmail!),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.confirmPairingWarning,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.mutedText(theme.brightness),
              ),
            ),
            if (errorText != null && errorText!.isNotEmpty) ...[
              const SizedBox(height: LifeOSTokens.spaceSm),
              Semantics(
                liveRegion: true,
                child: Text(
                  errorText!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: LifeOSTokens.statusUrgent,
                  ),
                ),
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceMd),
            LifeOsButton(
              label: isBusy
                  ? strings.confirmPairingBusy
                  : strings.confirmPairingConfirm,
              onPressed: isBusy ? null : onConfirm,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTextButton(
              label: strings.confirmPairingCancel,
              onPressed: isBusy ? null : onCancel,
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows [PairingConfirmSheet] in the app's token-styled bottom sheet chrome
/// (there is no bottom-sheet primitive in `lifeos_ui`; sheets use
/// `showModalBottomSheet` with the sheet-radius surface, E19).
Future<bool> showPairingConfirmSheet(
  BuildContext context, {
  required String deviceName,
  String? accountEmail,
}) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadiusDirectional.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
    ),
    isScrollControlled: true,
    builder: (sheetContext) => PairingConfirmSheet(
      deviceName: deviceName,
      accountEmail: accountEmail,
      onConfirm: () => Navigator.of(sheetContext).pop(true),
      onCancel: () => Navigator.of(sheetContext).pop(false),
    ),
  );
  return confirmed ?? false;
}
