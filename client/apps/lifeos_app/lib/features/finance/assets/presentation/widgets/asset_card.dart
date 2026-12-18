/// Individual Asset Card (TASK-503B, Doc 01 §5 Finance Assets).
///
/// Shows the exact model, the live Low–Median–High mark-to-market band with
/// clickable Dubizzle / FB Marketplace source pills, monthly TCO, the next
/// maintenance date and the Money-Pit alert when triggered.
library;

import 'package:api_client/api.dart';
import 'package:lifeos_app/features/finance/assets/l10n/assets_strings.dart';
import 'package:lifeos_app/features/finance/domain/finance_decimal.dart';
import 'package:lifeos_app/features/finance/l10n/finance_dates.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/amount_text.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Asset card for one registered tangible asset.
class AssetCard extends StatelessWidget {
  /// Creates an asset card.
  const AssetCard({
    required this.asset,
    required this.strings,
    required this.onRefreshValue,
    required this.onLinkExpenses,
    required this.onOpenSource,
    this.refreshing = false,
    this.linking = false,
    super.key,
  });

  /// Asset row from the overview API.
  final AssetDto asset;

  /// Localized copy.
  final AssetsStrings strings;

  /// Manual valuation refresh handler.
  final VoidCallback onRefreshValue;

  /// Recent-expense auto-link handler.
  final VoidCallback onLinkExpenses;

  /// Opens a listing source URL externally.
  final ValueChanged<String> onOpenSource;

  /// True while a manual valuation refresh is in flight.
  final bool refreshing;

  /// True while expense auto-linking is in flight.
  final bool linking;

