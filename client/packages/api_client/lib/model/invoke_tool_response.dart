//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InvokeToolResponse {
  /// Returns a new [InvokeToolResponse] instance.
  InvokeToolResponse({
    this.approvalId,
    this.card,
    this.result,
    required this.status,
  });

  /// Pending approval id when `status == approval_required`.
  String? approvalId;

  /// Level 1 Approval Card when `status == approval_required`.
  CoachCardDto? card;

  /// Tool result when `status == executed`.
  Object? result;

  /// `executed` or `approval_required`.
  String status;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvokeToolResponse &&
          other.approvalId == approvalId &&
          other.card == card &&
          other.result == result &&
          other.status == status;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (approvalId == null ? 0 : approvalId!.hashCode) +
      (card == null ? 0 : card!.hashCode) +
      (result == null ? 0 : result!.hashCode) +
      (status.hashCode);

  @override
  String toString() =>
      'InvokeToolResponse[approvalId=$approvalId, card=$card, result=$result, status=$status]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.approvalId != null) {
      json[r'approval_id'] = this.approvalId;
    } else {
      json[r'approval_id'] = null;
    }
    if (this.card != null) {
      json[r'card'] = this.card;
    } else {
      json[r'card'] = null;
    }
    if (this.result != null) {
      json[r'result'] = this.result;
    } else {
      json[r'result'] = null;
    }
    json[r'status'] = this.status;
    return json;
  }

  /// Returns a new [InvokeToolResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InvokeToolResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "InvokeToolResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "InvokeToolResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return InvokeToolResponse(
        approvalId: mapValueOfType<String>(json, r'approval_id'),
        card: CoachCardDto.fromJson(json[r'card']),
        result: mapValueOfType<Object>(json, r'result'),
        status: mapValueOfType<String>(json, r'status')!,
      );
    }
    return null;
  }

  static List<InvokeToolResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InvokeToolResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InvokeToolResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InvokeToolResponse> mapFromJson(dynamic json) {
    final map = <String, InvokeToolResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InvokeToolResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InvokeToolResponse-objects as value to a dart map
  static Map<String, List<InvokeToolResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InvokeToolResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InvokeToolResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'status',
  };
}
