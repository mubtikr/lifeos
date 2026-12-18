/// 3-Step Goal Binding Wizard (TASK-504B, Doc 03 §4).
///
/// Step 1 picks a goal, step 2 picks a read-only metric tool and previews the
/// JSONPath extraction, and step 3 selects analysis tools, an optional habit
/// check and the polling cadence.
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/l10n/l10n_bidi.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_app/features/mcp_hub/application/mcp_hub_controller.dart';
import 'package:lifeos_app/features/mcp_hub/domain/jsonpath_preview.dart';
import 'package:lifeos_app/features/mcp_hub/domain/mcp_hub_models.dart';
import 'package:lifeos_app/features/mcp_hub/l10n/mcp_hub_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the goal binding wizard; resolves `true` after saving.
Future<bool?> showMcpGoalBindingWizard(
  BuildContext context, {
  String? initialServerId,
}) => showFinanceSheet<bool>(
  context: context,
  builder: (_) => McpGoalBindingWizard(initialServerId: initialServerId),
);

/// Three-step goal binding wizard sheet.
class McpGoalBindingWizard extends ConsumerStatefulWidget {
  /// Creates the wizard.
  const McpGoalBindingWizard({this.initialServerId, super.key});

  /// Optional pre-selected server id.
  final String? initialServerId;

  @override
  ConsumerState<McpGoalBindingWizard> createState() =>
      _McpGoalBindingWizardState();
}

class _McpGoalBindingWizardState extends ConsumerState<McpGoalBindingWizard> {
  final _jsonPath = TextEditingController(text: r'$');
  int _step = 0;
  String? _goalId;
  String? _serverId;
  String? _metricTool;
  final List<String> _analysisTools = [];
  bool _habitVerification = false;
  String? _habitId;
  int? _pollInterval;
  bool _previewLoading = false;
  bool _previewThrew = false;
  McpMetricPreview? _preview;
  String? _validation;
  bool _busy = false;
  bool _saveFailed = false;

  @override
  void dispose() {
    _jsonPath.dispose();
    super.dispose();
  }

  List<McpToolDto> _readOnlyTools(McpHubState hub) {
    final serverId = _serverId;
    if (serverId == null) return const [];
    return [
      for (final tool in hub.toolsByServer[serverId] ?? const <McpToolDto>[])
        if (tool.readOnlyHint) tool,
    ];
  }

  Future<bool> _runPreview() async {
    final serverId = _serverId;
    final tool = _metricTool;
    if (serverId == null || tool == null) return false;
    setState(() {
      _previewLoading = true;
      _previewThrew = false;
      _preview = null;
      _validation = null;
    });
    try {
      final preview = await ref
          .read(mcpHubControllerProvider.notifier)
          .previewMetric(
            serverId: serverId,
            tool: tool,
            jsonPath: _jsonPath.text.trim(),
          );
      if (!mounted) return false;
      setState(() {
        _previewLoading = false;
        _preview = preview;
      });
      return preview.numericFound;
    } on Object {
      if (!mounted) return false;
      setState(() {
        _previewLoading = false;
        _previewThrew = true;
      });
      return false;
    }
  }

  void _prepareStepTwo(McpHubState hub) {
    final servers = hub.servers;
    if (servers.isEmpty) return;
    final preferred = widget.initialServerId;
    if (_serverId == null || !servers.any((server) => server.id == _serverId)) {
      _serverId =
          preferred != null && servers.any((server) => server.id == preferred)
          ? preferred
          : servers.first.id;
    }
    final tools = _readOnlyTools(hub);
    if (_metricTool == null || !tools.any((tool) => tool.name == _metricTool)) {
      _metricTool = tools.isEmpty ? null : tools.first.name;
      _preview = null;
      _previewThrew = false;
    }
    if (_metricTool != null && _preview == null && !_previewLoading) {
      unawaited(_runPreview());
    }
  }

  void _onServerSelected(McpHubState hub, String serverId) {
    setState(() {
      _serverId = serverId;
      _metricTool = null;
      _preview = null;
      _previewThrew = false;
      _analysisTools.clear();
      _validation = null;
    });
    _prepareStepTwo(hub);
  }

