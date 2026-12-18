/// 4-Tier Acquisition ROI Card (TASK-402B; Doc 07 §6.3-46, Doc 03 §5.2-10
/// to 13): renders the Value-First Acquisition Waterfall response tier by
/// tier, emphasizing the resolved tier and showing the Module 4 remaining
/// budget indicator when Tier 4 ran.
library;

import 'package:lifeos_app/features/knowledge/domain/knowledge_decimal.dart';
import 'package:lifeos_app/features/knowledge/domain/knowledge_models.dart';
import 'package:lifeos_app/features/knowledge/l10n/knowledge_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The 4-Tier Acquisition ROI Card.
class AcquisitionRoiCard extends StatelessWidget {
  /// Creates the ROI card for [roi].
  const AcquisitionRoiCard({
    required this.roi,
    required this.strings,
    super.key,
  });

  /// Waterfall response view.
  final AcquisitionRoiView roi;

  /// Localized copy.
  final KnowledgeStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final tier = roi.resolvedTier;
    final budgetRemaining = roi.budgetRemaining;
    final budgetCurrency = roi.budgetCurrency;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(strings.roiCardTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.roiResolved(tier),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: LifeOSTokens.pillarKnowledge,
            ),
          ),
          if (roi.ownedHits.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            _TierSection(
              title: strings.tier1Title,
              highlighted: tier == KnowledgeTier.tier1Owned,
              children: [
                for (final hit in roi.ownedHits)
                  _ResultRow(title: hit.item.title, detail: hit.snippet),
              ],
            ),
          ],
          if (roi.subscriptionHits.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            _TierSection(
              title: strings.tier2Title,
              highlighted: tier == KnowledgeTier.tier2ActiveSubscription,
              children: [
                for (final hit in roi.subscriptionHits)
                  _ResultRow(
                    title: hit.courseTitle,
                    meta: strings.tier2HitLine(
                      hit.providerName,
                      KnowledgeAmount.tryParse(hit.cost)?.format() ?? hit.cost,
                      hit.currency,
                    ),
                    detail: hit.url,
                  ),
              ],
            ),
          ],
          if (roi.freeOption != null) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            _TierSection(
              title: strings.tier3Title,
              highlighted: tier == KnowledgeTier.tier3FreeAlternatives,
              children: [
                _ResultRow(
                  title: roi.freeOption!.title,
                  meta: roi.freeOption!.url,
                  detail: roi.freeOption!.snippet,
                ),
              ],
            ),
          ],
          if (roi.paidOption != null) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            _TierSection(
              title: strings.tier4Title,
              highlighted: tier == KnowledgeTier.tier4CheapestPaid,
              children: [
                _ResultRow(
                  title: roi.paidOption!.title,
                  meta: roi.paidOption!.price == null
                      ? roi.paidOption!.url
                      : strings.paidPriceLine(roi.paidOption!.price!),
                  detail: roi.paidOption!.snippet,
                ),
              ],
            ),
          ],
          if (budgetRemaining != null && budgetCurrency != null) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            _BudgetStrip(
              remaining: budgetRemaining,
              currency: budgetCurrency,
              budgetOk: roi.budgetOk ?? true,
              strings: strings,
            ),
          ] else if (roi.paidOption == null &&
              (tier == KnowledgeTier.tier1Owned ||
                  tier == KnowledgeTier.tier2ActiveSubscription)) ...[
            // Only Tiers 1–2 mean the need is already owned or subscribed;
            // a Tier-3 free web alternative is not "already covered"
            // (TASK-402B local review finding 4).
            const SizedBox(height: LifeOSTokens.spaceSm),
            Text(
              strings.noPurchaseNeeded,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _TierSection extends StatelessWidget {
  const _TierSection({
    required this.title,
    required this.highlighted,
    required this.children,
  });

  final String title;
  final bool highlighted;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final border = highlighted
        ? LifeOSTokens.pillarKnowledge
        : dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final background = highlighted
        ? LifeOSTokens.pillarKnowledge.withValues(
            alpha: LifeOSTokens.pillarTintAlpha,
          )
        : Colors.transparent;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(color: border),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: highlighted ? LifeOSTokens.pillarKnowledge : null,
              ),
            ),
            for (final child in children) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.title, this.meta, this.detail});

  final String title;
  final String? meta;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: theme.textTheme.bodyMedium,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (meta != null && meta!.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            meta!,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        if (detail != null && detail!.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            detail!,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

class _BudgetStrip extends StatelessWidget {
  const _BudgetStrip({
    required this.remaining,
    required this.currency,
    required this.budgetOk,
    required this.strings,
  });

  final String remaining;
  final String currency;
  final bool budgetOk;
  final KnowledgeStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Warm Tangerine for the gentle over-budget warning (Doc 01 §3C).
    final accent = budgetOk
        ? LifeOSTokens.statusPositive
        : LifeOSTokens.statusWarning;
    final amount = KnowledgeAmount.tryParse(remaining)?.format() ?? remaining;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: LifeOSTokens.pillarTintAlpha),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(color: accent),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LifeOsTabularText(
              strings.budgetRemaining(amount, currency),
              style: theme.textTheme.bodyMedium,
              maxLines: 2,
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              budgetOk ? strings.budgetWithin : strings.budgetExceeded,
              style: theme.textTheme.bodySmall?.copyWith(color: accent),
            ),
          ],
        ),
      ),
    );
  }
}
