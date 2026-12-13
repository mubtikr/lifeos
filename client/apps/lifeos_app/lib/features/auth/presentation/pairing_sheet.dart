import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/auth/application/auth_controller.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Mac-to-iPhone pairing sheet (Doc 07 §6.1-39): the signed-in device issues a
/// 6-digit code, shown as a QR (quiet zone tinted from tokens) plus digits and
/// a countdown to expiry.
class PairingSheet extends ConsumerStatefulWidget {
  /// Creates the sheet content.
  const PairingSheet({super.key});

  @override
  ConsumerState<PairingSheet> createState() => _PairingSheetState();
}

class _PairingSheetState extends ConsumerState<PairingSheet> {
  Future<PairStartResponse?>? _start;

  @override
  void initState() {
    super.initState();
    _start = ref.read(authControllerProvider.notifier).startPairing();
  }

  void _retry() {
    setState(() {
      _start = ref.read(authControllerProvider.notifier).startPairing();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pairingTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
          child: FutureBuilder<PairStartResponse?>(
            future: _start,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LoadingShimmer(
                      height: LifeOSTokens.spaceXl * 4 + LifeOSTokens.spaceUnit,
                    ),
                    SizedBox(height: LifeOSTokens.spaceSm),
                    LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
                  ],
                );
              }
              final response = snapshot.data;
              if (response == null) {
                return CalmErrorView(
                  title: l10n.pairingErrorTitle,
                  message: l10n.errorMessage,
                  retryLabel: l10n.retry,
                  onRetry: _retry,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.pairingSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceMd),
                  Center(
                    child: RepaintBoundary(
                      child: QrImageView(
                        data: response.code,
                        size: LifeOSTokens.spaceXl * 4 + LifeOSTokens.spaceUnit,
                        // A QR must stay scannable: near-black modules on a
                        // near-white plate in both themes (>= 12:1), from
                        // tokens only — tinted modules fail contrast on light.
                        backgroundColor: LifeOSTokens.textPrimaryDark,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: LifeOSTokens.textOnAccentDark,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: LifeOSTokens.textOnAccentDark,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceMd),
                  Center(
                    child: Text(
                      response.code,
                      maxLines: 1,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  Center(
                    child: Text(
                      l10n.pairingExpiresIn(response.expiresIn),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: LifeOsTheme.mutedText(theme.brightness),
                      ),
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceSm),
                  Center(
                    child: Text(
                      l10n.pairingHint,
                      textAlign: TextAlign.start,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: LifeOsTheme.secondaryText(theme.brightness),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