  /// Human title: `2020 Hyundai Elantra`, metadata name, or class label.
  String get displayTitle {
    final parts = <String>[
      if (asset.year != null) '${asset.year}',
      if (asset.make?.trim().isNotEmpty ?? false) asset.make!.trim(),
      if (asset.model?.trim().isNotEmpty ?? false) asset.model!.trim(),
    ];
    if (parts.isNotEmpty) return parts.join(' ');
    final metadata = asset.metadata;
    if (metadata is Map) {
      final name = metadata['name'];
      if (name is String && name.trim().isNotEmpty) return name.trim();
    }
    return strings.assetClassLabel(asset.assetClass);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final sourceUrls = asset.sourceUrls.where((url) => url.isNotEmpty).toList();
    final nextMaintenance = asset.nextMaintenance;
    final nextDue = nextMaintenance?.nextDueDate;
    final nextDueLabel = nextDue == null
        ? null
        : financeDateLabel(nextDue.toUtc(), arabic: strings.isArabic);
    final maintenanceLabel = nextMaintenance == null
        ? strings.noMaintenance
        : nextDueLabel == null
        ? nextMaintenance.taskName
        : '${nextMaintenance.taskName} · $nextDueLabel';
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle,
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: LifeOSTokens.space2xs),
                    Wrap(
                      spacing: LifeOSTokens.spaceXs,
                      runSpacing: LifeOSTokens.space2xs,
                      children: [
                        _Tag(
                          label: strings.assetClassLabel(asset.assetClass),
                          color: LifeOSTokens.pillarFinance,
                        ),
                        Text(
                          strings.behaviorLabel(asset.assetBehavior),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: secondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.liveBandTitle,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (asset.marketValueMedian != null ||
              asset.marketValueLow != null ||
              asset.marketValueHigh != null) ...[
            _MarketBand(asset: asset, strings: strings),
            if (sourceUrls.isNotEmpty) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.sourcesLabel,
                style: theme.textTheme.labelSmall?.copyWith(color: secondary),
              ),
              const SizedBox(height: LifeOSTokens.space2xs),
              Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.space2xs,
                children: [
                  for (final url in sourceUrls)
                    _SourcePill(
                      label: strings.sourceLabel(url),
                      tooltip: strings.openSourceTooltip(
                        strings.sourceLabel(url),
                      ),
                      onTap: () => onOpenSource(url),
                    ),
                ],
              ),
            ],
          ] else
            Text(
              strings.noValuation,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Stat(
                  label: strings.monthlyTco,
                  value: AmountText(
                    amount:
                        ExactDecimal.tryParse(asset.monthlyTco) ??
                        ExactDecimal.zero,
                    currency: 'EGP',
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceSm),
              Expanded(
                child: _Stat(
                  label: strings.nextMaintenance,
                  value: Text(
                    maintenanceLabel,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: nextMaintenance == null ? secondary : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (asset.moneyPit.flagged) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            Container(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
              decoration: BoxDecoration(
                color: dark
                    ? LifeOSTokens.surfacesDangerSurfaceDark
                    : LifeOSTokens.surfacesDangerSurfaceLight,
                borderRadius: BorderRadius.circular(LifeOSTokens.radiusDense),
                border: Border.all(
                  color: dark
                      ? LifeOSTokens.destructiveBorderDark
                      : LifeOSTokens.destructiveBorderLight,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.report_problem_outlined,
                    size: 18,
                    color: LifeOsTheme.destructiveText(theme.brightness),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.moneyPitTitle,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: LifeOsTheme.destructiveText(
                              theme.brightness,
                            ),
                          ),
                        ),
                        const SizedBox(height: LifeOSTokens.space2xs),
                        Text(
                          strings.moneyPitBody(
                            _shortPct(asset.moneyPit.repairRatioPct),
                            _shortPct(asset.moneyPit.thresholdPct),
                          ),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.space2xs,
            runSpacing: LifeOSTokens.space2xs,
            children: [
              TextButton.icon(
                key: ValueKey<String>('asset-refresh-${asset.id}'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    LifeOSTokens.spaceTouchTarget,
                    LifeOSTokens.spaceTouchTarget,
                  ),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: LifeOSTokens.spaceXs,
                  ),
                ),
                onPressed: refreshing ? null : onRefreshValue,
                icon: refreshing
                    ? const SizedBox.square(
                        dimension: LifeOSTokens.spaceSm,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 18),
                label: Text(strings.refreshValue),
              ),
              TextButton.icon(
                key: ValueKey<String>('asset-link-${asset.id}'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    LifeOSTokens.spaceTouchTarget,
                    LifeOSTokens.spaceTouchTarget,
                  ),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: LifeOSTokens.spaceXs,
                  ),
                ),
                onPressed: linking ? null : onLinkExpenses,
                icon: linking
                    ? const SizedBox.square(
                        dimension: LifeOSTokens.spaceSm,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.receipt_long_outlined, size: 18),
                label: Text(strings.linkExpenses),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _shortPct(String raw) {
    final value = ExactDecimal.tryParse(raw);
    if (value == null) return raw;
    final formatted = value.format();
    if (!formatted.contains('.')) return formatted;
    final trimmed = formatted.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.endsWith('.')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}

class _MarketBand extends StatelessWidget {
  const _MarketBand({required this.asset, required this.strings});

  final AssetDto asset;
  final AssetsStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final background = dark
        ? LifeOSTokens.surfacesSunkenDark
        : LifeOSTokens.surfacesSunkenLight;
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: LifeOSTokens.spaceXs,
        vertical: LifeOSTokens.spaceXs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusDense),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _BandCell(
              label: strings.lowLabel,
              raw: asset.marketValueLow,
              style: theme.textTheme.labelMedium?.copyWith(color: secondary),
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: _BandCell(
              label: strings.medianLabel,
              raw: asset.marketValueMedian,
              highlight: true,
              style: theme.textTheme.titleSmall,
            ),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: _BandCell(
              label: strings.highLabel,
              raw: asset.marketValueHigh,
              style: theme.textTheme.labelMedium?.copyWith(color: secondary),
              alignEnd: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _BandCell extends StatelessWidget {
  const _BandCell({
    required this.label,
    required this.raw,
    required this.style,
    this.highlight = false,
    this.alignEnd = false,
  });

  final String label;
  final String? raw;
  final TextStyle? style;
  final bool highlight;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = ExactDecimal.tryParse(raw);
    final color = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(color: color),
        ),
        const SizedBox(height: LifeOSTokens.space2xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignEnd
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: value == null
              ? Text('—', style: style)
              : AmountText(
                  amount: value,
                  currency: 'EGP',
                  style: highlight
                      ? style?.copyWith(
                          color: theme.colorScheme.primary,
                        )
                      : style,
                ),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final foreground = dark
        ? color
        : Color.alphaBlend(
            LifeOSTokens.textPrimaryLight.withValues(alpha: 0.62),
            color,
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: LifeOSTokens.pillarTintAlpha),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusPill),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.space3xs,
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _SourcePill extends StatelessWidget {
  const _SourcePill({
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final background = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusPill),
            side: BorderSide(color: border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusPill),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: LifeOSTokens.geometryIosMinTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: LifeOSTokens.spaceSm,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.open_in_new, size: 14),
                    const SizedBox(width: LifeOSTokens.space2xs),
                    Text(label, style: theme.textTheme.labelSmall),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.space2xs),
        value,
      ],
    );
  }
}
