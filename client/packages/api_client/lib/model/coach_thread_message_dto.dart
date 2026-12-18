//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CoachThreadMessageDto {
  /// Returns a new [CoachThreadMessageDto] instance.
  CoachThreadMessageDto({
    this.cards = const [],
    this.clientMessageId,
    required this.content,
    required this.createdAt,
    required this.id,
    required this.message,
    required this.role,
    required this.threadId,
    required this.tokensIn,
    required this.tokensOut,
  });

  /// Structured inline cards.
  List<CoachCardDto> cards;

  /// Client idempotency key attached to the turn.
  String? clientMessageId;

  /// Message prose/content.
  String content;

  /// Creation instant.
  DateTime createdAt;

  /// Message id.
  String id;

  /// Alias of [`Self::content`].
  String message;

  /// Speaker role (`user` or `assistant`).
  String role;

  /// Owning thread id.
  String threadId;

  /// Prompt tokens.
  ///
  /// Minimum value: 0
  int tokensIn;

  /// Completion tokens.
  ///
  /// Minimum value: 0
  int tokensOut;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CoachThreadMessageDto &&
          _deepEquality.equals(other.cards, cards) &&
          other.clientMessageId == clientMessageId &&
          other.content == content &&
          other.createdAt == createdAt &&
          other.id == id &&
          other.message == message &&
          other.role == role &&
          other.threadId == threadId &&
          other.tokensIn == tokensIn &&
          other.tokensOut == tokensOut;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (cards.hashCode) +
      (clientMessageId == null ? 0 : clientMessageId!.hashCode) +
      (content.hashCode) +
      (createdAt.hashCode) +
      (id.hashCode) +
      (message.hashCode) +
      (role.hashCode) +
      (threadId.hashCode) +
      (tokensIn.hashCode) +
      (tokensOut.hashCode);

  @override
  String toString() =>
      'CoachThreadMessageDto[cards=$cards, clientMessageId=$clientMessageId, content=$content, createdAt=$createdAt, id=$id, message=$message, role=$role, threadId=$threadId, tokensIn=$tokensIn, tokensOut=$tokensOut]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'cards'] = this.cards;
    if (this.clientMessageId != null) {
      json[r'client_message_id'] = this.clientMessageId;
    } else {
      json[r'client_message_id'] = null;
    }
    json[r'content'] = this.content;
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    json[r'id'] = this.id;
    json[r'message'] = this.message;
    json[r'role'] = this.role;
    json[r'thread_id'] = this.threadId;
    json[r'tokens_in'] = this.tokensIn;
    json[r'tokens_out'] = this.tokensOut;
    return json;
  }

  /// Returns a new [CoachThreadMessageDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CoachThreadMessageDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CoachThreadMessageDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CoachThreadMessageDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CoachThreadMessageDto(
        cards: CoachCardDto.listFromJson(json[r'cards']),
        clientMessageId: mapValueOfType<String>(json, r'client_message_id'),
        content: mapValueOfType<String>(json, r'content')!,
        createdAt: mapDateTime(json, r'created_at', r'')!,
        id: mapValueOfType<String>(json, r'id')!,
        message: mapValueOfType<String>(json, r'message')!,
        role: mapValueOfType<String>(json, r'role')!,
        threadId: mapValueOfType<String>(json, r'thread_id')!,
        tokensIn: mapValueOfType<int>(json, r'tokens_in')!,
        tokensOut: mapValueOfType<int>(json, r'tokens_out')!,
      );
    }
    return null;
  }

  static List<CoachThreadMessageDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CoachThreadMessageDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoachThreadMessageDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CoachThreadMessageDto> mapFromJson(dynamic json) {
    final map = <String, CoachThreadMessageDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CoachThreadMessageDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CoachThreadMessageDto-objects as value to a dart map
  static Map<String, List<CoachThreadMessageDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CoachThreadMessageDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CoachThreadMessageDto.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'cards',
    'content',
    'created_at',
    'id',
    'message',
    'role',
    'thread_id',
    'tokens_in',
    'tokens_out',
  };
}
