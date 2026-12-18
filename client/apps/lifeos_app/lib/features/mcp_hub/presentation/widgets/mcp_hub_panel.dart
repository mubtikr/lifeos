/// Embedded MCP Hub panel for Connectors & Settings (TASK-504B).
///
/// Lists registered remote HTTP and Mac-local stdio servers with health pills,
/// discovered tools and Read-Only vs Approval-Gated badges, opt-in
/// subscriptions/listen toggles, and goal-sensor bindings with live progress.
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/core/l10n/l10n_bidi.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_app/features/mcp_hub/application/mcp_hub_controller.dart';
import 'package:lifeos_app/features/mcp_hub/domain/mcp_hub_models.dart';
import 'package:lifeos_app/features/mcp_hub/l10n/mcp_hub_strings.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/add_server_sheet.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/goal_binding_wizard.dart';
import 'package:lifeos_app/features/mcp_hub/presentation/widgets/live_goal_progress_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// MCP hub embedded surface for Connectors & Settings.
class McpHubPanel extends ConsumerStatefulWidget {
  /// Creates the panel.
  const McpHubPanel({super.key});

  @override
  ConsumerState<McpHubPanel> createState() => _McpHubPanelState();
}

class _McpHubPanelState extends ConsumerState<McpHubPanel> {
  bool _refreshing = false;
  bool _adding = false;
  final Set<String> _discovering = {};
  final Set<String> _togglingSubscriptions = {};
  final Set<String> _deletingServers = {};
  final Set<String> _deletingBindings = {};

  McpHubController get _controller =>
      ref.read(mcpHubControllerProvider.notifier);

  Future<void> _refreshAll() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await _controller.refresh();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _openAddServer() async {
    if (_adding) return;
    setState(() => _adding = true);
    try {
      final added = await showAddMcpServerSheet(context);
      if (!mounted || added != true) return;
      showFinanceSnack(context, McpHubStrings.of(context).serverAdded);
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _discoverTools(String serverId) async {
    final strings = McpHubStrings.of(context);
    if (_discovering.contains(serverId)) return;
    setState(() => _discovering.add(serverId));
    try {
      await _controller.discoverTools(serverId);
      if (!mounted) return;
      showFinanceSnack(context, strings.toolsRefreshed);
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.toolsRefreshFailed);
    } finally {
      if (mounted) setState(() => _discovering.remove(serverId));
    }
  }

  Future<void> _toggleSubscriptions(
    McpServerDto server,
    bool enabled,
  ) async {
    final strings = McpHubStrings.of(context);
    if (_togglingSubscriptions.contains(server.id)) return;
    setState(() => _togglingSubscriptions.add(server.id));
    try {
      await _controller.toggleSubscriptions(server.id, enabled);
      if (!mounted) return;
      showFinanceSnack(
        context,
        enabled ? strings.subscriptionsEnabled : strings.subscriptionsDisabled,
      );
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.subscriptionsFailed);
    } finally {
      if (mounted) setState(() => _togglingSubscriptions.remove(server.id));
    }
  }

