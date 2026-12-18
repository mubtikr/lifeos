/// Guided iOS Shortcuts Setup Wizard screen (Doc 07 §6.2, Doc 01 §9.2).
///
/// Platform-gated (T-P5-07): iOS renders the three-step setup (source →
/// automation → preview) with live template metadata, the native share-sheet
/// action and the no-write dry-run sandbox. Android, macOS and Windows get an
/// honest unavailable state with no iOS instructions (T-W2-04).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/application/shortcuts_wizard_controller.dart';
import 'package:lifeos_app/features/finance/domain/shortcuts_models.dart';
import 'package:lifeos_app/features/finance/l10n/finance_strings.dart';
import 'package:lifeos_app/features/finance/presentation/finance_routes.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/widgets/sms_sandbox_box.dart';
import 'package:lifeos_app/features/finance/presentation/shortcuts/widgets/wizard_step_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Step-by-step Shortcuts wizard with template metadata, the native share
/// action and the dry-run parser preview sandbox.
class ShortcutsWizardScreen extends ConsumerStatefulWidget {
  /// Creates the wizard screen.
  const ShortcutsWizardScreen({super.key});

  /// Route path (registered by follow-up F7).
  static const String routePath = FinanceRoutes.shortcutsWizardPath;

  /// Width at which the layout switches to the desktop two-column form.
  static const double wideBreakpoint = 840;

  @override
  ConsumerState<ShortcutsWizardScreen> createState() =>
      _ShortcutsWizardScreenState();
}

