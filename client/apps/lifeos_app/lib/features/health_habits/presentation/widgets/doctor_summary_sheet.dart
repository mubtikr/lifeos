/// Doctor Summary export sheet (TASK-304B plan §4.8, D12; Doc 03 §3.4-3;
/// T-W3-02 structured localized `format=json&lang` export).
///
/// Renders the server's clinician-ready summary. When the backend returns
/// structured rows (`LabSummaryView.rows`) it shows a localized table
/// (biomarker, panel, value, normal range, tested date) with patient name
/// and generated-at captions; otherwise it falls back to the legacy Markdown
/// body (`bodyMarkdown`, with any duplicate disclaimer stripped). Offers an
/// EN/AR language toggle that re-fetches `?format=json&lang=`, and 1-tap
/// **Copy** / **Share** actions (Clipboard from `flutter/services` — no new
/// package dependency, Doc 09 v3.4 scope discipline).
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/lab_trends_controller.dart';
import 'package:lifeos_app/features/health_habits/domain/lab_trend_models.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/selectable_pill.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Doctor Summary export bottom sheet.
Future<void> showDoctorSummarySheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const DoctorSummarySheet(),
    );

/// The Doctor Summary export sheet body.
class DoctorSummarySheet extends ConsumerStatefulWidget {
  /// Creates the sheet.
  const DoctorSummarySheet({super.key});

  @override
  ConsumerState<DoctorSummarySheet> createState() => _DoctorSummarySheetState();
}

class _DoctorSummarySheetState extends ConsumerState<DoctorSummarySheet> {
  bool _copied = false;

