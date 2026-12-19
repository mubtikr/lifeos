/// Guided ClickUp connect dialog (T-API-05 / T-W6-01): personal-token
/// discovery → workspace/list/tag/pillar selection → encrypted registration.
///
/// The personal API token never leaves this dialog except in the authenticated
/// discovery/registration requests; it is not persisted locally or logged.
library;

import 'package:lifeos_app/core/api/lifeos_api.dart';
import 'package:lifeos_app/features/onboarding/presentation/widgets/pillar_copy.dart';
import 'package:lifeos_app/features/settings/data/settings_gateway.dart';
import 'package:lifeos_app/features/settings/domain/settings_models.dart';
import 'package:lifeos_app/features/settings/l10n/settings_strings.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the guided ClickUp connect dialog; resolves `true` after a workspace
/// is registered.
Future<bool> showClickUpConnectSheet({
  required BuildContext context,
  required SettingsGateway gateway,
  Set<String> existingTags = const <String>{},
}) async {
  final connected = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ClickUpConnectDialog(
      gateway: gateway,
      existingTags: existingTags,
    ),
  );
  return connected ?? false;
}

enum _ClickUpStep { token, select }

enum _ClickUpError { discoverFailed, noTeams, connectFailed }

class _ClickUpConnectDialog extends StatefulWidget {
  const _ClickUpConnectDialog({
    required this.gateway,
    this.existingTags = const <String>{},
  });

  final SettingsGateway gateway;
  final Set<String> existingTags;

  @override
  State<_ClickUpConnectDialog> createState() => _ClickUpConnectDialogState();
}

class _ClickUpConnectDialogState extends State<_ClickUpConnectDialog> {
  static const _workTag = 'career_income';
  static const _privateTag = 'business_mission';
  static const _pillars = <String>[
    'deen',
    'business',
    'career',
    'health',
    'finance',
    'family',
    'growth',
  ];

  final _tokenController = TextEditingController();
  _ClickUpStep _step = _ClickUpStep.token;
  _ClickUpError? _error;
  bool _busy = false;
  bool _tokenMissing = false;
  bool _listsMissing = false;
  bool _pillarTouched = false;
  ClickUpDiscovery? _discovery;
  String? _teamId;
  final Set<String> _listIds = <String>{};
  String _tag = _workTag;
  String _pillar = 'career';

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  List<ClickUpList> get _teamLists {
    final discovery = _discovery;
    final teamId = _teamId;
    if (discovery == null || teamId == null) return const [];
    return [
      for (final list in discovery.lists)
        if (list.teamId == teamId) list,
    ];
  }

