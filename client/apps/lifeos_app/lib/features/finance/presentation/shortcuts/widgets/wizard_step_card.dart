/// Shortcuts wizard automation step card (T-P5-07, T-W2-04).
///
/// Shows the source's fetched sender IDs and trigger keywords, the numbered
/// Personal Automation steps, and the real native share-sheet action (Apple
/// Pay stays instructions-only and explains why it has no template).
library;

import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Details a source's Personal Automation steps plus sender IDs, keywords and
/// the native template share action.
class WizardStepCard extends StatelessWidget {
  /// Creates the automation step card.
  const WizardStepCard({
    required this.sourceType,
    required this.strings,
    required this.template,
    required this.sharePhase,
    required this.sharedTemplateName,
    required this.onShare,
    super.key,
  });

  /// Source type id (`apple_pay`, `banque_misr`, `cib`, `nbe`, `qnb`,
  /// `instapay`, `vodafone_cash`).
  final String sourceType;

  /// Localized copy.
  final FinanceStrings strings;

  /// Template metadata for this source (null for Apple Pay / unknown sources).
  final ShortcutTemplate? template;

  /// Native share-sheet lifecycle phase.
  final TemplateSharePhase sharePhase;

  /// File name reported by the host after presenting the share sheet.
  final String? sharedTemplateName;

  /// Share callback.
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final steps = strings.wizardSteps(sourceType);
    final hasTemplate = sourceType != 'apple_pay';
    final metadata = template ?? builtInShortcutTemplate(sourceType);
    final senderIds = metadata?.senderIds ?? const <String>[];
    final keywords = _keywordsFor(metadata);
    final errorColor = dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (metadata != null && senderIds.isNotEmpty) ...[
            _MetaSection(
              title: strings.wizardSenderIdsTitle,
              hint: strings.wizardSenderHint,
              values: senderIds,
              strings: strings,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          if (metadata != null && keywords.isNotEmpty) ...[
            _MetaSection(
              title: strings.wizardKeywordsTitle,
              values: keywords,
              strings: strings,
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          if (!hasTemplate) ...[
            Text(
              strings.wizardApplePayExplanation,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          Text(strings.wizardStepsTitle, style: theme.textTheme.labelLarge),
          const SizedBox(height: LifeOSTokens.spaceXs),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StepBadge(number: i + 1),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(steps[i], style: theme.textTheme.bodyMedium),
                    ),
                  ),
                ],
              ),
            ),
          if (hasTemplate) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            _TemplateShareSection(
              strings: strings,
              phase: sharePhase,
              sharedTemplateName: sharedTemplateName,
              onShare: onShare,
              errorColor: errorColor,
            ),
          ],
        ],
      ),
    );
  }

  List<String> _keywordsFor(ShortcutTemplate? metadata) {
    if (metadata == null) return const [];
    if (strings.isArabic) {
      return metadata.triggerKeywordsAr.isNotEmpty
          ? metadata.triggerKeywordsAr
          : metadata.triggerKeywordsEn;
    }
    return metadata.triggerKeywordsEn.isNotEmpty
        ? metadata.triggerKeywordsEn
        : metadata.triggerKeywordsAr;
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: LifeOSTokens.pillarFinance.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        shape: BoxShape.circle,
      ),
      child: LifeOsTabularText(
        '$number',
        style: theme.textTheme.labelLarge?.copyWith(
          color: LifeOSTokens.pillarFinance,
        ),
      ),
    );
  }
}

class _MetaSection extends StatelessWidget {
  const _MetaSection({
    required this.title,
    required this.values,
    required this.strings,
    this.hint,
  });

  final String title;
  final String? hint;
  final List<String> values;
  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.labelLarge),
        if (hint != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          Text(
            hint!,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (final value in values)
              FinancePill(
                label: value,
                color: LifeOSTokens.pillarFinance,
                selected: true,
              ),
          ],
        ),
      ],
    );
  }
}

class _TemplateShareSection extends StatelessWidget {
  const _TemplateShareSection({
    required this.strings,
    required this.phase,
    required this.sharedTemplateName,
    required this.onShare,
    required this.errorColor,
  });

  final FinanceStrings strings;
  final TemplateSharePhase phase;
  final String? sharedTemplateName;
  final VoidCallback onShare;
  final Color errorColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final elevated = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final sharing = phase == TemplateSharePhase.sharing;
    final buttonLabel = switch (phase) {
      TemplateSharePhase.sharing => strings.sharingTemplate,
      TemplateSharePhase.failed => strings.templateShareRetry,
      _ => strings.shareTemplate,
    };
    return Container(
      padding: const EdgeInsets.all(LifeOSTokens.spaceSm),
      decoration: BoxDecoration(
        color: elevated,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            strings.wizardTemplateTitle,
            style: theme.textTheme.titleSmall ?? theme.textTheme.labelLarge,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.wizardTemplateBody,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          LifeOsButton(
            label: buttonLabel,
            onPressed: sharing ? null : onShare,
          ),
          if (phase == TemplateSharePhase.shared &&
              sharedTemplateName != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 18,
                  color: LifeOSTokens.pillarFinance,
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Text(
                    strings.templateShared(sharedTemplateName!),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (phase == TemplateSharePhase.failed) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: errorColor,
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Text(
                    strings.templateShareFailed,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: errorColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
