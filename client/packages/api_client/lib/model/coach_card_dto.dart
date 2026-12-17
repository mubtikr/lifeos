//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CoachCardDto {
  /// Returns a new [CoachCardDto] instance.
  CoachCardDto({
    this.arguments,
    this.budgetCheck,
    this.freeOption,
    this.headline,
    required this.kind,
    this.memoryStripDays,
    this.paidOption,
    this.pillarMomentum = const [],
    this.readOnly,
    this.server,
    this.summary,
    this.title,
    this.tool,
  });

  Object? arguments;

  /// Budget check outcome (Acquisition ROI card).
  String? budgetCheck;

  /// Free option label (Acquisition ROI card).
  String? freeOption;

  /// Week headline (Weekly Scorecard card).
  String? headline;

  /// Card discriminator: `acquisition_roi`, `weekly_scorecard`, `supervisor_proposal` or `mcp_approval`.
  String kind;

  /// Memory Strip day thumbnails (Weekly Scorecard card).
  ///
  /// Minimum value: 0
  int? memoryStripDays;

  /// Best-value paid option label (Acquisition ROI card).
  String? paidOption;

  /// Per-pillar momentum summary (Weekly Scorecard card).
  List<PillarMomentumDto>? pillarMomentum;

  /// True for read-only tools (MCP Approval card).
  bool? readOnly;

  /// MCP server name (MCP Approval card).
  String? server;

  /// Proposal summary (Supervisor Schedule Proposal card).
  String? summary;

  /// Proposal title (Supervisor Schedule Proposal card).
  String? title;

  /// MCP tool name (MCP Approval card).
  String? tool;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CoachCardDto &&
          other.arguments == arguments &&
          other.budgetCheck == budgetCheck &&
          other.freeOption == freeOption &&
          other.headline == headline &&
          other.kind == kind &&
          other.memoryStripDays == memoryStripDays &&
          other.paidOption == paidOption &&
          _deepEquality.equals(other.pillarMomentum, pillarMomentum) &&
          other.readOnly == readOnly &&
          other.server == server &&
          other.summary == summary &&
          other.title == title &&
          other.tool == tool;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (arguments == null ? 0 : arguments!.hashCode) +
      (budgetCheck == null ? 0 : budgetCheck!.hashCode) +
      (freeOption == null ? 0 : freeOption!.hashCode) +
      (headline == null ? 0 : headline!.hashCode) +
      (kind.hashCode) +
      (memoryStripDays == null ? 0 : memoryStripDays!.hashCode) +
      (paidOption == null ? 0 : paidOption!.hashCode) +
      (pillarMomentum == null ? 0 : pillarMomentum!.hashCode) +
      (readOnly == null ? 0 : readOnly!.hashCode) +
      (server == null ? 0 : server!.hashCode) +
      (summary == null ? 0 : summary!.hashCode) +
      (title == null ? 0 : title!.hashCode) +
      (tool == null ? 0 : tool!.hashCode);

  @override
  String toString() =>
      'CoachCardDto[arguments=$arguments, budgetCheck=$budgetCheck, freeOption=$freeOption, headline=$headline, kind=$kind, memoryStripDays=$memoryStripDays, paidOption=$paidOption, pillarMomentum=$pillarMomentum, readOnly=$readOnly, server=$server, summary=$summary, title=$title, tool=$tool]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.arguments != null) {
      json[r'arguments'] = this.arguments;
    } else {
      json[r'arguments'] = null;
    }
    if (this.budgetCheck != null) {
      json[r'budget_check'] = this.budgetCheck;
    } else {
      json[r'budget_check'] = null;
    }
    if (this.freeOption != null) {
      json[r'free_option'] = this.freeOption;
    } else {
      json[r'free_option'] = null;
    }
    if (this.headline != null) {
      json[r'headline'] = this.headline;
    } else {
      json[r'headline'] = null;
    }
    json[r'kind'] = this.kind;
    if (this.memoryStripDays != null) {
      json[r'memory_strip_days'] = this.memoryStripDays;
    } else {
      json[r'memory_strip_days'] = null;
    }
    if (this.paidOption != null) {
      json[r'paid_option'] = this.paidOption;
    } else {
      json[r'paid_option'] = null;
    }
    if (this.pillarMomentum != null) {
      json[r'pillar_momentum'] = this.pillarMomentum;
    } else {
      json[r'pillar_momentum'] = null;
    }
    if (this.readOnly != null) {
      json[r'read_only'] = this.readOnly;
    } else {
      json[r'read_only'] = null;
    }
    if (this.server != null) {
      json[r'server'] = this.server;
    } else {
      json[r'server'] = null;
    }
    if (this.summary != null) {
      json[r'summary'] = this.summary;
    } else {
      json[r'summary'] = null;
    }
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    if (this.tool != null) {
      json[r'tool'] = this.tool;
    } else {
      json[r'tool'] = null;
    }
    return json;
  }

  /// Returns a new [CoachCardDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CoachCardDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CoachCardDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CoachCardDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CoachCardDto(
        arguments: mapValueOfType<Object>(json, r'arguments'),
        budgetCheck: mapValueOfType<String>(json, r'budget_check'),
        freeOption: mapValueOfType<String>(json, r'free_option'),
        headline: mapValueOfType<String>(json, r'headline'),
        kind: mapValueOfType<String>(json, r'kind')!,
        memoryStripDays: mapValueOfType<int>(json, r'memory_strip_days'),
        paidOption: mapValueOfType<String>(json, r'paid_option'),
        pillarMomentum:
            PillarMomentumDto.listFromJson(json[r'pillar_momentum']),
        readOnly: mapValueOfType<bool>(json, r'read_only'),
        server: mapValueOfType<String>(json, r'server'),
        summary: mapValueOfType<String>(json, r'summary'),
        title: mapValueOfType<String>(json, r'title'),
        tool: mapValueOfType<String>(json, r'tool'),
      );
    }
    return null;
  }

  static List<CoachCardDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CoachCardDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoachCardDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CoachCardDto> mapFromJson(dynamic json) {
    final map = <String, CoachCardDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CoachCardDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CoachCardDto-objects as value to a dart map
  static Map<String, List<CoachCardDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CoachCardDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CoachCardDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
  };
}