  Future<void> _discover() async {
    if (_busy) return;
    final token = _tokenController.text.trim();
    if (token.isEmpty) {
      setState(() {
        _tokenMissing = true;
        _error = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _tokenMissing = false;
      _error = null;
    });
    try {
      final discovery = await widget.gateway.discoverClickUp(token);
      if (!mounted) return;
      if (discovery.teams.isEmpty) {
        setState(() {
          _busy = false;
          _discovery = null;
          _error = _ClickUpError.noTeams;
        });
        return;
      }
      final teamId = discovery.teams.first.id;
      setState(() {
        _busy = false;
        _discovery = discovery;
        _teamId = teamId;
        _listIds
          ..clear()
          ..addAll([
            for (final list in discovery.lists)
              if (list.teamId == teamId) list.id,
          ]);
        _listsMissing = false;
        _step = _ClickUpStep.select;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _ClickUpError.discoverFailed;
      });
    }
  }

  void _selectTeam(String? teamId) {
    final discovery = _discovery;
    if (teamId == null || discovery == null) return;
    setState(() {
      _teamId = teamId;
      _listIds
        ..clear()
        ..addAll([
          for (final list in discovery.lists)
            if (list.teamId == teamId) list.id,
        ]);
      _listsMissing = false;
    });
  }

  void _selectTag(String tag) {
    setState(() {
      _tag = tag;
      if (!_pillarTouched) {
        _pillar = tag == _workTag ? 'career' : 'business';
      }
    });
  }

  String _uniqueTag(String base) {
    if (!widget.existingTags.contains(base)) return base;
    for (var suffix = 2; suffix < 100; suffix++) {
      final candidate = '${base}_$suffix';
      if (!widget.existingTags.contains(candidate)) return candidate;
    }
    return '${base}_${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<void> _connect() async {
    if (_busy) return;
    final teamId = _teamId;
    if (teamId == null) return;
    final selectedLists = [
      for (final list in _teamLists)
        if (_listIds.contains(list.id)) list.id,
    ];
    if (selectedLists.isEmpty) {
      setState(() {
        _listsMissing = true;
        _error = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _listsMissing = false;
      _error = null;
    });
    try {
      var teamName = '';
      for (final team in _discovery?.teams ?? const <ClickUpTeam>[]) {
        if (team.id == teamId) {
          teamName = team.name.trim();
          break;
        }
      }
      final workspaceTag = _uniqueTag(_tag);
      final connectorId = await widget.gateway.registerClickUpWorkspace(
        apiToken: _tokenController.text.trim(),
        teamId: teamId,
        listIds: selectedLists,
        workspaceTag: workspaceTag,
        pillarKey: _pillar,
        webhookBaseUrl: lifeosApiBaseUrl,
        displayName: teamName.isEmpty ? workspaceTag : teamName,
        teamName: teamName.isEmpty ? null : teamName,
      );
      if (connectorId.isNotEmpty) {
        try {
          await widget.gateway.syncClickUpWorkspace(connectorId);
        } on Object {
          // Background sync retries; registration already succeeded.
        }
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _ClickUpError.connectFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = SettingsStrings.of(context);
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final isTokenStep = _step == _ClickUpStep.token;
    return AlertDialog(
      title: Text(
        isTokenStep ? strings.clickupConnectTitle : strings.clickupSelectTitle,
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: isTokenStep
              ? _tokenStep(context, strings, theme)
              : _selectStep(strings, theme, l10n),
        ),
      ),
      actions: isTokenStep
          ? [
              TextButton(
                key: const ValueKey<String>('clickup-cancel-cta'),
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: Text(strings.cancel),
              ),
              LifeOsButton(
                key: const ValueKey<String>('clickup-discover-cta'),
                label: strings.clickupDiscoverCta,
                expanded: false,
                isLoading: _busy,
                onPressed: _busy ? null : _discover,
              ),
            ]
          : [
              TextButton(
                key: const ValueKey<String>('clickup-back-cta'),
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _step = _ClickUpStep.token;
                        _error = null;
                        _listsMissing = false;
                      }),
                child: Text(strings.clickupBack),
              ),
              TextButton(
                key: const ValueKey<String>('clickup-cancel-cta'),
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: Text(strings.cancel),
              ),
              LifeOsButton(
                key: const ValueKey<String>('clickup-connect-cta'),
                label: strings.connect,
                expanded: false,
                isLoading: _busy,
                onPressed: _busy ? null : _connect,
              ),
            ],
    );
  }

  Widget _tokenStep(
    BuildContext context,
    SettingsStrings strings,
    ThemeData theme,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.clickupConnectIntro, style: theme.textTheme.bodyMedium),
        const SizedBox(height: LifeOSTokens.spaceSm),
        TextField(
          key: const ValueKey<String>('clickup-token-field'),
          controller: _tokenController,
          enabled: !_busy,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          textDirection: TextDirection.ltr,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _discover(),
          decoration: InputDecoration(
            labelText: strings.clickupTokenLabel,
            helperText: strings.clickupTokenHelper,
            helperMaxLines: 2,
            errorText: _tokenMissing ? strings.clickupTokenRequired : null,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(
            _error == _ClickUpError.noTeams
                ? strings.clickupNoTeams
                : strings.clickupDiscoverFailed,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }

  Widget _selectStep(
    SettingsStrings strings,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    final discovery = _discovery;
    if (discovery == null) return const SizedBox.shrink();
    final lists = _teamLists;
    final errorStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.error,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          key: const ValueKey<String>('clickup-team-field'),
          initialValue: _teamId,
          isExpanded: true,
          decoration: InputDecoration(labelText: strings.clickupTeamLabel),
          items: [
            for (final team in discovery.teams)
              DropdownMenuItem<String>(
                value: team.id,
                child: Text(team.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: _busy ? null : _selectTeam,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(
          strings.clickupListsLabel,
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: LifeOSTokens.space2xs),
        if (lists.isEmpty)
          Text(strings.clickupNoLists, style: theme.textTheme.bodySmall)
        else
          for (final list in lists)
            CheckboxListTile(
              key: ValueKey<String>('clickup-list-${list.id}'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(list.name),
              subtitle: list.spaceName == null ? null : Text(list.spaceName!),
              value: _listIds.contains(list.id),
              onChanged: _busy
                  ? null
                  : (checked) => setState(() {
                      if (checked ?? false) {
                        _listIds.add(list.id);
                      } else {
                        _listIds.remove(list.id);
                      }
                      _listsMissing = false;
                    }),
            ),
        if (_listsMissing) ...[
          const SizedBox(height: LifeOSTokens.space2xs),
          Text(strings.clickupListsRequired, style: errorStyle),
        ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        Text(strings.clickupTagLabel, style: theme.textTheme.labelLarge),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            ChoiceChip(
              key: const ValueKey<String>('clickup-tag-work'),
              label: Text(strings.clickupTagWork),
              selected: _tag == _workTag,
              onSelected: _busy ? null : (_) => _selectTag(_workTag),
            ),
            ChoiceChip(
              key: const ValueKey<String>('clickup-tag-private'),
              label: Text(strings.clickupTagPrivate),
              selected: _tag == _privateTag,
              onSelected: _busy ? null : (_) => _selectTag(_privateTag),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        DropdownButtonFormField<String>(
          key: const ValueKey<String>('clickup-pillar-field'),
          initialValue: _pillar,
          isExpanded: true,
          decoration: InputDecoration(labelText: strings.clickupPillarLabel),
          items: [
            for (final pillar in _pillars)
              DropdownMenuItem<String>(
                value: pillar,
                child: Text(pillarLabel(l10n, pillar)),
              ),
          ],
          onChanged: _busy
              ? null
              : (value) {
                  if (value == null) return;
                  setState(() {
                    _pillar = value;
                    _pillarTouched = true;
                  });
                },
        ),
        if (_error == _ClickUpError.connectFailed) ...[
          const SizedBox(height: LifeOSTokens.spaceXs),
          Text(strings.clickupConnectFailed, style: errorStyle),
        ],
      ],
    );
  }
}
