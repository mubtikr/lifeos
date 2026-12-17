//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApiClient {
  ApiClient({
    this.basePath = 'http://localhost',
    this.authentication,
  });

  final String basePath;
  final Authentication? authentication;

  var _client = Client();
  final _defaultHeaderMap = <String, String>{};

  /// Returns the current HTTP [Client] instance to use in this class.
  ///
  /// The return value is guaranteed to never be null.
  Client get client => _client;

  /// Requests to use a new HTTP [Client] in this class.
  set client(Client newClient) {
    _client = newClient;
  }

  Map<String, String> get defaultHeaderMap => _defaultHeaderMap;

  void addDefaultHeader(String key, String value) {
    _defaultHeaderMap[key] = value;
  }

  // We don't use a Map<String, String> for queryParams.
  // If collectionFormat is 'multi', a key might appear multiple times.
  Future<Response> invokeAPI(
    String path,
    String method,
    List<QueryParam> queryParams,
    Object? body,
    Map<String, String> headerParams,
    Map<String, String> formParams,
    String? contentType,
  ) async {
    await authentication?.applyToParams(queryParams, headerParams);

    headerParams.addAll(_defaultHeaderMap);
    if (contentType != null) {
      headerParams['Content-Type'] = contentType;
    }

    final urlEncodedQueryParams = queryParams.map((param) => '$param');
    final queryString = urlEncodedQueryParams.isNotEmpty
        ? '?${urlEncodedQueryParams.join('&')}'
        : '';
    final uri = Uri.parse('$basePath$path$queryString');

    try {
      // Special case for uploading a single file which isn't a 'multipart/form-data'.
      if (body is MultipartFile &&
          (contentType == null ||
              !contentType.toLowerCase().startsWith('multipart/form-data'))) {
        final request = StreamedRequest(method, uri);
        request.headers.addAll(headerParams);
        request.contentLength = body.length;
        body.finalize().listen(
              request.sink.add,
              onDone: request.sink.close,
              // ignore: avoid_types_on_closure_parameters
              onError: (Object error, StackTrace trace) => request.sink.close(),
              cancelOnError: true,
            );
        final response = await _client.send(request);
        return Response.fromStream(response);
      }

      if (body is MultipartRequest) {
        final request = MultipartRequest(method, uri);
        request.fields.addAll(body.fields);
        request.files.addAll(body.files);
        request.headers.addAll(body.headers);
        request.headers.addAll(headerParams);
        final response = await _client.send(request);
        return Response.fromStream(response);
      }

      final msgBody = contentType == 'application/x-www-form-urlencoded'
          ? formParams
          : await serializeAsync(body);
      final nullableHeaderParams = headerParams.isEmpty ? null : headerParams;

      switch (method) {
        case 'POST':
          return await _client.post(
            uri,
            headers: nullableHeaderParams,
            body: msgBody,
          );
        case 'PUT':
          return await _client.put(
            uri,
            headers: nullableHeaderParams,
            body: msgBody,
          );
        case 'DELETE':
          return await _client.delete(
            uri,
            headers: nullableHeaderParams,
            body: msgBody,
          );
        case 'PATCH':
          return await _client.patch(
            uri,
            headers: nullableHeaderParams,
            body: msgBody,
          );
        case 'HEAD':
          return await _client.head(
            uri,
            headers: nullableHeaderParams,
          );
        case 'GET':
          return await _client.get(
            uri,
            headers: nullableHeaderParams,
          );
      }
    } on SocketException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'Socket operation failed: $method $path',
        error,
        trace,
      );
    } on TlsException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'TLS/SSL communication failed: $method $path',
        error,
        trace,
      );
    } on IOException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'I/O operation failed: $method $path',
        error,
        trace,
      );
    } on ClientException catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'HTTP connection failed: $method $path',
        error,
        trace,
      );
    } on Exception catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.badRequest,
        'Exception occurred: $method $path',
        error,
        trace,
      );
    }

    throw ApiException(
      HttpStatus.badRequest,
      'Invalid HTTP operation: $method $path',
    );
  }

  Future<dynamic> deserializeAsync(
    String value,
    String targetType, {
    bool growable = false,
  }) async =>
      // ignore: deprecated_member_use_from_same_package
      deserialize(value, targetType, growable: growable);

  @Deprecated(
      'Scheduled for removal in OpenAPI Generator 6.x. Use deserializeAsync() instead.')
  dynamic deserialize(
    String value,
    String targetType, {
    bool growable = false,
  }) {
    // Remove all spaces. Necessary for regular expressions as well.
    targetType =
        targetType.replaceAll(' ', ''); // ignore: parameter_assignments

    // If the expected target type is String, nothing to do...
    return targetType == 'String'
        ? value
        : fromJson(json.decode(value), targetType, growable: growable);
  }

  // ignore: deprecated_member_use_from_same_package
  Future<String> serializeAsync(Object? value) async => serialize(value);

  @Deprecated(
      'Scheduled for removal in OpenAPI Generator 6.x. Use serializeAsync() instead.')
  String serialize(Object? value) => value == null ? '' : json.encode(value);

  /// Returns a native instance of an OpenAPI class matching the [specified type][targetType].
  static dynamic fromJson(
    dynamic value,
    String targetType, {
    bool growable = false,
  }) {
    try {
      switch (targetType) {
        case 'String':
          return value is String ? value : value.toString();
        case 'int':
          return value is int ? value : int.parse('$value');
        case 'double':
          return value is double ? value : double.parse('$value');
        case 'bool':
          if (value is bool) {
            return value;
          }
          final valueString = '$value'.toLowerCase();
          return valueString == 'true' || valueString == '1';
        case 'DateTime':
          return value is DateTime ? value : DateTime.tryParse(value);
        case 'AccountDto':
          return AccountDto.fromJson(value);
        case 'AckDto':
          return AckDto.fromJson(value);
        case 'AcquireResearchRequest':
          return AcquireResearchRequest.fromJson(value);
        case 'AcquireResearchResponse':
          return AcquireResearchResponse.fromJson(value);
        case 'AcquisitionRecordDto':
          return AcquisitionRecordDto.fromJson(value);
        case 'AddChunkRequest':
          return AddChunkRequest.fromJson(value);
        case 'AnchorResponse':
          return AnchorResponse.fromJson(value);
        case 'ApproveProposalResponse':
          return ApproveProposalResponse.fromJson(value);
        case 'AuthorizeUrlResponse':
          return AuthorizeUrlResponse.fromJson(value);
        case 'BedtimeFajrCorrelationDto':
          return BedtimeFajrCorrelationDto.fromJson(value);
        case 'BiometricSampleRequest':
          return BiometricSampleRequest.fromJson(value);
        case 'BossFightRequest':
          return BossFightRequest.fromJson(value);
        case 'BudgetDto':
          return BudgetDto.fromJson(value);
        case 'BusyIntervalDto':
          return BusyIntervalDto.fromJson(value);
        case 'CadenceEntryDto':
          return CadenceEntryDto.fromJson(value);
        case 'CalendarEventDto':
          return CalendarEventDto.fromJson(value);
        case 'CalendarWindowResponse':
          return CalendarWindowResponse.fromJson(value);
        case 'CaptureRequest':
          return CaptureRequest.fromJson(value);
        case 'CaptureResponse':
          return CaptureResponse.fromJson(value);
        case 'CaptureSource':
          return CaptureSource.fromJson(value);
        case 'CaptureSourceOneOf':
          return CaptureSourceOneOf.fromJson(value);
        case 'CaptureSourceOneOf1':
          return CaptureSourceOneOf1.fromJson(value);
        case 'CaptureSourceOneOf2':
          return CaptureSourceOneOf2.fromJson(value);
        case 'CatalogHitDto':
          return CatalogHitDto.fromJson(value);
        case 'CatalogItemDto':
          return CatalogItemDto.fromJson(value);
        case 'ChunkDto':
          return ChunkDto.fromJson(value);
        case 'CleanupRequest':
          return CleanupRequest.fromJson(value);
        case 'CleanupSummaryResponse':
          return CleanupSummaryResponse.fromJson(value);
        case 'CoachCardDto':
          return CoachCardDto.fromJson(value);
        case 'CoachChatRequest':
          return CoachChatRequest.fromJson(value);
        case 'CoachMessageDto':
          return CoachMessageDto.fromJson(value);
        case 'ConditionDto':
          return ConditionDto.fromJson(value);
        case 'ContraindicationDto':
          return ContraindicationDto.fromJson(value);
        case 'ConvertExperimentRequest':
          return ConvertExperimentRequest.fromJson(value);
        case 'ConvertExperimentResponse':
          return ConvertExperimentResponse.fromJson(value);
        case 'CreateAccountRequest':
          return CreateAccountRequest.fromJson(value);
        case 'CreateBindingRequest':
          return CreateBindingRequest.fromJson(value);
        case 'CreateConditionRequest':
          return CreateConditionRequest.fromJson(value);
        case 'CreateHabitRequest':
          return CreateHabitRequest.fromJson(value);
        case 'CreateItemRequest':
          return CreateItemRequest.fromJson(value);
        case 'CreateLabResultRequest':
          return CreateLabResultRequest.fromJson(value);
        case 'CreateRecurringRequest':
          return CreateRecurringRequest.fromJson(value);
        case 'CreateRegimenRequest':
          return CreateRegimenRequest.fromJson(value);
        case 'CreateRelationshipRequest':
          return CreateRelationshipRequest.fromJson(value);
        case 'DailyLeverRequest':
          return DailyLeverRequest.fromJson(value);
        case 'DayStackResponse':
          return DayStackResponse.fromJson(value);
        case 'DeleteEventResponse':
          return DeleteEventResponse.fromJson(value);
        case 'DeleteWorkspaceResponse':
          return DeleteWorkspaceResponse.fromJson(value);
        case 'DeviceListItem':
          return DeviceListItem.fromJson(value);
        case 'DeviceListResponse':
          return DeviceListResponse.fromJson(value);
        case 'DeviceRegisterRequest':
          return DeviceRegisterRequest.fromJson(value);
        case 'DeviceResponse':
          return DeviceResponse.fromJson(value);
        case 'DiscoverResponse':
          return DiscoverResponse.fromJson(value);
        case 'DriftContextDto':
          return DriftContextDto.fromJson(value);
        case 'EditFactRequest':
          return EditFactRequest.fromJson(value);
        case 'ExperimentDto':
          return ExperimentDto.fromJson(value);
        case 'ExternalTaskDto':
          return ExternalTaskDto.fromJson(value);
        case 'ExternalTaskListResponse':
          return ExternalTaskListResponse.fromJson(value);
        case 'FactDto':
          return FactDto.fromJson(value);
        case 'FilmstripResponse':
          return FilmstripResponse.fromJson(value);
        case 'FilmstripSlotDto':
          return FilmstripSlotDto.fromJson(value);
        case 'FloorBreachDto':
          return FloorBreachDto.fromJson(value);
        case 'FloorCheckResponse':
          return FloorCheckResponse.fromJson(value);
        case 'FocusTimeRequest':
          return FocusTimeRequest.fromJson(value);
        case 'ForgotPasswordRequest':
          return ForgotPasswordRequest.fromJson(value);
        case 'GoalDto':
          return GoalDto.fromJson(value);
        case 'GoogleCalendarStatusResponse':
          return GoogleCalendarStatusResponse.fromJson(value);
        case 'HabitDto':
          return HabitDto.fromJson(value);
        case 'HeaderPairDto':
          return HeaderPairDto.fromJson(value);
        case 'HeatDayDto':
          return HeatDayDto.fromJson(value);
        case 'HighlightDto':
          return HighlightDto.fromJson(value);
        case 'HighlightResponse':
          return HighlightResponse.fromJson(value);
        case 'IngestFactRequest':
          return IngestFactRequest.fromJson(value);
        case 'IngestRequest':
          return IngestRequest.fromJson(value);
        case 'IngestResponse':
          return IngestResponse.fromJson(value);
        case 'InteractionDto':
          return InteractionDto.fromJson(value);
        case 'InteractionWarningDto':
          return InteractionWarningDto.fromJson(value);
        case 'InvokeToolRequest':
          return InvokeToolRequest.fromJson(value);
        case 'InvokeToolResponse':
          return InvokeToolResponse.fromJson(value);
        case 'ItemDto':
          return ItemDto.fromJson(value);
        case 'LabResultDto':
          return LabResultDto.fromJson(value);
        case 'LabSummaryResponse':
          return LabSummaryResponse.fromJson(value);
        case 'LaserSessionDto':
          return LaserSessionDto.fromJson(value);
        case 'LaserStartRequest':
          return LaserStartRequest.fromJson(value);
        case 'LaserToggleResponse':
          return LaserToggleResponse.fromJson(value);
        case 'ListLabResultsResponse':
          return ListLabResultsResponse.fromJson(value);
        case 'LockHighlightRequest':
          return LockHighlightRequest.fromJson(value);
        case 'LogDoseRequest':
          return LogDoseRequest.fromJson(value);
        case 'LogDoseResponse':
          return LogDoseResponse.fromJson(value);
        case 'LogHabitRequest':
          return LogHabitRequest.fromJson(value);
        case 'LogInteractionRequest':
          return LogInteractionRequest.fromJson(value);
        case 'LogPrayerRequest':
          return LogPrayerRequest.fromJson(value);
        case 'LogPrayerResponse':
          return LogPrayerResponse.fromJson(value);
        case 'LoginRequest':
          return LoginRequest.fromJson(value);
        case 'McpApprovalDto':
          return McpApprovalDto.fromJson(value);
        case 'McpAuthDto':
          return McpAuthDto.fromJson(value);
        case 'McpGoalBindingDto':
          return McpGoalBindingDto.fromJson(value);
        case 'McpServerDto':
          return McpServerDto.fromJson(value);
        case 'McpToolDto':
          return McpToolDto.fromJson(value);
        case 'MeResponse':
          return MeResponse.fromJson(value);
        case 'MemoryAnchorDto':
          return MemoryAnchorDto.fromJson(value);
        case 'OAuthCallbackRequest':
          return OAuthCallbackRequest.fromJson(value);
        case 'OAuthExchangeRequest':
          return OAuthExchangeRequest.fromJson(value);
        case 'OAuthExchangeResponse':
          return OAuthExchangeResponse.fromJson(value);
        case 'OAuthStartRequest':
          return OAuthStartRequest.fromJson(value);
        case 'OAuthStartResponse':
          return OAuthStartResponse.fromJson(value);
        case 'OnboardingStatusDto':
          return OnboardingStatusDto.fromJson(value);
        case 'OwnedHitDto':
          return OwnedHitDto.fromJson(value);
        case 'PaidOptionDto':
          return PaidOptionDto.fromJson(value);
        case 'PairConfirmRequest':
          return PairConfirmRequest.fromJson(value);
        case 'PairConfirmResponse':
          return PairConfirmResponse.fromJson(value);
        case 'PairRequestRequest':
          return PairRequestRequest.fromJson(value);
        case 'PairRequestResponse':
          return PairRequestResponse.fromJson(value);
        case 'PatchCalendarEventRequest':
          return PatchCalendarEventRequest.fromJson(value);
        case 'PhotoUploadRequest':
          return PhotoUploadRequest.fromJson(value);
        case 'PhotoUploadResponse':
          return PhotoUploadResponse.fromJson(value);
        case 'PillarDto':
          return PillarDto.fromJson(value);
        case 'PillarFloorRequest':
          return PillarFloorRequest.fromJson(value);
        case 'PillarMomentumDto':
          return PillarMomentumDto.fromJson(value);
        case 'PillarVisionRequest':
          return PillarVisionRequest.fromJson(value);
        case 'PrayerAnalyticsResponse':
          return PrayerAnalyticsResponse.fromJson(value);
        case 'PrayerAutoPauseSettingsDto':
          return PrayerAutoPauseSettingsDto.fromJson(value);
        case 'PrayerLocationRequest':
          return PrayerLocationRequest.fromJson(value);
        case 'PrayerLocationResponse':
          return PrayerLocationResponse.fromJson(value);
        case 'PrayerLogDto':
          return PrayerLogDto.fromJson(value);
        case 'ProblemDetails':
          return ProblemDetails.fromJson(value);
        case 'ProfileDto':
          return ProfileDto.fromJson(value);
        case 'ProgressionDto':
          return ProgressionDto.fromJson(value);
        case 'ProposalCreatedResponse':
          return ProposalCreatedResponse.fromJson(value);
        case 'ProposalDto':
          return ProposalDto.fromJson(value);
        case 'ProposalListResponse':
          return ProposalListResponse.fromJson(value);
        case 'ProposeProposalRequest':
          return ProposeProposalRequest.fromJson(value);
        case 'PutGoalsRequest':
          return PutGoalsRequest.fromJson(value);
        case 'PutPillarsRequest':
          return PutPillarsRequest.fromJson(value);
        case 'PutProfileRequest':
          return PutProfileRequest.fromJson(value);
        case 'RamadanAdaptationDto':
          return RamadanAdaptationDto.fromJson(value);
        case 'RamadanModeRequest':
          return RamadanModeRequest.fromJson(value);
        case 'RamadanModeResponse':
          return RamadanModeResponse.fromJson(value);
        case 'RealityAuditRequest':
          return RealityAuditRequest.fromJson(value);
        case 'RebalanceRequest':
          return RebalanceRequest.fromJson(value);
        case 'RebalanceResponse':
          return RebalanceResponse.fromJson(value);
        case 'RebalanceShiftDto':
          return RebalanceShiftDto.fromJson(value);
        case 'RecurringAlertDto':
          return RecurringAlertDto.fromJson(value);
        case 'RecurringScheduleDto':
          return RecurringScheduleDto.fromJson(value);
        case 'RefreshRequest':
          return RefreshRequest.fromJson(value);
        case 'RegimenDto':
          return RegimenDto.fromJson(value);
        case 'RegimenLogDto':
          return RegimenLogDto.fromJson(value);
        case 'RegimenMutationResponse':
          return RegimenMutationResponse.fromJson(value);
        case 'RegisterRequest':
          return RegisterRequest.fromJson(value);
        case 'RegisterServerRequest':
          return RegisterServerRequest.fromJson(value);
        case 'RegisterSubscriptionRequest':
          return RegisterSubscriptionRequest.fromJson(value);
        case 'RegisterWorkspaceRequest':
          return RegisterWorkspaceRequest.fromJson(value);
        case 'RejectedMutationDto':
          return RejectedMutationDto.fromJson(value);
        case 'RelationshipDto':
          return RelationshipDto.fromJson(value);
        case 'ResetPasswordRequest':
          return ResetPasswordRequest.fromJson(value);
        case 'RestockRequest':
          return RestockRequest.fromJson(value);
        case 'RevokeDeviceResponse':
          return RevokeDeviceResponse.fromJson(value);
        case 'RippleShiftDto':
          return RippleShiftDto.fromJson(value);
        case 'ScheduleProposalRequest':
          return ScheduleProposalRequest.fromJson(value);
        case 'ScheduledEventResponse':
          return ScheduledEventResponse.fromJson(value);
        case 'ScoredSlotDto':
          return ScoredSlotDto.fromJson(value);
        case 'SearchHitDto':
          return SearchHitDto.fromJson(value);
        case 'ShiftProposalResponse':
          return ShiftProposalResponse.fromJson(value);
        case 'StackProposalDto':
          return StackProposalDto.fromJson(value);
        case 'StackSlotDto':
          return StackSlotDto.fromJson(value);
        case 'SubscriptionDto':
          return SubscriptionDto.fromJson(value);
        case 'SubscriptionSummaryDto':
          return SubscriptionSummaryDto.fromJson(value);
        case 'SyncResponse':
          return SyncResponse.fromJson(value);
        case 'SyncSummaryDto':
          return SyncSummaryDto.fromJson(value);
        case 'TelemetryBatchRequest':
          return TelemetryBatchRequest.fromJson(value);
        case 'TelemetryBatchResponse':
          return TelemetryBatchResponse.fromJson(value);
        case 'TelemetrySessionRequest':
          return TelemetrySessionRequest.fromJson(value);
        case 'TelemetrySummaryResponse':
          return TelemetrySummaryResponse.fromJson(value);
        case 'TinyHabitPresetDto':
          return TinyHabitPresetDto.fromJson(value);
        case 'TokenResponse':
          return TokenResponse.fromJson(value);
        case 'TransactionDto':
          return TransactionDto.fromJson(value);
        case 'UnlockCriteriaDto':
          return UnlockCriteriaDto.fromJson(value);
        case 'UpdateConditionRequest':
          return UpdateConditionRequest.fromJson(value);
        case 'UpdateHighlightRequest':
          return UpdateHighlightRequest.fromJson(value);
        case 'UpdateItemRequest':
          return UpdateItemRequest.fromJson(value);
        case 'UpdateLabResultRequest':
          return UpdateLabResultRequest.fromJson(value);
        case 'UpdateRegimenRequest':
          return UpdateRegimenRequest.fromJson(value);
        case 'UpdateRelationshipRequest':
          return UpdateRelationshipRequest.fromJson(value);
        case 'UpsertAnchorRequest':
          return UpsertAnchorRequest.fromJson(value);
        case 'WeeklyReviewDto':
          return WeeklyReviewDto.fromJson(value);
        case 'WeeklyReviewRunDto':
          return WeeklyReviewRunDto.fromJson(value);
        case 'WorkspaceDto':
          return WorkspaceDto.fromJson(value);
        case 'WorkspaceListResponse':
          return WorkspaceListResponse.fromJson(value);
        case 'ZakatHawlResponse':
          return ZakatHawlResponse.fromJson(value);
        case 'ZakatableAssetsDto':
          return ZakatableAssetsDto.fromJson(value);
        default:
          dynamic match;
          if (value is List &&
              (match = _regList.firstMatch(targetType)?.group(1)) != null) {
            return value
                .map<dynamic>((dynamic v) => fromJson(
                      v,
                      match,
                      growable: growable,
                    ))
                .toList(growable: growable);
          }
          if (value is Set &&
              (match = _regSet.firstMatch(targetType)?.group(1)) != null) {
            return value
                .map<dynamic>((dynamic v) => fromJson(
                      v,
                      match,
                      growable: growable,
                    ))
                .toSet();
          }
          if (value is Map &&
              (match = _regMap.firstMatch(targetType)?.group(1)) != null) {
            return Map<String, dynamic>.fromIterables(
              value.keys.cast<String>(),
              value.values.map<dynamic>((dynamic v) => fromJson(
                    v,
                    match,
                    growable: growable,
                  )),
            );
          }
      }
    } on Exception catch (error, trace) {
      throw ApiException.withInner(
        HttpStatus.internalServerError,
        'Exception during deserialization.',
        error,
        trace,
      );
    }
    throw ApiException(
      HttpStatus.internalServerError,
      'Could not find a suitable class for deserialization',
    );
  }
}

