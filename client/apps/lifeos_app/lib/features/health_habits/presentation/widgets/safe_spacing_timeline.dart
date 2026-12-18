/// 24-hour Safe Spacing Timeline (TASK-304B plan D9, Doc 07 §6.7-61,
/// Doc 03 §3.4-2).
///
/// A calm CustomPainter rail from 00:00 to 24:00: Vitality Emerald bars for
/// fasted coffee/meal buffers, Warm Tangerine (`statusWarning`) / Coral
/// Crimson (`statusUrgent`) bands for absorption conflicts, and direct text
/// labels below so state is never conveyed by color alone (ui-ux-pro-max
/// chart guidance). Wrapped in a `RepaintBoundary` with a `Semantics` summary.
library;

import 'package:lifeos_app/features/health_habits/domain/regimen_buffer.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_format.dart';
import 'package:lifeos_app/features/health_habits/domain/regimen_models.dart';
import 'package:lifeos_app/features/health_habits/l10n/health_strings.dart';
import 'package:lifeos_app/features/health_habits/presentation/widgets/health_card_face.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The card wrapping the 24-hour spacing timeline.
class SafeSpacingTimelineCard extends StatefulWidget {
  /// Creates the card.
  const SafeSpacingTimelineCard({
    required this.face,
    required this.stack,
    required this.onRetry,
    super.key,
  });

  /// Current card face.
  final HealthCardFace face;

  /// The day stack (slots + conflicts).
  final DayStackView stack;

  /// Retry handler for the error face.
  final VoidCallback onRetry;

  @override
  State<SafeSpacingTimelineCard> createState() =>
      _SafeSpacingTimelineCardState();
}

class _SafeSpacingTimelineCardState extends State<SafeSpacingTimelineCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final face = widget.face;
    final canCollapse =
        face == HealthCardFace.populated || face == HealthCardFace.offline;
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                strings.spacingTimelineTitle,
                style: theme.textTheme.titleMedium,
              ),
              if (canCollapse)
                LifeOsTextButton(
                  label: _expanded
                      ? strings.timelineHide
                      : strings.timelineShow,
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          switch (face) {
            HealthCardFace.loading => const LoadingShimmer(
              height: LifeOSTokens.spaceXl,
            ),
            HealthCardFace.error => ErrorStateView(
              title: strings.conflictErrorTitle,
              message: strings.regimenErrorMessage,
              retryLabel: strings.retry,
              onRetry: widget.onRetry,
            ),
            HealthCardFace.empty => Text(
              strings.noConflictsTitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
            HealthCardFace.populated || HealthCardFace.offline =>
              _expanded
                  ? SafeSpacingTimeline(stack: widget.stack)
                  : const SizedBox.shrink(),
          },
        ],
      ),
    );
  }
}

/// The painted 24-hour rail plus its direct text legend.
class SafeSpacingTimeline extends StatelessWidget {
  /// Creates the timeline for [stack].
  const SafeSpacingTimeline({required this.stack, this.now, super.key});

  /// The day stack.
  final DayStackView stack;