  Future<void> _confirmDeleteServer(McpServerDto server) async {
    final strings = McpHubStrings.of(context);
    if (_deletingServers.contains(server.id)) return;
    final confirmed = await showFinanceConfirmDialog(
      context: context,
      title: strings.deleteServerTitle,
      message: strings.deleteServerMessage,
      confirmLabel: strings.deleteServerConfirm,
      cancelLabel: strings.cancel,
    );
    if (!mounted || !confirmed) return;
    setState(() => _deletingServers.add(server.id));
    try {
      await _controller.deleteServer(server.id);
      if (!mounted) return;
      showFinanceSnack(context, strings.serverDeleted);
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.serverDeleteFailed);
    } finally {
      if (mounted) setState(() => _deletingServers.remove(server.id));
    }
  }

  Future<void> _confirmDeleteBinding(McpGoalBindingDto binding) async {
    final strings = McpHubStrings.of(context);
    if (_deletingBindings.contains(binding.id)) return;
    final confirmed = await showFinanceConfirmDialog(
      context: context,
      title: strings.deleteBindingTitle,
      message: strings.deleteBindingMessage,
      confirmLabel: strings.deleteBindingConfirm,
      cancelLabel: strings.cancel,
    );
    if (!mounted || !confirmed) return;
    setState(() => _deletingBindings.add(binding.id));
    try {
      await _controller.deleteBinding(binding.id);
      if (!mounted) return;
      showFinanceSnack(context, strings.bindingDeleted);
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.bindingDeleteFailed);
    } finally {
      if (mounted) setState(() => _deletingBindings.remove(binding.id));
    }
  }

  Future<void> _openWizard(String? serverId) async {
    final saved = await showMcpGoalBindingWizard(
      context,
      initialServerId: serverId,
    );
    if (!mounted || saved != true) return;
    showFinanceSnack(context, McpHubStrings.of(context).bindingSaved);
  }

  @override
  Widget build(BuildContext context) {
    final strings = McpHubStrings.of(context);
    final async = ref.watch(mcpHubControllerProvider);
    final hub = async.value;
    final loadingInitial = async.isLoading && hub == null;
    if (hub == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context, strings, serversEmpty: true, showAdd: false),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (loadingInitial)
            const LifeOsSurface(
              key: ValueKey<String>('mcp-hub-loading'),
              child: Column(
                children: [
                  LoadingShimmer(height: LifeOSTokens.spaceLg),
                  SizedBox(height: LifeOSTokens.spaceSm),
                  LoadingShimmer(height: LifeOSTokens.spaceXl),
                  SizedBox(height: LifeOSTokens.spaceSm),
                  LoadingShimmer(height: LifeOSTokens.spaceXl),
                ],
              ),
            )
          else
            LifeOsSurface(
              key: const ValueKey<String>('mcp-hub-error'),
              child: ErrorStateView(
                title: strings.errorTitle,
                message: strings.errorMessage,
                retryLabel: strings.retry,
                onRetry: () => unawaited(_refreshAll()),
                icon: Icons.cloud_off_outlined,
              ),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(
          context,
          strings,
          serversEmpty: hub.servers.isEmpty,
          showAdd: hub.servers.isNotEmpty,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (hub.servers.isEmpty)
          LifeOsSurface(
            key: const ValueKey<String>('mcp-hub-empty'),
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            child: EmptyStateView(
              icon: Icons.hub_outlined,
              title: strings.emptyTitle,
              message: strings.emptyMessage,
              actionLabel: strings.addServer,
              onAction: () => unawaited(_openAddServer()),
            ),
          )
        else
          for (final server in hub.servers) ...[
            _ServerCard(
              server: server,
              health: serverHealth(server, hub.reachable),
              tools: hub.toolsByServer[server.id] ?? const <McpToolDto>[],
              strings: strings,
              discovering: _discovering.contains(server.id),
              togglingSubscriptions: _togglingSubscriptions.contains(server.id),
              deleting: _deletingServers.contains(server.id),
              onDiscover: () => unawaited(_discoverTools(server.id)),
              onSubscriptions: (value) =>
                  unawaited(_toggleSubscriptions(server, value)),
              onDelete: () => unawaited(_confirmDeleteServer(server)),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
        const SizedBox(height: LifeOSTokens.space2xs),
        _GoalSensors(
          hub: hub,
          strings: strings,
          deletingBindings: _deletingBindings,
          onBind: hub.servers.isEmpty
              ? null
              : () => unawaited(
                  _openWizard(
                    hub.servers.length == 1 ? hub.servers.first.id : null,
                  ),
                ),
          onRemoveBinding: (binding) =>
              unawaited(_confirmDeleteBinding(binding)),
          onRetryProgress: (bindingId) =>
              unawaited(_controller.refreshProgress(bindingId)),
        ),
      ],
    );
  }

  Widget _header(
    BuildContext context,
    McpHubStrings strings, {
    required bool serversEmpty,
    required bool showAdd,
  }) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: LifeOSTokens.spaceLg,
                height: LifeOSTokens.spaceLg,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LifeOSTokens.pillarFinance.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(
                    LifeOSTokens.radiusControl,
                  ),
                ),
                child: const Icon(
                  Icons.hub_outlined,
                  size: 20,
                  color: LifeOSTokens.pillarFinance,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(strings.title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: LifeOSTokens.space2xs),
                    Text(
                      strings.subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LifeOSTokens.space2xs),
              IconButton(
                key: const ValueKey<String>('mcp-hub-refresh'),
                tooltip: strings.retry,
                onPressed: _refreshing ? null : () => unawaited(_refreshAll()),
                constraints: const BoxConstraints(
                  minWidth: LifeOSTokens.spaceTouchTarget,
                  minHeight: LifeOSTokens.spaceTouchTarget,
                ),
                icon: _refreshing
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        Icons.refresh_rounded,
                        color: dark
                            ? LifeOSTokens.textSecondaryDark
                            : LifeOSTokens.textSecondaryLight,
                      ),
              ),
            ],
          ),
          if (showAdd && !serversEmpty) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            LifeOsButton(
              key: const ValueKey<String>('mcp-add-server'),
              label: strings.addServer,
              leadingIcon: Icons.add_rounded,
              onPressed: _adding ? null : () => unawaited(_openAddServer()),
            ),
          ],
        ],
      ),
    );
  }
}

