//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LiveKitTokenDto {
  /// Returns a new [LiveKitTokenDto] instance.
  LiveKitTokenDto({
    required this.expiresAt,
    required this.room,
    required this.token,
    required this.url,
  });

  /// Expiry instant.
  DateTime expiresAt;

  /// Room name.
  String room;

  /// HS256 room token.
  String token;

  /// LiveKit websocket URL.
  String url;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LiveKitTokenDto &&
          other.expiresAt == expiresAt &&
          other.room == room &&
          other.token == token &&
          other.url == url;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (expiresAt.hashCode) +
      (room.hashCode) +
      (token.hashCode) +
      (url.hashCode);

  @override
  String toString() =>
      'LiveKitTokenDto[expiresAt=$expiresAt, room=$room, token=$token, url=$url]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'expires_at'] = this.expiresAt.toUtc().toIso8601String();
    json[r'room'] = this.room;
    json[r'token'] = this.token;
    json[r'url'] = this.url;
    return json;
  }

  /// Returns a new [LiveKitTokenDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LiveKitTokenDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "LiveKitTokenDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "LiveKitTokenDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return LiveKitTokenDto(
        expiresAt: mapDateTime(json, r'expires_at', r'')!,
        room: mapValueOfType<String>(json, r'room')!,
        token: mapValueOfType<String>(json, r'token')!,
        url: mapValueOfType<String>(json, r'url')!,
      );
    }
    return null;
  }

  static List<LiveKitTokenDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LiveKitTokenDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LiveKitTokenDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LiveKitTokenDto> mapFromJson(dynamic json) {
    final map = <String, LiveKitTokenDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LiveKitTokenDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LiveKitTokenDto-objects as value to a dart map
  static Map<String, List<LiveKitTokenDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LiveKitTokenDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LiveKitTokenDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'expires_at',
    'room',
    'token',
    'url',
  };
}
