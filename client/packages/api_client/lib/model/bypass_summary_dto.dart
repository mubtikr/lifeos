//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BypassSummaryDto {
  /// Returns a new [BypassSummaryDto] instance.
  BypassSummaryDto({
    this.byChannel = const {},
    this.byDomain = const {},
    required this.from,
    required this.to,
    required this.total,
  });

  /// Counts keyed by channel.
  Map<String, int> byChannel;

  /// Counts keyed by sanitized domain (events with a domain only).
  Map<String, int> byDomain;

  /// Range start instant (RFC 3339).
  String from;

  /// Range end instant (RFC 3339).
  String to;

  /// Total bypass events in the range.
  ///
  /// Minimum value: 0
  int total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BypassSummaryDto &&
          _deepEquality.equals(other.byChannel, byChannel) &&
          _deepEquality.equals(other.byDomain, byDomain) &&
          other.from == from &&
          other.to == to &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (byChannel.hashCode) +
      (byDomain.hashCode) +
      (from.hashCode) +
      (to.hashCode) +
      (total.hashCode);

  @override
  String toString() =>
      'BypassSummaryDto[byChannel=$byChannel, byDomain=$byDomain, from=$from, to=$to, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'by_channel'] = this.byChannel;
    json[r'by_domain'] = this.byDomain;
    json[r'from'] = this.from;
    json[r'to'] = this.to;
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [BypassSummaryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BypassSummaryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "BypassSummaryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "BypassSummaryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return BypassSummaryDto(
        byChannel: mapCastOfType<String, int>(json, r'by_channel')!,
        byDomain: mapCastOfType<String, int>(json, r'by_domain')!,
        from: mapValueOfType<String>(json, r'from')!,
        to: mapValueOfType<String>(json, r'to')!,
        total: mapValueOfType<int>(json, r'total')!,
      );
    }
    return null;
  }

  static List<BypassSummaryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BypassSummaryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BypassSummaryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BypassSummaryDto> mapFromJson(dynamic json) {
    final map = <String, BypassSummaryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BypassSummaryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BypassSummaryDto-objects as value to a dart map
  static Map<String, List<BypassSummaryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BypassSummaryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BypassSummaryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'by_channel',
    'by_domain',
    'from',
    'to',
    'total',
  };
}