class _ServerCard extends StatelessWidget {
  const _ServerCard({
    required this.server,
    required this.health,
    required this.tools,
    required this.strings,
    required this.discovering,
    required this.togglingSubscriptions,
    required this.deleting,
    required this.onDiscover,
    required this.onSubscriptions,
    required this.onDelete,
  });

  final McpServerDto server;
  final McpServerHealth health;
  final List<McpToolDto> tools;
  final McpHubStrings strings;
  final bool discovering;
  final bool togglingSubscriptions;
  final bool deleting;
  final VoidCallback onDiscover;
  final ValueChanged<bool> onSubscriptions;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final mac = isMacStdio(server);
    final (statusLabel, statusTone, statusIcon) = switch (health) {
      McpServerHealth.online => (
        strings.statusOnline,
        LifeOsTagTone.positive,
        Icons.cloud_done_outlined,
      ),
      McpServerHealth.macAsleep => (
        strings.statusMacAsleep,
        LifeOsTagTone.warning,
        Icons.bedtime_outlined,
      ),
      McpServerHealth.offline => (
        strings.statusOffline,
        LifeOsTagTone.urgent,
        Icons.cloud_off_outlined,
      ),
    };
    final target = server.endpointOrCmd?.trim();
    final connection = [
      if (mac) strings.transportMacLocal else strings.transportRemote,
      if (target != null && target.isNotEmpty) autoIsolate(target),
    ].join(' · ');
    final diverging = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final sunken = dark
        ? LifeOSTokens.surfacesSunkenDark
        : LifeOSTokens.surfacesSunkenLight;
    return LifeOsSurface(
      key: ValueKey<String>('mcp-server-card-${server.id}'),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: LifeOSTokens.spaceLg,
                height: LifeOSTokens.spaceLg,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: sunken,
                  borderRadius: BorderRadius.circular(
                    LifeOSTokens.radiusControl,
                  ),
                ),
                child: Icon(
                  mac ? Icons.laptop_mac_outlined : Icons.dns_outlined,
                  size: 20,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      server.name,
                      style: theme.textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: LifeOSTokens.space2xs),
                    Text(
                      connection,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    LifeOsTag(
                      key: ValueKey<String>('mcp-status-${server.id}'),
                      label: statusLabel,
                      tone: statusTone,
                      icon: statusIcon,
                    ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey<String>('mcp-delete-server-${server.id}'),
                tooltip: strings.deleteServer,
                onPressed: deleting ? null : onDelete,
                constraints: const BoxConstraints(
                  minWidth: LifeOSTokens.spaceTouchTarget,
                  minHeight: LifeOSTokens.spaceTouchTarget,
                ),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: LifeOsTheme.destructiveText(theme.brightness),
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.subscriptionsLabel,
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: LifeOSTokens.space2xs),
                    Text(
                      strings.subscriptionsHelper,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              Switch.adaptive(
                key: ValueKey<String>('mcp-subscriptions-${server.id}'),
                value: server.subscriptionsEnabled,
                onChanged: togglingSubscriptions || deleting
                    ? null
                    : onSubscriptions,
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          const Divider(height: 1),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.toolsCount(tools.length),
                  style: theme.textTheme.labelLarge?.copyWith(color: secondary),
                ),
              ),
              LifeOsTextButton(
                key: ValueKey<String>('mcp-discover-${server.id}'),
                label: strings.discoverTools,
                leadingIcon: Icons.refresh_rounded,
                expanded: false,
                onPressed: discovering || deleting ? null : onDiscover,
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (tools.isEmpty)
            Container(
              key: ValueKey<String>('mcp-tools-empty-${server.id}'),
              width: double.infinity,
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              decoration: BoxDecoration(
                color: sunken,
                borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
                border: Border.all(color: diverging),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.toolsEmptyTitle,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: LifeOSTokens.space2xs),
                  Text(
                    strings.toolsEmptyMessage,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ],
              ),
            )
          else
            for (var index = 0; index < tools.length; index += 1) ...[
              if (index > 0)
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    vertical: LifeOSTokens.spaceXs,
                  ),
                  child: Divider(height: 1, color: diverging),
                ),
              _ToolTile(
                key: ValueKey<String>(
                  'mcp-tool-${server.id}-${tools[index].name}',
                ),
                serverId: server.id,
                tool: tools[index],
                strings: strings,
              ),
            ],
        ],
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    required this.serverId,
    required this.tool,
    required this.strings,
    super.key,
  });

  final String serverId;
  final McpToolDto tool;
  final McpHubStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final readOnly = tool.readOnlyHint;
    final description = tool.description.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: LifeOSTokens.space2xs,
              ),
              child: Icon(
                readOnly ? Icons.visibility_outlined : Icons.edit_note_outlined,
                size: 16,
                color: secondary,
              ),
            ),
            const SizedBox(width: LifeOSTokens.spaceXs),
            Expanded(
              child: Text(
                tool.name,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (description.isNotEmpty) ...[
          const SizedBox(height: LifeOSTokens.space2xs),
          Text(
            autoIsolate(description),
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTag(
          key: ValueKey<String>('mcp-tool-badge-$serverId-${tool.name}'),
          label: readOnly ? strings.badgeReadOnly : strings.badgeApprovalGated,
          tone: readOnly ? LifeOsTagTone.info : LifeOsTagTone.warning,
          icon: readOnly ? Icons.visibility_outlined : Icons.lock_outline,
        ),
      ],
    );
  }
}

