/// Guided iOS Shortcuts Setup Wizard screen (Doc 07 §6.2, Doc 01 §9.2).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/finance_routes.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/widgets/sms_sandbox_box.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/widgets/wizard_step_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Step-by-step Shortcuts wizard with 1-tap template downloads and the live
/// Test SMS Parser sandbox box.
class ShortcutsWizardScreen extends ConsumerWidget {
  /// Creates the wizard screen.
  const ShortcutsWizardScreen({super.key});

  /// Route path (registered by follow-up F7).
  static const String routePath = FinanceRoutes.shortcutsWizardPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final state = ref.watch(shortcutsWizardControllerProvider);
    final controller = ref.read(shortcutsWizardControllerProvider.notifier);
    final selected = state.selectedSource;

    return Scaffold(
      backgroundColor: dark
          ? LifeOSTokens.surfacesCanvasDark
          : LifeOSTokens.surfacesCanvasLight,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceXl,
          ),
          children: [
            if (selected == null) ...[
              Text(strings.wizardTitle, style: theme.textTheme.headlineSmall),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.wizardIntro,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              for (final type in wizardSourceTypes)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    bottom: LifeOSTokens.spaceXs,
                  ),
                  child: _SourceCard(
                    type: type,
                    strings: strings,
                    onTap: () => controller.selectSource(type),
                  ),
                ),
              const SizedBox(height: LifeOSTokens.spaceXs),
            ] else ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: LifeOsTextButton(
                  label: strings.wizardAllSources,
                  onPressed: () => controller.selectSource(null),
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              WizardStepCard(
                sourceType: selected,
                strings: strings,
                downloadedTemplateName: state.downloadedTemplateName,
                downloadFailed: state.downloadFailed,
                onDownload: () => controller.downloadTemplate(selected),
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
            ],
            const SmsSandboxBox(),
          ],
        ),
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.type,
    required this.strings,
    required this.onTap,
  });

  final String type;
  final FinanceStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return LifeOsSurface(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                LifeOSTokens.spaceMd,
                LifeOSTokens.spaceXs,
                LifeOSTokens.spaceMd,
                LifeOSTokens.spaceXs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.sourceName(type),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: LifeOSTokens.spaceXs),
                        Text(
                          strings.sourceSummary(type),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: LifeOsTheme.secondaryText(
                              theme.brightness,
                            ),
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
    );
  }
}