  /// Fixed clock for tests/goldens; wall clock when null.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final strings = HealthStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final reference = now ?? DateTime.now();
    final nowMinute = (reference.hour * 60 + reference.minute).toDouble().clamp(
      0,
      1440,
    );
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);

    final ticks = <_TimelineTick>[];
    final bands = <_TimelineBand>[];
    for (final slot in stack.slots) {
      final at = slot.scheduledFor;
      if (at == null) continue;
      final minute = _minuteOfDay(at);
      ticks.add(
        _TimelineTick(
          minute: minute,
          color: slot.status == DoseStatus.pending
              ? (slot.isFasted
                    ? LifeOSTokens.pillarHealth
                    : (dark
                          ? LifeOSTokens.textPrimaryDark
                          : LifeOSTokens.textPrimaryLight))
              : muted,
        ),
      );
      if (slot.isFasted) {
        final takenAt = slot.takenAt;
        final buffer = effectiveFastedBufferMinutes(slot.fastedBufferMin);
        if (takenAt != null) {
          final safeAt = fastedSafeAt(
            takenAt: takenAt,
            fastedBufferMin: slot.fastedBufferMin,
          );
          bands.add(
            _TimelineBand(
              start: _minuteOfDay(takenAt),
              end: _minuteOfDay(safeAt),
              color: LifeOSTokens.pillarHealth,
              fillAlpha: LifeOSTokens.pillarTintAlpha,
            ),
          );
        } else {
          bands.add(
            _TimelineBand(
              start: minute,
              end: (minute + buffer).clamp(0, 1440).toDouble(),
              color: LifeOSTokens.pillarHealth,
              fillAlpha: LifeOSTokens.pillarTintAlpha,
            ),
          );
        }
      }
    }
    for (final conflict in stack.conflicts) {
      final safeFrom = conflict.safeFrom;
      if (safeFrom == null) continue;
      final slot = stack.slotFor(conflict.fastedRegimenId);
      final start = slot?.takenAt ?? slot?.scheduledFor;
      final critical = stack.isCriticalConflict(conflict);
      final color = critical
          ? LifeOSTokens.statusUrgent
          : LifeOSTokens.statusWarning;
      final end = _minuteOfDay(safeFrom);
      bands.add(
        _TimelineBand(
          start: start == null
              ? (end - conflict.requiredGapMinutes).clamp(0, 1440).toDouble()
              : _minuteOfDay(start),
          end: end,
          color: color,
          fillAlpha: LifeOSTokens.pillarTintAlpha,
        ),
      );
    }

    final summary = strings.spacingTimelineSemantics(stack.conflicts.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          container: true,
          label: summary,
          child: RepaintBoundary(
            child: SizedBox(
              height: LifeOSTokens.spaceXl + LifeOSTokens.spaceXs,
              width: double.infinity,
              child: CustomPaint(
                painter: _SpacingTimelinePainter(
                  ticks: ticks,
                  bands: bands,
                  nowMinute: nowMinute.toDouble(),
                  trackColor: dark
                      ? LifeOSTokens.surfacesBorderSubtleDark
                      : LifeOSTokens.surfacesBorderSubtleLight,
                  nowColor: LifeOSTokens.pillarHighlight,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        // Direct labels: every tick and band has readable text (never
        // hue-only).
        for (final slot in stack.slots)
          if (slot.scheduledFor != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs / 2,
              ),
              child: Row(
                children: [
                  _Dot(
                    color: slot.status == DoseStatus.pending
                        ? (slot.isFasted
                              ? LifeOSTokens.pillarHealth
                              : secondary)
                        : muted,
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: LifeOsTabularText(
                      strings.spacingWindowLabel(
                        slot.name,
                        formatClock(slot.scheduledFor!),
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        for (final conflict in stack.conflicts) ...[
          _LabelRow(
            color: stack.isCriticalConflict(conflict)
                ? LifeOSTokens.statusUrgent
                : LifeOSTokens.statusWarning,
            text:
                '${strings.conflictHeadline(
                  conflict.fastedRegimenName,
                  conflict.conflictingRegimenName,
                )} · ${strings.requiredGapLabel(
                  conflict.requiredGapMinutes,
                )}',
          ),
        ],
      ],
    );
  }

  static double _minuteOfDay(DateTime at) =>
      (at.hour * 60 + at.minute).toDouble().clamp(0, 1440);
}

class _LabelRow extends StatelessWidget {
  const _LabelRow({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        bottom: LifeOSTokens.spaceXs / 2,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Dot(color: color),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: LifeOSTokens.spaceXs,
      height: LifeOSTokens.spaceXs,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}

class _TimelineTick {
  const _TimelineTick({required this.minute, required this.color});

  final double minute;
  final Color color;
}

class _TimelineBand {
  const _TimelineBand({
    required this.start,
    required this.end,
    required this.color,
    required this.fillAlpha,
  });

  final double start;
  final double end;
  final Color color;
  final double fillAlpha;
}

class _SpacingTimelinePainter extends CustomPainter {
  const _SpacingTimelinePainter({
    required this.ticks,
    required this.bands,
    required this.nowMinute,
    required this.trackColor,
    required this.nowColor,
  });

  final List<_TimelineTick> ticks;
  final List<_TimelineBand> bands;
  final double nowMinute;
  final Color trackColor;
  final Color nowColor;

  @override
  void paint(Canvas canvas, Size size) {
    const horizontal = LifeOSTokens.spaceSm;
    final width = size.width - horizontal * 2;
    if (width <= 0) return;
    final centerY = size.height / 2;
    const trackHeight = LifeOSTokens.spaceXs / 2;
    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        horizontal,
        centerY - trackHeight / 2,
        width,
        trackHeight,
      ),
      const Radius.circular(trackHeight / 2),
    );
    canvas.drawRRect(trackRect, Paint()..color = trackColor);

    double xFor(double minute) =>
        horizontal + (minute.clamp(0, 1440) / 1440) * width;

    for (final band in bands) {
      final startX = xFor(band.start);
      final endX = xFor(band.end);
      if (endX <= startX) continue;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          startX,
          centerY - trackHeight,
          endX,
          centerY + trackHeight,
        ),
        const Radius.circular(trackHeight),
      );
      canvas
        ..drawRRect(
          rect,
          Paint()..color = band.color.withValues(alpha: band.fillAlpha),
        )
        ..drawRRect(
          rect,
          Paint()
            ..color = band.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
    }

    const tickRadius = LifeOSTokens.spaceXs / 2;
    for (final tick in ticks) {
      canvas.drawCircle(
        Offset(xFor(tick.minute), centerY),
        tickRadius,
        Paint()..color = tick.color,
      );
    }

    // "Now" marker.
    final nowX = xFor(nowMinute);
    final nowPaint = Paint()
      ..color = nowColor
      ..strokeWidth = 2;
    canvas
      ..drawLine(
        Offset(nowX, centerY - trackHeight * 2),
        Offset(nowX, centerY + trackHeight * 2),
        nowPaint,
      )
      ..drawCircle(Offset(nowX, centerY), tickRadius + 1, nowPaint);
  }

  @override
  bool shouldRepaint(covariant _SpacingTimelinePainter oldDelegate) =>
      oldDelegate.ticks != ticks ||
      oldDelegate.bands != bands ||
      oldDelegate.nowMinute != nowMinute ||
      oldDelegate.trackColor != trackColor;
}
