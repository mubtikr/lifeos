import 'package:lifeos_ui/src/buttons.dart';
import 'package:lifeos_ui/src/generated/lifeos_tokens.dart';
import 'package:lifeos_ui/src/lifeos_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Loading state: calm obsidian shimmer shaped like the real content.
/// Wrapped in RepaintBoundary so the ticking gradient never repaints the
/// rest of the screen (Doc 01 §8-2). Honors Reduce Motion with a static block
/// and mirrors the sweep direction in RTL.
class LoadingShimmer extends StatefulWidget {
  /// Creates a shimmer block of [height].
  const LoadingShimmer({
    this.height = 96,
    this.width = double.infinity,
    this.borderRadius,
    super.key,
  });

  /// Block height in logical pixels.
  final double height;

  /// Block width in logical pixels (defaults to the available width).
  final double width;

  /// Optional corner radius override (defaults to the platform card radius).
  final double? borderRadius;

  @override
  State<LoadingShimmer> createState() => _LoadingShimmerState();
}

class _LoadingShimmerState extends State<LoadingShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: LifeOSTokens.motionShimmer,
  )..repeat();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (LifeOsMotion.reducedOf(context)) {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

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
    final radius = BorderRadius.circular(
      widget.borderRadius ?? LifeOsTheme.cardRadius,
    );
    final reduced = LifeOsMotion.reducedOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    if (reduced) {
      return RepaintBoundary(
        child: Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(color: base, borderRadius: radius),
        ),
      );
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final offset = rtl ? -_controller.value * 2 : _controller.value * 2;
          return Container(
            height: widget.height,
            width: widget.width,
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment(-1 + offset, 0),
                end: Alignment(1 + offset, 0),
                colors: [base, sheen, base],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Skeleton text block sized like real copy (layout-matched loading).
class LifeOsSkeletonText extends StatelessWidget {
  /// Creates a skeleton text block.
  const LifeOsSkeletonText({
    this.lines = 3,
    this.lastLineWidth = 0.6,
    super.key,
  });

  /// Number of lines.
  final int lines;

  /// Fraction of the width used by the final line.
  final double lastLineWidth;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lines; i++) ...[
          LoadingShimmer(
            height: LifeOSTokens.spaceSm,
            width: i == lines - 1
                ? LifeOSTokens.spaceXl * 6 * lastLineWidth
                : double.infinity,
            borderRadius: LifeOSTokens.radiusControlSmall,
          ),
          if (i != lines - 1) const SizedBox(height: LifeOSTokens.spaceXs),
        ],
      ],
    );
  }
}

/// Skeleton card matching a raised content card.
class LifeOsSkeletonCard extends StatelessWidget {
  /// Creates a skeleton card.
  const LifeOsSkeletonCard({this.showMedia = false, this.lines = 3, super.key});

  /// Adds a media block on top of the text lines.
  final bool showMedia;

  /// Number of body lines.
  final int lines;

  @override
  Widget build(BuildContext context) {
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showMedia) ...[
            const LoadingShimmer(height: 120),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
          LifeOsSkeletonText(lines: lines),
        ],
      ),
    );
  }
}

/// Skeleton list matching repeated rows.
class LifeOsSkeletonList extends StatelessWidget {
  /// Creates a skeleton list.
  const LifeOsSkeletonList({this.rows = 4, super.key});

