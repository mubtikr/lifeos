/// Doctor Summary export sheet (TASK-304B plan §4.8, D12; Doc 03 §3.4-3).
///
/// Renders the server's clinician-ready Markdown summary
/// (`GET /api/v1/health/labs/summary`) with its own disclaimer string and a
/// 1-tap **Copy summary** action (Clipboard from `flutter/services` — no new
/// package dependency, Doc 09 v3.4 scope discipline).
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/health_habits/application/lab_trends_controller.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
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

  Future<void> _copy(String markdown, String disclaimer) async {
    final text = disclaimer.isEmpty ? markdown : '$markdown\n\n$disclaimer';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    if (ref.read(platformCapabilitiesProvider).canUseTouchHaptics) {
      unawaited(HapticFeedback.lightImpact());
    }
    setState(() => _copied = true);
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
                LabSummaryLoaded(:final summary, :final offline) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (offline) ...[
                      OfflineBanner(message: strings.offlineBanner),
                      const SizedBox(height: LifeOSTokens.spaceSm),
                    ],
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: dark
                            ? LifeOSTokens.surfacesElevatedDark
                            : LifeOSTokens.surfacesElevatedLight,
                        borderRadius: BorderRadius.circular(
                          LifeOSTokens.radiusCardIos,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.all(
                          LifeOSTokens.spaceSm,
                        ),
                        child: Text(
                          summary.markdown,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ),
                    if (summary.disclaimer.isNotEmpty) ...[
                      const SizedBox(height: LifeOSTokens.spaceSm),
                      Text(
                        summary.disclaimer,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: LifeOsTheme.mutedText(theme.brightness),
                        ),
                      ),
                    ],
                    const SizedBox(height: LifeOSTokens.spaceSm),
                    LifeOsButton(
                      label: _copied
                          ? strings.doctorSummaryCopied
                          : strings.doctorSummaryCopy,
                      onPressed: () =>
                          _copy(summary.markdown, summary.disclaimer),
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
}
