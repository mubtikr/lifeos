//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PhotoDownloadResponse {
  /// Returns a new [PhotoDownloadResponse] instance.
  PhotoDownloadResponse({
    required this.downloadUrl,
    required this.expiresAt,
  });

  /// Signed `GET` URL valid until `expires_at`.
  String downloadUrl;

  /// URL expiry instant (RFC 3339).
  String expiresAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhotoDownloadResponse &&
          other.downloadUrl == downloadUrl &&
          other.expiresAt == expiresAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (downloadUrl.hashCode) + (expiresAt.hashCode);

  @override
  String toString() =>
      'PhotoDownloadResponse[downloadUrl=$downloadUrl, expiresAt=$expiresAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'download_url'] = this.downloadUrl;
    json[r'expires_at'] = this.expiresAt;
    return json;
  }

  /// Returns a new [PhotoDownloadResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PhotoDownloadResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PhotoDownloadResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PhotoDownloadResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PhotoDownloadResponse(
        downloadUrl: mapValueOfType<String>(json, r'download_url')!,
        expiresAt: mapValueOfType<String>(json, r'expires_at')!,
      );
    }
    return null;
  }

  static List<PhotoDownloadResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PhotoDownloadResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PhotoDownloadResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PhotoDownloadResponse> mapFromJson(dynamic json) {
    final map = <String, PhotoDownloadResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PhotoDownloadResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PhotoDownloadResponse-objects as value to a dart map
  static Map<String, List<PhotoDownloadResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PhotoDownloadResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PhotoDownloadResponse.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'download_url',
    'expires_at',
  };
}