  /// Number of placeholder rows.
  final int rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < rows; i++) ...[
          const Row(
            children: [
              LoadingShimmer(
                height: LifeOSTokens.spaceXl,
                width: LifeOSTokens.spaceXl,
                borderRadius: LifeOSTokens.radiusControl,
              ),
              SizedBox(width: LifeOSTokens.spaceSm),
              Expanded(
                child: LoadingShimmer(
                  height: LifeOSTokens.spaceSm,
                  borderRadius: LifeOSTokens.radiusControlSmall,
                ),
              ),
            ],
          ),
          if (i != rows - 1) const SizedBox(height: LifeOSTokens.spaceSm),
        ],
      ],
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
    this.icon,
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

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            color: LifeOsTheme.secondaryText(theme.brightness),
            semanticLabel: title,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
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
class ErrorStateView extends StatelessWidget {
  /// Creates the error state.
  const ErrorStateView({
    required this.title,
    required this.message,
    this.retryLabel,
    this.onRetry,
    this.icon,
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

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(
            icon,
            color: LifeOsTheme.destructiveText(theme.brightness),
            semanticLabel: title,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            // AA-verified destructive token on both themes.
            color: LifeOsTheme.destructiveText(theme.brightness),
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

/// Semantic colour tone for [LifeOsBanner].
enum LifeOsBannerTone {
  /// Neutral information.
  info,

  /// Offline / cached data.
  offline,

  /// Sync in progress.
  syncing,

  /// Caution.
  warning,

  /// Failure.
  error,
}

/// Token-styled inline status banner (offline, syncing, warning, error, info).
class LifeOsBanner extends StatelessWidget {
  /// Creates a banner.
  const LifeOsBanner({
    required this.message,
    this.tone = LifeOsBannerTone.offline,
    this.icon,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// Localized banner copy.
  final String message;

  /// Semantic tone.
  final LifeOsBannerTone tone;

  /// Optional leading icon override.
  final IconData? icon;

  /// Optional inline action label.
  final String? actionLabel;

  /// Optional inline action handler.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final (background, foreground, defaultIcon) = switch (tone) {
      LifeOsBannerTone.offline => (
        dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        LifeOsTheme.secondaryText(theme.brightness),
        Icons.cloud_off_outlined,
      ),
      LifeOsBannerTone.syncing => (
        dark
            ? LifeOSTokens.surfacesInfoSurfaceDark
            : LifeOSTokens.surfacesInfoSurfaceLight,
        LifeOsTheme.infoText(theme.brightness),
        Icons.sync,
      ),
      LifeOsBannerTone.info => (
        dark
            ? LifeOSTokens.surfacesInfoSurfaceDark
            : LifeOSTokens.surfacesInfoSurfaceLight,
        LifeOsTheme.infoText(theme.brightness),
        Icons.info_outline,
      ),
      LifeOsBannerTone.warning => (
        dark
            ? LifeOSTokens.surfacesSelectedDark
            : LifeOSTokens.surfacesSelectedLight,
        LifeOsTheme.statusText(theme.brightness, 'warning'),
        Icons.warning_amber_outlined,
      ),
      LifeOsBannerTone.error => (
        dark
            ? LifeOSTokens.destructiveContainerDark
            : LifeOSTokens.destructiveContainerLight,
        LifeOsTheme.destructiveText(theme.brightness),
        Icons.error_outline,
      ),
    };
    return Semantics(
      liveRegion:
          tone == LifeOsBannerTone.error || tone == LifeOsBannerTone.warning,
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
          border: Border.all(
            color: tone == LifeOsBannerTone.error
                ? (dark
                      ? LifeOSTokens.destructiveBorderDark
                      : LifeOSTokens.destructiveBorderLight)
                : (dark
                      ? LifeOSTokens.surfacesBorderSubtleDark
                      : LifeOSTokens.surfacesBorderSubtleLight),
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: LifeOSTokens.spaceSm,
            vertical: LifeOSTokens.spaceXs,
          ),
          child: Row(
            children: [
              Icon(icon ?? defaultIcon, size: 18, color: foreground),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Text(
                  message,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: foreground,
                  ),
                ),
              ),
              if (actionLabel != null && onAction != null)
                LifeOsInlineTextButton(
                  label: actionLabel!,
                  onPressed: onAction,
                ),
            ],
          ),
        ),
      ),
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
    return LifeOsBanner(message: message);
  }
}

/// Search with no matches: calm copy, no dead controls.
class LifeOsEmptySearch extends StatelessWidget {
  /// Creates the empty-search state.
  const LifeOsEmptySearch({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// Localized title ("No results").
  final String title;

  /// Localized guidance.
  final String message;

  /// Optional clear-search action.
  final String? actionLabel;

  /// Optional clear-search handler.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.search_off,
              color: LifeOsTheme.secondaryText(theme.brightness),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            Expanded(
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: LifeOsTheme.secondaryText(theme.brightness),
          ),
        ),
        if (actionLabel != null && onAction != null)
          LifeOsTextButton(
            label: actionLabel!,
            onPressed: onAction,
            expanded: false,
          ),
      ],
    );
  }
}

/// Generic no-results state with an optional primary action.
class LifeOsNoResults extends StatelessWidget {
  /// Creates the no-results state.
  const LifeOsNoResults({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// Localized title.
  final String title;

  /// Localized guidance.
  final String message;

  /// Optional action label.
  final String? actionLabel;

  /// Optional action handler.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    if (actionLabel != null && onAction != null) {
      return EmptyStateView(
        title: title,
        message: message,
        actionLabel: actionLabel!,
        onAction: onAction!,
        primary: false,
        icon: Icons.search_off,
      );
    }
    return LifeOsEmptySearch(title: title, message: message);
  }
}

/// Neutral token surface used by skeletons and cards.
class LifeOsSurface extends StatelessWidget {
  /// Creates a surface with token background, border and radius.
  const LifeOsSurface({
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
    this.tone = LifeOsSurfaceTone.surface,
    this.borderRadius,
    this.showBorder = true,
    super.key,
  });

  /// Surface content.
  final Widget child;

  /// Inner padding.
  final EdgeInsetsGeometry padding;

  /// Background tone.
  final LifeOsSurfaceTone tone;

  /// Optional radius override.
  final double? borderRadius;

  /// Whether to draw the subtle border.
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = switch (tone) {
      LifeOsSurfaceTone.canvas =>
        dark
            ? LifeOSTokens.surfacesCanvasDark
            : LifeOSTokens.surfacesCanvasLight,
      LifeOsSurfaceTone.surface =>
        dark
            ? LifeOSTokens.surfacesSurfaceDark
            : LifeOSTokens.surfacesSurfaceLight,
      LifeOsSurfaceTone.raised =>
        dark
            ? LifeOSTokens.surfacesRaisedDark
            : LifeOSTokens.surfacesRaisedLight,
      LifeOsSurfaceTone.sunken =>
        dark
            ? LifeOSTokens.surfacesSunkenDark
            : LifeOSTokens.surfacesSunkenLight,
      LifeOsSurfaceTone.overlay =>
        dark
            ? LifeOSTokens.surfacesOverlayDark
            : LifeOSTokens.surfacesOverlayLight,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(
          borderRadius ?? LifeOsTheme.cardRadius,
        ),
        border: showBorder
            ? Border.all(
                color: dark
                    ? LifeOSTokens.surfacesBorderSubtleDark
                    : LifeOSTokens.surfacesBorderSubtleLight,
              )
            : null,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Semantic surface tones for [LifeOsSurface].
enum LifeOsSurfaceTone {
  /// Page background.
  canvas,

  /// Standard card surface.
  surface,

  /// Raised / hovered surface.
  raised,

  /// Input / inset surface.
  sunken,

  /// Modal overlay surface.
  overlay,
}
