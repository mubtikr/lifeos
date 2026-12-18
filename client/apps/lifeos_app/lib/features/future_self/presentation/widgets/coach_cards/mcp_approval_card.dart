/// Approval-gated MCP write tool card: explicit server, tool and JSON
/// arguments before execution (TASK-404; Doc 07 §6.4-50).
library;

import 'dart:convert';

import 'package:lifeos_app/features/future_self/domain/future_self_models.dart';
import 'package:lifeos_app/features/future_self/l10n/future_self_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the MCP approval card.
class McpApprovalCard extends StatelessWidget {
  /// Creates the card.
  const McpApprovalCard({required this.card, super.key});

  /// Card payload.
  final McpApprovalCardView card;

  @override
  Widget build(BuildContext context) {
    final strings = FutureSelfStrings.of(context);
    final theme = Theme.of(context);
    final muted = LifeOsTheme.mutedText(theme.brightness);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final encoded = const JsonEncoder.withIndent('  ').convert(card.arguments);
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.mcpApprovalTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: LifeOSTokens.spaceXs),
          _Line(label: strings.mcpServer, value: card.server),
          _Line(label: strings.mcpTool, value: card.tool),
          Text(
            strings.mcpArguments,
            style: theme.textTheme.labelSmall?.copyWith(color: muted),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs / 2),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? LifeOSTokens.surfacesElevatedDark
                  : LifeOSTokens.surfacesElevatedLight,
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusCardMacos),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceXs),
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  encoded,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            strings.mcpApprovalNote,
            style: theme.textTheme.labelSmall?.copyWith(color: secondary),
          ),
        ],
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
