//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CategoryDto {
  /// Returns a new [CategoryDto] instance.
  CategoryDto({
    this.colorOverrideHex,
    this.iconKey,
    required this.id,
    required this.isPinnedHub,
    required this.name,
    this.parentCategoryId,
    required this.pillarId,
    required this.slug,
  });

  /// Optional color override.
  String? colorOverrideHex;

  /// Icon key.
  String? iconKey;

  /// Primary key.
  String id;

  /// Pinned hub flag.
  bool isPinnedHub;

  /// Display name.
  String name;

  /// Optional parent category.
  String? parentCategoryId;

  /// Owning pillar.
  String pillarId;

  /// Unique slug per user.
  String slug;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryDto &&
          other.colorOverrideHex == colorOverrideHex &&
          other.iconKey == iconKey &&
          other.id == id &&
          other.isPinnedHub == isPinnedHub &&
          other.name == name &&
          other.parentCategoryId == parentCategoryId &&
          other.pillarId == pillarId &&
          other.slug == slug;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (colorOverrideHex == null ? 0 : colorOverrideHex!.hashCode) +
      (iconKey == null ? 0 : iconKey!.hashCode) +
      (id.hashCode) +
      (isPinnedHub.hashCode) +
      (name.hashCode) +
      (parentCategoryId == null ? 0 : parentCategoryId!.hashCode) +
      (pillarId.hashCode) +
      (slug.hashCode);

  @override
  String toString() =>
      'CategoryDto[colorOverrideHex=$colorOverrideHex, iconKey=$iconKey, id=$id, isPinnedHub=$isPinnedHub, name=$name, parentCategoryId=$parentCategoryId, pillarId=$pillarId, slug=$slug]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.colorOverrideHex != null) {
      json[r'color_override_hex'] = this.colorOverrideHex;
    } else {
      json[r'color_override_hex'] = null;
    }
    if (this.iconKey != null) {
      json[r'icon_key'] = this.iconKey;
    } else {
      json[r'icon_key'] = null;
    }
    json[r'id'] = this.id;
    json[r'is_pinned_hub'] = this.isPinnedHub;
    json[r'name'] = this.name;
    if (this.parentCategoryId != null) {
      json[r'parent_category_id'] = this.parentCategoryId;
    } else {
      json[r'parent_category_id'] = null;
    }
    json[r'pillar_id'] = this.pillarId;
    json[r'slug'] = this.slug;
    return json;
  }

  /// Returns a new [CategoryDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CategoryDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CategoryDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CategoryDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CategoryDto(
        colorOverrideHex: mapValueOfType<String>(json, r'color_override_hex'),
        iconKey: mapValueOfType<String>(json, r'icon_key'),
        id: mapValueOfType<String>(json, r'id')!,
        isPinnedHub: mapValueOfType<bool>(json, r'is_pinned_hub')!,
        name: mapValueOfType<String>(json, r'name')!,
        parentCategoryId: mapValueOfType<String>(json, r'parent_category_id'),
        pillarId: mapValueOfType<String>(json, r'pillar_id')!,
        slug: mapValueOfType<String>(json, r'slug')!,
      );
    }
    return null;
  }

  static List<CategoryDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CategoryDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CategoryDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CategoryDto> mapFromJson(dynamic json) {
    final map = <String, CategoryDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CategoryDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CategoryDto-objects as value to a dart map
  static Map<String, List<CategoryDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CategoryDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CategoryDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'is_pinned_hub',
    'name',
    'pillar_id',
    'slug',
  };
}
