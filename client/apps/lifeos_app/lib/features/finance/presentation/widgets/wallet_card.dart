/// Multi-wallet card for the Finance Deep View (Doc 01 §5-21.1).
library;

import 'package:lifeos_app/features/finance/domain/finance_models.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// One wallet row: name, type caption and tabular balance.
class WalletCard extends StatelessWidget {
  /// Creates a wallet card.
  const WalletCard({required this.account, required this.typeLabel, super.key});

  /// Wallet account model.
  final FinanceAccount account;

  /// Localized account-type label.
  final String typeLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsSurface(
      child: Row(
        children: [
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
                const SizedBox(height: LifeOSTokens.spaceXs),
                Text(
                  '$typeLabel · ${account.currency}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: secondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Flexible(
            child: LifeOsTabularText(
              '${account.balance.format()} ${account.currency}',
              style: theme.textTheme.titleMedium,
              maxLines: 1,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