  Future<void> _copy(String text, {bool shared = false}) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    if (ref.read(platformCapabilitiesProvider).canUseTouchHaptics) {
      unawaited(HapticFeedback.lightImpact());
    }
    setState(() => _copied = true);
    if (shared) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(HealthStrings.of(context).doctorSummarySharedSnack),
          ),
        );
    }
  }

  String _plainText(LabSummaryView summary, HealthStrings strings) {
    final buffer = StringBuffer();
    if (summary.hasStructured) {
      if (summary.patientName != null &&
          summary.patientName!.trim().isNotEmpty) {
        buffer.writeln(
          '${strings.doctorSummaryPatientLabel}: '
          '${summary.patientName!.trim()}',
        );
      }
      if (summary.generatedAt != null) {
        buffer.writeln(
          strings.doctorSummaryGeneratedAt(
            _formatMaybeInstant(summary.generatedAt!),
          ),
        );
      }
      buffer.writeln(
        [
          strings.doctorSummaryColBiomarker,
          strings.doctorSummaryColPanel,
          strings.doctorSummaryColValue,
          strings.doctorSummaryColReference,
          strings.doctorSummaryColTested,
        ].join(' | '),
      );
      for (final row in summary.rows) {
        buffer.writeln(
          [
            _rowName(row),
            row.panelName ?? '',
            _valueText(row),
            _referenceText(row),
            if (row.testedAt case final testedAt?)
              _formatMaybeInstant(testedAt),
          ].join(' | '),
        );
      }
      final markdown = summary.bodyMarkdown;
      if (markdown.isNotEmpty) {
        buffer
          ..writeln()
          ..writeln(markdown);
      }
    } else {
      buffer.write(summary.bodyMarkdown);
    }
    final disclaimer = summary.disclaimer.trim();
    if (disclaimer.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln()
        ..write(disclaimer);
    }
    return buffer.toString().trim();
  }

  String _rowName(LabSummaryRow row) {
    final label = row.label?.trim();
    if (label != null && label.isNotEmpty) return label;
    return biomarkerLabel(row.biomarkerKey);
  }

  String _valueText(LabSummaryRow row) {
    final value = row.value?.trim() ?? '';
    final unit = row.unit?.trim() ?? '';
    final parsed = LabNumber.tryParse(value);
    final display = parsed?.formatTrimmed() ?? value;
    if (display.isEmpty) return unit;
    return unit.isEmpty ? display : '$display $unit';
  }

  String _referenceText(LabSummaryRow row) {
    final low = LabNumber.tryParse(row.refLow)?.formatTrimmed() ?? '—';
    final high = LabNumber.tryParse(row.refHigh)?.formatTrimmed() ?? '—';
    if (row.refLow == null && row.refHigh == null) return '—';
    return '$low–$high';
  }

  String _formatMaybeInstant(String raw) {
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return formatShortDate(parsed.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final surface = dark
        ? LifeOSTokens.surfacesSurfaceDark
        : LifeOSTokens.surfacesSurfaceLight;
    final async = ref.watch(labSummaryControllerProvider);
    final state = switch (async) {
      AsyncData<LabSummaryState>(:final value) => value,
      _ => const LabSummaryLoading(),
    };
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadiusDirectional.vertical(
          top: Radius.circular(LifeOSTokens.radiusSheet),
        ),
        border: Border.all(
          color: dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight,
        ),
      ),
      padding: EdgeInsetsDirectional.fromSTEB(
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceSm,
        LifeOSTokens.spaceSm + inset,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.doctorSummaryTitle,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              switch (state) {
                LabSummaryLoading() => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.doctorSummaryLoading,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: LifeOsTheme.secondaryText(theme.brightness),
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceSm),
                    const LoadingShimmer(height: LifeOSTokens.spaceTouchTarget),
                    const SizedBox(height: LifeOSTokens.spaceSm),
                    const LoadingShimmer(),
                  ],
                ),
                LabSummaryError() => ErrorStateView(
                  title: strings.doctorSummaryErrorTitle,
                  message: strings.regimenErrorMessage,
                  retryLabel: strings.retry,
                  onRetry: () =>
                      ref.read(labSummaryControllerProvider.notifier).refresh(),
                ),
                LabSummaryLoaded(
                  :final summary,
                  :final offline,
                  :final language,
                ) =>
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (offline) ...[
                        OfflineBanner(message: strings.offlineBanner),
                        const SizedBox(height: LifeOSTokens.spaceSm),
                      ],
                      Text(
                        strings.doctorSummaryLanguageLabel,
                        style: theme.textTheme.labelMedium,
                      ),
                      const SizedBox(height: LifeOSTokens.spaceXs),
                      Wrap(
                        spacing: LifeOSTokens.spaceXs,
                        runSpacing: LifeOSTokens.spaceXs,
                        children: [
                          SelectablePill(
                            label: 'English',
                            selected: language == 'en',
                            onTap: () => _switchLanguage('en', language),
                          ),
                          SelectablePill(
                            label: 'العربية',
                            selected: language == 'ar',
                            onTap: () => _switchLanguage('ar', language),
                          ),
                        ],
                      ),
                      const SizedBox(height: LifeOSTokens.spaceSm),
                      _SummaryBody(
                        summary: summary,
                        strings: strings,
                        theme: theme,
                        dark: dark,
                        rowName: _rowName,
                        valueText: _valueText,
                        referenceText: _referenceText,
                        formatDate: _formatMaybeInstant,
                      ),
                      const SizedBox(height: LifeOSTokens.spaceSm),
                      Wrap(
                        spacing: LifeOSTokens.spaceXs,
                        runSpacing: LifeOSTokens.spaceXs,
                        children: [
                          LifeOsButton(
                            label: _copied
                                ? strings.doctorSummaryCopied
                                : strings.doctorSummaryCopy,
                            onPressed: () =>
                                _copy(_plainText(summary, strings)),
                          ),
                          LifeOsTextButton(
                            label: strings.doctorSummaryShare,
                            onPressed: () => _copy(
                              _plainText(summary, strings),
                              shared: true,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
              },
              const SizedBox(height: LifeOSTokens.spaceXs),
              LifeOsTextButton(
                label: strings.close,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _switchLanguage(String next, String current) {
    if (next == current) return;
    setState(() => _copied = false);
    unawaited(
      ref.read(labSummaryControllerProvider.notifier).loadLanguage(next),
    );
  }
}

class _SummaryBody extends StatelessWidget {
  const _SummaryBody({
    required this.summary,
    required this.strings,
    required this.theme,
    required this.dark,
    required this.rowName,
    required this.valueText,
    required this.referenceText,
    required this.formatDate,
  });

  final LabSummaryView summary;
  final HealthStrings strings;
  final ThemeData theme;
  final bool dark;
  final String Function(LabSummaryRow) rowName;
  final String Function(LabSummaryRow) valueText;
  final String Function(LabSummaryRow) referenceText;
  final String Function(String) formatDate;

  @override
  Widget build(BuildContext context) {
    final hasBody = summary.bodyMarkdown.isNotEmpty;
    if (!summary.hasStructured && !hasBody) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.doctorSummaryEmptyTitle,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.doctorSummaryEmptyMessage,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
          ),
        ],
      );
    }
    final elevated = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summary.patientName != null &&
            summary.patientName!.trim().isNotEmpty) ...[
          Text(
            '${strings.doctorSummaryPatientLabel}: '
            '${summary.patientName!.trim()}',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        if (summary.generatedAt != null) ...[
          Text(
            strings.doctorSummaryGeneratedAt(
              formatDate(summary.generatedAt!),
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.mutedText(theme.brightness),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        if (summary.hasStructured)
          DecoratedBox(
            decoration: BoxDecoration(
              color: elevated,
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: const {
                  0: FlexColumnWidth(3),
                  1: FlexColumnWidth(2.4),
                  2: FlexColumnWidth(2),
                  3: FlexColumnWidth(2),
                  4: FlexColumnWidth(2.2),
                },
                children: [
                  TableRow(
                    children: [
                      _header(strings.doctorSummaryColBiomarker),
                      _header(strings.doctorSummaryColPanel),
                      _header(strings.doctorSummaryColValue),
                      _header(strings.doctorSummaryColReference),
                      _header(strings.doctorSummaryColTested),
                    ],
                  ),
                  for (final row in summary.rows)
                    TableRow(
                      children: [
                        _cell(
                          rowName(row),
                          style: theme.textTheme.bodySmall,
                        ),
                        _cell(
                          row.panelName ?? '—',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: LifeOsTheme.secondaryText(theme.brightness),
                          ),
                        ),
                        _cell(
                          valueText(row),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: row.isOutOfRange
                                ? (dark
                                      ? LifeOSTokens.statusUrgent
                                      : LifeOSTokens.textPrimaryLight)
                                : null,
                            fontWeight: row.isOutOfRange
                                ? FontWeight.w600
                                : null,
                          ),
                        ),
                        _cell(
                          referenceText(row),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: LifeOsTheme.secondaryText(theme.brightness),
                          ),
                        ),
                        _cell(
                          row.testedAt == null
                              ? '—'
                              : formatDate(row.testedAt!),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: LifeOsTheme.mutedText(theme.brightness),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        if (hasBody) ...[
          if (summary.hasStructured)
            const SizedBox(height: LifeOSTokens.spaceSm),
          DecoratedBox(
            decoration: BoxDecoration(
              color: elevated,
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              child: SelectableText(
                summary.bodyMarkdown,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ),
        ],
        if (summary.disclaimer.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            summary.disclaimer,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.mutedText(theme.brightness),
            ),
          ),
        ],
      ],
    );
  }

  Widget _header(String label) => Padding(
    padding: const EdgeInsetsDirectional.only(
      bottom: LifeOSTokens.spaceXs,
      end: LifeOSTokens.spaceXs / 2,
    ),
    child: Text(
      label,
      style: theme.textTheme.labelSmall?.copyWith(
        color: LifeOsTheme.secondaryText(theme.brightness),
      ),
    ),
  );

  Widget _cell(String text, {TextStyle? style}) => Padding(
    padding: const EdgeInsetsDirectional.only(
      bottom: LifeOSTokens.spaceXs,
      end: LifeOSTokens.spaceXs / 2,
    ),
    child: Text(text, style: style ?? theme.textTheme.bodySmall),
  );
}
