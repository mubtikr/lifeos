/// Reusable entry into the Shortcuts setup wizard (T-P5-07, T-W2-04).
///
/// The Finance deep view embeds this card directly; Settings/Automation can
/// embed the same widget without duplicating routing or platform gating.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/finance_routes.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/shortcuts_wizard_screen.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Shortcuts wizard route, falling back to a plain Navigator push
/// when no GoRouter is mounted (widget tests / isolated previews).
Future<void> openShortcutsWizard(BuildContext context) async {
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    await router.push<void>(FinanceRoutes.shortcutsWizardPath);
    return;
  }
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(builder: (_) => const ShortcutsWizardScreen()),
  );
}

/// Settings-style entry card: honest platform subtitle and one tap to the
/// wizard (≤2 taps from Finance or Settings).
class ShortcutsWizardEntryCard extends ConsumerWidget {
  /// Creates the entry card.
  const ShortcutsWizardEntryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final iosSupported = ref.watch(iosShortcutsSupportedProvider);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final subtitle = iosSupported
        ? strings.wizardEntrySubtitleIos
        : strings.wizardEntrySubtitleUnavailable;
    return LifeOsSurface(
      padding: EdgeInsets.zero,
      child: Semantics(
        button: true,
        label: '${strings.wizardEntryTitle}. $subtitle',
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
            onTap: () => openShortcutsWizard(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: LifeOSTokens.spaceTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  LifeOSTokens.spaceSm,
                  LifeOSTokens.spaceXs,
                  LifeOSTokens.spaceSm,
                  LifeOSTokens.spaceXs,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: LifeOSTokens.pillarFinance.withValues(
                          alpha: LifeOSTokens.pillarTintAlpha,
                        ),
                        borderRadius: BorderRadius.circular(
                          LifeOSTokens.radiusSheet,
                        ),
                      ),
                      child: const Icon(
                        Icons.auto_mode_rounded,
                        size: 20,
                        color: LifeOSTokens.pillarFinance,
                      ),
                    ),
                    const SizedBox(width: LifeOSTokens.spaceSm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.wizardEntryTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: LifeOSTokens.spaceXs / 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: LifeOSTokens.spaceXs),
                    Icon(
                      isRtl ? Icons.chevron_left : Icons.chevron_right,
                      color: LifeOSTokens.pillarFinance,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
