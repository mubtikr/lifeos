/// Finance Deep View (Doc 01 §5-21.1, TASK-204B plan §4.2).
///
/// Multi-wallet cards, the 5-bucket intent ring, Monthly Cashflow vs.
/// Business Runway, recurring bills, transaction search and quick manual
/// entry — token-only, all five mandatory states (Doc 01 §8-9).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/assets/application/assets_controller.dart';
import 'package:lifeos_app/features/finance/assets/presentation/assets_section.dart';
import 'package:lifeos_app/features/finance/assets/presentation/assets_section_switch.dart';
import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/finance_routes.dart';
import 'package:lifeos_app/features/finance/presentation/finance_triage_sheet.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/shortcuts_wizard_screen.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/widgets/shortcuts_wizard_entry_card.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/amount_text.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/bill_form_sheet.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/cashflow_runway_bar.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/intent_ring_chart.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/manual_entry_sheet.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/recurring_bills_card.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/transaction_detail_sheet.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/transaction_search_field.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/wallet_card.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/wallet_form_sheet.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Finance Deep View screen.
class FinanceDeepViewScreen extends ConsumerStatefulWidget {
  /// Creates the Finance Deep View.
  const FinanceDeepViewScreen({super.key});

  /// Route path (registered by follow-up F7).
  static const String routePath = FinanceRoutes.deepViewPath;

  @override
  ConsumerState<FinanceDeepViewScreen> createState() =>
      _FinanceDeepViewScreenState();
}

class _FinanceDeepViewScreenState extends ConsumerState<FinanceDeepViewScreen> {
  FinanceDeepViewSection _section = FinanceDeepViewSection.overview;

  @override
  Widget build(BuildContext context) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final async = ref.watch(financeDashboardControllerProvider);

    final Widget body;
    var isData = false;
    switch (async) {
      case AsyncData<FinanceDashboardState>(:final value):
        switch (value) {
          case FinanceDashboardLoading():
            body = _DashboardLoading(strings: strings);
          case FinanceDashboardEmpty():
            body = _EmptyView(strings: strings);
          case FinanceDashboardError():
            body = _DashboardError(
              strings: strings,
              onRetry: () => ref.invalidate(financeDashboardControllerProvider),
            );
          case FinanceDashboardPopulated():
            isData = true;
            body = _DashboardDataView(
              data: value,
              offline: false,
              strings: strings,
            );
          case FinanceDashboardOffline():
            isData = true;
            body = _DashboardDataView(
              data: value,
              offline: true,
              strings: strings,
            );
        }
      default:
        body = _DashboardLoading(strings: strings);
    }

    return Scaffold(
      backgroundColor: dark
          ? LifeOSTokens.surfacesCanvasDark
          : LifeOSTokens.surfacesCanvasLight,
      body: SafeArea(
        child: Column(
          children: [
            _FinanceHeader(
              strings: strings,
              onRefresh: () {
                if (_section == FinanceDeepViewSection.assets) {
                  ref.read(assetsControllerProvider.notifier).refresh();
                } else {
                  ref
                      .read(financeDashboardControllerProvider.notifier)
                      .refresh();
                }
              },
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                LifeOSTokens.spaceSm,
                LifeOSTokens.space2xs,
                LifeOSTokens.spaceSm,
                LifeOSTokens.space2xs,
              ),
              child: FinanceSectionSwitch(
                section: _section,
                onChanged: (section) => setState(() => _section = section),
              ),
            ),
            if (_section == FinanceDeepViewSection.assets)
              const Expanded(child: AssetsSection())
            else
              Expanded(
                child: isData
                    ? body
                    : ListView(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          LifeOSTokens.spaceSm,
                          0,
                          LifeOSTokens.spaceSm,
                          LifeOSTokens.spaceXl,
                        ),
                        children: [
                          const SizedBox(height: LifeOSTokens.spaceSm),
                          const ShortcutsWizardEntryCard(),
                          const SizedBox(height: LifeOSTokens.spaceSm),
                          body,
                        ],
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FinanceHeader extends ConsumerWidget {
  const _FinanceHeader({required this.strings, required this.onRefresh});

  final FinanceStrings strings;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(financeDashboardControllerProvider).value;
    final pending = state is FinanceDashboardData
        ? state.pendingTriageCount
        : 0;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceXs,
        LifeOSTokens.spaceXs,
        LifeOSTokens.spaceXs / 2,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(strings.title, style: theme.textTheme.headlineSmall),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                tooltip: strings.inboxTooltip,
                onPressed: () => showFinanceTriageSheet(context),
                icon: const Icon(Icons.inbox_outlined),
              ),
              if (pending > 0)
                PositionedDirectional(
                  top: LifeOSTokens.spaceXs,
                  end: LifeOSTokens.spaceXs,
                  child: IgnorePointer(child: _CountBadge(count: pending)),
                ),
            ],
          ),
          IconButton(
            tooltip: strings.refreshTooltip,
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            tooltip: strings.overflowTooltip,
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'shortcuts') {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ShortcutsWizardScreen(),
                  ),
                );
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'shortcuts',
                child: Text(strings.shortcutsSetup),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(
        minWidth: LifeOSTokens.spaceLg,
        minHeight: LifeOSTokens.spaceLg,
      ),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: LifeOSTokens.spaceXs / 2,
      ),
      decoration: const BoxDecoration(
        color: LifeOSTokens.statusUrgent,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          '$count',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: LifeOSTokens.textOnAccentDark,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading({required this.strings});

  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(
          strings.loading,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(Theme.of(context).brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: 96),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: 160),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const LoadingShimmer(height: 120),
      ],
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.strings, required this.onRetry});

  final FinanceStrings strings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return LifeOsSurface(
      child: ErrorStateView(
        title: strings.dashboardErrorTitle,
        message: strings.dashboardErrorMessage,
        retryLabel: strings.retry,
        onRetry: onRetry,
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.strings});

  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: LifeOSTokens.spaceSm),
      child: LifeOsSurface(
        child: EmptyStateView(
          title: strings.dashboardEmptyTitle,
          message: strings.dashboardEmptyMessage,
          actionLabel: strings.addWallet,
          onAction: () => showAddWalletSheet(context),
        ),
      ),
    );
  }
}

