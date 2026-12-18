/// Card 3 of Today Home: the collapsible pending-triage banner (TASK-103B,
/// D8; T-W1-01), grouping AI Supervisor schedule proposals inside the same
/// single card (TASK-502).
library;

import 'package:lifeos_app/features/today/domain/today_items.dart';
import 'package:lifeos_app/features/today/l10n/supervisor_strings.dart';
import 'package:lifeos_app/features/today/l10n/today_strings.dart';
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
    this.onTriageTap,
    super.key,
  });

  /// The pending rows written by the finance/connector modules.
  final List<TriageItem> items;

  /// Pending AI Supervisor schedule proposals grouped inside the banner.
  final int supervisorCount;

  /// Opens the Supervisor proposal / rebalance sheet.
  final VoidCallback? onSupervisorTap;

  /// Opens the full triage surface (finance deep view / sheet).
  final VoidCallback? onTriageTap;

  @override
  State<PendingTriageBanner> createState() => _PendingTriageBannerState();
}

class _PendingTriageBannerState extends State<PendingTriageBanner> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final strings = TodayStrings.of(context);
    final supervisorStrings = SupervisorStrings.of(context);
    final theme = Theme.of(context);
    final total = widget.items.length + widget.supervisorCount;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            child: InkWell(
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
              onTap: () => setState(() => _expanded = !_expanded),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: LifeOSTokens.spaceTouchTarget,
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
                        strings.triageBannerTitle,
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
          ),
          AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : LifeOSTokens.motionStandard,
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional.topStart,
            child: _expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final item in widget.items) _row(context, item),
                      if (widget.supervisorCount > 0)
                        _supervisorRow(context, supervisorStrings),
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
    final onTap = widget.onTriageTap;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: LifeOSTokens.spaceTouchTarget,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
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
          ),
          if (onTap != null)
            Icon(
              Icons.chevron_right,
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
        ],
      ),
    );
    if (onTap == null) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(top: LifeOSTokens.spaceXs),
        child: content,
      );
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: LifeOSTokens.spaceXs),
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
          onTap: onTap,
          child: content,
        ),
      ),
    );
  }

  Widget _supervisorRow(BuildContext context, SupervisorStrings strings) {
    final theme = Theme.of(context);
    final onTap = widget.onSupervisorTap;
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: LifeOSTokens.spaceXs),
      child: Semantics(
        button: onTap != null,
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
                // Material auto-mirrors chevron_right in RTL; never flip it
                // by hand.
                Icon(
                  Icons.chevron_right,
                  color: LifeOsTheme.secondaryText(theme.brightness),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
