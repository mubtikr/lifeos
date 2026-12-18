/// Lab panels & Doctor Summary trend cards (TASK-304B plan §4.8, D10/D12;
/// Doc 03 §3.4-3, Doc 07 §6.7-61).
library;

import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/lab_trend_chart.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Lab biomarker trend cards plus the Doctor Summary entry.
class LabTrendsCard extends StatelessWidget {
  /// Creates the lab trends card.
  const LabTrendsCard({
    required this.face,
    required this.series,
    required this.labs,
    required this.onAdd,
    required this.onEditLab,
    required this.onDeleteLab,
    required this.onSummary,
    required this.onRetry,
    super.key,
  });

  /// Current card face (an error face when labs failed and nothing cached).
  final HealthCardFace face;

  /// Ordered series per biomarker.
  final List<LabSeries> series;

  /// Flat lab rows ordered newest first (used for edit/delete actions).
  final List<LabResultView> labs;

  /// Opens the Add lab result sheet.
  final VoidCallback onAdd;

  /// Opens the edit sheet for an existing lab result.
  final ValueChanged<LabResultView> onEditLab;

  /// Deletes an existing lab result after confirmation.
  final ValueChanged<LabResultView> onDeleteLab;

  /// Opens the Doctor Summary export sheet.
  final VoidCallback onSummary;

  /// Retry handler for the error face.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.labsTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          switch (face) {
            HealthCardFace.loading => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
                SizedBox(height: LifeOSTokens.spaceXs),
                LoadingShimmer(),
              ],
            ),
            HealthCardFace.error => ErrorStateView(
              title: strings.labsErrorTitle,
              message: strings.regimenErrorMessage,
              retryLabel: strings.retry,
              onRetry: onRetry,
            ),
            HealthCardFace.empty => EmptyStateView(
              title: strings.labsEmptyTitle,
              message: strings.labsEmptyMessage,
              actionLabel: strings.labsAddCta,
              onAction: onAdd,
              primary: false,
            ),
            HealthCardFace.populated || HealthCardFace.offline =>
              series.isEmpty
                  ? EmptyStateView(
                      title: strings.labsEmptyTitle,
                      message: strings.labsEmptyMessage,
                      actionLabel: strings.labsAddCta,
                      onAction: onAdd,
                      primary: false,
                    )
                  : _seriesList(context, strings),
          },
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextButton(
            label: strings.doctorSummaryCta,
            onPressed: onSummary,
          ),
        ],
      ),
    );
  }

  Widget _seriesList(BuildContext context, HealthStrings strings) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < series.length; i++) ...[
          _SeriesBlock(
            series: series[i],
            latestLab: _latestLabFor(series[i].biomarkerKey),
            previousValue: series[i].previous?.value,
            onEditLab: onEditLab,
            onDeleteLab: onDeleteLab,
            strings: strings,
            theme: theme,
          ),
          if (i < series.length - 1)
            const SizedBox(height: LifeOSTokens.spaceSm),
        ],
      ],
    );
  }

  LabResultView? _latestLabFor(String biomarkerKey) {
    for (final lab in labs) {
      if (lab.biomarkerKey == biomarkerKey) return lab;
    }
    return null;
  }
}

class _SeriesBlock extends StatelessWidget {
  const _SeriesBlock({
    required this.series,
    required this.latestLab,
    required this.previousValue,
    required this.onEditLab,
    required this.onDeleteLab,
    required this.strings,
    required this.theme,
  });

  final LabSeries series;
  final LabResultView? latestLab;
  final LabNumber? previousValue;
  final ValueChanged<LabResultView> onEditLab;
  final ValueChanged<LabResultView> onDeleteLab;
  final HealthStrings strings;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final name = biomarkerLabel(series.biomarkerKey);
    final latest = series.latest;
    final unit = series.unit ?? '';
    final valueText = latest == null ? '—' : latest.value.formatTrimmed();
    final unitSuffix = unit.isEmpty ? '' : ' $unit';
    final outOfRange = series.outOfRange;
    final rangeText =
        '${series.refLow?.formatTrimmed() ?? '—'}–'
        '${series.refHigh?.formatTrimmed() ?? '—'}$unitSuffix';
    final delta = series.delta;
    final deltaText = delta == null
        ? null
        : delta.isNegative
        ? delta.formatTrimmed()
        : '+${delta.formatTrimmed()}';
    final stateLabel = switch (outOfRange) {
      true => strings.labOutOfRange,
      false => strings.labInRange,
      null => '',
    };
    final semantics = strings.labTrendSemantics(
      name,
      valueText,
      unitSuffix.trim(),
      stateLabel.isEmpty ? strings.labReferenceRange(rangeText) : stateLabel,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        border: Border.all(
          color: theme.brightness == Brightness.dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(name, style: theme.textTheme.titleSmall),
                if (outOfRange ?? false)
                  _RangePill(
                    label: strings.labOutOfRange,
                    color: LifeOSTokens.statusUrgent,
                  )
                else if (!(outOfRange ?? true))
                  _RangePill(
                    label: strings.labInRange,
                    color: LifeOSTokens.statusPositive,
                  ),
                LifeOsTabularText(
                  '$valueText$unitSuffix',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
            const SizedBox(height: LifeOSTokens.spaceXs),
            LifeOsTabularText(
              strings.labReferenceRange(rangeText),
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
            if (deltaText != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              LifeOsTabularText(
                strings.labDelta(deltaText),
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ],
            if (series.nextDueDate != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              LifeOsTabularText(
                strings.labNextDue(formatShortDate(series.nextDueDate!)),
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
            if (latestLab?.testedAt != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              LifeOsTabularText(
                strings.labTestedLabel(
                  formatShortDate(latestLab!.testedAt!),
                ),
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
            if (previousValue != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              LifeOsTabularText(
                '${strings.labPreviousLabel}: '
                '${previousValue!.formatTrimmed()}$unitSuffix',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
            if (latestLab?.notes?.trim().isNotEmpty ?? false) ...[
              const SizedBox(height: LifeOSTokens.spaceXs / 2),
              Text(
                '${strings.labNotesLabel}: ${latestLab!.notes!.trim()}',
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ],
            if (series.points.isNotEmpty) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              LabTrendChart(series: series, semanticsLabel: semantics),
            ],
            if (latestLab != null) ...[
              const SizedBox(height: LifeOSTokens.spaceXs),
              Wrap(
                spacing: LifeOSTokens.spaceXs,
                runSpacing: LifeOSTokens.spaceXs,
                children: [
                  LifeOsTextButton(
                    label: strings.editCta,
                    onPressed: () => onEditLab(latestLab!),
                  ),
                  LifeOsTextButton(
                    label: strings.deleteCta,
                    onPressed: () => onDeleteLab(latestLab!),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RangePill extends StatelessWidget {
  const _RangePill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: LifeOSTokens.pillarTintAlpha),
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
        border: Border.all(color: color),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.brightness == Brightness.dark
                ? color
                : LifeOSTokens.textPrimaryLight,
          ),
        ),
      ),
    );
  }
}
