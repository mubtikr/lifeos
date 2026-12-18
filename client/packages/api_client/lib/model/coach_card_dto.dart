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
    this.approvalId,
    this.arguments,
    this.budgetCheck,
    this.budgetCurrency,
    this.budgetOk,
    this.budgetRemaining,
    this.end,
    this.expires,
    this.freeOption,
    this.freeUrl,
    this.headline,
    required this.kind,
    this.memoryDays = const [],
    this.memoryStripDays,
    this.paidOption,
    this.paidPrice,
    this.paidUrl,
    this.pillarMomentum = const [],
    this.proposalId,
    this.rationale,
    this.readOnly,
    this.recommendationId,
    this.reviewId,
    this.server,
    this.skippedTiers = const [],
    this.start,
    this.status,
    this.structured,
    this.summary,
    this.tierResolved,
    this.title,
    this.tool,
    this.weekStart,
  });

  /// Stable `mcp_tool_approvals.id` for confirm/deny.
  String? approvalId;

  Object? arguments;

  /// Budget check outcome (Acquisition ROI card).
  String? budgetCheck;

  /// ISO-4217 currency of the budget snapshot.
  String? budgetCurrency;

  /// Whether the learning budget allows the paid option.
  bool? budgetOk;

  /// Decimal string remaining learning budget.
  String? budgetRemaining;

  /// Proposed slot end instant.
  DateTime? end;

  /// Expiry instant of the pending approval.
  DateTime? expires;

  /// Free option label (Acquisition ROI card).
  String? freeOption;

  /// Free option URL.
  String? freeUrl;

  /// Week headline (Weekly Scorecard card).
  String? headline;

  /// Card discriminator: `acquisition_roi`, `weekly_scorecard`, `supervisor_proposal` or `mcp_approval`.
  String kind;

  /// Memory Strip days with thumbnails and anchor/review ids.
  List<MemoryDayDto>? memoryDays;

  /// Memory Strip day count (Weekly Scorecard card).
  ///
  /// Minimum value: 0
  int? memoryStripDays;

  /// Best-value paid option label (Acquisition ROI card).
  String? paidOption;

  /// Exact paid option price label.
  String? paidPrice;

  /// Best-value paid option URL.
  String? paidUrl;

  /// Per-pillar momentum summary (Weekly Scorecard card).
  List<PillarMomentumDto>? pillarMomentum;

  /// Stable `calendar_proposals.id` for approve/shift/dismiss.
  String? proposalId;

  /// Rationale for the proposed slot.
  String? rationale;

  /// True for read-only tools (MCP Approval card).
  bool? readOnly;

  /// Persisted acquisition recommendation id (flattened structured subset).
  String? recommendationId;

  /// Persisted weekly review id (Weekly Scorecard card).
  String? reviewId;

  /// MCP server name (MCP Approval card).
  String? server;

  /// Tiers bypassed along the acquisition waterfall.
  List<String>? skippedTiers;

  /// Proposed slot start instant.
  DateTime? start;

  /// Lifecycle status (`pending|approved|shifted|dismissed`).
  String? status;

  /// Structured subset backing Acquisition ROI actions.
  AcquisitionRoiStructuredDto? structured;

  /// Proposal summary (Supervisor Schedule Proposal card).
  String? summary;

  /// Tier that resolved the acquisition waterfall.
  String? tierResolved;

  /// Proposal title (Supervisor Schedule Proposal card).
  String? title;

  /// MCP tool name (MCP Approval card).
  String? tool;

  /// Monday of the reviewed week (Weekly Scorecard card).
  String? weekStart;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CoachCardDto &&
          other.approvalId == approvalId &&
          other.arguments == arguments &&
          other.budgetCheck == budgetCheck &&
          other.budgetCurrency == budgetCurrency &&
          other.budgetOk == budgetOk &&
          other.budgetRemaining == budgetRemaining &&
          other.end == end &&
          other.expires == expires &&
          other.freeOption == freeOption &&
          other.freeUrl == freeUrl &&
          other.headline == headline &&
          other.kind == kind &&
          _deepEquality.equals(other.memoryDays, memoryDays) &&
          other.memoryStripDays == memoryStripDays &&
          other.paidOption == paidOption &&
          other.paidPrice == paidPrice &&
          other.paidUrl == paidUrl &&
          _deepEquality.equals(other.pillarMomentum, pillarMomentum) &&
          other.proposalId == proposalId &&
          other.rationale == rationale &&
          other.readOnly == readOnly &&
          other.recommendationId == recommendationId &&
          other.reviewId == reviewId &&
          other.server == server &&
          _deepEquality.equals(other.skippedTiers, skippedTiers) &&
          other.start == start &&
          other.status == status &&
          other.structured == structured &&
          other.summary == summary &&
          other.tierResolved == tierResolved &&
          other.title == title &&
          other.tool == tool &&
          other.weekStart == weekStart;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (approvalId == null ? 0 : approvalId!.hashCode) +
      (arguments == null ? 0 : arguments!.hashCode) +
      (budgetCheck == null ? 0 : budgetCheck!.hashCode) +
      (budgetCurrency == null ? 0 : budgetCurrency!.hashCode) +
      (budgetOk == null ? 0 : budgetOk!.hashCode) +
      (budgetRemaining == null ? 0 : budgetRemaining!.hashCode) +
      (end == null ? 0 : end!.hashCode) +
      (expires == null ? 0 : expires!.hashCode) +
      (freeOption == null ? 0 : freeOption!.hashCode) +
      (freeUrl == null ? 0 : freeUrl!.hashCode) +
      (headline == null ? 0 : headline!.hashCode) +
      (kind.hashCode) +
      (memoryDays == null ? 0 : memoryDays!.hashCode) +
      (memoryStripDays == null ? 0 : memoryStripDays!.hashCode) +
      (paidOption == null ? 0 : paidOption!.hashCode) +
      (paidPrice == null ? 0 : paidPrice!.hashCode) +
      (paidUrl == null ? 0 : paidUrl!.hashCode) +
      (pillarMomentum == null ? 0 : pillarMomentum!.hashCode) +
      (proposalId == null ? 0 : proposalId!.hashCode) +
      (rationale == null ? 0 : rationale!.hashCode) +
      (readOnly == null ? 0 : readOnly!.hashCode) +
      (recommendationId == null ? 0 : recommendationId!.hashCode) +
      (reviewId == null ? 0 : reviewId!.hashCode) +
      (server == null ? 0 : server!.hashCode) +
      (skippedTiers == null ? 0 : skippedTiers!.hashCode) +
      (start == null ? 0 : start!.hashCode) +
      (status == null ? 0 : status!.hashCode) +
      (structured == null ? 0 : structured!.hashCode) +
      (summary == null ? 0 : summary!.hashCode) +
      (tierResolved == null ? 0 : tierResolved!.hashCode) +
      (title == null ? 0 : title!.hashCode) +
      (tool == null ? 0 : tool!.hashCode) +
      (weekStart == null ? 0 : weekStart!.hashCode);

  @override
  String toString() =>
      'CoachCardDto[approvalId=$approvalId, arguments=$arguments, budgetCheck=$budgetCheck, budgetCurrency=$budgetCurrency, budgetOk=$budgetOk, budgetRemaining=$budgetRemaining, end=$end, expires=$expires, freeOption=$freeOption, freeUrl=$freeUrl, headline=$headline, kind=$kind, memoryDays=$memoryDays, memoryStripDays=$memoryStripDays, paidOption=$paidOption, paidPrice=$paidPrice, paidUrl=$paidUrl, pillarMomentum=$pillarMomentum, proposalId=$proposalId, rationale=$rationale, readOnly=$readOnly, recommendationId=$recommendationId, reviewId=$reviewId, server=$server, skippedTiers=$skippedTiers, start=$start, status=$status, structured=$structured, summary=$summary, tierResolved=$tierResolved, title=$title, tool=$tool, weekStart=$weekStart]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.approvalId != null) {
      json[r'approval_id'] = this.approvalId;
    } else {
      json[r'approval_id'] = null;
    }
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
    if (this.budgetCurrency != null) {
      json[r'budget_currency'] = this.budgetCurrency;
    } else {
      json[r'budget_currency'] = null;
    }
    if (this.budgetOk != null) {
      json[r'budget_ok'] = this.budgetOk;
    } else {
      json[r'budget_ok'] = null;
    }
    if (this.budgetRemaining != null) {
      json[r'budget_remaining'] = this.budgetRemaining;
    } else {
      json[r'budget_remaining'] = null;
    }
    if (this.end != null) {
      json[r'end'] = this.end!.toUtc().toIso8601String();
    } else {
      json[r'end'] = null;
    }
    if (this.expires != null) {
      json[r'expires'] = this.expires!.toUtc().toIso8601String();
    } else {
      json[r'expires'] = null;
    }
    if (this.freeOption != null) {
      json[r'free_option'] = this.freeOption;
    } else {
      json[r'free_option'] = null;
    }
    if (this.freeUrl != null) {
      json[r'free_url'] = this.freeUrl;
    } else {
      json[r'free_url'] = null;
    }
    if (this.headline != null) {
      json[r'headline'] = this.headline;
    } else {
      json[r'headline'] = null;
    }
    json[r'kind'] = this.kind;
    if (this.memoryDays != null) {
      json[r'memory_days'] = this.memoryDays;
    } else {
      json[r'memory_days'] = null;
    }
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
    if (this.paidPrice != null) {
      json[r'paid_price'] = this.paidPrice;
    } else {
      json[r'paid_price'] = null;
    }
    if (this.paidUrl != null) {
      json[r'paid_url'] = this.paidUrl;
    } else {
      json[r'paid_url'] = null;
    }
    if (this.pillarMomentum != null) {
      json[r'pillar_momentum'] = this.pillarMomentum;
    } else {
      json[r'pillar_momentum'] = null;
    }
    if (this.proposalId != null) {
      json[r'proposal_id'] = this.proposalId;
    } else {
      json[r'proposal_id'] = null;
    }
    if (this.rationale != null) {
      json[r'rationale'] = this.rationale;
    } else {
      json[r'rationale'] = null;
    }
    if (this.readOnly != null) {
      json[r'read_only'] = this.readOnly;
    } else {
      json[r'read_only'] = null;
    }
    if (this.recommendationId != null) {
      json[r'recommendation_id'] = this.recommendationId;
    } else {
      json[r'recommendation_id'] = null;
    }
    if (this.reviewId != null) {
      json[r'review_id'] = this.reviewId;
    } else {
      json[r'review_id'] = null;
    }
    if (this.server != null) {
      json[r'server'] = this.server;
    } else {
      json[r'server'] = null;
    }
    if (this.skippedTiers != null) {
      json[r'skipped_tiers'] = this.skippedTiers;
    } else {
      json[r'skipped_tiers'] = null;
    }
    if (this.start != null) {
      json[r'start'] = this.start!.toUtc().toIso8601String();
    } else {
      json[r'start'] = null;
    }
    if (this.status != null) {
      json[r'status'] = this.status;
    } else {
      json[r'status'] = null;
    }
    if (this.structured != null) {
      json[r'structured'] = this.structured;
    } else {
      json[r'structured'] = null;
    }
    if (this.summary != null) {
      json[r'summary'] = this.summary;
    } else {
      json[r'summary'] = null;
    }
    if (this.tierResolved != null) {
      json[r'tier_resolved'] = this.tierResolved;
    } else {
      json[r'tier_resolved'] = null;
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
    if (this.weekStart != null) {
      json[r'week_start'] = this.weekStart;
    } else {
      json[r'week_start'] = null;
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
        approvalId: mapValueOfType<String>(json, r'approval_id'),
        arguments: mapValueOfType<Object>(json, r'arguments'),
        budgetCheck: mapValueOfType<String>(json, r'budget_check'),
        budgetCurrency: mapValueOfType<String>(json, r'budget_currency'),
        budgetOk: mapValueOfType<bool>(json, r'budget_ok'),
        budgetRemaining: mapValueOfType<String>(json, r'budget_remaining'),
        end: mapDateTime(json, r'end', r''),
        expires: mapDateTime(json, r'expires', r''),
        freeOption: mapValueOfType<String>(json, r'free_option'),
        freeUrl: mapValueOfType<String>(json, r'free_url'),
        headline: mapValueOfType<String>(json, r'headline'),
        kind: mapValueOfType<String>(json, r'kind')!,
        memoryDays: MemoryDayDto.listFromJson(json[r'memory_days']),
        memoryStripDays: mapValueOfType<int>(json, r'memory_strip_days'),
        paidOption: mapValueOfType<String>(json, r'paid_option'),
        paidPrice: mapValueOfType<String>(json, r'paid_price'),
        paidUrl: mapValueOfType<String>(json, r'paid_url'),
        pillarMomentum:
            PillarMomentumDto.listFromJson(json[r'pillar_momentum']),
        proposalId: mapValueOfType<String>(json, r'proposal_id'),
        rationale: mapValueOfType<String>(json, r'rationale'),
        readOnly: mapValueOfType<bool>(json, r'read_only'),
        recommendationId: mapValueOfType<String>(json, r'recommendation_id'),
        reviewId: mapValueOfType<String>(json, r'review_id'),
        server: mapValueOfType<String>(json, r'server'),
        skippedTiers: json[r'skipped_tiers'] is Iterable
            ? (json[r'skipped_tiers'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        start: mapDateTime(json, r'start', r''),
        status: mapValueOfType<String>(json, r'status'),
        structured: AcquisitionRoiStructuredDto.fromJson(json[r'structured']),
        summary: mapValueOfType<String>(json, r'summary'),
        tierResolved: mapValueOfType<String>(json, r'tier_resolved'),
        title: mapValueOfType<String>(json, r'title'),
        tool: mapValueOfType<String>(json, r'tool'),
        weekStart: mapValueOfType<String>(json, r'week_start'),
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
