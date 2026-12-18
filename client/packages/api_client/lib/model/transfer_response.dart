//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TransferResponse {
  /// Returns a new [TransferResponse] instance.
  TransferResponse({
    required this.in_,
    required this.out_,
    required this.replayed,
  });

  /// Incoming (credit) leg.
  TransactionDto in_;

  /// Outgoing (debit) leg.
  TransactionDto out_;

  /// True when the Idempotency-Key had already been used.
  bool replayed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransferResponse &&
          other.in_ == in_ &&
          other.out_ == out_ &&
          other.replayed == replayed;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (in_.hashCode) + (out_.hashCode) + (replayed.hashCode);

  @override
  String toString() =>
      'TransferResponse[in_=$in_, out_=$out_, replayed=$replayed]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'in'] = this.in_;
    json[r'out'] = this.out_;
    json[r'replayed'] = this.replayed;
    return json;
  }

  /// Returns a new [TransferResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TransferResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "TransferResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "TransferResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return TransferResponse(
        in_: TransactionDto.fromJson(json[r'in'])!,
        out_: TransactionDto.fromJson(json[r'out'])!,
        replayed: mapValueOfType<bool>(json, r'replayed')!,
      );
    }
    return null;
  }

  static List<TransferResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TransferResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TransferResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TransferResponse> mapFromJson(dynamic json) {
    final map = <String, TransferResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TransferResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TransferResponse-objects as value to a dart map
  static Map<String, List<TransferResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TransferResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TransferResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'in',
    'out',
    'replayed',
  };
}