class _DashboardDataView extends ConsumerWidget {
  const _DashboardDataView({
    required this.data,
    required this.offline,
    required this.strings,
  });

  final FinanceDashboardData data;
  final bool offline;
  final FinanceStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final wide = MediaQuery.sizeOf(context).width >= financeExpandedBreakpoint;
    final overview = _overviewChildren(context, ref);
    final insights = _insightChildren(context, ref);
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 340,
            child: RefreshIndicator(
              onRefresh: controller.refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.fromSTEB(
                  LifeOSTokens.spaceSm,
                  0,
                  LifeOSTokens.spaceXs,
                  LifeOSTokens.spaceXl,
                ),
                children: overview,
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.fromSTEB(
                  LifeOSTokens.spaceXs,
                  0,
                  LifeOSTokens.spaceSm,
                  LifeOSTokens.spaceXl,
                ),
                children: insights,
              ),
            ),
          ),
        ],
      );
    }
    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(
          LifeOSTokens.spaceSm,
          0,
          LifeOSTokens.spaceSm,
          LifeOSTokens.spaceXl,
        ),
        children: [...overview, ...insights],
      ),
    );
  }

  List<Widget> _overviewChildren(BuildContext context, WidgetRef ref) {
    return [
      if (offline) ...[
        const SizedBox(height: LifeOSTokens.spaceXs),
        OfflineBanner(message: strings.offlineBanner),
      ],
      if (data.pendingTriageCount > 0) ...[
        const SizedBox(height: LifeOSTokens.spaceSm),
        _pendingTriageBanner(context),
      ],
      const SizedBox(height: LifeOSTokens.spaceSm),
      _TotalBalanceCard(data: data, strings: strings),
      const SizedBox(height: LifeOSTokens.spaceSm),
      _ActionsRow(strings: strings),
      const SizedBox(height: LifeOSTokens.spaceSm),
      const ShortcutsWizardEntryCard(),
      const SizedBox(height: LifeOSTokens.spaceSm),
      _WalletsSection(data: data, strings: strings),
    ];
  }

  Widget _pendingTriageBanner(BuildContext context) {
    final theme = Theme.of(context);
    return LifeOsSurface(
      child: Row(
        children: [
          Expanded(
            child: Text(
              strings.pendingTriageBanner(data.pendingTriageCount),
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(
                LifeOSTokens.spaceTouchTarget,
                LifeOSTokens.spaceTouchTarget,
              ),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: LifeOSTokens.spaceXs,
              ),
            ),
            onPressed: () => showFinanceTriageSheet(context),
            child: Text(strings.reviewNow),
          ),
        ],
      ),
    );
  }

  List<Widget> _insightChildren(BuildContext context, WidgetRef ref) {
    return [
      const SizedBox(height: LifeOSTokens.spaceSm),
      IntentRingChart(
        buckets: data.buckets,
        strings: strings,
        currency: data.activeCurrency,
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      CashflowRunwayBar(
        cashflow: data.cashflow,
        runway: data.runway,
        strings: strings,
        currency: data.activeCurrency,
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      RecurringBillsCard(
        alerts: data.alerts,
        strings: strings,
        onAdd: () => showBillFormSheet(context),
        onMarkPaid: (alert) => _markBillPaid(context, ref, alert),
        onSnooze: (alert) => _snoozeBill(context, ref, alert),
        onEdit: (alert) => _editBill(context, alert),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      ..._transactionsSection(context, ref),
    ];
  }

  List<Widget> _transactionsSection(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final visible = data.visibleTransactions;
    return [
      Text(strings.transactionsTitle, style: theme.textTheme.titleMedium),
      const SizedBox(height: LifeOSTokens.spaceXs),
      TransactionSearchField(
        strings: strings,
        initialQuery: data.query,
        onChanged: controller.setQuery,
      ),
      const SizedBox(height: LifeOSTokens.spaceXs),
      TransactionFilterBar(data: data, strings: strings),
      const SizedBox(height: LifeOSTokens.spaceXs),
      if (data.searching)
        ..._searchSkeleton()
      else ...[
        if (data.searchOffline) ...[
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs,
            ),
            child: Text(
              strings.searchOfflineNote,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
          ),
        ],
        if (visible.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: LifeOSTokens.spaceXs,
            ),
            child: Text(
              strings.searchResultsCount(visible.length),
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
          ),
        ],
        if (visible.isEmpty)
          LifeOsSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.hasActiveFilters
                      ? strings.searchEmptyTitle
                      : strings.transactionsEmptyTitle,
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  data.hasActiveFilters
                      ? strings.searchEmptyMessage
                      : strings.transactionsEmptyMessage,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: secondary,
                  ),
                ),
              ],
            ),
          )
        else
          LifeOsSurface(
            child: TransactionList(
              transactions: visible,
              strings: strings,
              now: data.now,
              onTap: (tx) => showTransactionDetailSheet(context, tx),
              onEdit: (tx) =>
                  showTransactionDetailSheet(context, tx, startEditing: true),
              onDelete: (tx) => _deleteTransaction(context, ref, tx),
            ),
          ),
        if (data.nextCursor != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextButton(
            label: data.loadingMore ? strings.loadingMore : strings.loadMore,
            onPressed: data.loadingMore ? null : controller.loadMore,
          ),
        ],
      ],
    ];
  }

  List<Widget> _searchSkeleton() => const [
    LoadingShimmer(height: 48),
    SizedBox(height: LifeOSTokens.spaceXs),
    LoadingShimmer(height: 48),
    SizedBox(height: LifeOSTokens.spaceXs),
    LoadingShimmer(height: 48),
  ];

  Future<bool> _deleteTransaction(
    BuildContext context,
    WidgetRef ref,
    FinanceTransaction tx,
  ) async {
    final confirmed = await showFinanceConfirmDialog(
      context: context,
      title: strings.deleteTransactionConfirmTitle,
      message: strings.deleteTransactionConfirmMessage,
      confirmLabel: strings.deleteTransaction,
      cancelLabel: strings.cancel,
    );
    if (!confirmed || !context.mounted) return false;
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final ok = await controller.deleteTransaction(tx.id);
    if (!context.mounted) return false;
    if (ok) {
      showFinanceSnack(context, strings.transactionDeleted);
    } else {
      showFinanceSnack(
        context,
        strings.failureMessage(
          controller.lastFailure?.code,
          fallback: strings.transactionDeleteFailed,
        ),
      );
    }
    return ok;
  }

  Future<void> _markBillPaid(
    BuildContext context,
    WidgetRef ref,
    RecurringBillAlert alert,
  ) async {
    final id = alert.id;
    if (id == null || id.isEmpty) return;
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final ok = await controller.payBill(id, accountId: alert.accountId);
    if (!context.mounted) return;
    if (ok) {
      showFinanceSnack(context, strings.billPaid);
    } else {
      showFinanceSnack(
        context,
        strings.failureMessage(
          controller.lastFailure?.code,
          fallback: strings.billActionFailed,
        ),
      );
    }
  }

  Future<void> _snoozeBill(
    BuildContext context,
    WidgetRef ref,
    RecurringBillAlert alert,
  ) async {
    final id = alert.id;
    if (id == null || id.isEmpty) return;
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final ok = await controller.snoozeBill(id, alert.nextDueDate);
    if (!context.mounted) return;
    if (ok) {
      showFinanceSnack(context, strings.billSnoozed);
    } else {
      showFinanceSnack(
        context,
        strings.failureMessage(
          controller.lastFailure?.code,
          fallback: strings.billActionFailed,
        ),
      );
    }
  }

  void _editBill(BuildContext context, RecurringBillAlert alert) {
    final id = alert.id;
    if (id == null || id.isEmpty) return;
    RecurringSchedule? schedule;
    for (final item in data.recurring) {
      if (item.id == id) {
        schedule = item;
        break;
      }
    }
    schedule ??= RecurringSchedule(
      id: id,
      title: alert.title,
      direction: alert.direction,
      amount: alert.amount,
      currency: alert.currency,
      cadence: alert.cadence,
      anchorDate: alert.nextDueDate,
      nextDueDate: alert.nextDueDate,
      alertLeadHours: alert.alertLeadHours ?? 72,
      active: true,
      accountId: alert.accountId,
    );
    showBillFormSheet(context, schedule: schedule);
  }
}

