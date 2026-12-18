/// Unicode bidi-isolate helpers for mixed Arabic/Latin strings.
///
/// When an email, file path, clock range, code or signed amount is
/// interpolated into an Arabic sentence, wrap it with [ltrIsolate] (U+2066 …
/// U+2069) so the run keeps its left-to-right visual order without forcing a
/// whole [Directionality] on the surrounding Arabic text. [rtlIsolate] and
/// [autoIsolate] mirror the same contract for RTL and first-strong runs.
library;

import 'package:material_ui/material_ui.dart';

/// Left-to-Right Isolate (LRI).
const String lri = '\u2066';

/// Right-to-Left Isolate (RLI).
const String rli = '\u2067';

/// First-Strong Isolate (FSI).
const String fsi = '\u2068';

/// Pop Directional Isolate (PDI).
const String pdi = '\u2069';

/// Wraps [value] in a Left-to-Right Isolate. Empty values are returned as-is.
String ltrIsolate(String value) => value.isEmpty ? value : '$lri$value$pdi';

/// Wraps [value] in a Right-to-Left Isolate. Empty values are returned as-is.
String rtlIsolate(String value) => value.isEmpty ? value : '$rli$value$pdi';

/// Wraps [value] in a First-Strong Isolate. Empty values are returned as-is.
String autoIsolate(String value) => value.isEmpty ? value : '$fsi$value$pdi';

/// Wraps [value] in the isolate matching [direction].
String bidiIsolate(String value, TextDirection direction) =>
    direction == TextDirection.rtl ? rtlIsolate(value) : ltrIsolate(value);