  void _onMetricToolSelected(String tool) {
    setState(() {
      _metricTool = tool;
      _preview = null;
      _previewThrew = false;
      _validation = null;
      _analysisTools.remove(tool);
    });
    unawaited(_runPreview());
  }

  Future<void> _onNext(McpHubState hub) async {
    if (_step == 0) {
      if (_goalId == null) {
        setState(() => _validation = McpHubStrings.of(context).validationGoal);
        return;
      }
      setState(() {
        _step = 1;
        _validation = null;
      });
      _prepareStepTwo(hub);
      return;
    }
    if (_step == 1) {
      final strings = McpHubStrings.of(context);
      if (_metricTool == null) {
        setState(() => _validation = strings.validationTool);
        return;
      }
      if (_preview == null || !_preview!.numericFound) {
        final ok = await _runPreview();
        if (!mounted) return;
        if (!ok) {
          setState(() => _validation = strings.previewRequired);
          return;
        }
      }
      setState(() {
        _step = 2;
        _validation = null;
      });
    }
  }

  void _onBack() {
    if (_step == 0) return;
    setState(() {
      _step -= 1;
      _validation = null;
      _saveFailed = false;
    });
  }

  Future<void> _save() async {
    final strings = McpHubStrings.of(context);
    if (_habitVerification && _habitId == null) {
      setState(() => _validation = strings.habitRequired);
      return;
    }
    final goalId = _goalId;
    final serverId = _serverId;
    final metricTool = _metricTool;
    if (goalId == null || serverId == null || metricTool == null) return;
    setState(() {
      _busy = true;
      _validation = null;
      _saveFailed = false;
    });
    final path = _jsonPath.text.trim();
    final request = CreateBindingRequest(
      serverId: serverId,
      goalId: goalId,
      metricTool: metricTool,
      jsonpathExpr: path.isEmpty ? null : path,
      analysisTools: [
        for (final tool in _analysisTools)
          if (tool != metricTool) tool,
      ],
      habitId: _habitVerification ? _habitId : null,
      pollIntervalMin: _pollInterval,
    );
    try {
      await ref.read(mcpHubControllerProvider.notifier).createBinding(request);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _saveFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = McpHubStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final async = ref.watch(mcpHubControllerProvider);
    final hub = async.value;
    if (_serverId == null && hub != null) {
      // Seed the server selection without triggering a rebuild loop.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _serverId == null && hub.servers.isNotEmpty) {
          setState(
            () => _serverId = widget.initialServerId ?? hub.servers.first.id,
          );
        }
      });
    }
    final content = switch ((async.isLoading && hub == null, hub)) {
      (true, _) => const Column(
        key: ValueKey<String>('mcp-wizard-loading'),
        children: [
          LoadingShimmer(height: LifeOSTokens.spaceXl),
          SizedBox(height: LifeOSTokens.spaceSm),
          LoadingShimmer(height: LifeOSTokens.spaceXl),
        ],
      ),
      (_, null) => Text(
        strings.errorMessage,
        style: theme.textTheme.bodyMedium?.copyWith(color: secondary),
      ),
      (_, final hub?) => _buildStep(context, hub, strings),
    };
    final canSubmit = !_busy && hub != null;
    return FinanceSheetFrame(
      title: strings.wizardTitle,
      onClose: _busy ? null : () => Navigator.of(context).pop(false),
      closeTooltip: strings.close,
      children: [
        _WizardSteps(
          current: _step,
          labels: [
            strings.wizardStepGoal,
            strings.wizardStepMetric,
            strings.wizardStepAnalysis,
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const Divider(height: 1),
        const SizedBox(height: LifeOSTokens.spaceSm),
        content,
        if (_validation != null) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            _validation!,
            key: const ValueKey<String>('mcp-wizard-validation'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.destructiveText(theme.brightness),
            ),
          ),
        ],
        if (_saveFailed) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.bindingSaveFailed,
            key: const ValueKey<String>('mcp-wizard-failure'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.destructiveText(theme.brightness),
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (_step == 0)
          LifeOsButton(
            key: const ValueKey<String>('mcp-wizard-next'),
            label: strings.next,
            onPressed: canSubmit ? () => _onNext(hub) : null,
          )
        else
          Row(
            children: [
              Expanded(
                child: LifeOsTextButton(
                  key: const ValueKey<String>('mcp-wizard-back'),
                  label: strings.back,
                  onPressed: _busy ? null : _onBack,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: _step == 1
                    ? LifeOsButton(
                        key: const ValueKey<String>('mcp-wizard-next'),
                        label: strings.next,
                        onPressed: canSubmit ? () => _onNext(hub) : null,
                      )
                    : LifeOsButton(
                        key: const ValueKey<String>('mcp-wizard-save'),
                        label: _busy
                            ? strings.savingBinding
                            : strings.saveBinding,
                        isLoading: _busy,
                        onPressed: canSubmit ? _save : null,
                      ),
              ),
            ],
          ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          key: const ValueKey<String>('mcp-wizard-cancel'),
          label: strings.cancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }

  Widget _buildStep(
    BuildContext context,
    McpHubState hub,
    McpHubStrings strings,
  ) {
    switch (_step) {
      case 0:
        return _buildGoalStep(context, hub, strings);
      case 1:
        return _buildMetricStep(context, hub, strings);
      default:
        return _buildAnalysisStep(context, hub, strings);
    }
  }

  Widget _buildGoalStep(
    BuildContext context,
    McpHubState hub,
    McpHubStrings strings,
  ) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    if (hub.goals.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.noGoalsTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: LifeOSTokens.space2xs),
          Text(
            strings.noGoalsMessage,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.pickGoalTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: LifeOSTokens.space2xs),
        Text(
          strings.pickGoalHelper,
          style: theme.textTheme.bodySmall?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        for (final goal in hub.goals) ...[
          _SelectableOption(
            key: ValueKey<String>('mcp-goal-${goal.id}'),
            label: goal.title,
            subtitle: goal.metricCurrent == null && goal.metricTarget == null
                ? null
                : strings.goalMetrics(
                    formatMetricValue(goal.metricCurrent),
                    formatMetricValue(goal.metricTarget),
                  ),
            selected: _goalId == goal.id,
            onTap: _busy
                ? null
                : () => setState(() {
                    _goalId = goal.id;
                    _validation = null;
                  }),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
        ],
      ],
    );
  }

  Widget _buildMetricStep(
    BuildContext context,
    McpHubState hub,
    McpHubStrings strings,
  ) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final tools = _readOnlyTools(hub);
    final preview = _preview;
    final Widget previewBody;
    if (_previewLoading) {
      previewBody = Row(
        children: [
          const SizedBox.square(
            dimension: LifeOSTokens.spaceSm,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: Text(
              strings.previewLoading,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            ),
          ),
        ],
      );
    } else if (_previewThrew || (preview != null && !preview.validSyntax)) {
      previewBody = Text(
        strings.previewFailed,
        style: theme.textTheme.bodySmall?.copyWith(
          color: LifeOsTheme.destructiveText(theme.brightness),
        ),
      );
    } else if (preview == null) {
      previewBody = Text(
        strings.jsonPathHelper,
        style: theme.textTheme.bodySmall?.copyWith(color: secondary),
      );
    } else if (!preview.numericFound) {
      previewBody = Text(
        strings.previewEmpty,
        style: theme.textTheme.bodySmall?.copyWith(
          color: LifeOsTheme.statusText(theme.brightness, 'warning'),
        ),
      );
    } else {
      previewBody = Row(
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 18,
            color: LifeOsTheme.statusText(theme.brightness, 'positive'),
          ),
          const SizedBox(width: LifeOSTokens.spaceXs),
          Expanded(
            child: Text(
              strings.previewValue(formatPreviewValue(preview.value)),
              key: const ValueKey<String>('mcp-preview-value'),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      );
    }
    final dark = theme.brightness == Brightness.dark;
    final divider = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.pickMetricTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: LifeOSTokens.space2xs),
        Text(
          strings.pickMetricHelper,
          style: theme.textTheme.bodySmall?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (hub.servers.isEmpty)
          Text(
            strings.noMetricTools,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          )
        else ...[
          Text(
            strings.serverLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
              for (final server in hub.servers)
                LifeOsChip(
                  key: ValueKey<String>('mcp-wizard-server-${server.id}'),
                  label: server.name,
                  selected:
                      (_serverId ??
                          widget.initialServerId ??
                          hub.servers.first.id) ==
                      server.id,
                  enabled: !_busy,
                  onSelected: (_) => _onServerSelected(hub, server.id),
                ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (tools.isEmpty)
            Text(
              strings.noMetricTools,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            )
          else
            for (final tool in tools) ...[
              _SelectableOption(
                key: ValueKey<String>('mcp-metric-tool-${tool.name}'),
                label: tool.name,
                subtitle: tool.description.isEmpty
                    ? strings.toolNoDescription
                    : autoIsolate(tool.description),
                selected: _metricTool == tool.name,
                onTap: _busy ? null : () => _onMetricToolSelected(tool.name),
              ),
              const SizedBox(height: LifeOSTokens.spaceXs),
            ],
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextField(
            key: const ValueKey<String>('mcp-jsonpath-field'),
            controller: _jsonPath,
            label: strings.jsonPathLabel,
            hint: strings.jsonPathHint,
            helper: strings.jsonPathHelper,
            enabled: !_busy,
            onChanged: (_) => setState(() {
              _preview = null;
              _previewThrew = false;
              _validation = null;
            }),
            onSubmitted: (_) => unawaited(_runPreview()),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Container(
            key: const ValueKey<String>('mcp-jsonpath-preview'),
            width: double.infinity,
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            decoration: BoxDecoration(
              color: dark
                  ? LifeOSTokens.surfacesSunkenDark
                  : LifeOSTokens.surfacesSunkenLight,
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
              border: Border.all(color: divider),
            ),
            child: previewBody,
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          LifeOsTextButton(
            key: const ValueKey<String>('mcp-preview-button'),
            label: strings.previewButton,
            leadingIcon: Icons.visibility_outlined,
            onPressed: _busy || _previewLoading || _metricTool == null
                ? null
                : () => unawaited(_runPreview()),
          ),
          if (_metricTool == null) ...[
            const SizedBox(height: LifeOSTokens.space2xs),
            Text(
              strings.validationTool,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildAnalysisStep(
    BuildContext context,
    McpHubState hub,
    McpHubStrings strings,
  ) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final readOnly = _readOnlyTools(hub);
    final analysisTools = [
      for (final tool in readOnly)
        if (tool.name != _metricTool) tool,
    ];
    final goalTitle = hub.goals
        .where((goal) => goal.id == _goalId)
        .map((goal) => goal.title)
        .firstOrNull;
    final serverName = hub.servers
        .where((server) => server.id == _serverId)
        .map((server) => server.name)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (goalTitle != null && serverName != null && _metricTool != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? LifeOSTokens.surfacesSunkenDark
                  : LifeOSTokens.surfacesSunkenLight,
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusControl),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(goalTitle, style: theme.textTheme.titleSmall),
                const SizedBox(height: LifeOSTokens.space2xs),
                Text(
                  '$serverName · $_metricTool',
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        Text(strings.analysisTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: LifeOSTokens.space2xs),
        Text(
          strings.analysisHelper,
          style: theme.textTheme.bodySmall?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        if (analysisTools.isEmpty)
          Text(
            strings.analysisEmpty,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          )
        else
          Wrap(
            spacing: LifeOSTokens.spaceXs,
            runSpacing: LifeOSTokens.spaceXs,
            children: [
              for (final tool in analysisTools)
                LifeOsChip(
                  key: ValueKey<String>('mcp-analysis-tool-${tool.name}'),
                  label: tool.name,
                  selected: _analysisTools.contains(tool.name),
                  enabled: !_busy,
                  onSelected: (selected) => setState(() {
                    if (selected) {
                      if (!_analysisTools.contains(tool.name)) {
                        _analysisTools.add(tool.name);
                      }
                    } else {
                      _analysisTools.remove(tool.name);
                    }
                  }),
                ),
            ],
          ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const Divider(height: 1),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(strings.habitToggle, style: theme.textTheme.labelLarge),
                  const SizedBox(height: LifeOSTokens.space2xs),
                  Text(
                    strings.habitHelper,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            Switch.adaptive(
              key: const ValueKey<String>('mcp-habit-toggle'),
              value: _habitVerification,
              onChanged: _busy
                  ? null
                  : (value) => setState(() {
                      _habitVerification = value;
                      _validation = null;
                      if (!value) _habitId = null;
                    }),
            ),
          ],
        ),
        if (_habitVerification) ...[
          const SizedBox(height: LifeOSTokens.spaceSm),
          Text(
            strings.habitPickerLabel,
            style: theme.textTheme.labelMedium?.copyWith(color: secondary),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (hub.habits.isEmpty)
            Text(
              strings.noHabits,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            )
          else
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              children: [
                for (final habit in hub.habits)
                  LifeOsChip(
                    key: ValueKey<String>('mcp-habit-${habit.id}'),
                    label: habit.title,
                    selected: _habitId == habit.id,
                    enabled: !_busy,
                    onSelected: (_) => setState(() {
                      _habitId = habit.id;
                      _validation = null;
                    }),
                  ),
              ],
            ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(
          strings.pollLabel,
          style: theme.textTheme.labelMedium?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            _PollChip(
              key: const ValueKey<String>('mcp-poll-manual'),
              label: strings.pollManual,
              value: null,
              selected: _pollInterval == null,
              enabled: !_busy,
              onSelected: (value) => setState(() => _pollInterval = value),
            ),
            _PollChip(
              key: const ValueKey<String>('mcp-poll-hourly'),
              label: strings.pollHourly,
              value: 60,
              selected: _pollInterval == 60,
              enabled: !_busy,
              onSelected: (value) => setState(() => _pollInterval = value),
            ),
            _PollChip(
              key: const ValueKey<String>('mcp-poll-six-hours'),
              label: strings.pollSixHours,
              value: 360,
              selected: _pollInterval == 360,
              enabled: !_busy,
              onSelected: (value) => setState(() => _pollInterval = value),
            ),
            _PollChip(
              key: const ValueKey<String>('mcp-poll-daily'),
              label: strings.pollDaily,
              value: 1440,
              selected: _pollInterval == 1440,
              enabled: !_busy,
              onSelected: (value) => setState(() => _pollInterval = value),
            ),
          ],
        ),
      ],
    );
  }
}

class _WizardSteps extends StatelessWidget {
  const _WizardSteps({required this.current, required this.labels});

  final int current;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    const active = LifeOSTokens.pillarFinance;
    final divider = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < labels.length; index += 1) ...[
          if (index > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsetsDirectional.only(
                  top: LifeOSTokens.spaceXs,
                ),
                color: index <= current ? active : divider,
              ),
            ),
          Semantics(
            selected: index == current,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: LifeOSTokens.spaceMd,
                  height: LifeOSTokens.spaceMd,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: index <= current
                        ? active.withValues(
                            alpha: index == current ? 1 : 0.22,
                          )
                        : (dark
                              ? LifeOSTokens.surfacesElevatedDark
                              : LifeOSTokens.surfacesElevatedLight),
                    shape: BoxShape.circle,
                  ),
                  child: index < current
                      ? const Icon(
                          Icons.check,
                          size: 16,
                          color: LifeOSTokens.textOnAccentDark,
                        )
                      : LifeOsTabularText(
                          '${index + 1}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: index == current
                                ? LifeOSTokens.textOnAccentLight
                                : secondary,
                          ),
                        ),
                ),
                const SizedBox(height: LifeOSTokens.space2xs),
                Text(
                  labels[index],
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: index == current ? active : secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SelectableOption extends StatelessWidget {
  const _SelectableOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
    super.key,
  });

  final String label;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final border = selected
        ? LifeOSTokens.pillarFinance
        : (dark
              ? LifeOSTokens.surfacesBorderSubtleDark
              : LifeOSTokens.surfacesBorderSubtleLight);
    final background = selected
        ? (dark
              ? LifeOSTokens.surfacesSelectedDark
              : LifeOSTokens.surfacesSelectedLight)
        : (dark
              ? LifeOSTokens.surfacesSurfaceDark
              : LifeOSTokens.surfacesSurfaceLight);
    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: LifeOSTokens.spaceTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  size: 20,
                  color: selected ? LifeOSTokens.pillarFinance : secondary,
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: theme.textTheme.bodyMedium),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: LifeOSTokens.space2xs),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: secondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PollChip extends StatelessWidget {
  const _PollChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.enabled,
    required this.onSelected,
    super.key,
  });

  final String label;
  final int? value;
  final bool selected;
  final bool enabled;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) => LifeOsChip(
    label: label,
    selected: selected,
    enabled: enabled,
    onSelected: (_) => onSelected(value),
  );
}