class _ShortcutsWizardScreenState extends ConsumerState<ShortcutsWizardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!ref.read(iosShortcutsSupportedProvider)) return;
      ref.read(shortcutsWizardControllerProvider.notifier).ensureInitialized();
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = FinanceStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final iosSupported = ref.watch(iosShortcutsSupportedProvider);
    final state = ref.watch(shortcutsWizardControllerProvider);
    final controller = ref.read(shortcutsWizardControllerProvider.notifier);
    final canvas = dark
        ? LifeOSTokens.surfacesCanvasDark
        : LifeOSTokens.surfacesCanvasLight;
    const padding = EdgeInsetsDirectional.fromSTEB(
      LifeOSTokens.spaceSm,
      LifeOSTokens.spaceSm,
      LifeOSTokens.spaceSm,
      LifeOSTokens.spaceXl,
    );

    return Scaffold(
      backgroundColor: canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final content = iosSupported
                ? _buildSetup(context, strings, state, controller)
                : [_UnavailableView(strings: strings)];
            final wide =
                constraints.maxWidth >= ShortcutsWizardScreen.wideBreakpoint;
            if (!wide) {
              return ListView(padding: padding, children: content);
            }
            return SingleChildScrollView(
              padding: padding,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: content,
                        ),
                      ),
                      if (iosSupported) ...[
                        const SizedBox(width: LifeOSTokens.spaceMd),
                        SizedBox(
                          width: 300,
                          child: _SideExplanation(strings: strings),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildSetup(
    BuildContext context,
    FinanceStrings strings,
    ShortcutsWizardState state,
    ShortcutsWizardController controller,
  ) {
    final theme = Theme.of(context);
    final selected = state.selectedSource;
    final step = selected == null ? WizardStep.source : state.step;
    return [
      Text(strings.wizardTitle, style: theme.textTheme.headlineSmall),
      const SizedBox(height: LifeOSTokens.spaceXs),
      Text(
        strings.wizardIntro,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: LifeOsTheme.secondaryText(theme.brightness),
        ),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      _WizardProgress(current: step, strings: strings),
      const SizedBox(height: LifeOSTokens.spaceSm),
      if (step != WizardStep.source) ...[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: LifeOsTextButton(
            label: step == WizardStep.test
                ? strings.wizardBackToAutomation
                : strings.wizardAllSources,
            onPressed: () {
              if (step == WizardStep.test) {
                controller.goToStep(WizardStep.automation);
              } else {
                controller.selectSource(null);
              }
            },
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
      ],
      ...switch (step) {
        WizardStep.source => _sourceStep(strings, state, controller),
        WizardStep.automation => _automationStep(
          strings,
          state,
          controller,
          selected ?? '',
        ),
        WizardStep.test => _previewStep(),
      },
    ];
  }

  List<Widget> _sourceStep(
    FinanceStrings strings,
    ShortcutsWizardState state,
    ShortcutsWizardController controller,
  ) {
    final extra = state.extraTemplates;
    return [
      if (state.templatesPhase == TemplatesPhase.loading) ...[
        Row(
          children: [
            Expanded(
              child: Text(
                strings.wizardLoadingTemplates,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: LifeOsTheme.secondaryText(
                    Theme.of(context).brightness,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        const LoadingShimmer(height: 12),
        const SizedBox(height: LifeOSTokens.spaceSm),
      ],
      if (state.templatesPhase == TemplatesPhase.failed) ...[
        LifeOsSurface(
          child: ErrorStateView(
            title: strings.templatesErrorTitle,
            message: strings.templatesErrorMessage,
            retryLabel: strings.retry,
            onRetry: controller.loadTemplates,
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
      ],
      Text(
        strings.wizardChooseSource,
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: LifeOSTokens.spaceXs),
      for (final type in wizardSourceTypes)
        Padding(
          padding: const EdgeInsetsDirectional.only(
            bottom: LifeOSTokens.spaceXs,
          ),
          child: _SourceCard(
            type: type,
            template: type == 'apple_pay' ? null : state.templateFor(type),
            strings: strings,
            onTap: () => controller.selectSource(type),
          ),
        ),
      for (final template in extra)
        Padding(
          padding: const EdgeInsetsDirectional.only(
            bottom: LifeOSTokens.spaceXs,
          ),
          child: _SourceCard(
            type: template.type,
            template: template,
            strings: strings,
            onTap: () => controller.selectSource(template.type),
          ),
        ),
    ];
  }

  List<Widget> _automationStep(
    FinanceStrings strings,
    ShortcutsWizardState state,
    ShortcutsWizardController controller,
    String selected,
  ) {
    return [
      WizardStepCard(
        sourceType: selected,
        strings: strings,
        template: selected == 'apple_pay' ? null : state.templateFor(selected),
        sharePhase: state.templateSharePhase,
        sharedTemplateName: state.sharedTemplateName,
        onShare: () => controller.shareTemplate(selected),
      ),
      const SizedBox(height: LifeOSTokens.spaceSm),
      LifeOsButton(
        label: strings.wizardContinueToPreview,
        onPressed: () => controller.goToStep(WizardStep.test),
      ),
    ];
  }

  List<Widget> _previewStep() => const [SmsSandboxBox()];
}

class _WizardProgress extends StatelessWidget {
  const _WizardProgress({required this.current, required this.strings});

  final WizardStep current;
  final FinanceStrings strings;

  static const List<WizardStep> _order = [
    WizardStep.source,
    WizardStep.automation,
    WizardStep.test,
  ];

  String _label(WizardStep step) => switch (step) {
    WizardStep.source => strings.wizardStepSource,
    WizardStep.automation => strings.wizardStepAutomation,
    WizardStep.test => strings.wizardStepTest,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final subtle = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final currentIndex = _order.indexOf(current);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < _order.length; i++)
          Expanded(
            child: Semantics(
              label: strings.wizardStepSemantics(
                i + 1,
                _order.length,
                _label(_order[i]),
              ),
              selected: i == currentIndex,
              excludeSemantics: true,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 2,
                          color: i == 0
                              ? Colors.transparent
                              : (i <= currentIndex
                                    ? LifeOSTokens.pillarFinance
                                    : subtle),
                        ),
                      ),
                      _StepDot(
                        number: i + 1,
                        done: i < currentIndex,
                        active: i == currentIndex,
                      ),
                      Expanded(
                        child: Container(
                          height: 2,
                          color: i == _order.length - 1
                              ? Colors.transparent
                              : (i < currentIndex
                                    ? LifeOSTokens.pillarFinance
                                    : subtle),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  Text(
                    _label(_order[i]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: i == currentIndex
                          ? LifeOSTokens.pillarFinance
                          : secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.number,
    required this.done,
    required this.active,
  });

  final int number;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final subtle = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final filled = done || active;
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled
            ? LifeOSTokens.pillarFinance.withValues(
                alpha: LifeOSTokens.pillarTintAlpha,
              )
            : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: filled ? LifeOSTokens.pillarFinance : subtle,
          width: 1.5,
        ),
      ),
      child: done
          ? const Icon(
              Icons.check_rounded,
              size: 16,
              color: LifeOSTokens.pillarFinance,
            )
          : LifeOsTabularText(
              '$number',
              style: theme.textTheme.labelLarge?.copyWith(
                color: active
                    ? LifeOSTokens.pillarFinance
                    : LifeOsTheme.secondaryText(theme.brightness),
              ),
            ),
    );
  }
}

class _SideExplanation extends StatelessWidget {
  const _SideExplanation({required this.strings});

  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final bullets = [
      strings.wizardSideBullet1,
      strings.wizardSideBullet2,
      strings.wizardSideBullet3,
    ];
    return LifeOsSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.wizardSideTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: LifeOSTokens.spaceSm),
          for (final bullet in bullets)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: LifeOSTokens.spaceXs,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: LifeOSTokens.pillarFinance,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  Expanded(
                    child: Text(
                      bullet,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _UnavailableView extends StatelessWidget {
  const _UnavailableView({required this.strings});

  final FinanceStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LifeOsSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LifeOSTokens.pillarFinance.withValues(
                    alpha: LifeOSTokens.pillarTintAlpha,
                  ),
                  borderRadius: BorderRadius.circular(LifeOSTokens.radiusSheet),
                ),
                child: const ExcludeSemantics(
                  child: Icon(
                    Icons.info_outline_rounded,
                    color: LifeOSTokens.pillarFinance,
                  ),
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceSm),
              Semantics(
                header: true,
                child: Text(
                  strings.wizardUnavailableTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.wizardUnavailableMessage,
                style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.wizardUnavailableAlternativeTitle,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
              Text(
                strings.wizardUnavailableAlternative,
                style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({
    required this.type,
    required this.template,
    required this.strings,
    required this.onTap,
  });

  final String type;
  final ShortcutTemplate? template;
  final FinanceStrings strings;
  final VoidCallback onTap;

  IconData _iconFor(String type) => switch (type) {
    'apple_pay' => Icons.contactless_outlined,
    'vodafone_cash' => Icons.account_balance_wallet_outlined,
    'instapay' => Icons.swap_horiz_rounded,
    _ => Icons.account_balance_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final metadata = template;
    final name =
        metadata?.localizedName(
          arabic: strings.isArabic,
          fallback: strings.sourceName(type),
        ) ??
        strings.sourceName(type);
    final summary = strings.sourceSummary(type);
    final subtitle = summary.isNotEmpty
        ? summary
        : (metadata?.senderIds.join(' · ') ?? '');
    return LifeOsSurface(
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeOsTheme.cardRadius),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: LifeOSTokens.spaceTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                LifeOSTokens.spaceSm,
                LifeOSTokens.spaceXs,
                LifeOSTokens.spaceSm,
                LifeOSTokens.spaceXs,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: LifeOSTokens.pillarFinance.withValues(
                        alpha: LifeOSTokens.pillarTintAlpha,
                      ),
                      borderRadius: BorderRadius.circular(
                        LifeOSTokens.radiusSheet,
                      ),
                    ),
                    child: ExcludeSemantics(
                      child: Icon(
                        _iconFor(type),
                        size: 20,
                        color: LifeOSTokens.pillarFinance,
                      ),
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceSm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        if (subtitle.isNotEmpty) ...[
                          const SizedBox(height: LifeOSTokens.spaceXs / 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: secondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: LifeOSTokens.spaceXs),
                  const ExcludeSemantics(
                    child: Icon(
                      // matchTextDirection glyph; the Icon widget mirrors it.
                      Icons.chevron_right,
                      color: LifeOSTokens.pillarFinance,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