class _GoalSensors extends StatelessWidget {
  const _GoalSensors({
    required this.hub,
    required this.strings,
    required this.deletingBindings,
    required this.onBind,
    required this.onRemoveBinding,
    required this.onRetryProgress,
  });

  final McpHubState hub;
  final McpHubStrings strings;
  final Set<String> deletingBindings;
  final VoidCallback? onBind;
  final ValueChanged<McpGoalBindingDto> onRemoveBinding;
  final ValueChanged<String> onRetryProgress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final secondary2 = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    final sunken = dark
        ? LifeOSTokens.surfacesSunkenDark
        : LifeOSTokens.surfacesSunkenLight;
    return LifeOsSurface(
      key: const ValueKey<String>('mcp-goal-sensors'),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(strings.goalsTitle, style: theme.textTheme.titleSmall),
                    const SizedBox(height: LifeOSTokens.space2xs),
                    Text(
                      strings.goalsSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: LifeOSTokens.spaceXs),
              OutlinedButton.icon(
                key: const ValueKey<String>('mcp-bind-goal'),
                onPressed: onBind,
                icon: const Icon(Icons.add_link_rounded, size: 18),
                label: Text(strings.bindGoal),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(
                    LifeOSTokens.spaceTouchTarget,
                    LifeOSTokens.spaceTouchTarget,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      LifeOSTokens.radiusControl,
                    ),
                  ),
                  side: BorderSide(color: secondary2),
                  foregroundColor: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (hub.bindings.isEmpty)
            Container(
              key: const ValueKey<String>('mcp-bindings-empty'),
              width: double.infinity,
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              decoration: BoxDecoration(
                color: sunken,
                borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardIos),
                border: Border.all(color: secondary2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.noBindingsTitle,
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: LifeOSTokens.space2xs),
                  Text(
                    strings.noBindingsMessage,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: secondary,
                    ),
                  ),
                ],
              ),
            )
          else
            for (var index = 0; index < hub.bindings.length; index += 1) ...[
              if (index > 0) const SizedBox(height: LifeOSTokens.spaceXs),
              Builder(
                builder: (context) {
                  final binding = hub.bindings[index];
                  final progress = hub.progressByBinding[binding.id];
                  final failed = hub.progressErrors[binding.id] ?? false;
                  final remove = deletingBindings.contains(binding.id)
                      ? null
                      : () => onRemoveBinding(binding);
                  if (progress != null && !failed) {
                    return McpGoalProgressCard(
                      progress: progress,
                      onRemove: remove,
                    );
                  }
                  if (failed) {
                    return McpGoalProgressPlaceholder(
                      binding: binding,
                      failed: true,
                      onRemove: remove,
                      onRetry: () => onRetryProgress(binding.id),
                    );
                  }
                  return McpGoalProgressPlaceholder(
                    binding: binding,
                    loading: true,
                    onRemove: remove,
                  );
                },
              ),
            ],
        ],
      ),
    );
  }
}
