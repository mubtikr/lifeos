/// Live MCP Goal Progress Card (TASK-504B, Doc 01 / Doc 03 §4).
///
/// Shows the progress ring, historical sparkline, System 2 bottleneck
/// diagnostic and the one-tap Run Deep Analysis action. The card is shared by
/// the MCP hub goal-sensor list and Future Self.
library;

import 'dart:math' as math;

import 'package:api_client/api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/mcp_hub/application/mcp_hub_controller.dart';
import 'package:lifeos_app/features/mcp_hub/domain/mcp_hub_models.dart';
import 'package:lifeos_app/features/mcp_hub/l10n/mcp_hub_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Full live progress card for one bound goal.
class McpGoalProgressCard extends ConsumerStatefulWidget {
  /// Creates a live progress card.
  const McpGoalProgressCard({
    required this.progress,
    this.onRemove,
    this.onRunDeepAnalysis,
    super.key,
  });

  /// Progress payload from `GET /mcp/goal-bindings/{id}/progress`.
  final McpGoalProgressDto progress;

  /// Optional unbind action shown in the card header.
  final VoidCallback? onRemove;

  /// Optional analysis override; defaults to the hub controller action.
  final Future<String> Function()? onRunDeepAnalysis;

  @override
  ConsumerState<McpGoalProgressCard> createState() =>
      _McpGoalProgressCardState();
}

class _McpGoalProgressCardState extends ConsumerState<McpGoalProgressCard> {
  bool _analyzing = false;
  String? _analysis;
  bool _analysisFailed = false;

