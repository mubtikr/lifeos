/// Transaction search field, filter bar and grouped ledger rows (plan D10).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/domain/intent_bucket.dart';
import 'package:lifeos_app/features/finance/l10n/finance_dates.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/amount_text.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Search field controlled by the parent query with a clear affordance.
class TransactionSearchField extends StatefulWidget {
  /// Creates the search field.
  const TransactionSearchField({
    required this.strings,
    required this.initialQuery,
    required this.onChanged,
    super.key,
  });

  /// Localized copy.
  final FinanceStrings strings;

  /// Current query value owned by the dashboard controller.
  final String initialQuery;

  /// Query change handler.
  final ValueChanged<String> onChanged;

  @override
  State<TransactionSearchField> createState() => _TransactionSearchFieldState();
}

class _TransactionSearchFieldState extends State<TransactionSearchField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialQuery,
  );

  @override
  void didUpdateWidget(TransactionSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.initialQuery,
        selection: TextSelection.collapsed(
          offset: widget.initialQuery.length,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged('');
    setState(() {});
  }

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
      controller: _controller,
      onChanged: (value) {
        setState(() {});
        widget.onChanged(value);
      },
      style: theme.textTheme.bodyMedium,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: widget.strings.searchHint,
        hintStyle: theme.textTheme.bodyMedium?.copyWith(color: hint),
        prefixIcon: Icon(Icons.search, color: hint),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: widget.strings.searchClear,
                onPressed: _clear,
                icon: Icon(Icons.close, color: hint),
              ),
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

/// Filter chips for the ledger: quick dates, review state, buckets, wallets.
class TransactionFilterBar extends ConsumerWidget {
  /// Creates the filter bar.
  const TransactionFilterBar({
    required this.data,
    required this.strings,
    super.key,
  });

  /// Current dashboard data snapshot.
  final FinanceDashboardData data;

