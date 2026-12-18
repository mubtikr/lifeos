/// Finance Deep View (Doc 01 §5-21.1, TASK-204B plan §4.2).
///
/// Multi-wallet cards, the 5-bucket intent ring, Monthly Cashflow vs.
/// Business Runway, recurring bills, transaction search and quick manual
/// entry — token-only, all five mandatory states (Doc 01 §8-9).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/finance_dashboard_controller.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/finance_routes.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/widgets/shortcuts_wizard_entry_card.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/cashflow_runway_bar.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_pill.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/intent_ring_chart.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/manual_entry_sheet.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/recurring_bills_card.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/transaction_search_field.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/wallet_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Finance Deep View screen.
class FinanceDeepViewScreen extends ConsumerWidget {
  /// Creates the Finance Deep View.
  const FinanceDeepViewScreen({super.key});

  /// Route path (registered by follow-up F7).
  static const String routePath = FinanceRoutes.deepViewPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final async = ref.watch(financeDashboardControllerProvider);

    final body = switch (async) {
      AsyncLoading<FinanceDashboardState>() => _DashboardLoading(
        strings: strings,
      ),
      AsyncError<FinanceDashboardState>() => _DashboardError(
        strings: strings,
        onRetry: () => ref.invalidate(financeDashboardControllerProvider),
      ),
      AsyncData<FinanceDashboardState>(:final value) => switch (value) {
        FinanceDashboardLoading() => _DashboardLoading(strings: strings),
        FinanceDashboardEmpty() => _EmptyView(strings: strings),
        FinanceDashboardError() => _DashboardError(
          strings: strings,
          onRetry: () => ref.invalidate(financeDashboardControllerProvider),
        ),
        final FinanceDashboardData data => _DashboardDataView(
          data: data,
          offline: value is FinanceDashboardOffline,
          strings: strings,
        ),
      },
    };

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
            Text(strings.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: LifeOSTokens.spaceSm),
            const ShortcutsWizardEntryCard(),
            const SizedBox(height: LifeOSTokens.spaceSm),
            body,
          ],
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
    return LifeOsCard(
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
    return LifeOsCard(
      child: EmptyStateView(
        title: strings.dashboardEmptyTitle,
        message: strings.dashboardEmptyMessage,
        actionLabel: strings.addWallet,
        onAction: () => showAddWalletSheet(context),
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

  String _typeLabel(String accountType) => switch (accountType) {
    'cash' => strings.walletTypeCash,
    'bank' || 'investment' || 'business' => strings.walletTypeBank,
    _ => strings.walletTypeWallet,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final controller = ref.read(financeDashboardControllerProvider.notifier);
    final visible = data.visibleTransactions;
    final hasQuery = data.query.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                strings.walletsTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        if (data.accounts.isEmpty)
          LifeOsCard(
            child: Text(
              strings.dashboardEmptyMessage,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
          )
        else
          for (final account in data.accounts)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: WalletCard(
                account: account,
                typeLabel: _typeLabel(account.accountType),
              ),
            ),
        LifeOsTextButton(
          label: strings.addWallet,
          onPressed: () => showAddWalletSheet(context),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        IntentRingChart(buckets: data.buckets, strings: strings),
        const SizedBox(height: LifeOSTokens.spaceSm),
        CashflowRunwayBar(
          cashflow: data.cashflow,
          runway: data.runway,
          strings: strings,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        RecurringBillsCard(alerts: data.alerts, strings: strings),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.transactionsTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        TransactionSearchField(
          strings: strings,
          onChanged: controller.setQuery,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsCard(
          child: visible.isEmpty
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasQuery
                          ? strings.searchEmptyTitle
                          : strings.transactionsEmptyTitle,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    Text(
                      hasQuery
                          ? strings.searchEmptyMessage
                          : strings.transactionsEmptyMessage,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: LifeOsTheme.secondaryText(theme.brightness),
                      ),
                    ),
                  ],
                )
              : TransactionList(transactions: visible, strings: strings),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.manualEntry,
          onPressed: () => showManualEntrySheet(context),
        ),
      ],
    );
  }
}

/// Opens the new-wallet sheet.
Future<void> showAddWalletSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _AddWalletSheet(),
    );

class _AddWalletSheet extends ConsumerStatefulWidget {
  const _AddWalletSheet();

  @override
  ConsumerState<_AddWalletSheet> createState() => _AddWalletSheetState();
}

class _AddWalletSheetState extends ConsumerState<_AddWalletSheet> {
  final _controller = TextEditingController();
  String _type = 'wallet';
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _controller.text.trim();
    if (name.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok = await ref
        .read(financeDashboardControllerProvider.notifier)
        .addWallet(name: name, accountType: _type, currency: 'EGP');
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final options = {
      'cash': strings.walletTypeCash,
      'bank': strings.walletTypeBank,
      'wallet': strings.walletTypeWallet,
    };
    return Material(
      color: surface,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadiusDirectional.vertical(
        top: Radius.circular(LifeOSTokens.radiusSheet),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm,
            LifeOSTokens.spaceSm + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(strings.newWalletTitle, style: theme.textTheme.titleMedium),
              const SizedBox(height: LifeOSTokens.spaceSm),
              TextField(
                controller: _controller,
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: strings.walletNameHint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(
                      LifeOSTokens.radiusCardIos,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.spaceXs,
                children: [
                  for (final entry in options.entries)
                    FinancePill(
                      label: entry.value,
                      color: LifeOSTokens.pillarFinance,
                      selected: _type == entry.key,
                      onTap: () => setState(() => _type = entry.key),
                    ),
                ],
              ),
              if (_failed) ...[
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  strings.walletCreateFailed,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: LifeOSTokens.statusUrgent,
                  ),
                ),
              ],
              const SizedBox(height: LifeOSTokens.spaceSm),
              LifeOsButton(
                label: strings.addWallet,
                onPressed: _busy ? null : _submit,
              ),
              LifeOsTextButton(
                label: strings.cancel,
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
