//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InteractionWarningDto {
  /// Returns a new [InteractionWarningDto] instance.
  InteractionWarningDto({
    required this.code,
    this.conflictingIngredients = const [],
    required this.conflictingRegimenId,
    required this.conflictingRegimenName,
    required this.disclaimer,
    required this.fastedRegimenId,
    required this.fastedRegimenName,
    required this.message,
    required this.messageCode,
    required this.params,
    required this.requiredGapMinutes,
    required this.safeFrom,
  });

  /// Machine code (`ABSORPTION_CONFLICT`).
  String code;

  /// Minerals that triggered the conflict.
  List<String> conflictingIngredients;

  /// Conflicting mineral-bearing regimen.
  String conflictingRegimenId;

  /// Human label of the conflicting regimen.
  String conflictingRegimenName;

  /// Mandatory disclaimer.
  String disclaimer;

  /// Fasted levothyroxine regimen.
  String fastedRegimenId;

  /// Human label of the fasted regimen.
  String fastedRegimenName;

  /// Educational message including the disclaimer (English compatibility).
  String message;

  /// Stable localization key for the warning class.
  String messageCode;

  Object? params;

  /// Required separation in minutes (240).
  int requiredGapMinutes;

  /// Earliest safe instant for the conflicting regimen.
  String safeFrom;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InteractionWarningDto &&
          other.code == code &&
          _deepEquality.equals(
              other.conflictingIngredients, conflictingIngredients) &&
          other.conflictingRegimenId == conflictingRegimenId &&
          other.conflictingRegimenName == conflictingRegimenName &&
          other.disclaimer == disclaimer &&
          other.fastedRegimenId == fastedRegimenId &&
          other.fastedRegimenName == fastedRegimenName &&
          other.message == message &&
          other.messageCode == messageCode &&
          other.params == params &&
          other.requiredGapMinutes == requiredGapMinutes &&
          other.safeFrom == safeFrom;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (conflictingIngredients.hashCode) +
      (conflictingRegimenId.hashCode) +
      (conflictingRegimenName.hashCode) +
      (disclaimer.hashCode) +
      (fastedRegimenId.hashCode) +
      (fastedRegimenName.hashCode) +
      (message.hashCode) +
      (messageCode.hashCode) +
      (params == null ? 0 : params!.hashCode) +
      (requiredGapMinutes.hashCode) +
      (safeFrom.hashCode);

  @override
  String toString() =>
      'InteractionWarningDto[code=$code, conflictingIngredients=$conflictingIngredients, conflictingRegimenId=$conflictingRegimenId, conflictingRegimenName=$conflictingRegimenName, disclaimer=$disclaimer, fastedRegimenId=$fastedRegimenId, fastedRegimenName=$fastedRegimenName, message=$message, messageCode=$messageCode, params=$params, requiredGapMinutes=$requiredGapMinutes, safeFrom=$safeFrom]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'conflicting_ingredients'] = this.conflictingIngredients;
    json[r'conflicting_regimen_id'] = this.conflictingRegimenId;
    json[r'conflicting_regimen_name'] = this.conflictingRegimenName;
    json[r'disclaimer'] = this.disclaimer;
    json[r'fasted_regimen_id'] = this.fastedRegimenId;
    json[r'fasted_regimen_name'] = this.fastedRegimenName;
    json[r'message'] = this.message;
    json[r'message_code'] = this.messageCode;
    if (this.params != null) {
      json[r'params'] = this.params;
    } else {
      json[r'params'] = null;
    }
    json[r'required_gap_minutes'] = this.requiredGapMinutes;
    json[r'safe_from'] = this.safeFrom;
    return json;
  }

  /// Returns a new [InteractionWarningDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InteractionWarningDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "InteractionWarningDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "InteractionWarningDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return InteractionWarningDto(
        code: mapValueOfType<String>(json, r'code')!,
        conflictingIngredients: json[r'conflicting_ingredients'] is Iterable
            ? (json[r'conflicting_ingredients'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        conflictingRegimenId:
            mapValueOfType<String>(json, r'conflicting_regimen_id')!,
        conflictingRegimenName:
            mapValueOfType<String>(json, r'conflicting_regimen_name')!,
        disclaimer: mapValueOfType<String>(json, r'disclaimer')!,
        fastedRegimenId: mapValueOfType<String>(json, r'fasted_regimen_id')!,
        fastedRegimenName:
            mapValueOfType<String>(json, r'fasted_regimen_name')!,
        message: mapValueOfType<String>(json, r'message')!,
        messageCode: mapValueOfType<String>(json, r'message_code')!,
        params: mapValueOfType<Object>(json, r'params'),
        requiredGapMinutes: mapValueOfType<int>(json, r'required_gap_minutes')!,
        safeFrom: mapValueOfType<String>(json, r'safe_from')!,
      );
    }
    return null;
  }

  static List<InteractionWarningDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InteractionWarningDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InteractionWarningDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InteractionWarningDto> mapFromJson(dynamic json) {
    final map = <String, InteractionWarningDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InteractionWarningDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InteractionWarningDto-objects as value to a dart map
  static Map<String, List<InteractionWarningDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InteractionWarningDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InteractionWarningDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'conflicting_ingredients',
    'conflicting_regimen_id',
    'conflicting_regimen_name',
    'disclaimer',
    'fasted_regimen_id',
    'fasted_regimen_name',
    'message',
    'message_code',
    'params',
    'required_gap_minutes',
    'safe_from',
  };
}
