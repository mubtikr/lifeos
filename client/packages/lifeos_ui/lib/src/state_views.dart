import 'package:lifeos_ui/src/buttons.dart';
import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Loading state: calm obsidian shimmer shaped like the real content.
/// Wrapped in RepaintBoundary so the ticking gradient never repaints the
/// rest of the screen (Doc 01 §8-2).
class LoadingShimmer extends StatefulWidget {
  /// Creates a shimmer block of [height].
  const LoadingShimmer({this.height = 96, super.key});

  /// Block height in logical pixels.
  final double height;

  @override
  State<LoadingShimmer> createState() => _LoadingShimmerState();
}

class _LoadingShimmerState extends State<LoadingShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark
        ? LifeOSTokens.surfacesElevatedDark
        : LifeOSTokens.surfacesElevatedLight;
    final sheen = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Container(
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
            gradient: LinearGradient(
              begin: Alignment(-1 + (_controller.value * 2), 0),
              end: Alignment(1 + (_controller.value * 2), 0),
              colors: [base, sheen, base],
            ),
          ),
        ),
      ),
    );
  }
}

/// Empty state: purposeful copy plus one clear primary action.
class EmptyStateView extends StatelessWidget {
  /// Creates the empty state.
  const EmptyStateView({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.primary = true,
    super.key,
  });

  /// Short state title.
  final String title;

  /// Guidance sentence.
  final String message;

  /// Primary action label.
  final String actionLabel;

  /// Primary action handler.
  final VoidCallback onAction;

  /// Whether the action is the viewport's single Dawn Gold CTA (Doc 01 §8-7).
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (primary)
          LifeOsButton(label: actionLabel, onPressed: onAction)
        else
          LifeOsTextButton(label: actionLabel, onPressed: onAction),
      ],
    );
  }
}

/// Error state: calm human copy, plus a one-tap retry where retrying is the
/// screen's own primary action.
///
/// Auth surfaces omit the retry (TASK-009 edit 10): the inline message sits
/// next to the primary CTA, which stays enabled and re-runs the same call, so
/// a second control would only add noise. The retry stays mandatory on
/// dataset screens (Doc 01 §8-3).
class ErrorStateView extends StatelessWidget {
  /// Creates the error state.
  const ErrorStateView({
    required this.title,
    required this.message,
    this.retryLabel,
    this.onRetry,
    super.key,
  });

  /// Short state title.
  final String title;

  /// Human-readable explanation.
  final String message;

  /// Retry action label; omit together with [onRetry] on auth surfaces.
  final String? retryLabel;

  /// Retry handler; omit together with [retryLabel] on auth surfaces.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            // statusUrgent only passes AA on Obsidian; Warm Paper uses the
            // primary text token (error semantics come from copy + retry).
            color: theme.brightness == Brightness.dark
                ? LifeOSTokens.statusUrgent
                : LifeOSTokens.textPrimaryLight,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        if (retryLabel != null && onRetry != null)
          LifeOsTextButton(label: retryLabel!, onPressed: onRetry),
      ],
    );
  }
}

/// Offline state: muted pill proving the local cache is serving data.
class OfflineBanner extends StatelessWidget {
  /// Creates the offline banner.
  const OfflineBanner({required this.message, super.key});

  /// Localized offline copy.
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceSm,
          vertical: LifeOSTokens.spaceXs,
        ),
        child: Text(
          message,
          style: theme.textTheme.labelMedium?.copyWith(
            color: LifeOsTheme.mutedText(theme.brightness),
          ),
        ),
      ),
    );
  }
}
