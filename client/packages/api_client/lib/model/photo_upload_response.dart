//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PhotoUploadResponse {
  /// Returns a new [PhotoUploadResponse] instance.
  PhotoUploadResponse({
    required this.expiresAt,
    required this.photoR2Key,
    required this.uploadUrl,
  });

  /// When the URL stops working (RFC 3339).
  String expiresAt;

  /// Object-storage key the anchor must reference.
  String photoR2Key;

  /// Presigned HTTP `PUT` URL.
  String uploadUrl;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhotoUploadResponse &&
          other.expiresAt == expiresAt &&
          other.photoR2Key == photoR2Key &&
          other.uploadUrl == uploadUrl;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (expiresAt.hashCode) + (photoR2Key.hashCode) + (uploadUrl.hashCode);

  @override
  String toString() =>
      'PhotoUploadResponse[expiresAt=$expiresAt, photoR2Key=$photoR2Key, uploadUrl=$uploadUrl]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'expires_at'] = this.expiresAt;
    json[r'photo_r2_key'] = this.photoR2Key;
    json[r'upload_url'] = this.uploadUrl;
    return json;
  }

  /// Returns a new [PhotoUploadResponse] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PhotoUploadResponse? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "PhotoUploadResponse[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "PhotoUploadResponse[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return PhotoUploadResponse(
        expiresAt: mapValueOfType<String>(json, r'expires_at')!,
        photoR2Key: mapValueOfType<String>(json, r'photo_r2_key')!,
        uploadUrl: mapValueOfType<String>(json, r'upload_url')!,
      );
    }
    return null;
  }

  static List<PhotoUploadResponse> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PhotoUploadResponse>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PhotoUploadResponse.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PhotoUploadResponse> mapFromJson(dynamic json) {
    final map = <String, PhotoUploadResponse>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PhotoUploadResponse.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PhotoUploadResponse-objects as value to a dart map
  static Map<String, List<PhotoUploadResponse>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PhotoUploadResponse>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PhotoUploadResponse.listFromJson(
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
    'photo_r2_key',
    'upload_url',
  };
}
