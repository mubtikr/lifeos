//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CoachChatRequest {
  /// Returns a new [CoachChatRequest] instance.
  CoachChatRequest({
    this.clientMessageId,
    this.contextPillar,
    this.goalPillar,
    required this.message,
    this.modelOverride,
    this.stream,
    this.threadId,
  });

  /// Client idempotency key; repeating it replays the completed turn.
  String? clientMessageId;

  /// Optional active pillar context (`deen|business|career|health|finance|family|growth`).
  String? contextPillar;

  /// Active goal pillar used to scope MCP tool injection.
  String? goalPillar;

  /// User message (PII is redacted server-side before any outbound call).
  String message;

  /// Optional ZDR model override (`deepseek-v4.1-flash` is the default).
  String? modelOverride;

  /// Request Server-Sent Events (`text/event-stream`) when true.
  bool? stream;

  /// Optional existing thread to continue; omitted creates a new thread.
  String? threadId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CoachChatRequest &&
          other.clientMessageId == clientMessageId &&
          other.contextPillar == contextPillar &&
          other.goalPillar == goalPillar &&
          other.message == message &&
          other.modelOverride == modelOverride &&
          other.stream == stream &&
          other.threadId == threadId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (clientMessageId == null ? 0 : clientMessageId!.hashCode) +
      (contextPillar == null ? 0 : contextPillar!.hashCode) +
      (goalPillar == null ? 0 : goalPillar!.hashCode) +
      (message.hashCode) +
      (modelOverride == null ? 0 : modelOverride!.hashCode) +
      (stream == null ? 0 : stream!.hashCode) +
      (threadId == null ? 0 : threadId!.hashCode);

  @override
  String toString() =>
      'CoachChatRequest[clientMessageId=$clientMessageId, contextPillar=$contextPillar, goalPillar=$goalPillar, message=$message, modelOverride=$modelOverride, stream=$stream, threadId=$threadId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.clientMessageId != null) {
      json[r'client_message_id'] = this.clientMessageId;
    } else {
      json[r'client_message_id'] = null;
    }
    if (this.contextPillar != null) {
      json[r'context_pillar'] = this.contextPillar;
    } else {
      json[r'context_pillar'] = null;
    }
    if (this.goalPillar != null) {
      json[r'goal_pillar'] = this.goalPillar;
    } else {
      json[r'goal_pillar'] = null;
    }
    json[r'message'] = this.message;
    if (this.modelOverride != null) {
      json[r'model_override'] = this.modelOverride;
    } else {
      json[r'model_override'] = null;
    }
    if (this.stream != null) {
      json[r'stream'] = this.stream;
    } else {
      json[r'stream'] = null;
    }
    if (this.threadId != null) {
      json[r'thread_id'] = this.threadId;
    } else {
      json[r'thread_id'] = null;
    }
    return json;
  }

  /// Returns a new [CoachChatRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CoachChatRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        requiredKeys.forEach((key) {
          assert(json.containsKey(key),
              'Required key "CoachChatRequest[$key]" is missing from JSON.');
          assert(json[key] != null,
              'Required key "CoachChatRequest[$key]" has a null value in JSON.');
        });
        return true;
      }());

      return CoachChatRequest(
        clientMessageId: mapValueOfType<String>(json, r'client_message_id'),
        contextPillar: mapValueOfType<String>(json, r'context_pillar'),
        goalPillar: mapValueOfType<String>(json, r'goal_pillar'),
        message: mapValueOfType<String>(json, r'message')!,
        modelOverride: mapValueOfType<String>(json, r'model_override'),
        stream: mapValueOfType<bool>(json, r'stream'),
        threadId: mapValueOfType<String>(json, r'thread_id'),
      );
    }
    return null;
  }

  static List<CoachChatRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CoachChatRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CoachChatRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CoachChatRequest> mapFromJson(dynamic json) {
    final map = <String, CoachChatRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CoachChatRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CoachChatRequest-objects as value to a dart map
  static Map<String, List<CoachChatRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CoachChatRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CoachChatRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'message',
  };
}
