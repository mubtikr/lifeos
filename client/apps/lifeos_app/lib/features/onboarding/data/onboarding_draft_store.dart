import 'dart:convert';

import 'package:lifeos_app/core/db/lifeos_database.dart';
import 'package:lifeos_app/features/onboarding/application/onboarding_draft.dart';

/// The draft key for a user id (or the anonymous fallback before sign-in).
String onboardingDraftKey(String? userId) =>
    'onboarding.draft.${userId ?? 'anonymous'}';

/// Persists the wizard draft in the encrypted Drift cache (AC2).
///
/// The draft survives a 72-hour pause because it is written on every change
/// and only cleared when the wizard finishes or the user signs out (Doc 01
/// §8-3 Offline/Cached state: local Drift cache is the source of truth while
/// offline).
class OnboardingDraftStore {
  /// Creates the store over the encrypted database.
  ///
  /// The key resolver is invoked on every operation so the key always follows
  /// the account that is signed in *now* — a cached key would leak one user's
  /// answers to the next account on the same device.
  const OnboardingDraftStore(this._db, this._keyResolver);

  final LifeOsDatabase _db;
  final Future<String> Function() _keyResolver;

  /// Reads the persisted draft, or null when none exists.
  Future<OnboardingDraft?> read() async {
    final raw = await _db.readPayload(await _keyResolver());
    if (raw == null || raw.isEmpty) return null;
    try {
      return OnboardingDraft.tryParse(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  /// Upserts the draft (idempotent).
  Future<void> write(OnboardingDraft draft) async =>
      _db.writePayload(await _keyResolver(), jsonEncode(draft.toJson()));

  /// Clears the draft after completion.
  Future<void> clear() async => _db.writePayload(await _keyResolver(), 'null');
}
