/// Add MCP Server sheet (TASK-504B): remote HTTP endpoint or Mac-local stdio
/// bridge with opt-in subscriptions and optional bearer token.
library;

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_app/features/mcp_hub/application/mcp_hub_controller.dart';
import 'package:lifeos_app/features/mcp_hub/l10n/mcp_hub_strings.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Add MCP Server sheet; resolves `true` after registration.
Future<bool?> showAddMcpServerSheet(BuildContext context) =>
    showFinanceSheet<bool>(
      context: context,
      builder: (_) => const AddMcpServerSheet(),
    );

/// Add server form sheet.
class AddMcpServerSheet extends ConsumerStatefulWidget {
  /// Creates the add server sheet.
  const AddMcpServerSheet({super.key});

  @override
  ConsumerState<AddMcpServerSheet> createState() => _AddMcpServerSheetState();
}

class _AddMcpServerSheetState extends ConsumerState<AddMcpServerSheet> {
  final _name = TextEditingController();
  final _endpoint = TextEditingController();
  final _token = TextEditingController();
  String _transport = 'streamable_http';
  bool _subscriptions = false;
  bool _trustedLocal = false;
  bool _nameError = false;
  bool _endpointError = false;
  bool _busy = false;
  String? _failure;

  @override
  void dispose() {
    _name.dispose();
    _endpoint.dispose();
    _token.dispose();
    super.dispose();
  }

  bool get _isMac => _transport == 'mac_stdio';

  Future<void> _submit() async {
    final strings = McpHubStrings.of(context);
    final name = _name.text.trim();
    final endpoint = _endpoint.text.trim();
    final token = _token.text.trim();
    final nameError = name.isEmpty;
    final endpointError = !_isMac && endpoint.isEmpty;
    setState(() {
      _nameError = nameError;
      _endpointError = endpointError;
      _failure = null;
    });
    if (nameError || endpointError || _busy) return;
    setState(() => _busy = true);
    final request = RegisterServerRequest(
      name: name,
      transport: _transport,
      endpointOrCmd: endpoint.isEmpty ? null : endpoint,
      subscriptionsEnabled: _subscriptions,
      trustedLocal: _trustedLocal,
      auth: token.isEmpty ? null : McpAuthDto(bearerToken: token),
    );
    try {
      await ref.read(mcpHubControllerProvider.notifier).registerServer(request);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failure = strings.addServerFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = McpHubStrings.of(context);
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return FinanceSheetFrame(
      title: strings.addServerTitle,
      onClose: _busy ? null : () => Navigator.of(context).pop(false),
      closeTooltip: strings.close,
      children: [
        Text(
          strings.addServerIntro,
          style: theme.textTheme.bodySmall?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsTextField(
          key: const ValueKey<String>('mcp-server-name'),
          controller: _name,
          label: strings.serverNameLabel,
          hint: strings.serverNameHint,
          error: _nameError ? strings.serverNameRequired : null,
          enabled: !_busy,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.transportLabel, style: theme.textTheme.labelMedium),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            LifeOsChip(
              key: const ValueKey<String>('mcp-transport-http'),
              label: strings.transportRemote,
              selected: !_isMac,
              enabled: !_busy,
              onSelected: (_) => setState(() => _transport = 'streamable_http'),
            ),
            LifeOsChip(
              key: const ValueKey<String>('mcp-transport-mac'),
              label: strings.transportMacLocal,
              selected: _isMac,
              enabled: !_busy,
              onSelected: (_) => setState(() => _transport = 'mac_stdio'),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (_isMac)
          LifeOsTextField(
            key: const ValueKey<String>('mcp-server-command'),
            controller: _endpoint,
            label: strings.commandLabel,
            hint: strings.commandHint,
            enabled: !_busy,
            textInputAction: TextInputAction.next,
          )
        else
          LifeOsTextField(
            key: const ValueKey<String>('mcp-server-endpoint'),
            controller: _endpoint,
            label: strings.endpointLabel,
            hint: strings.endpointHint,
            error: _endpointError ? strings.endpointRequired : null,
            enabled: !_busy,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
          ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsTextField(
          key: const ValueKey<String>('mcp-server-token'),
          controller: _token,
          label: strings.tokenLabel,
          hint: strings.tokenHint,
          obscureText: true,
          enabled: !_busy,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        _SwitchRow(
          label: strings.subscriptionsLabel,
          helper: strings.subscriptionsHelper,
          value: _subscriptions,
          onChanged: _busy
              ? null
              : (value) => setState(() => _subscriptions = value),
          switchKey: const ValueKey<String>('mcp-server-subscriptions'),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        _SwitchRow(
          label: strings.trustedLocalLabel,
          helper: strings.trustedLocalHelper,
          value: _trustedLocal,
          onChanged: _busy
              ? null
              : (value) => setState(() => _trustedLocal = value),
          switchKey: const ValueKey<String>('mcp-server-trusted-local'),
        ),
        if (_failure != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            _failure!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: LifeOsTheme.destructiveText(theme.brightness),
            ),
          ),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          key: const ValueKey<String>('mcp-server-save'),
          label: _busy ? strings.savingServer : strings.addServerSave,
          onPressed: _busy ? null : _submit,
          isLoading: _busy,
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        LifeOsTextButton(
          label: strings.cancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.helper,
    required this.value,
    required this.onChanged,
    required this.switchKey,
  });

  final String label;
  final String helper;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Key switchKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelLarge),
              const SizedBox(height: LifeOSTokens.space2xs),
              Text(
                helper,
                style: theme.textTheme.bodySmall?.copyWith(color: secondary),
              ),
            ],
          ),
        ),
        const SizedBox(width: LifeOSTokens.spaceXs),
        Switch.adaptive(
          key: switchKey,
          value: value,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
