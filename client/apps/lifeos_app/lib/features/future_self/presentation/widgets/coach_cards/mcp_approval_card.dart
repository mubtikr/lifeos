/// Approval-gated MCP tool card: explicit server, tool and JSON arguments
/// before execution, honoring read-only tools, expiry and confirm/deny
/// (TASK-404; Doc 07 §6.4-50; T-P2-02 / T-W5-03).
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/future_self/data/future_self_gateway.dart';
import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the MCP approval card.
class McpApprovalCard extends ConsumerStatefulWidget {
  /// Creates the card.
  const McpApprovalCard({required this.card, super.key});

  /// Card payload.
  final McpApprovalCardView card;

  @override
  ConsumerState<McpApprovalCard> createState() => _McpApprovalCardState();
}

class _McpApprovalCardState extends ConsumerState<McpApprovalCard> {
  bool _busy = false;
  bool _failed = false;
  String? _statusOverride;

  String get _status =>
      (_statusOverride ?? widget.card.status).trim().toLowerCase();

  bool get _expired {
    final expiresAt = widget.card.expiresAt;
    if (_status == 'expired') return true;
    return _status == 'pending' &&
        expiresAt != null &&
        !expiresAt.isAfter(DateTime.now());
  }

  Future<void> _decide({required bool confirm}) async {
    final approvalId = widget.card.approvalId;
    if (approvalId == null || _busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final gateway = ref.read(futureSelfGatewayProvider);
      if (confirm) {
        await gateway.confirmMcpApproval(approvalId);
      } else {
        await gateway.denyMcpApproval(approvalId);
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusOverride = confirm ? 'confirmed' : 'denied';
      });
    } on FutureSelfFailure {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final urgent = dark
        ? LifeOSTokens.statusUrgent
        : LifeOSTokens.textPrimaryLight;
    final approvalId = widget.card.approvalId;
    final encoded = const JsonEncoder.withIndent('  ').convert(
      widget.card.arguments,
    );
    final status = _status;
    final expired = _expired;
    final readOnly = widget.card.readOnly;
    final showActions =
        !readOnly &&
        !expired &&
        status == 'pending' &&
        approvalId != null &&
        approvalId.isNotEmpty;

    return LifeOsSurface(
      key: const ValueKey<String>('mcp-approval-card'),
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.mcpApprovalTitle,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (readOnly) _Badge(label: strings.mcpReadOnlyBadge),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          _Line(label: strings.mcpServer, value: widget.card.server),
          _Line(label: strings.mcpTool, value: widget.card.tool),
          Text(
            strings.mcpArguments,
            style: theme.textTheme.labelSmall?.copyWith(color: muted),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          DecoratedBox(
            decoration: BoxDecoration(
              color: dark
                  ? LifeOSTokens.surfacesElevatedDark
                  : LifeOSTokens.surfacesElevatedLight,
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
              child: SizedBox(
                width: double.infinity,
                child: Text(encoded, style: theme.textTheme.bodySmall),
              ),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            readOnly ? strings.mcpReadOnlyNote : strings.mcpApprovalNote,
            key: const ValueKey<String>('mcp-approval-note'),
            style: theme.textTheme.labelSmall?.copyWith(color: secondary),
          ),
          if (!readOnly && status == 'confirmed')
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: LifeOSTokens.spaceXs,
              ),
              child: Text(
                strings.mcpConfirmed,
                key: const ValueKey<String>('mcp-outcome'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: LifeOSTokens.statusPositive,
                ),
              ),
            ),
          if (!readOnly && status == 'denied')
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: LifeOSTokens.spaceXs,
              ),
              child: Text(
                strings.mcpDenied,
                key: const ValueKey<String>('mcp-outcome'),
                style: theme.textTheme.labelLarge?.copyWith(color: secondary),
              ),
            ),
          if (!readOnly && expired)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: LifeOSTokens.spaceXs,
              ),
              child: Text(
                strings.mcpExpired,
                key: const ValueKey<String>('mcp-outcome'),
                style: theme.textTheme.labelLarge?.copyWith(color: secondary),
              ),
            ),
          if (_failed)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: LifeOSTokens.spaceXs,
              ),
              child: Text(
                strings.actionFailed,
                key: const ValueKey<String>('mcp-error'),
                style: theme.textTheme.bodySmall?.copyWith(color: urgent),
              ),
            ),
          if (showActions) ...[
            const SizedBox(height: LifeOSTokens.spaceSm),
            Row(
              children: [
                Expanded(
                  child: LifeOsButton(
                    key: ValueKey<String>('mcp-confirm-$approvalId'),
                    label: strings.confirm,
                    onPressed: _busy
                        ? null
                        : () => unawaited(_decide(confirm: true)),
                  ),
                ),
                const SizedBox(width: LifeOSTokens.spaceXs),
                Expanded(
                  child: LifeOsTextButton(
                    key: ValueKey<String>('mcp-deny-$approvalId'),
                    label: strings.deny,
                    onPressed: _busy
                        ? null
                        : () => unawaited(_decide(confirm: false)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark
            ? LifeOSTokens.surfacesElevatedDark
            : LifeOSTokens.surfacesElevatedLight,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.spaceXs / 2,
        ),
        child: Text(label, style: theme.textTheme.labelSmall),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: LifeOSTokens.spaceXs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: LifeOSTokens.spaceXl * 2,
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(color: muted),
            ),
          ),
          Expanded(
            child: Text(value, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
