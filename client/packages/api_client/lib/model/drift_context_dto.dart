//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DriftContextDto {
  /// Returns a new [DriftContextDto] instance.
  DriftContextDto({
    this.antiVisionExcerpt,
    required this.driftMinutes,
    required this.generatedAt,
    required this.highlightIncomplete,
    this.highlightScheduledEnd,
    this.highlightTitle,
    required this.laserActive,
    this.mode,
    this.sanitizedDomain,
  });

  /// Sanitized excerpt (≤280 chars) of the Anti-Vision narrative.
  String? antiVisionExcerpt;

  /// Today's accumulated drift minutes (drift-classified telemetry).
  int driftMinutes;

  /// Instant this context was generated (RFC 3339).
  String generatedAt;

  /// True only while today's Highlight is locked and incomplete.
  bool highlightIncomplete;

  /// Today's Highlight scheduled end, when one is set (RFC 3339).
  String? highlightScheduledEnd;

  /// Today's Highlight title, when one exists.
  String? highlightTitle;

  /// True while a Laser session is currently active.
  bool laserActive;

  /// Active Laser session mode (`standard|deep_lock|research`), when active.
  String? mode;

  /// Most recent sanitized destination domain, when any.
  String? sanitizedDomain;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DriftContextDto &&
          other.antiVisionExcerpt == antiVisionExcerpt &&
          other.driftMinutes == driftMinutes &&
          other.generatedAt == generatedAt &&
          other.highlightIncomplete == highlightIncomplete &&
          other.highlightScheduledEnd == highlightScheduledEnd &&
          other.highlightTitle == highlightTitle &&
          other.laserActive == laserActive &&
          other.mode == mode &&
          other.sanitizedDomain == sanitizedDomain;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (antiVisionExcerpt == null ? 0 : antiVisionExcerpt!.hashCode) +
      (driftMinutes.hashCode) +
      (generatedAt.hashCode) +
      (highlightIncomplete.hashCode) +
      (highlightScheduledEnd == null ? 0 : highlightScheduledEnd!.hashCode) +
      (highlightTitle == null ? 0 : highlightTitle!.hashCode) +
      (laserActive.hashCode) +
      (mode == null ? 0 : mode!.hashCode) +
      (sanitizedDomain == null ? 0 : sanitizedDomain!.hashCode);

  @override
  String toString() =>
      'DriftContextDto[antiVisionExcerpt=$antiVisionExcerpt, driftMinutes=$driftMinutes, generatedAt=$generatedAt, highlightIncomplete=$highlightIncomplete, highlightScheduledEnd=$highlightScheduledEnd, highlightTitle=$highlightTitle, laserActive=$laserActive, mode=$mode, sanitizedDomain=$sanitizedDomain]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.antiVisionExcerpt != null) {
      json[r'anti_vision_excerpt'] = this.antiVisionExcerpt;
    } else {
      json[r'anti_vision_excerpt'] = null;
    }
    json[r'drift_minutes'] = this.driftMinutes;
    json[r'generated_at'] = this.generatedAt;
    json[r'highlight_incomplete'] = this.highlightIncomplete;
    if (this.highlightScheduledEnd != null) {
      json[r'highlight_scheduled_end'] = this.highlightScheduledEnd;
    } else {
      json[r'highlight_scheduled_end'] = null;
    }
    if (this.highlightTitle != null) {
      json[r'highlight_title'] = this.highlightTitle;
    } else {
      json[r'highlight_title'] = null;
    }
    json[r'laser_active'] = this.laserActive;
    if (this.mode != null) {
      json[r'mode'] = this.mode;
    } else {
      json[r'mode'] = null;
    }
    if (this.sanitizedDomain != null) {
      json[r'sanitized_domain'] = this.sanitizedDomain;
    } else {
      json[r'sanitized_domain'] = null;
    }
    return json;
  }

  /// Returns a new [DriftContextDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DriftContextDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "DriftContextDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "DriftContextDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return DriftContextDto(
        antiVisionExcerpt: mapValueOfType<String>(json, r'anti_vision_excerpt'),
        driftMinutes: mapValueOfType<int>(json, r'drift_minutes')!,
        generatedAt: mapValueOfType<String>(json, r'generated_at')!,
        highlightIncomplete:
            mapValueOfType<bool>(json, r'highlight_incomplete')!,
        highlightScheduledEnd:
            mapValueOfType<String>(json, r'highlight_scheduled_end'),
        highlightTitle: mapValueOfType<String>(json, r'highlight_title'),
        laserActive: mapValueOfType<bool>(json, r'laser_active')!,
        mode: mapValueOfType<String>(json, r'mode'),
        sanitizedDomain: mapValueOfType<String>(json, r'sanitized_domain'),
      );
    }
    return null;
  }

  static List<DriftContextDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DriftContextDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DriftContextDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DriftContextDto> mapFromJson(dynamic json) {
    final map = <String, DriftContextDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DriftContextDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DriftContextDto-objects as value to a dart map
  static Map<String, List<DriftContextDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DriftContextDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DriftContextDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'drift_minutes',
    'generated_at',
    'highlight_incomplete',
    'laser_active',
  };
}
