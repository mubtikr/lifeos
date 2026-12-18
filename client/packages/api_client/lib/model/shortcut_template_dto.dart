//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ShortcutTemplateDto {
  /// Returns a new [ShortcutTemplateDto] instance.
  ShortcutTemplateDto({
    required this.artifactRef,
    required this.automation,
    this.currencies = const [],
    required this.displayNameAr,
    required this.displayNameEn,
    this.installUrl,
    required this.institution,
    required this.intent,
    this.senderIds = const [],
    this.triggerKeywordsAr = const [],
    this.triggerKeywordsEn = const [],
    required this.type,
  });

  /// Client artifact reference path.
  String artifactRef;

  /// Automation block.
  ShortcutAutomationDto automation;

  /// Supported ISO-4217 currencies.
  List<String> currencies;

  /// Arabic display name.
  String displayNameAr;

  /// English display name.
  String displayNameEn;

  /// Optional hosted install URL.
  String? installUrl;

  /// Institution display name.
  String institution;

  /// Intent block.
  ShortcutIntentDto intent;

  /// SMS sender ids.
  List<String> senderIds;

  /// Arabic trigger keywords.
  List<String> triggerKeywordsAr;

  /// English trigger keywords.
  List<String> triggerKeywordsEn;

  /// Template type key (`type` in JSON).
  String type;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShortcutTemplateDto &&
          other.artifactRef == artifactRef &&
          other.automation == automation &&
          _deepEquality.equals(other.currencies, currencies) &&
          other.displayNameAr == displayNameAr &&
          other.displayNameEn == displayNameEn &&
          other.installUrl == installUrl &&
          other.institution == institution &&
          other.intent == intent &&
          _deepEquality.equals(other.senderIds, senderIds) &&
          _deepEquality.equals(other.triggerKeywordsAr, triggerKeywordsAr) &&
          _deepEquality.equals(other.triggerKeywordsEn, triggerKeywordsEn) &&
          other.type == type;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (artifactRef.hashCode) +
      (automation.hashCode) +
      (currencies.hashCode) +
      (displayNameAr.hashCode) +
      (displayNameEn.hashCode) +
      (installUrl == null ? 0 : installUrl!.hashCode) +
      (institution.hashCode) +
      (intent.hashCode) +
      (senderIds.hashCode) +
      (triggerKeywordsAr.hashCode) +
      (triggerKeywordsEn.hashCode) +
      (type.hashCode);

  @override
  String toString() =>
      'ShortcutTemplateDto[artifactRef=$artifactRef, automation=$automation, currencies=$currencies, displayNameAr=$displayNameAr, displayNameEn=$displayNameEn, installUrl=$installUrl, institution=$institution, intent=$intent, senderIds=$senderIds, triggerKeywordsAr=$triggerKeywordsAr, triggerKeywordsEn=$triggerKeywordsEn, type=$type]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'artifact_ref'] = this.artifactRef;
    json[r'automation'] = this.automation;
    json[r'currencies'] = this.currencies;
    json[r'display_name_ar'] = this.displayNameAr;
    json[r'display_name_en'] = this.displayNameEn;
    if (this.installUrl != null) {
      json[r'install_url'] = this.installUrl;
    } else {
      json[r'install_url'] = null;
    }
    json[r'institution'] = this.institution;
    json[r'intent'] = this.intent;
    json[r'sender_ids'] = this.senderIds;
    json[r'trigger_keywords_ar'] = this.triggerKeywordsAr;
    json[r'trigger_keywords_en'] = this.triggerKeywordsEn;
    json[r'type'] = this.type;
    return json;
  }

  /// Returns a new [ShortcutTemplateDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ShortcutTemplateDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "ShortcutTemplateDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "ShortcutTemplateDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return ShortcutTemplateDto(
        artifactRef: mapValueOfType<String>(json, r'artifact_ref')!,
        automation: ShortcutAutomationDto.fromJson(json[r'automation'])!,
        currencies: json[r'currencies'] is Iterable
            ? (json[r'currencies'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        displayNameAr: mapValueOfType<String>(json, r'display_name_ar')!,
        displayNameEn: mapValueOfType<String>(json, r'display_name_en')!,
        installUrl: mapValueOfType<String>(json, r'install_url'),
        institution: mapValueOfType<String>(json, r'institution')!,
        intent: ShortcutIntentDto.fromJson(json[r'intent'])!,
        senderIds: json[r'sender_ids'] is Iterable
            ? (json[r'sender_ids'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        triggerKeywordsAr: json[r'trigger_keywords_ar'] is Iterable
            ? (json[r'trigger_keywords_ar'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        triggerKeywordsEn: json[r'trigger_keywords_en'] is Iterable
            ? (json[r'trigger_keywords_en'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        type: mapValueOfType<String>(json, r'type')!,
      );
    }
    return null;
  }

  static List<ShortcutTemplateDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ShortcutTemplateDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ShortcutTemplateDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ShortcutTemplateDto> mapFromJson(dynamic json) {
    final map = <String, ShortcutTemplateDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ShortcutTemplateDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ShortcutTemplateDto-objects as value to a dart map
  static Map<String, List<ShortcutTemplateDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ShortcutTemplateDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ShortcutTemplateDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'artifact_ref',
    'automation',
    'currencies',
    'display_name_ar',
    'display_name_en',
    'institution',
    'intent',
    'sender_ids',
    'trigger_keywords_ar',
    'trigger_keywords_en',
    'type',
  };
}
