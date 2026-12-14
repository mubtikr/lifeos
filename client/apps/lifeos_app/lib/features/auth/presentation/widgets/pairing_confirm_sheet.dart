import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Anti-phishing confirmation sheet shown on the phone before it signs a Mac
/// in (TASK-010 AC2 / Edit 1): names the Mac, names the account, states the
/// consequence, one primary CTA.
class PairingConfirmSheet extends StatelessWidget {
  /// Creates the confirm sheet content.
  const PairingConfirmSheet({
    required this.deviceName,
    required this.onConfirm,
    required this.onCancel,
    this.accountEmail,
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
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
                  color: LifeOSTokens.surfacesBorderSubtleDark,
                  borderRadius: BorderRadius.circular(LifeOSTokens.spaceXs),
                ),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
            Text(
              l10n.confirmPairingTitle,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              l10n.confirmPairingBody(deviceName),
              style: theme.textTheme.bodyLarge,
            ),
            if (accountEmail != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                l10n.confirmPairingAccount(accountEmail!),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ],
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              l10n.confirmPairingWarning,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.mutedText(theme.brightness),
              ),
            ),
            const SizedBox(height: LifeOSTokens.spaceMd),
            LifeOsButton(
              label: l10n.confirmPairingConfirm,
              onPressed: onConfirm,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTextButton(
              label: l10n.confirmPairingCancel,
              onPressed: onCancel,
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
