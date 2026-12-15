/// Transaction search field and filtered ledger rows (plan D10).
library;

import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Client-side search field over the fetched ledger.
class TransactionSearchField extends StatelessWidget {
  /// Creates the search field.
  const TransactionSearchField({
    required this.strings,
    required this.onChanged,
    super.key,
  });

  /// Localized copy.
  final FinanceStrings strings;

  /// Query change handler.
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final hint = LifeOsTheme.mutedText(theme.brightness);
    return TextField(
      onChanged: onChanged,
      style: theme.textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: strings.searchHint,
        hintStyle: theme.textTheme.bodyMedium?.copyWith(color: hint),
        prefixIcon: Icon(Icons.search, color: hint),
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
          vertical: LifeOSTokens.spaceXs,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
          borderSide: const BorderSide(color: LifeOSTokens.pillarFinance),
        ),
      ),
    );
  }
}

/// Ledger rows with party, bucket pill and signed tabular amount.
class TransactionList extends StatelessWidget {
  /// Creates the transaction list.
  const TransactionList({
    required this.transactions,
    required this.strings,
    super.key,
  });

  /// Rows to display (already filtered).
  final List<FinanceTransaction> transactions;

  /// Localized copy.
  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < transactions.length; i++) ...[
          if (i > 0) Divider(height: 1, color: border),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: LifeOSTokens.spaceXs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transactions[i].displayParty ?? strings.unknownParty,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: LifeOSTokens.spaceXs),
                      _BucketTag(
                        bucket: transactions[i].effectiveBucket,
                        strings: strings,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                LifeOsTabularText(
                  '${transactions[i].isCredit ? '+' : '-'}'
                  '${transactions[i].amount.format()} '
                  '${transactions[i].currency}',
                  style: theme.textTheme.labelLarge,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BucketTag extends StatelessWidget {
  const _BucketTag({required this.bucket, required this.strings});

  final IntentBucket? bucket;
  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (bucket == null) {
      return Text(
        strings.needsReview,
        style: theme.textTheme.bodySmall?.copyWith(
          color: LifeOsTheme.mutedText(theme.brightness),
        ),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: FinancePill(
        label: strings.bucketLabel(bucket!),
        color: bucketColor(bucket!),
        selected: true,
      ),
    );
  }
}
