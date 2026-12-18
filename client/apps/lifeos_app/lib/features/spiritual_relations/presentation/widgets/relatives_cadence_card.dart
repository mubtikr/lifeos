/// Relatives Cadence list (Silat al-Rahim; Doc 01 §5-21.3, Doc 02 §6.3,
/// TASK-401): breach-first cadence rows with Green/Amber/Rose badges, one-tap
/// interaction logging and the add-relative action.
library;

import 'package:lifeos_app/features/spiritual_relations/domain/spiritual_models.dart';
import 'package:lifeos_app/features/spiritual_relations/l10n/spiritual_relations_strings.dart';
import 'package:lifeos_app/features/spiritual_relations/presentation/widgets/cadence_badge.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Card listing every relative contact with its computed floor status.
class RelativesCadenceCard extends StatelessWidget {
  /// Creates the cadence card.
  const RelativesCadenceCard({
    required this.entries,
    required this.strings,
    required this.onLogInteraction,
    required this.onAddRelative,
    this.onOpenBrief,
    super.key,
  });

  /// Cadence rows, breached first.
  final List<CadenceEntry> entries;

  /// Localized copy.
  final SpiritualRelationsStrings strings;

  /// Opens the interaction-log sheet for the tapped row.
  final ValueChanged<CadenceEntry> onLogInteraction;

  /// Opens the add-relative sheet.
  final VoidCallback onAddRelative;

  /// Opens the 3-line pre-meeting HUD brief for the tapped row, when provided.
  final ValueChanged<CadenceEntry>? onOpenBrief;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(strings.relationsTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (entries.isEmpty)
            Text(
              strings.relationsEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            )
          else
            for (final entry in entries)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: LifeOSTokens.spaceXs,
                ),
                child: _CadenceRow(
                  entry: entry,
                  strings: strings,
                  onLogInteraction: () => onLogInteraction(entry),
                  onOpenBrief: onOpenBrief == null
                      ? null
                      : () => onOpenBrief!(entry),
                ),
              ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextButton(
            label: strings.addRelative,
            onPressed: onAddRelative,
          ),
        ],
      ),
    );
  }
}

class _CadenceRow extends StatelessWidget {
  const _CadenceRow({
    required this.entry,
    required this.strings,
    required this.onLogInteraction,
    this.onOpenBrief,
  });

  final CadenceEntry entry;
  final SpiritualRelationsStrings strings;
  final VoidCallback onLogInteraction;
  final VoidCallback? onOpenBrief;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contact = entry.contact;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              children: [
                Text(contact.name, style: theme.textTheme.titleSmall),
                CadenceBadge(
                  status: entry.status,
                  label: strings.cadenceStatusLabel(entry.status),
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs / 2,
              children: [
                Text(
                  strings.ringLabel(contact.ring),
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                ),
                if (entry.status == CadenceStatus.breached)
                  LifeOsTabularText(
                    strings.daysOverdue(entry.daysOverdue),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.brightness == Brightness.dark
                          ? LifeOSTokens.pillarFamily
                          : LifeOSTokens.textPrimaryLight,
                    ),
                  )
                else if (contact.cadenceDays == null)
                  Text(
                    strings.cadenceUnset,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                  ),
              ],
            ),
            if (contact.notes != null && contact.notes!.isNotEmpty) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                contact.notes!,
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ],
            LifeOsTextButton(
              label: strings.logInteractionAction,
              onPressed: onLogInteraction,
            ),
            if (onOpenBrief != null)
              LifeOsTextButton(
                key: ValueKey<String>('relative-brief-${contact.id}'),
                label: strings.briefAction,
                leadingIcon: Icons.contact_page_outlined,
                onPressed: onOpenBrief,
              ),
          ],
        ),
      ),
    );
  }
}
