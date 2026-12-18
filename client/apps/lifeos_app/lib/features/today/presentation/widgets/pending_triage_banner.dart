/// Card 3 of Today Home: the collapsible pending-triage banner (TASK-103B,
/// D8; Doc 01 §5-17.3), now also grouping AI Supervisor schedule proposals
/// inside the same single card (TASK-502; Doc 01 §5-17.3 "strictly keeping the
/// 4-card Home cap intact by grouping proposals inside the single collapsible
/// Triage sheet").
///
/// Rendered only while rows exist, so a quiet day keeps three cards and the
/// cap of four above-the-fold cards is never at risk (Doc 01 §8-13).
library;

import 'package:lifeos_app/features/today/domain/today_items.dart';
import 'package:lifeos_app/features/today/l10n/supervisor_strings.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The collapsible triage banner.
class PendingTriageBanner extends StatefulWidget {
  /// Creates the banner with at least one row in [items] or a positive
  /// [supervisorCount].
  const PendingTriageBanner({
    required this.items,
    this.supervisorCount = 0,
    this.onSupervisorTap,
    super.key,
  });

  /// The pending rows written by the finance/connector modules.
  final List<TriageItem> items;

  /// Pending AI Supervisor schedule proposals grouped inside the banner.
  final int supervisorCount;

  /// Opens the Supervisor proposal / rebalance sheet.
  final VoidCallback? onSupervisorTap;

  @override
  State<PendingTriageBanner> createState() => _PendingTriageBannerState();
}

class _PendingTriageBannerState extends State<PendingTriageBanner> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final strings = SupervisorStrings.of(context);
    final theme = Theme.of(context);
    final total = widget.items.length + widget.supervisorCount;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: LifeOSTokens.spaceXs,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Text(
                      l10n.triageBannerTitle,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  LifeOsTabularText(
                    '$total',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: LifeOsTheme.secondaryText(theme.brightness),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: LifeOSTokens.motionStandard,
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.topStart,
            child: _expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final item in widget.items) _row(context, item),
                      if (widget.supervisorCount > 0)
                        _supervisorRow(context, strings),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, TriageItem item) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: LifeOSTokens.spaceXs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.title, style: theme.textTheme.bodyMedium),
          if (item.detail != null)
            Text(
              item.detail!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.mutedText(theme.brightness),
              ),
            ),
        ],
      ),
    );
  }

  Widget _supervisorRow(BuildContext context, SupervisorStrings strings) {
    final theme = Theme.of(context);
    final onTap = widget.onSupervisorTap;
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: LifeOSTokens.spaceXs),
      child: InkWell(
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: LifeOSTokens.spaceTouchTarget,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.event_available_outlined,
                size: LifeOSTokens.spaceSm,
                color: LifeOSTokens.pillarHighlight,
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Text(
                  strings.supervisorSummary(widget.supervisorCount),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
