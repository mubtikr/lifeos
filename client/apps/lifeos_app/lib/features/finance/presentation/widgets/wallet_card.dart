/// Multi-wallet card for the Finance Deep View (Doc 01 §5-21.1, Chapter 2).
///
/// Each row carries a type icon, the wallet name, type/currency caption and
/// the full un-truncated tabular balance. Callbacks add tap-to-edit and an
/// overflow menu with Edit / Adjust balance / Delete.
library;

import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/amount_text.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Icon representing one wallet account type.
IconData walletTypeIcon(String accountType) => switch (accountType) {
  'cash' => Icons.payments_outlined,
  'bank' => Icons.account_balance_outlined,
  'credit_card' => Icons.credit_card_outlined,
  'wallet' => Icons.wallet_outlined,
  'investment' => Icons.trending_up_outlined,
  'business' => Icons.storefront_outlined,
  _ => Icons.account_balance_wallet_outlined,
};

/// One wallet row: icon, name, type caption and tabular balance.
class WalletCard extends StatelessWidget {
  /// Creates a wallet card.
  const WalletCard({
    required this.account,
    required this.typeLabel,
    this.onTap,
    this.onEdit,
    this.onAdjust,
    this.onDelete,
    this.editLabel,
    this.adjustLabel,
    this.deleteLabel,
    this.menuTooltip,
    this.selected = false,
    super.key,
  });

  /// Wallet account model.
  final FinanceAccount account;

  /// Localized account-type label.
  final String typeLabel;

  /// Tap handler (opens detail/edit).
  final VoidCallback? onTap;

  /// Overflow: edit wallet.
  final VoidCallback? onEdit;

  /// Overflow: adjust/reconcile balance.
  final VoidCallback? onAdjust;

  /// Overflow: delete wallet.
  final VoidCallback? onDelete;

  /// Overflow label: edit.
  final String? editLabel;

  /// Overflow label: adjust balance.
  final String? adjustLabel;

  /// Overflow label: delete.
  final String? deleteLabel;

  /// Overflow menu tooltip.
  final String? menuTooltip;

  /// Highlights the row as the selected filter on desktop.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final elevated = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final hasMenu = onEdit != null || onAdjust != null || onDelete != null;
    final row = Row(
      children: [
        Container(
          width: LifeOSTokens.spaceLg + LifeOSTokens.spaceXs,
          height: LifeOSTokens.spaceLg + LifeOSTokens.spaceXs,
          decoration: BoxDecoration(
            color: elevated,
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
          ),
          child: Icon(
            walletTypeIcon(account.accountType),
            size: LifeOSTokens.spaceMd - 2,
            color: LifeOSTokens.pillarFinance,
          ),
        ),
        const SizedBox(width: LifeOSTokens.spaceXs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                account.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              Text(
                '$typeLabel · ${account.currency}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: LifeOSTokens.spaceXs),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 150),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: AmountText(
              amount: account.balance,
              currency: account.currency,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.end,
            ),
          ),
        ),
        if (hasMenu)
          PopupMenuButton<String>(
            tooltip: menuTooltip,
            icon: Icon(Icons.more_vert, color: secondary),
            onSelected: (value) {
              switch (value) {
                case 'edit':
                  onEdit?.call();
                case 'adjust':
                  onAdjust?.call();
                case 'delete':
                  onDelete?.call();
              }
            },
            itemBuilder: (context) => [
              if (onEdit != null)
                PopupMenuItem(
                  value: 'edit',
                  child: Text(editLabel ?? 'Edit'),
                ),
              if (onAdjust != null)
                PopupMenuItem(
                  value: 'adjust',
                  child: Text(adjustLabel ?? 'Adjust balance'),
                ),
              if (onDelete != null)
                PopupMenuItem(
                  value: 'delete',
                  child: Text(deleteLabel ?? 'Delete'),
                ),
            ],
          ),
      ],
    );
    final content = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: LifeOSTokens.spaceTouchTarget,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          vertical: LifeOSTokens.spaceXs,
        ),
        child: row,
      ),
    );
    if (onTap != null) {
      return Semantics(
        button: true,
        selected: selected,
        child: LifeOsSurface(
          padding: EdgeInsets.zero,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: LifeOSTokens.spaceSm,
                ),
                child: content,
              ),
            ),
          ),
        ),
      );
    }
    return LifeOsSurface(
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
        ),
        child: content,
      ),
    );
  }
}
