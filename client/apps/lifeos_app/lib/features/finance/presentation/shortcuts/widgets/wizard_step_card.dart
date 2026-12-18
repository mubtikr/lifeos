/// Shortcuts wizard step card (Doc 07 §6.2-41, plan D15).
library;

import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Details a source's Personal Automation steps plus the 1-tap template
/// download (the 5 SMS sources only; Apple Pay is instructions-only because
/// TASK-204A exports no Apple Pay template).
class WizardStepCard extends StatelessWidget {
  /// Creates the step card.
  const WizardStepCard({
    required this.sourceType,
    required this.strings,
    required this.downloadedTemplateName,
    required this.downloadFailed,
    required this.onDownload,
    super.key,
  });

  /// Source type id (`banque_misr`, `cib`, `nbe`, `instapay`, `vodafone_cash`,
  /// or `apple_pay`).
  final String sourceType;

  /// Localized copy.
  final FinanceStrings strings;

  /// File name returned by the last export, when any.
  final String? downloadedTemplateName;

  /// True when the last export failed.
  final bool downloadFailed;

  /// Export callback.
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final steps = strings.wizardSteps(sourceType);
    final hasTemplate = sourceType != 'apple_pay';
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.sourceName(sourceType),
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.sourceSummary(sourceType),
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.wizardStepsTitle,
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: LifeOSTokens.spaceSm,
                    child: LifeOsTabularText(
                      '${i + 1}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: LifeOSTokens.pillarFinance,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          if (hasTemplate) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTextButton(
              label: strings.downloadTemplate,
              onPressed: onDownload,
            ),
            if (downloadedTemplateName != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.downloadDone(downloadedTemplateName!),
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ],
            if (downloadFailed) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.downloadFailed,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOSTokens.statusUrgent,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
