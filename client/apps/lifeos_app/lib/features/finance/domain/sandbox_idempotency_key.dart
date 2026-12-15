/// Deterministic Idempotency-Key for the Test SMS Parser Sandbox.
///
/// The sandbox posts through the real capture pipeline (TASK-204B plan D3):
/// a stable key derived from the normalized SMS text guarantees that tapping
/// Test twice on the same message replays the stored row instead of creating
/// a duplicate (Doc 06 §2.3-5 idempotency mandate; TASK-204A D6 analog).
library;

import 'dart:convert';

final BigInt _mask64 = (BigInt.one << 64) - BigInt.one;
final BigInt _fnvOffset = BigInt.parse('14695981039346656037');
final BigInt _fnvPrime = BigInt.parse('1099511628211');

/// Computes a stable key in the `sandbox-` namespace for [rawText].
///
/// Whitespace is collapsed and trimmed first so incidental formatting does
/// not mint a new key. The result is a 64-bit FNV-1a hex digest — stable
/// across runs and devices; cryptographic strength is unnecessary because the
/// key only deduplicates this device's sandbox captures.
String sandboxIdempotencyKey(String rawText) {
  final normalized = rawText.replaceAll(RegExp(r'\s+'), ' ').trim();
  var hash = _fnvOffset;
  for (final byte in utf8.encode(normalized)) {
    hash = ((hash ^ BigInt.from(byte)) * _fnvPrime) & _mask64;
  }
  final hex = hash.toRadixString(16).padLeft(16, '0');
  return 'sandbox-$hex';
}