class _TotalBalanceCard extends StatelessWidget {
  const _TotalBalanceCard({required this.data, required this.strings});

  final FinanceDashboardData data;
  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final others = [
      for (final entry in data.balancesByCurrency.entries)
        if (entry.key != data.activeCurrency) entry,
    ];
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.totalBalanceLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: AmountText(
              amount: data.totalBalance,
              currency: data.activeCurrency,
              style: theme.textTheme.headlineMedium,
            ),
          ),
          if (data.balancesByCurrency.length > 1) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.perCurrencyNote,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Wrap(
              spacing: LifeOSTokens.spaceSm,
              runSpacing: LifeOSTokens.spaceXs,
              children: [
                for (final entry in others)
                  AmountText(
                    amount: entry.value,
                    currency: entry.key,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: secondary,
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

class _ActionsRow extends StatelessWidget {
  const _ActionsRow({required this.strings});

  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LifeOsButton(
          label: strings.manualEntry,
          onPressed: () => showManualEntrySheet(context),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Row(
          children: [
            Expanded(
              child: _SecondaryAction(
                label: strings.addIncome,
                onPressed: () => showManualEntrySheet(
                  context,
                  mode: ManualEntryMode.income,
                ),
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            Expanded(
              child: _SecondaryAction(
                label: strings.transferAction,
                onPressed: () => showManualEntrySheet(
                  context,
                  mode: ManualEntryMode.transfer,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SecondaryAction extends StatelessWidget {
  const _SecondaryAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(LifeOSTokens.spaceTouchTarget),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        ),
      ),
      onPressed: onPressed,
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

class _WalletsSection extends ConsumerWidget {
  const _WalletsSection({required this.data, required this.strings});

  final FinanceDashboardData data;
  final FinanceStrings strings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final grouped = <String, List<FinanceAccount>>{};
    for (final account in data.accounts) {
      grouped.putIfAbsent(account.currency, () => []).add(account);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.walletsTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(
                  LifeOSTokens.spaceTouchTarget,
                  LifeOSTokens.spaceTouchTarget,
                ),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: LifeOSTokens.spaceXs,
                ),
              ),
              onPressed: () => showAddWalletSheet(context),
              child: Text(strings.addWallet),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        if (data.accounts.isEmpty)
          LifeOsSurface(
            child: Text(
              strings.dashboardEmptyMessage,
              style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
            ),
          )
        else
          for (final group in grouped.entries) ...[
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: Text(
                group.key,
                style: theme.textTheme.labelMedium?.copyWith(color: secondary),
              ),
            ),
            for (final account in group.value)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceXs,
                ),
                child: WalletCard(
                  account: account,
                  typeLabel: strings.walletTypeLabelFor(account.accountType),
                  menuTooltip: strings.overflowTooltip,
                  editLabel: strings.editWalletAction,
                  adjustLabel: strings.adjustBalanceActionLabel,
                  deleteLabel: strings.deleteWallet,
                  onTap: () => showEditWalletSheet(context, account),
                  onEdit: () => showEditWalletSheet(context, account),
                  onAdjust: () => showAdjustBalanceSheet(context, account),
                  onDelete: () =>
                      runDeleteWalletFlow(context, ref, account, strings),
                ),
              ),
          ],
      ],
    );
  }
}