/// Primarily intended for use in an isolate.
class DeserializationMessage {
  const DeserializationMessage({
    required this.json,
    required this.targetType,
    this.growable = false,
  });

  /// The JSON value to deserialize.
  final String json;

  /// Target type to deserialize to.
  final String targetType;

  /// Whether to make deserialized lists or maps growable.
  final bool growable;
}

/// Primarily intended for use in an isolate.
Future<dynamic> decodeAsync(DeserializationMessage message) async {
  // Remove all spaces. Necessary for regular expressions as well.
  final targetType = message.targetType.replaceAll(' ', '');

  // If the expected target type is String, nothing to do...
  return targetType == 'String' ? message.json : json.decode(message.json);
}

/// Primarily intended for use in an isolate.
Future<dynamic> deserializeAsync(DeserializationMessage message) async {
  // Remove all spaces. Necessary for regular expressions as well.
  final targetType = message.targetType.replaceAll(' ', '');

  // If the expected target type is String, nothing to do...
  return targetType == 'String'
      ? message.json
      : ApiClient.fromJson(
          json.decode(message.json),
          targetType,
          growable: message.growable,
        );
}

/// Primarily intended for use in an isolate.
Future<String> serializeAsync(Object? value) async =>
    value == null ? '' : json.encode(value);
