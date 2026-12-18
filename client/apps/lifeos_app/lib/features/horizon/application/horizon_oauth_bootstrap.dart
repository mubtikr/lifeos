/// Deep-link return handling for the Google Calendar OAuth flow (T-P4-02).
///
/// The backend callback can redirect the browser to
/// `lifeos://oauth/google-calendar?status=connected|denied|error&error=<code>`
/// (T-P4-01). Flutter dispatches incoming deep links to
/// [WidgetsBindingObserver]s in registration order until one returns true; the
/// shared router's
/// `GoRouteInformationProvider` is registered when `MaterialApp.router` first
/// mounts — after `LifeOsApp` watches this bootstrap — so our observer runs
/// first, hands our links to [HorizonController.handleOAuthReturn], records
/// the outcome for the connector sheet, and swallows the link before the
/// router would try to match `lifeos://…` as a route (no 404/error page).
/// Every other link returns false and reaches the router untouched.
///
/// Watched from `LifeOsApp` (same side-effect pattern as
/// `focusShieldBootstrapProvider`) so a cold start from a deep link is caught
/// before the Horizon tab is ever visited.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos_app/features/horizon/application/horizon_controller.dart';
import 'package:lifeos_app/features/horizon/domain/horizon_oauth_return_link.dart';

/// The latest OAuth return outcome handled from a deep link.
///
/// The connector sheet listens to this while it waits for the browser so a
/// denied/error return shows the mapped copy; it clears the outcome once it
/// has been consumed.
class HorizonOAuthOutcomeNotifier extends Notifier<HorizonOAuthReturnLink?> {
  @override
  HorizonOAuthReturnLink? build() => null;

  /// Records a freshly handled deep-link outcome.
  // Kept as a method so call sites read as an event, not a state mutation.
  // ignore: use_setters_to_change_properties
  void record(HorizonOAuthReturnLink link) => state = link;

  /// Clears the recorded outcome (after the sheet consumed it).
  void clear() => state = null;
}

/// The deep-link outcome provider.
final horizonOAuthOutcomeProvider =
    NotifierProvider<HorizonOAuthOutcomeNotifier, HorizonOAuthReturnLink?>(
      HorizonOAuthOutcomeNotifier.new,
    );

class _HorizonOAuthObserver with WidgetsBindingObserver {
  _HorizonOAuthObserver(this._onReturn);

  final void Function(Uri uri) _onReturn;

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) {
    final uri = routeInformation.uri;
    if (HorizonOAuthReturnLink.tryParse(uri) == null) {
      return SynchronousFuture<bool>(false);
    }
    _onReturn(uri);
    return SynchronousFuture<bool>(true);
  }
}

/// App-level OAuth return bootstrap.
final horizonOAuthBootstrapProvider = Provider<void>((ref) {
  final binding = WidgetsBinding.instance;

  void handleReturn(Uri uri) {
    unawaited(() async {
      try {
        final controller = ref.read(horizonControllerProvider.notifier);
        try {
          // Let the first load settle before refreshing status so the
          // connected snapshot is applied in order.
          await ref.read(horizonControllerProvider.future);
        } on Object {
          // Proceed with the status refresh regardless of the first load.
        }
        final handled = await controller.handleOAuthReturn(uri);
        if (handled != null) {
          ref.read(horizonOAuthOutcomeProvider.notifier).record(handled);
        }
      } on Object {
        // Calm failure: the sheet's resume/status polling remains the
        // fallback return path, so a deep-link hiccup never traps the user.
      }
    }());
  }

  final observer = _HorizonOAuthObserver(handleReturn);
  binding.addObserver(observer);
  ref.onDispose(() => binding.removeObserver(observer));
});
