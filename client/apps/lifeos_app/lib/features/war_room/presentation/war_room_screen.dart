/// macOS 3-Column Strategy War Room screen (TASK-405, Doc 01 §6B-24).
///
/// Layout contract: minimum content width 1024px; fixed 220px left rail,
/// flexible center canvas and fixed 320px right inspector. Global shortcuts:
/// ⌘K toggles the Command Palette, Esc dismisses it (Doc 01 §8-10). Every
/// visual value references `LifeOSTokens` (Doc 01 §8-7).
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/features/finance/presentation/finance_deep_view_screen.dart';
import 'package:lifeos_app/features/health_habits/presentation/health_deep_view_screen.dart';
import 'package:lifeos_app/features/knowledge/presentation/knowledge_deep_view_screen.dart';
import 'package:lifeos_app/features/settings/memory_inspector/presentation/memory_inspector_screen.dart';
import 'package:lifeos_app/features/settings/presentation/settings_screen.dart';
import 'package:lifeos_app/features/war_room/application/war_room_controller.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_layout.dart';
import 'package:lifeos_app/features/war_room/domain/war_room_models.dart';
import 'package:lifeos_app/features/war_room/l10n/war_room_strings.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_center_canvas.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_command_palette.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_inspector.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_left_rail.dart';
import 'package:lifeos_app/features/war_room/presentation/widgets/war_room_min_width_notice.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Callback invoked when a rail item or palette action opens a module screen.
typedef WarRoomModuleHandler = void Function(
  BuildContext context,
  WarRoomModule module,
);

/// The Strategy War Room route (`/war-room`).
class WarRoomScreen extends ConsumerStatefulWidget {
  /// Creates the screen; [onOpenModule] is a test seam for module links.
  const WarRoomScreen({this.onOpenModule, super.key});

  /// Overrides module navigation (widget tests assert the chosen module).
  final WarRoomModuleHandler? onOpenModule;

  @override
  ConsumerState<WarRoomScreen> createState() => _WarRoomScreenState();
}

class _WarRoomScreenState extends ConsumerState<WarRoomScreen> {
  final FocusNode _screenFocus = FocusNode(debugLabel: 'WarRoomScreen');

  static bool _isPaletteOpen(WarRoomState? state) =>
      state is WarRoomPopulated && state.paletteOpen;

