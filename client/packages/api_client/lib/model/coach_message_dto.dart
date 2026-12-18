//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CoachMessageDto {
  /// Returns a new [CoachMessageDto] instance.
  CoachMessageDto({
    this.assistantMessageId,
    this.cards = const [],
    this.clientMessageId,
    this.createdAt,
    required this.message,
    this.messageId,
    this.threadId,
    this.userMessageId,
  });

  /// Alias of [`Self::message_id`] for clients that name it explicitly.
  String? assistantMessageId;

  /// Structured inline cards in render order.
  List<CoachCardDto> cards;

  /// Effective client idempotency key.
  String? clientMessageId;

  /// Assistant message creation instant.
  DateTime? createdAt;

  /// Assistant prose.
  String message;

  /// Persisted assistant message id.
  String? messageId;

  /// Owning thread id (persisted chat turns only).
  String? threadId;

  /// Persisted user message id of this turn.
  String? userMessageId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CoachMessageDto &&
          other.assistantMessageId == assistantMessageId &&
          _deepEquality.equals(other.cards, cards) &&
          other.clientMessageId == clientMessageId &&
          other.createdAt == createdAt &&
          other.message == message &&
          other.messageId == messageId &&
          other.threadId == threadId &&
          other.userMessageId == userMessageId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (assistantMessageId == null ? 0 : assistantMessageId!.hashCode) +
      (cards.hashCode) +
      (clientMessageId == null ? 0 : clientMessageId!.hashCode) +
      (createdAt == null ? 0 : createdAt!.hashCode) +
      (message.hashCode) +
      (messageId == null ? 0 : messageId!.hashCode) +
      (threadId == null ? 0 : threadId!.hashCode) +
      (userMessageId == null ? 0 : userMessageId!.hashCode);

  @override
  String toString() =>
      'CoachMessageDto[assistantMessageId=$assistantMessageId, cards=$cards, clientMessageId=$clientMessageId, createdAt=$createdAt, message=$message, messageId=$messageId, threadId=$threadId, userMessageId=$userMessageId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.assistantMessageId != null) {
      json[r'assistant_message_id'] = this.assistantMessageId;
    } else {
      json[r'assistant_message_id'] = null;
    }
    json[r'cards'] = this.cards;
    if (this.clientMessageId != null) {
      json[r'client_message_id'] = this.clientMessageId;
    } else {
      json[r'client_message_id'] = null;
    }
    if (this.createdAt != null) {
      json[r'created_at'] = this.createdAt!.toUtc().toIso8601String();
    } else {
      json[r'created_at'] = null;
    }
    json[r'message'] = this.message;
    if (this.messageId != null) {
      json[r'message_id'] = this.messageId;
    } else {
      json[r'message_id'] = null;
    }
    if (this.threadId != null) {
      json[r'thread_id'] = this.threadId;
    } else {
      json[r'thread_id'] = null;
    }
    if (this.userMessageId != null) {
      json[r'user_message_id'] = this.userMessageId;
    } else {
      json[r'user_message_id'] = null;
    }
    return json;
  }

  /// Returns a new [CoachMessageDto] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CoachMessageDto? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CoachMessageDto[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CoachMessageDto[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CoachMessageDto(
        assistantMessageId:
            mapValueOfType<String>(json, r'assistant_message_id'),
        cards: CoachCardDto.listFromJson(json[r'cards']),
        clientMessageId: mapValueOfType<String>(json, r'client_message_id'),
        createdAt: mapDateTime(json, r'created_at', r''),
        message: mapValueOfType<String>(json, r'message')!,
        messageId: mapValueOfType<String>(json, r'message_id'),
        threadId: mapValueOfType<String>(json, r'thread_id'),
        userMessageId: mapValueOfType<String>(json, r'user_message_id'),
      );
    }
    return null;
  }

  static List<CoachMessageDto> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CoachMessageDto>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoachMessageDto.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CoachMessageDto> mapFromJson(dynamic json) {
    final map = <String, CoachMessageDto>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CoachMessageDto.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CoachMessageDto-objects as value to a dart map
  static Map<String, List<CoachMessageDto>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CoachMessageDto>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CoachMessageDto.listFromJson(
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
    'message',
  };
}
