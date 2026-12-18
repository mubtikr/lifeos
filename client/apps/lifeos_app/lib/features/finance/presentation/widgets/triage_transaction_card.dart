/// Parsed transaction card for the Finance Triage Bottom Sheet (Doc 01 §5-18).
library;

import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/l10n/finance_dates.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/amount_text.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/impulse_warning_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Displays parsed amount, source wallet, party, date, source/confidence,
/// the collapsible original SMS, the Laya predicted intent bucket pill, the
/// conditional impulse warning pill, the bucket selector and an optional note.
class TriageTransactionCard extends StatefulWidget {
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

  /// Currently selected bucket, or null before the user chooses one.
  final IntentBucket? selectedBucket;

  /// Bucket selector callback.
  final ValueChanged<IntentBucket> onBucketSelected;

  /// Controller for the optional one-line note.
  final TextEditingController noteController;

  @override
  State<TriageTransactionCard> createState() => _TriageTransactionCardState();
}

class _TriageTransactionCardState extends State<TriageTransactionCard> {
  bool _showRaw = false;

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final entry = widget.entry;
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final tx = entry.transaction;
    final predicted = tx.effectiveBucket;
    final party = tx.displayParty ?? strings.unknownParty;
    final rawText = tx.rawText?.trim();
    final hasRaw = rawText != null && rawText.isNotEmpty;
    final confidence = tx.confidencePercent;
    final sourceLabel = confidence == null
        ? strings.sourceKindLabel(tx.sourceKind)
        : '${strings.sourceKindLabel(tx.sourceKind)} · '
              '${strings.confidenceLabel(confidence)}';
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.amountLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          AmountText(
            amount: tx.amount,
            currency: tx.currency,
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.partyLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          Text(
            party,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.walletLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: secondary,
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs / 2),
                    Text(
                      entry.walletLabel ?? strings.walletUnresolved,
                      style: theme.textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.dateLabel,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: secondary,
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs / 2),
                    Text(
                      financeDateLabel(tx.createdAt, arabic: strings.isArabic),
                      style: theme.textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.sourceLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          Text(sourceLabel, style: theme.textTheme.bodyMedium),
          if (hasRaw) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    LifeOSTokens.spaceTouchTarget,
                    LifeOSTokens.spaceTouchTarget,
                  ),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: LifeOSTokens.spaceXs,
                  ),
                ),
                onPressed: () => setState(() => _showRaw = !_showRaw),
                child: Text(
                  _showRaw
                      ? strings.hideOriginalMessage
                      : strings.showOriginalMessage,
                ),
              ),
            ),
            if (_showRaw)
              Container(
                width: double.infinity,
                padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
                decoration: BoxDecoration(
                  color: theme.brightness == Brightness.dark
                      ? LifeOSTokens.surfacesElevatedDark
                      : LifeOSTokens.surfacesElevatedLight,
                  borderRadius: BorderRadius.circular(
                    LifeOSTokens.radiusCardIos,
                  ),
                ),
                child: Text(rawText, style: theme.textTheme.bodyMedium),
              ),
          ],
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
                  selected: widget.selectedBucket == bucket,
                  onTap: () => widget.onBucketSelected(bucket),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          TextField(
            controller: widget.noteController,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              labelText: strings.noteLabel,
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