  @override
  void dispose() {
    _screenFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(warRoomControllerProvider);
    final controller = ref.read(warRoomControllerProvider.notifier);
    // When the palette closes, hand keyboard focus back to the screen so
    // Cmd+K keeps working.
    ref.listen<AsyncValue<WarRoomState>>(warRoomControllerProvider, (
      previous,
      next,
    ) {
      if (_isPaletteOpen(previous?.value) && !_isPaletteOpen(next.value)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _screenFocus.requestFocus();
        });
      }
    });
    final state = async.value;
    final section = state?.section ?? WarRoomSection.weeklyWarRoom;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < WarRoomLayout.minWidth) {
          return const Scaffold(body: SafeArea(child: WarRoomMinWidthNotice()));
        }
        final strings = WarRoomStrings.of(context);
        final actions = _paletteActions(strings);
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
                _togglePalette(controller),
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                _dismissPalette(controller),
          },
          child: Focus(
            focusNode: _screenFocus,
            autofocus: true,
            child: Scaffold(
              body: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      WarRoomLeftRail(
                        section: section,
                        onSelectSection: controller.selectSection,
                        onOpenModule: (module) => _openModule(context, module),
                      ),
                      Expanded(
                        child: WarRoomCenterCanvas(
                          async: async,
                          onRetry: controller.refresh,
                          onLockHighlight: () =>
                              _openModule(context, WarRoomModule.today),
                        ),
                      ),
                      WarRoomInspector(
                        async: async,
                        onRetry: controller.refresh,
                        onRunReview: controller.runWeeklyReview,
                      ),
                    ],
                  ),
                  if (state is WarRoomPopulated && state.paletteOpen) ...[
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => controller.setPaletteOpen(open: false),
                      ),
                    ),
                    Positioned.fill(
                      child: Align(
                        alignment: AlignmentDirectional.topCenter,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            top: LifeOSTokens.spaceXl,
                          ),
                          child: WarRoomCommandPalette(
                            actions: actions,
                            onSelected: (action) =>
                                _onPaletteAction(context, controller, action),
                            onDismiss: () =>
                                controller.setPaletteOpen(open: false),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _togglePalette(WarRoomController controller) {
    final current = ref.read(warRoomControllerProvider).value;
    if (current is WarRoomPopulated) {
      controller.setPaletteOpen(open: !current.paletteOpen);
    }
  }

  void _dismissPalette(WarRoomController controller) {
    final current = ref.read(warRoomControllerProvider).value;
    if (current is WarRoomPopulated && current.paletteOpen) {
      controller.setPaletteOpen(open: false);
    }
  }

  List<WarRoomPaletteAction> _paletteActions(WarRoomStrings strings) => [
    WarRoomPaletteAction(
      id: 'today',
      label: strings.actionToday,
      icon: Icons.wb_sunny_outlined,
    ),
    WarRoomPaletteAction(
      id: 'weekly',
      label: strings.actionWeekly,
      icon: Icons.calendar_view_week_outlined,
    ),
    WarRoomPaletteAction(
      id: 'memory',
      label: strings.actionMemory,
      icon: Icons.timeline_outlined,
    ),
    WarRoomPaletteAction(
      id: 'clickup',
      label: strings.actionClickup,
      icon: Icons.checklist_outlined,
    ),
    WarRoomPaletteAction(
      id: 'finance',
      label: strings.actionFinance,
      icon: Icons.account_balance_wallet_outlined,
    ),
    WarRoomPaletteAction(
      id: 'health',
      label: strings.actionHealth,
      icon: Icons.favorite_border,
    ),
    WarRoomPaletteAction(
      id: 'knowledge',
      label: strings.actionKnowledge,
      icon: Icons.menu_book_outlined,
    ),
    WarRoomPaletteAction(
      id: 'settings',
      label: strings.actionSettings,
      icon: Icons.settings_outlined,
    ),
    WarRoomPaletteAction(
      id: 'memory_inspector',
      label: strings.actionMemoryInspector,
      icon: Icons.manage_search_outlined,
    ),
  ];

  void _onPaletteAction(
    BuildContext context,
    WarRoomController controller,
    WarRoomPaletteAction action,
  ) {
    switch (action.id) {
      case 'today':
        controller.selectSection(WarRoomSection.today);
      case 'weekly':
        controller.selectSection(WarRoomSection.weeklyWarRoom);
      case 'memory':
        controller.selectSection(WarRoomSection.memoryTimeline);
      case 'clickup':
        controller.selectSection(WarRoomSection.clickupWorkspaces);
      case 'finance':
        controller.setPaletteOpen(open: false);
        _openModule(context, WarRoomModule.finance);
      case 'health':
        controller.setPaletteOpen(open: false);
        _openModule(context, WarRoomModule.health);
      case 'knowledge':
        controller.setPaletteOpen(open: false);
        _openModule(context, WarRoomModule.knowledge);
      case 'settings':
        controller.setPaletteOpen(open: false);
        _openModule(context, WarRoomModule.settings);
      case 'memory_inspector':
        controller.setPaletteOpen(open: false);
        _openModule(context, WarRoomModule.memoryInspector);
    }
  }

  void _openModule(BuildContext context, WarRoomModule module) {
    final handler = widget.onOpenModule;
    if (handler != null) {
      handler(context, module);
      return;
    }
    switch (module) {
      case WarRoomModule.today:
        GoRouter.maybeOf(context)?.go('/');
      case WarRoomModule.finance:
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const FinanceDeepViewScreen(),
          ),
        );
      case WarRoomModule.health:
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const HealthDeepViewScreen(),
          ),
        );
      case WarRoomModule.knowledge:
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const KnowledgeDeepViewScreen(),
          ),
        );
      case WarRoomModule.settings:
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const SettingsScreen(),
          ),
        );
      case WarRoomModule.memoryInspector:
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const MemoryInspectorScreen(),
          ),
        );
    }
  }
}
