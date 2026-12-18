/// Sensory Nodes panel embedded in Connectors & Settings (TASK-505B).
///
/// Lists living-room mic, Mac ScreenCaptureKit and smart glasses nodes with
/// live status pills (Listening | Sanctuary Muted — Prayer | Paused | Offline),
/// per-device mute schedules and the zero-raw-audio retention badge.
library;

import 'dart:async';

import 'package:api_client/api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/finance/presentation/widgets/finance_sheet.dart';
import 'package:lifeos_app/features/sensory/application/sensory_controller.dart';
import 'package:lifeos_app/features/sensory/domain/sensory_models.dart';
import 'package:lifeos_app/features/sensory/l10n/sensory_strings.dart';
import 'package:lifeos_app/features/sensory/presentation/widgets/post_meeting_triage_card.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Sensory Nodes panel for the Connectors section in Settings.
class SensoryNodesPanel extends ConsumerStatefulWidget {
  /// Creates the panel.
  const SensoryNodesPanel({super.key});

  @override
  ConsumerState<SensoryNodesPanel> createState() => _SensoryNodesPanelState();
}

class _SensoryNodesPanelState extends ConsumerState<SensoryNodesPanel> {
  final Set<String> _busyActions = {};
  final Set<String> _busyDevices = {};

  SensoryController get _controller =>
      ref.read(sensoryControllerProvider.notifier);

  Future<void> _refresh() async {
    if (_busyActions.contains('refresh')) return;
    setState(() => _busyActions.add('refresh'));
    try {
      await _controller.refresh();
    } finally {
      if (mounted) setState(() => _busyActions.remove('refresh'));
    }
  }

