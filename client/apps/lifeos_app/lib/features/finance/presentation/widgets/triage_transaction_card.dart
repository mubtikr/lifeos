/// Parsed transaction card for the Finance Triage Bottom Sheet (Doc 01 §5-18).
library;

import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/impulse_warning_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Displays parsed amount, source wallet, merchant/counterparty, the Laya
/// predicted intent bucket pill, the conditional impulse warning pill, the
/// bucket selector and the optional one-line note.
class TriageTransactionCard extends StatelessWidget {
  /// Creates the parsed transaction card.
  const TriageTransactionCard({
    required this.entry,
    required this.strings,
    required this.selectedBucket,
    required this.onBucketSelected,
    required this.noteController,
    super.key,
  });

  /// Pending triage entry.
  final TriageEntry entry;

  /// Localized copy.
  final FinanceStrings strings;

  /// Currently selected bucket.
  final IntentBucket selectedBucket;

  /// Bucket selector callback.
  final ValueChanged<IntentBucket> onBucketSelected;

  /// Controller for the optional one-line note.
  final TextEditingController noteController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final tx = entry.transaction;
    final predicted = tx.effectiveBucket;
    final party = tx.displayParty ?? strings.unknownParty;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.amountLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTabularText(
            '${tx.amount.format()} ${tx.currency}',
            style: theme.textTheme.headlineMedium,
            maxLines: 1,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.walletLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            entry.walletLabel ?? strings.needsReview,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.partyLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            party,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.predictedBucket,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FinancePill(
              label: predicted == null
                  ? strings.needsReview
                  : strings.bucketLabel(predicted),
              color: predicted == null
                  ? LifeOSTokens.textSecondaryDark
                  : bucketColor(predicted),
              selected: predicted != null,
            ),
          ),
          if (tx.impulseFlagged) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            ImpulseWarningPill(label: strings.impulseWarning),
          ],
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.bucketSelectorLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
              for (final bucket in IntentBucket.spending)
                FinancePill(
                  label: strings.bucketLabel(bucket),
                  color: bucketColor(bucket),
                  selected: selectedBucket == bucket,
                  onTap: () => onBucketSelected(bucket),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          TextField(
            controller: noteController,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: strings.noteHint,
              hintStyle: theme.textTheme.bodyMedium?.copyWith(color: muted),
              isDense: true,
              contentPadding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceSm,
                vertical: LifeOSTokens.spaceXs,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(
                  LifeOSTokens.radiusCardIos,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