  /// Localized copy.
  final FinanceStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final today = financeDayOnly(data.now);
    final monthStart = DateTime.utc(data.now.year, data.now.month);
    final last30Start = today.subtract(const Duration(days: 29));
    final from = data.fromDate == null ? null : financeDayOnly(data.fromDate!);
    final quickSelected =
        data.selectedBucket == null && !data.onlyNeedsReview && from == null;
    final thisMonthSelected = from == monthStart;
    final last30Selected = from == last30Start;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FinancePill(
                label: strings.filterAll,
                color: LifeOSTokens.pillarFinance,
                selected: quickSelected,
                onTap: () {
                  controller
                    ..setBucketFilter(null)
                    ..setNeedsReview(false)
                    ..setDateRange(null, null);
                },
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              FinancePill(
                label: strings.filterNeedsReview,
                color: LifeOSTokens.statusWarning,
                selected: data.onlyNeedsReview,
                onTap: () => controller.setNeedsReview(!data.onlyNeedsReview),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              FinancePill(
                label: strings.filterThisMonth,
                color: LifeOSTokens.pillarFinance,
                selected: thisMonthSelected,
                onTap: () => thisMonthSelected
                    ? controller.setDateRange(null, null)
                    : controller.setDateRange(monthStart, today),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              FinancePill(
                label: strings.filterLast30Days,
                color: LifeOSTokens.pillarFinance,
                selected: last30Selected,
                onTap: () => last30Selected
                    ? controller.setDateRange(null, null)
                    : controller.setDateRange(last30Start, today),
              ),
              for (final bucket in IntentBucket.spending) ...[
                const SizedBox(width: LifeOSTokens.spaceXs),
                FinancePill(
                  label: strings.bucketLabel(bucket),
                  color: bucketColor(bucket),
                  selected: data.selectedBucket == bucket,
                  onTap: () => controller.setBucketFilter(
                    data.selectedBucket == bucket ? null : bucket,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (data.accounts.length > 1) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FinancePill(
                  label: strings.allWalletsLabel,
                  color: LifeOSTokens.pillarFinance,
                  selected: data.selectedAccountId == null,
                  onTap: () => controller.setAccountFilter(null),
                ),
                for (final account in data.accounts) ...[
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  FinancePill(
                    label: account.name,
                    color: LifeOSTokens.pillarFinance,
                    selected: data.selectedAccountId == account.id,
                    onTap: () => controller.setAccountFilter(
                      data.selectedAccountId == account.id ? null : account.id,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (data.hasActiveFilters) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  LifeOSTokens.spaceTouchTarget,
                  LifeOSTokens.spaceTouchTarget,
                ),
              ),
              onPressed: controller.clearFilters,
              child: Text(strings.filterClear),
            ),
          ),
        ],
      ],
    );
  }
}

/// Day-grouped ledger rows with party, bucket pill and signed tabular amount.
class TransactionList extends StatelessWidget {
  /// Creates the transaction list.
  const TransactionList({
    required this.transactions,
    required this.strings,
    required this.now,
    this.onTap,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  /// Rows to display (already filtered).
  final List<FinanceTransaction> transactions;

  /// Localized copy.
  final FinanceStrings strings;

  /// Reference time for Today / Yesterday group headers.
  final DateTime now;

  /// Opens transaction details.
  final ValueChanged<FinanceTransaction>? onTap;

  /// Opens the edit form for a transaction.
  final ValueChanged<FinanceTransaction>? onEdit;

  /// Confirms and deletes a transaction; resolves true when deleted.
  final Future<bool> Function(FinanceTransaction)? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final children = <Widget>[];
    String? currentDay;
    for (final tx in transactions) {
      final label = financeDayGroupLabel(
        tx.createdAt,
        now,
        arabic: strings.isArabic,
      );
      if (label != currentDay) {
        currentDay = label;
        children.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: LifeOSTokens.spaceXs,
              bottom: LifeOSTokens.spaceXs / 2,
            ),
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
          ),
        );
      }
      children.add(
        _TransactionRow(
          key: ValueKey('tx-row-${tx.id}'),
          transaction: tx,
          strings: strings,
          divider: border,
          onTap: onTap == null ? null : () => onTap!(tx),
          onEdit: onEdit == null ? null : () => onEdit!(tx),
          onDelete: onDelete == null ? null : () => onDelete!(tx),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.transaction,
    required this.strings,
    required this.divider,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final FinanceTransaction transaction;
  final FinanceStrings strings;
  final Color divider;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final Future<bool> Function()? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final tx = transaction;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: LifeOSTokens.spaceTouchTarget,
      ),
      child: Padding(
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
                    tx.displayParty ?? strings.unknownParty,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs / 2),
                  _BucketTag(bucket: tx.effectiveBucket, strings: strings),
                ],
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            AmountText(
              amount: tx.amount,
              currency: tx.currency,
              sign: tx.isCredit ? '+' : '-',
              style: theme.textTheme.labelLarge,
              textAlign: TextAlign.end,
            ),
            if (onEdit != null || onDelete != null)
              PopupMenuButton<String>(
                tooltip: strings.overflowTooltip,
                icon: Icon(Icons.more_vert, color: secondary),
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit?.call();
                  } else if (value == 'delete') {
                    onDelete?.call();
                  }
                },
                itemBuilder: (context) => [
                  if (onEdit != null)
                    PopupMenuItem(value: 'edit', child: Text(strings.edit)),
                  if (onDelete != null)
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(strings.deleteTransaction),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
    final tappable = onTap == null
        ? content
        : Material(
            color: Colors.transparent,
            child: InkWell(onTap: onTap, child: content),
          );
    final child = onDelete == null
        ? tappable
        : Dismissible(
            key: ValueKey('tx-dismiss-${tx.id}'),
            direction: DismissDirection.endToStart,
            confirmDismiss: (_) async {
              await onDelete!.call();
              return false;
            },
            background: const Padding(
              padding: EdgeInsetsDirectional.only(
                end: LifeOSTokens.spaceSm,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Icon(
                  Icons.delete_outline,
                  color: LifeOSTokens.statusUrgent,
                ),
              ),
            ),
            child: tappable,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        child,
        Divider(height: 1, color: divider),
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