  @override
  void didUpdateWidget(covariant McpGoalProgressCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress.binding.id != widget.progress.binding.id) {
      _analysis = null;
      _analysisFailed = false;
      _analyzing = false;
    }
  }

  Future<void> _runAnalysis() async {
    if (_analyzing) return;
    setState(() {
      _analyzing = true;
      _analysisFailed = false;
    });
    try {
      final runner = widget.onRunDeepAnalysis;
      final text = runner != null
          ? await runner()
          : await ref
                .read(mcpHubControllerProvider.notifier)
                .runDeepAnalysis(widget.progress);
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _analysis = text;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _analysisFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = McpHubStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final progress = widget.progress;
    final binding = progress.binding;
    final percent = metricProgressPercent(
      current: progress.metricCurrent,
      target: progress.metricTarget,
    );
    final ratio = metricProgressRatio(
      current: progress.metricCurrent,
      target: progress.metricTarget,
    );
    final snapshots = progress.snapshots;
    final divider = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final diagnosis = _diagnosis(strings, progress.diagnostic);
    final diagnosisColor = switch (diagnosis.tone) {
      LifeOsTagTone.positive => LifeOsTheme.statusText(
        theme.brightness,
        'positive',
      ),
      LifeOsTagTone.warning => LifeOsTheme.statusText(
        theme.brightness,
        'warning',
      ),
      LifeOsTagTone.urgent => LifeOsTheme.statusText(
        theme.brightness,
        'urgent',
      ),
      _ => LifeOsTheme.infoText(theme.brightness),
    };

    return LifeOsSurface(
      key: ValueKey<String>('mcp-progress-card-${binding.id}'),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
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
                      strings.progressCaption,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.space2xs),
                    Text(
                      binding.goalTitle,
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: LifeOSTokens.space2xs),
                    Text(
                      '${progress.serverName} · ${binding.metricTool}',
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (widget.onRemove != null)
                IconButton(
                  key: ValueKey<String>('mcp-delete-binding-${binding.id}'),
                  tooltip: strings.deleteBinding,
                  onPressed: widget.onRemove,
                  icon: const Icon(Icons.link_off_outlined, size: 20),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Row(
            children: [
              Semantics(
                label: strings.progressSemantics(percent),
                child: ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: LifeOSTokens.spaceXl * 2,
                    child: CustomPaint(
                      painter: _ProgressRingPainter(
                        ratio: ratio,
                        progressColor: LifeOSTokens.pillarFinance,
                        trackColor: divider,
                      ),
                      child: Center(
                        child: LifeOsTabularText(
                          '$percent%',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.currentLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                    LifeOsTabularText(
                      formatMetricValue(progress.metricCurrent),
                      style: theme.textTheme.headlineSmall,
                      maxLines: 1,
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    Text(
                      strings.targetLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                    LifeOsTabularText(
                      progress.metricTarget == null
                          ? strings.noTarget
                          : formatMetricValue(progress.metricTarget),
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                    ),
                    if (progress.delta7d != null) ...[
                      const SizedBox(height: LifeOSTokens.spaceXs),
                      Text(
                        strings.delta7d(formatSignedDelta(progress.delta7d)),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: secondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          _SparklineBlock(
            snapshots: snapshots,
            strings: strings,
            lineColor: LifeOSTokens.pillarFinance,
            trackColor: divider,
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Container(
            width: double.infinity,
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            decoration: BoxDecoration(
              color: dark
                  ? LifeOSTokens.surfacesSunkenDark
                  : LifeOSTokens.surfacesSunkenLight,
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
              border: Border.all(color: divider),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(diagnosis.icon, size: 20, color: diagnosisColor),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.diagnosticTitle,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: secondary,
                        ),
                      ),
                      const SizedBox(height: LifeOSTokens.space2xs),
                      Text(
                        diagnosis.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: diagnosisColor,
                        ),
                      ),
                      const SizedBox(height: LifeOSTokens.space2xs),
                      Text(
                        diagnosis.message,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (progress.daysSinceLastPoll != null) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Row(
              children: [
                Icon(Icons.schedule_outlined, size: 14, color: muted),
                const SizedBox(width: LifeOSTokens.space2xs),
                Expanded(
                  child: Text(
                    progress.daysSinceLastPoll! <= 0
                        ? strings.updatedToday
                        : strings.updatedDaysAgo(progress.daysSinceLastPoll!),
                    style: theme.textTheme.labelSmall?.copyWith(color: muted),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: LifeOSTokens.spaceSm),
          LifeOsButton(
            key: const ValueKey<String>('mcp-run-deep-analysis'),
            label: _analyzing ? strings.analyzing : strings.runDeepAnalysis,
            leadingIcon: Icons.auto_awesome_outlined,
            isLoading: _analyzing,
            onPressed: _analyzing ? null : _runAnalysis,
          ),
          if (_analysisFailed) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.analysisFailed,
              key: const ValueKey<String>('mcp-analysis-error'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: LifeOsTheme.destructiveText(theme.brightness),
              ),
            ),
          ],
          if (_analysis != null) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            Container(
              key: const ValueKey<String>('mcp-analysis-result'),
              width: double.infinity,
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              decoration: BoxDecoration(
                color: dark
                    ? LifeOSTokens.surfacesSunkenDark
                    : LifeOSTokens.surfacesSunkenLight,
                borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
                border: Border.all(color: divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.analysisResultTitle,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.space2xs),
                  Text(_analysis!, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  _Diagnosis _diagnosis(McpHubStrings strings, String code) => switch (code) {
    'no_data' => _Diagnosis(
      title: strings.diagNoDataTitle,
      message: strings.diagNoDataMessage,
      tone: LifeOsTagTone.neutral,
      icon: Icons.radar_outlined,
    ),
    'target_reached' => _Diagnosis(
      title: strings.diagTargetReachedTitle,
      message: strings.diagTargetReachedMessage,
      tone: LifeOsTagTone.positive,
      icon: Icons.emoji_events_outlined,
    ),
    'regressing' => _Diagnosis(
      title: strings.diagRegressingTitle,
      message: strings.diagRegressingMessage,
      tone: LifeOsTagTone.warning,
      icon: Icons.trending_down_outlined,
    ),
    'stalled' => _Diagnosis(
      title: strings.diagStalledTitle,
      message: strings.diagStalledMessage,
      tone: LifeOsTagTone.warning,
      icon: Icons.hourglass_bottom_outlined,
    ),
    'building' => _Diagnosis(
      title: strings.diagBuildingTitle,
      message: strings.diagBuildingMessage,
      tone: LifeOsTagTone.positive,
      icon: Icons.trending_up_outlined,
    ),
    'awaiting_poll' => _Diagnosis(
      title: strings.diagAwaitingPollTitle,
      message: strings.diagAwaitingPollMessage,
      tone: LifeOsTagTone.neutral,
      icon: Icons.hourglass_empty_outlined,
    ),
    _ => _Diagnosis(
      title: strings.diagOnTrackTitle,
      message: strings.diagOnTrackMessage,
      tone: LifeOsTagTone.neutral,
      icon: Icons.check_circle_outline,
    ),
  };
}

/// Placeholder card for a binding still loading or failing progress.
class McpGoalProgressPlaceholder extends StatelessWidget {
  /// Creates a placeholder for [binding].
  const McpGoalProgressPlaceholder({
    required this.binding,
    this.loading = false,
    this.failed = false,
    this.onRetry,
    this.onRemove,
    super.key,
  });

  /// Binding metadata.
  final McpGoalBindingDto binding;

  /// Whether progress is loading.
  final bool loading;

  /// Whether the last load failed.
  final bool failed;

  /// Retry handler for the failed face.
  final VoidCallback? onRetry;

  /// Optional unbind action.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final strings = McpHubStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    if (loading) {
      return LifeOsSurface(
        key: ValueKey<String>('mcp-progress-loading-${binding.id}'),
        padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(binding.goalTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: LifeOSTokens.spaceSm),
            const LoadingShimmer(height: LifeOSTokens.spaceLg),
            const SizedBox(height: LifeOSTokens.spaceXs),
            Text(
              strings.progressLoading,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
          ],
        ),
      );
    }
    return LifeOsSurface(
      key: ValueKey<String>('mcp-progress-error-${binding.id}'),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 20,
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(binding.goalTitle, style: theme.textTheme.titleMedium),
                if (failed) ...[
                  const SizedBox(height: LifeOSTokens.space2xs),
                  Text(
                    strings.progressLoadFailed,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (failed && onRetry != null)
            LifeOsTextButton(
              key: ValueKey<String>('mcp-retry-progress-${binding.id}'),
              label: strings.retry,
              onPressed: onRetry,
              expanded: false,
            ),
          if (onRemove != null)
            IconButton(
              key: ValueKey<String>('mcp-delete-binding-${binding.id}'),
              tooltip: strings.deleteBinding,
              onPressed: onRemove,
              icon: const Icon(Icons.link_off_outlined, size: 20),
            ),
        ],
      ),
    );
  }
}

class _Diagnosis {
  const _Diagnosis({
    required this.title,
    required this.message,
    required this.tone,
    required this.icon,
  });

  final String title;
  final String message;
  final LifeOsTagTone tone;
  final IconData icon;
}

class _SparklineBlock extends StatelessWidget {
  const _SparklineBlock({
    required this.snapshots,
    required this.strings,
    required this.lineColor,
    required this.trackColor,
  });

  final List<McpMetricSnapshotDto> snapshots;
  final McpHubStrings strings;
  final Color lineColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final points = <double>[];
    for (final snapshot in snapshots) {
      final value = parseMetricText(snapshot.value);
      if (value != null) points.add(value);
    }
    final hasCurve = points.length >= 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.historyTitle(snapshots.length),
          style: theme.textTheme.labelMedium?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        if (hasCurve)
          Semantics(
            label: strings.historySemantics(snapshots.length),
            child: ExcludeSemantics(
              child: SizedBox(
                height: LifeOSTokens.spaceXl,
                width: double.infinity,
                child: CustomPaint(
                  key: const ValueKey<String>('mcp-progress-sparkline'),
                  painter: _SparklinePainter(
                    points: points,
                    lineColor: lineColor,
                    trackColor: trackColor,
                    rtl: Directionality.of(context) == TextDirection.rtl,
                  ),
                ),
              ),
            ),
          )
        else
          Text(
            strings.historyEmpty,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.mutedText(theme.brightness),
            ),
          ),
      ],
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.ratio,
    required this.progressColor,
    required this.trackColor,
  });

  final double ratio;
  final Color progressColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = LifeOSTokens.spaceXs + 2;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - stroke) / 2;
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    canvas.drawCircle(center, radius, trackPaint);
    if (ratio <= 0) return;
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = progressColor;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * ratio.clamp(0, 1),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) =>
      oldDelegate.ratio != ratio ||
      oldDelegate.progressColor != progressColor ||
      oldDelegate.trackColor != trackColor;
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.points,
    required this.lineColor,
    required this.trackColor,
    required this.rtl,
  });

  final List<double> points;
  final Color lineColor;
  final Color trackColor;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || size.width <= 0 || size.height <= 0) return;
    final minValue = points.reduce(math.min);
    final maxValue = points.reduce(math.max);
    final range = maxValue - minValue;
    const padding = 4.0;
    final height = size.height - padding * 2;
    final width = size.width;
    final baselinePaint = Paint()
      ..color = trackColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height - padding),
      Offset(width, size.height - padding),
      baselinePaint,
    );
    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i += 1) {
      final normalized = range == 0 ? 0.5 : (points[i] - minValue) / range;
      final dx = width * (i / (points.length - 1));
      final x = rtl ? width - dx : dx;
      final y = padding + height * (1 - normalized);
      offsets.add(Offset(x, y));
    }
    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (final offset in offsets.skip(1)) {
      path.lineTo(offset.dx, offset.dy);
    }
    final fillPath = Path.from(path)
      ..lineTo(offsets.last.dx, size.height - padding)
      ..lineTo(offsets.first.dx, size.height - padding)
      ..close();
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.18),
          lineColor.withValues(alpha: 0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(fillPath, fillPaint);
    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(path, linePaint)
      ..drawCircle(offsets.last, 3.5, Paint()..color = lineColor);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      !listEquals(oldDelegate.points, points) ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.rtl != rtl;
}
