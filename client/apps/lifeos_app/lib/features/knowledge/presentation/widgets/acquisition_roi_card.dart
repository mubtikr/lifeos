/// 4-Tier Acquisition ROI Card (TASK-402B; T-P3-02; Doc 07 §6.3-46,
/// Doc 03 §5.2-10 to 13): renders the Value-First Acquisition Waterfall
/// response tier by tier, emphasizing the resolved tier, surfacing every
/// free/paid candidate with link/add actions, the degraded-web notice and the
/// Module 4 remaining budget indicator when Tier 4 ran.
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
    this.onCopyLink,
    this.onAddFreeOption,
    this.onAddPaidOption,
    super.key,
  });

  /// Waterfall response view.
  final AcquisitionRoiView roi;

  /// Localized copy.
  final KnowledgeStrings strings;

  /// Copies a candidate link to the clipboard.
  final ValueChanged<String>? onCopyLink;

  /// Adds one free web candidate to the owned shelf.
  final ValueChanged<FreeOptionView>? onAddFreeOption;

  /// Adds one paid candidate to the owned shelf.
  final ValueChanged<PaidOptionView>? onAddPaidOption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final tier = roi.resolvedTier;
    final budgetRemaining = roi.budgetRemaining;
    final budgetCurrency = roi.budgetCurrency;
    final freeOptions = roi.allFreeOptions;
    final paidOptions = roi.allPaidOptions;
    final reason = roi.resolutionReason?.trim() ?? '';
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
          if (reason.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              reason,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
          if (roi.searchDegraded) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            _DegradedNotice(message: strings.searchDegradedNotice),
          ],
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
                for (var i = 0; i < roi.subscriptionHits.length; i++)
                  _CatalogHitRow(
                    hit: roi.subscriptionHits[i],
                    index: i,
                    strings: strings,
                    onCopyLink: onCopyLink,
                  ),
              ],
            ),
          ],
          if (freeOptions.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            _TierSection(
              title: strings.tier3Title,
              highlighted: tier == KnowledgeTier.tier3FreeAlternatives,
              children: [
                for (var i = 0; i < freeOptions.length; i++)
                  _FreeOptionRow(
                    option: freeOptions[i],
                    index: i,
                    strings: strings,
                    onCopyLink: onCopyLink,
                    onAdd: onAddFreeOption,
                  ),
              ],
            ),
          ],
          if (paidOptions.isNotEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            _TierSection(
              title: strings.tier4Title,
              highlighted: tier == KnowledgeTier.tier4CheapestPaid,
              children: [
                for (var i = 0; i < paidOptions.length; i++)
                  _PaidOptionRow(
                    option: paidOptions[i],
                    index: i,
                    strings: strings,
                    onCopyLink: onCopyLink,
                    onAdd: onAddPaidOption,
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
          ] else if (paidOptions.isEmpty &&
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

class _DegradedNotice extends StatelessWidget {
  const _DegradedNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      key: const ValueKey<String>('roi-degraded-notice'),
      decoration: BoxDecoration(
        color: LifeOSTokens.statusWarning.withValues(
          alpha: LifeOSTokens.pillarTintAlpha,
        ),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(color: LifeOSTokens.statusWarning),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline,
              size: LifeOSTokens.spaceMd,
              color: LifeOSTokens.statusWarning,
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ),
            ),
          ],
        ),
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
  const _ResultRow({
    required this.title,
    this.meta,
    this.detail,
    this.actions = const [],
    this.footnote,
  });

  final String title;
  final String? meta;
  final String? detail;
  final List<Widget> actions;
  final String? footnote;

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
        if (footnote != null && footnote!.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            footnote!,
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            children: actions,
          ),
        ],
      ],
    );
  }
}

class _CatalogHitRow extends StatelessWidget {
  const _CatalogHitRow({
    required this.hit,
    required this.index,
    required this.strings,
    this.onCopyLink,
  });

  final CatalogHitView hit;
  final int index;
  final KnowledgeStrings strings;
  final ValueChanged<String>? onCopyLink;

  @override
  Widget build(BuildContext context) {
    final cost = KnowledgeAmount.tryParse(hit.cost)?.format() ?? hit.cost;
    final url = hit.url?.trim() ?? '';
    return _ResultRow(
      title: hit.courseTitle,
      meta: strings.tier2HitLine(hit.providerName, cost, hit.currency),
      detail: url.isEmpty ? hit.topics.join(' · ') : url,
      actions: [
        if (url.isNotEmpty && onCopyLink != null)
          LifeOsTextButton(
            key: ValueKey<String>('roi-sub-copy-$index'),
            label: strings.copyLink,
            onPressed: () => onCopyLink!(url),
          ),
      ],
    );
  }
}

class _FreeOptionRow extends StatelessWidget {
  const _FreeOptionRow({
    required this.option,
    required this.index,
    required this.strings,
    this.onCopyLink,
    this.onAdd,
  });

  final FreeOptionView option;
  final int index;
  final KnowledgeStrings strings;
  final ValueChanged<String>? onCopyLink;
  final ValueChanged<FreeOptionView>? onAdd;

  @override
  Widget build(BuildContext context) {
    final url = option.url.trim();
    return _ResultRow(
      title: option.title,
      meta: url.isEmpty ? null : url,
      detail: option.snippet,
      footnote: url.isEmpty ? strings.noLinkAvailable : null,
      actions: [
        if (url.isNotEmpty && onCopyLink != null)
          LifeOsTextButton(
            key: ValueKey<String>('roi-free-copy-$index'),
            label: strings.copyLink,
            onPressed: () => onCopyLink!(url),
          ),
        if (onAdd != null)
          LifeOsTextButton(
            key: ValueKey<String>('roi-free-add-$index'),
            label: strings.addToLibrary,
            onPressed: () => onAdd!(option),
          ),
      ],
    );
  }
}

class _PaidOptionRow extends StatelessWidget {
  const _PaidOptionRow({
    required this.option,
    required this.index,
    required this.strings,
    this.onCopyLink,
    this.onAdd,
  });

  final PaidOptionView option;
  final int index;
  final KnowledgeStrings strings;
  final ValueChanged<String>? onCopyLink;
  final ValueChanged<PaidOptionView>? onAdd;

  @override
  Widget build(BuildContext context) {
    final url = option.url.trim();
    final price = option.price?.trim() ?? '';
    final meta = price.isEmpty ? url : strings.paidPriceLine(price);
    return _ResultRow(
      title: option.title,
      meta: meta.isEmpty ? null : meta,
      detail: option.snippet,
      actions: [
        if (url.isNotEmpty && onCopyLink != null)
          LifeOsTextButton(
            key: ValueKey<String>('roi-paid-copy-$index'),
            label: strings.copyLink,
            onPressed: () => onCopyLink!(url),
          ),
        if (onAdd != null)
          LifeOsTextButton(
            key: ValueKey<String>('roi-paid-add-$index'),
            label: strings.addToLibrary,
            onPressed: () => onAdd!(option),
          ),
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
