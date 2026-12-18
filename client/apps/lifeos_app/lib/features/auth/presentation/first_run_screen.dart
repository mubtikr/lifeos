import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lifeos_app/core/platform/platform_capabilities.dart';
import 'package:lifeos_app/features/auth/l10n/auth_strings.dart';
import 'package:lifeos_app/features/auth/presentation/widgets/choice_row.dart';
import 'package:lifeos_app/features/settings/data/app_settings.dart';
import 'package:lifeos_app/l10n/app_localizations.dart';
import 'package:lifeos_ui/lifeos_ui.dart';
import 'package:material_ui/material_ui.dart';

/// First-run introduction (TASK-009 context 7, Doc 01 §9): brand mark, one-line
/// value proposition, the appearance choice and the language choice, then one
/// Dawn Gold CTA into auth.
///
/// Structured so TASK-101's 3-stage excavation wizard can insert its stages
/// after this screen without rework: the choice rows are self-contained
/// widgets shared with Settings.
///
/// Five states (Doc 01 §8-3): Loading = the native branded splash hands
/// straight over to this branded screen while the persisted choices resolve —
/// the choices render immediately on the system defaults and rebuild in place
/// when the stored values arrive, so the screen is never blank or blocked;
/// Empty = not applicable (a static choice screen with no dataset, so there is
/// nothing to be empty); Populated = the designed state; Offline = identical to
/// Populated (the screen makes no network call, so connectivity changes
/// nothing); Error = the defaults (system/system) stay usable and the calm copy
/// renders inline with the CTA still enabled.
class FirstRunScreen extends ConsumerWidget {
  /// Creates the introduction screen.
  const FirstRunScreen({super.key});

  static const _markAsset = 'assets/brand/lifeos_mark.png';

  void _start(BuildContext context, WidgetRef ref) {
    // The in-memory state updates synchronously (the router's redirect reads
    // it), so the CTA never waits on disk; the write lands in the background.
    unawaited(ref.read(appSettingsProvider.notifier).completeFirstRun());
    context.go('/login');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final authStrings = AuthStrings.of(context);
    final theme = Theme.of(context);
    final settings = ref.watch(appSettingsProvider);
    final value = settings.value ?? const AppSettingsState();

    return Scaffold(
      body: SafeArea(
        // Desktop variant (Doc 09 v3.8/v3.9): a readable column on desktop
        // (macOS + Windows) instead of full-width stretched phone fields;
        // mobile stays full-width.
        child: Align(
          alignment: AlignmentDirectional.topCenter,
          child: SizedBox(
            width: ref.watch(platformCapabilitiesProvider).isDesktop
                ? 720
                : double.infinity,
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.all(LifeOSTokens.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: LifeOSTokens.spaceXl),
                  Center(
                    child: Image.asset(
                      _markAsset,
                      height: LifeOSTokens.spaceXl * 2,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceMd),
                  Text(
                    authStrings.firstRunTitle,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: LifeOSTokens.spaceXs),
                  Text(
                    authStrings.firstRunValueProp,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: LifeOsTheme.secondaryText(theme.brightness),
                    ),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceLg),
                  LifeOsSurface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ChoiceRow<ThemeMode>(
                          title: l10n.appearanceTitle,
                          selected: value.themeMode,
                          options: [
                            ChoiceOption(
                              value: ThemeMode.system,
                              label: l10n.appearanceSystem,
                            ),
                            ChoiceOption(
                              value: ThemeMode.light,
                              label: l10n.appearanceLight,
                            ),
                            ChoiceOption(
                              value: ThemeMode.dark,
                              label: l10n.appearanceDark,
                            ),
                          ],
                          onSelected: (mode) => ref
                              .read(appSettingsProvider.notifier)
                              .setThemeMode(mode),
                        ),
                        const SizedBox(height: LifeOSTokens.spaceMd),
                        ChoiceRow<LocalePreference>(
                          title: l10n.languageTitle,
                          selected: value.localePreference,
                          options: [
                            ChoiceOption(
                              value: LocalePreference.system,
                              label: l10n.languageSystem,
                            ),
                            ChoiceOption(
                              value: LocalePreference.english,
                              label: l10n.languageEnglish,
                            ),
                            ChoiceOption(
                              value: LocalePreference.arabic,
                              label: l10n.languageArabic,
                            ),
                          ],
                          onSelected: (preference) => ref
                              .read(appSettingsProvider.notifier)
                              .setLocalePreference(preference),
                        ),
                      ],
                    ),
                  ),
                  if (settings.hasError) ...[
                    const SizedBox(height: LifeOSTokens.spaceSm),
                    Semantics(
                      liveRegion: true,
                      child: CalmErrorView(
                        title: authStrings.firstRunErrorTitle,
                        message: authStrings.firstRunErrorBody,
                      ),
                    ),
                  ],
                  const SizedBox(height: LifeOSTokens.spaceLg),
                  LifeOsButton(
                    label: authStrings.firstRunGetStarted,
                    onPressed: () => _start(context, ref),
                  ),
                  const SizedBox(height: LifeOSTokens.spaceSm),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