  Future<void> _resumeListening() async {
    if (_busyActions.contains('resume-all')) return;
    final strings = SensoryStrings.of(context);
    setState(() => _busyActions.add('resume-all'));
    try {
      await _controller.resumeListening();
      if (!mounted) return;
      showFinanceSnack(context, strings.resumeListeningSnack);
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.actionFailed);
    } finally {
      if (mounted) setState(() => _busyActions.remove('resume-all'));
    }
  }

  Future<void> _registerPreset(SensoryModality modality) async {
    final actionKey = 'add-${modality.wireValue}';
    if (_busyActions.contains(actionKey)) return;
    final strings = SensoryStrings.of(context);
    final (name, snack) = switch (modality) {
      SensoryModality.mic => (strings.livingRoomMicName, strings.micAddedSnack),
      SensoryModality.glasses => (
        strings.smartGlassesName,
        strings.glassesPairedSnack,
      ),
      SensoryModality.macScreenCapture => (
        strings.macCaptureName,
        strings.macEnabledSnack,
      ),
    };
    setState(() => _busyActions.add(actionKey));
    try {
      await _controller.registerDevice(
        deviceName: name,
        modality: modality.wireValue,
      );
      if (!mounted) return;
      showFinanceSnack(context, snack);
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.actionFailed);
    } finally {
      if (mounted) setState(() => _busyActions.remove(actionKey));
    }
  }

  Future<void> _setDeviceListening(
    SensoryDeviceDto device, {
    required bool listening,
  }) async {
    if (_busyDevices.contains(device.id)) return;
    final strings = SensoryStrings.of(context);
    setState(() => _busyDevices.add(device.id));
    try {
      await _controller.updateDevice(
        device.id,
        status: listening ? 'listening' : 'paused',
      );
      if (!mounted) return;
      showFinanceSnack(
        context,
        listening ? strings.resumeDeviceSnack : strings.pauseDeviceSnack,
      );
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.actionFailed);
    } finally {
      if (mounted) setState(() => _busyDevices.remove(device.id));
    }
  }

  Future<void> _editSchedules(SensoryDeviceDto device) async {
    if (_busyDevices.contains(device.id)) return;
    final saved = await showFinanceSheet<bool>(
      context: context,
      builder: (_) => SensoryMuteScheduleSheet(device: device),
    );
    if (!mounted || saved != true) return;
    showFinanceSnack(context, SensoryStrings.of(context).schedulesSavedSnack);
  }

  @override
  Widget build(BuildContext context) {
    final strings = SensoryStrings.of(context);
    final async = ref.watch(sensoryControllerProvider);
    final hub = async.value;
    if (hub == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(context, strings, showRefresh: false),
          const SizedBox(height: LifeOSTokens.spaceSm),
          if (async.isLoading)
            const LifeOsSurface(
              key: ValueKey<String>('sensory-nodes-loading'),
              padding: EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
              key: const ValueKey<String>('sensory-nodes-error'),
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
              child: ErrorStateView(
                title: strings.errorTitle,
                message: strings.errorMessage,
                retryLabel: strings.retry,
                onRetry: () => ref.invalidate(sensoryControllerProvider),
                icon: Icons.cloud_off_outlined,
              ),
            ),
        ],
      );
    }
    final dashboard = hub.dashboard;
    final devices = dashboard.devices;
    final paused = dashboard.preferences.listeningPaused;
    final refreshing = _busyActions.contains('refresh');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(
          context,
          strings,
          showRefresh: true,
          refreshing: refreshing,
          onRefresh: () => unawaited(_refresh()),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (hub.offline) ...[
          OfflineBanner(message: strings.offlineBanner),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        if (paused) ...[
          LifeOsBanner(
            key: const ValueKey<String>('sensory-listening-paused'),
            message: strings.listeningPausedBanner,
            tone: LifeOsBannerTone.warning,
            icon: Icons.pause_circle_outline_rounded,
            actionLabel: _busyActions.contains('resume-all')
                ? null
                : strings.resumeListeningAction,
            onAction: _busyActions.contains('resume-all')
                ? null
                : () => unawaited(_resumeListening()),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ],
        if (devices.isEmpty) ...[
          LifeOsSurface(
            key: const ValueKey<String>('sensory-nodes-empty'),
            padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
            child: EmptyStateView(
              icon: Icons.sensors_outlined,
              title: strings.emptyTitle,
              message: strings.emptyMessage,
              actionLabel: strings.addMicAction,
              primary: false,
              onAction: () => unawaited(_registerPreset(SensoryModality.mic)),
            ),
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
        ] else ...[
          for (final device in devices) ...[
            _DeviceCard(
              device: device,
              dashboard: dashboard,
              strings: strings,
              busy: _busyDevices.contains(device.id),
              globallyPaused: paused,
              onListeningChanged: (value) =>
                  unawaited(_setDeviceListening(device, listening: value)),
              onEditSchedules: () => unawaited(_editSchedules(device)),
            ),
            const SizedBox(height: LifeOSTokens.spaceSm),
          ],
        ],
        _quickActions(
          context,
          devices,
          skipMic: devices.isEmpty,
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        const PostMeetingTriageSection(showOfflineBanner: false),
      ],
    );
  }

  Widget _header(
    BuildContext context,
    SensoryStrings strings, {
    required bool showRefresh,
    bool refreshing = false,
    VoidCallback? onRefresh,
  }) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final accent = dark
        ? LifeOSTokens.pillarInkHighlightDark
        : LifeOSTokens.pillarInkHighlightLight;
    return LifeOsSurface(
      padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: LifeOSTokens.spaceLg,
            height: LifeOSTokens.spaceLg,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: LifeOSTokens.pillarTintAlpha),
              borderRadius: BorderRadius.circular(LifeOSTokens.radiusControl),
            ),
            child: Icon(Icons.sensors_outlined, size: 20, color: accent),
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
                  style: theme.textTheme.bodySmall?.copyWith(color: secondary),
                ),
                const SizedBox(height: LifeOSTokens.spaceXs),
                LifeOsTag(
                  key: const ValueKey<String>('sensory-retention-badge'),
                  label: strings.retentionBadge,
                  tone: LifeOsTagTone.positive,
                  icon: Icons.lock_outline_rounded,
                ),
              ],
            ),
          ),
          if (showRefresh) ...[
            const SizedBox(width: LifeOSTokens.spaceXs),
            IconButton(
              key: const ValueKey<String>('sensory-nodes-refresh'),
              tooltip: strings.refreshTooltip,
              onPressed: refreshing ? null : onRefresh,
              constraints: const BoxConstraints(
                minWidth: LifeOSTokens.spaceTouchTarget,
                minHeight: LifeOSTokens.spaceTouchTarget,
              ),
              icon: refreshing
                  ? const SizedBox.square(
                      dimension: LifeOSTokens.spaceSm,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
            ),
          ],
        ],
      ),
    );
  }

  Widget _quickActions(
    BuildContext context,
    List<SensoryDeviceDto> devices, {
    required bool skipMic,
  }) {
    final strings = SensoryStrings.of(context);
    final present = {for (final device in devices) device.modality};
    final missing = <SensoryModality>[
      if (!skipMic && !present.contains(SensoryModality.mic.wireValue))
        SensoryModality.mic,
      if (!present.contains(SensoryModality.glasses.wireValue))
        SensoryModality.glasses,
      if (!present.contains(SensoryModality.macScreenCapture.wireValue))
        SensoryModality.macScreenCapture,
    ];
    if (missing.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.addNodeTitle,
          style: theme.textTheme.titleSmall?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceXs),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            for (final modality in missing)
              LifeOsSecondaryButton(
                key: ValueKey<String>('sensory-add-${modality.wireValue}'),
                label: switch (modality) {
                  SensoryModality.mic => strings.addMicAction,
                  SensoryModality.glasses => strings.pairGlassesAction,
                  SensoryModality.macScreenCapture => strings.enableMacAction,
                },
                leadingIcon: switch (modality) {
                  SensoryModality.mic => Icons.mic_none_rounded,
                  SensoryModality.glasses => Icons.visibility_outlined,
                  SensoryModality.macScreenCapture =>
                    Icons.desktop_windows_outlined,
                },
                expanded: false,
                isLoading: _busyActions.contains('add-${modality.wireValue}'),
                onPressed: _busyActions.contains('add-${modality.wireValue}')
                    ? null
                    : () => unawaited(_registerPreset(modality)),
              ),
          ],
        ),
      ],
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.dashboard,
    required this.strings,
    required this.busy,
    required this.globallyPaused,
    required this.onListeningChanged,
    required this.onEditSchedules,
  });

  final SensoryDeviceDto device;
  final SensoryDashboardDto dashboard;
  final SensoryStrings strings;
  final bool busy;
  final bool globallyPaused;
  final ValueChanged<bool> onListeningChanged;
  final VoidCallback onEditSchedules;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final sunken = dark
        ? LifeOSTokens.surfacesSunkenDark
        : LifeOSTokens.surfacesSunkenLight;
    final modality = sensoryModalityOf(device);
    final visualStatus = sensoryDeviceVisualStatus(
      deviceStatus: device.status,
      activeSanctuaryReason: dashboard.activeSanctuaryReason,
    );
    final (statusLabel, statusTone, statusIcon) = switch (visualStatus) {
      SensoryDeviceVisualStatus.listening => (
        strings.statusListening,
        LifeOsTagTone.positive,
        Icons.graphic_eq_rounded,
      ),
      SensoryDeviceVisualStatus.sanctuaryMutedPrayer => (
        strings.statusSanctuaryPrayer,
        LifeOsTagTone.info,
        Icons.mosque_outlined,
      ),
      SensoryDeviceVisualStatus.sanctuaryMutedSleep => (
        strings.statusSanctuarySleep,
        LifeOsTagTone.info,
        Icons.bedtime_outlined,
      ),
      SensoryDeviceVisualStatus.paused => (
        strings.statusPaused,
        LifeOsTagTone.warning,
        Icons.pause_circle_outline_rounded,
      ),
      SensoryDeviceVisualStatus.offline => (
        strings.statusOffline,
        LifeOsTagTone.neutral,
        Icons.cloud_off_outlined,
      ),
    };
    final isMac = isToggleableSensoryModality(device.modality);
    final isListening = device.status == 'listening';
    final canResume = device.status == 'paused' && !globallyPaused;
    return LifeOsSurface(
      key: ValueKey<String>('sensory-device-${device.id}'),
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
                  switch (modality) {
                    SensoryModality.mic => Icons.mic_none_rounded,
                    SensoryModality.glasses => Icons.visibility_outlined,
                    SensoryModality.macScreenCapture =>
                      Icons.desktop_windows_outlined,
                  },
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
                      device.deviceName,
                      style: theme.textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: LifeOSTokens.space2xs),
                    Text(
                      strings.modalityLabel(device.modality),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                      ),
                    ),
                    const SizedBox(height: LifeOSTokens.spaceXs),
                    LifeOsTag(
                      key: ValueKey<String>('sensory-status-${device.id}'),
                      label: statusLabel,
                      tone: statusTone,
                      icon: statusIcon,
                    ),
                  ],
                ),
              ),
              if (isMac) ...[
                const SizedBox(width: LifeOSTokens.spaceXs),
                Semantics(
                  label: strings.modalityMac,
                  toggled: isListening,
                  child: Switch.adaptive(
                    key: ValueKey<String>('sensory-toggle-${device.id}'),
                    value: isListening,
                    onChanged: busy || globallyPaused
                        ? null
                        : onListeningChanged,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceSm),
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.muteSchedulesTitle,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              LifeOsTextButton(
                key: ValueKey<String>('sensory-edit-schedules-${device.id}'),
                label: strings.editSchedulesAction,
                leadingIcon: Icons.edit_calendar_outlined,
                expanded: false,
                onPressed: busy ? null : onEditSchedules,
              ),
            ],
          ),
          const SizedBox(height: LifeOSTokens.spaceXs),
          if (device.muteSchedules.isEmpty)
            Text(
              strings.noMuteSchedules,
              style: theme.textTheme.bodySmall?.copyWith(color: secondary),
            )
          else
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              children: [
                for (final schedule in device.muteSchedules)
                  _ScheduleTag(label: strings.scheduleSummary(schedule)),
              ],
            ),
          if (!isMac) ...[
            const SizedBox(height: LifeOSTokens.spaceXs),
            Wrap(
              spacing: LifeOSTokens.spaceXs,
              runSpacing: LifeOSTokens.spaceXs,
              children: [
                if (isListening)
                  LifeOsTextButton(
                    key: ValueKey<String>('sensory-pause-${device.id}'),
                    label: strings.pauseDeviceAction,
                    leadingIcon: Icons.pause_circle_outline_rounded,
                    expanded: false,
                    onPressed: busy ? null : () => onListeningChanged(false),
                  ),
                if (canResume)
                  LifeOsTextButton(
                    key: ValueKey<String>('sensory-resume-${device.id}'),
                    label: strings.resumeDeviceAction,
                    leadingIcon: Icons.play_circle_outline_rounded,
                    expanded: false,
                    onPressed: busy ? null : () => onListeningChanged(true),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduleTag extends StatelessWidget {
  const _ScheduleTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final background = dark
        ? LifeOSTokens.surfacesSelectedDark
        : LifeOSTokens.surfacesSelectedLight;
    final foreground = LifeOsTheme.secondaryText(theme.brightness);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(LifeOSTokens.radiusPill),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: LifeOSTokens.spaceXs,
          vertical: LifeOSTokens.space3xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.schedule_outlined, size: 12, color: foreground),
            const SizedBox(width: LifeOSTokens.space3xs),
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelSm?.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet/dialog for editing a node's per-device mute schedules.
class SensoryMuteScheduleSheet extends ConsumerStatefulWidget {
  /// Creates the mute schedule editor.
  const SensoryMuteScheduleSheet({required this.device, super.key});

  /// Device whose schedules are edited.
  final SensoryDeviceDto device;

  @override
  ConsumerState<SensoryMuteScheduleSheet> createState() =>
      _SensoryMuteScheduleSheetState();
}

class _SensoryMuteScheduleSheetState
    extends ConsumerState<SensoryMuteScheduleSheet> {
  late List<MuteScheduleDto> _schedules = [
    for (final schedule in widget.device.muteSchedules)
      MuteScheduleDto(
        label: schedule.label,
        startMinute: schedule.startMinute,
        endMinute: schedule.endMinute,
        days: [...schedule.days],
      ),
  ];
  bool _saving = false;

  void _addPreset(MuteScheduleDto preset) {
    setState(() {
      _schedules = [
        ..._schedules,
        MuteScheduleDto(
          label: preset.label,
          startMinute: preset.startMinute,
          endMinute: preset.endMinute,
          days: [...preset.days],
        ),
      ];
    });
  }

  void _removeAt(int index) {
    setState(() {
      _schedules = [
        for (var i = 0; i < _schedules.length; i++)
          if (i != index) _schedules[i],
      ];
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final strings = SensoryStrings.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(sensoryControllerProvider.notifier)
          .updateDevice(
            widget.device.id,
            muteSchedules: [
              for (final schedule in _schedules)
                MuteScheduleDto(
                  label: schedule.label,
                  startMinute: schedule.startMinute,
                  endMinute: schedule.endMinute,
                  days: [...schedule.days],
                ),
            ],
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object {
      if (!mounted) return;
      showFinanceSnack(context, strings.actionFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = SensoryStrings.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = LifeOsTheme.secondaryText(theme.brightness);
    final sunken = dark
        ? LifeOSTokens.surfacesSunkenDark
        : LifeOSTokens.surfacesSunkenLight;
    final border = dark
        ? LifeOSTokens.surfacesBorderSubtleDark
        : LifeOSTokens.surfacesBorderSubtleLight;
    return FinanceSheetFrame(
      title: strings.muteSchedulesTitle,
      closeTooltip: strings.close,
      onClose: _saving ? null : () => Navigator.of(context).pop(false),
      children: [
        Text(
          strings.muteSchedulesHelper,
          style: theme.textTheme.bodySmall?.copyWith(color: secondary),
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        if (_schedules.isEmpty)
          Text(
            strings.schedulesEditorEmpty,
            style: theme.textTheme.bodySmall?.copyWith(color: secondary),
          )
        else
          for (var index = 0; index < _schedules.length; index++) ...[
            if (index > 0) const SizedBox(height: LifeOSTokens.spaceXs),
            Container(
              key: ValueKey<String>('sensory-schedule-row-$index'),
              padding: const EdgeInsetsDirectional.only(
                start: LifeOSTokens.spaceSm,
                end: LifeOSTokens.spaceXs,
                top: LifeOSTokens.spaceXs,
                bottom: LifeOSTokens.spaceXs,
              ),
              decoration: BoxDecoration(
                color: sunken,
                borderRadius: BorderRadius.circular(LifeOSTokens.radiusDense),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.scheduleSummary(_schedules[index]),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  IconButton(
                    key: ValueKey<String>('sensory-schedule-remove-$index'),
                    tooltip: strings.removeScheduleTooltip,
                    onPressed: _saving ? null : () => _removeAt(index),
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
            ),
          ],
        const SizedBox(height: LifeOSTokens.spaceSm),
        Wrap(
          spacing: LifeOSTokens.spaceXs,
          runSpacing: LifeOSTokens.spaceXs,
          children: [
            LifeOsSecondaryButton(
              key: const ValueKey<String>('sensory-schedule-add-work'),
              label: strings.workHoursPreset,
              leadingIcon: Icons.work_outline_rounded,
              expanded: false,
              onPressed: _saving
                  ? null
                  : () => _addPreset(sensoryWorkHoursSchedule),
            ),
            LifeOsSecondaryButton(
              key: const ValueKey<String>('sensory-schedule-add-sleep'),
              label: strings.sleepHoursPreset,
              leadingIcon: Icons.bedtime_outlined,
              expanded: false,
              onPressed: _saving
                  ? null
                  : () => _addPreset(sensorySleepHoursSchedule),
            ),
          ],
        ),
        const SizedBox(height: LifeOSTokens.spaceSm),
        LifeOsButton(
          key: const ValueKey<String>('sensory-schedule-save'),
          label: strings.saveSchedulesAction,
          leadingIcon: Icons.check_rounded,
          isLoading: _saving,
          onPressed: () => unawaited(_save()),
        ),
      ],
    );
  }
}
