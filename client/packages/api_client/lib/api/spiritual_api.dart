//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SpiritualApi {
  SpiritualApi([ApiClient? apiClient])
      : apiClient = apiClient ?? defaultApiClient;

  final ApiClient apiClient;

  /// `GET /api/v1/prayer/times?date&lat&lng&method&tz`: DST-correct local prayer times from explicit coordinates (minutes from local midnight + instants).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Day `YYYY-MM-DD`; defaults to today in the resolved timezone.
  ///
  /// * [double] latitude:
  ///   Latitude in decimal degrees (`lat` alias accepted).
  ///
  /// * [double] longitude:
  ///   Longitude in decimal degrees (`lng` alias accepted).
  ///
  /// * [String] method:
  ///   egyptian | isna | mwl | umm_al_qura (aliases accepted); defaults egyptian.
  ///
  /// * [String] tz:
  ///   IANA timezone used for the DST-correct civil offset at `date`.
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes when `tz` is absent.
  ///
  /// * [int] utcOffsetSeconds:
  ///   Direct UTC offset in seconds when neither `tz` nor minutes is given.
  Future<Response> computePrayerTimesWithHttpInfo({
    String? date,
    double? latitude,
    double? longitude,
    String? method,
    String? tz,
    int? tzOffsetMinutes,
    int? utcOffsetSeconds,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/prayer/times';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (date != null) {
      queryParams.addAll(_queryParams('', 'date', date));
    }
    if (latitude != null) {
      queryParams.addAll(_queryParams('', 'latitude', latitude));
    }
    if (longitude != null) {
      queryParams.addAll(_queryParams('', 'longitude', longitude));
    }
    if (method != null) {
      queryParams.addAll(_queryParams('', 'method', method));
    }
    if (tz != null) {
      queryParams.addAll(_queryParams('', 'tz', tz));
    }
    if (tzOffsetMinutes != null) {
      queryParams
          .addAll(_queryParams('', 'tz_offset_minutes', tzOffsetMinutes));
    }
    if (utcOffsetSeconds != null) {
      queryParams
          .addAll(_queryParams('', 'utc_offset_seconds', utcOffsetSeconds));
    }

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/prayer/times?date&lat&lng&method&tz`: DST-correct local prayer times from explicit coordinates (minutes from local midnight + instants).
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Day `YYYY-MM-DD`; defaults to today in the resolved timezone.
  ///
  /// * [double] latitude:
  ///   Latitude in decimal degrees (`lat` alias accepted).
  ///
  /// * [double] longitude:
  ///   Longitude in decimal degrees (`lng` alias accepted).
  ///
  /// * [String] method:
  ///   egyptian | isna | mwl | umm_al_qura (aliases accepted); defaults egyptian.
  ///
  /// * [String] tz:
  ///   IANA timezone used for the DST-correct civil offset at `date`.
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes when `tz` is absent.
  ///
  /// * [int] utcOffsetSeconds:
  ///   Direct UTC offset in seconds when neither `tz` nor minutes is given.
  Future<PrayerTimesResponse?> computePrayerTimes({
    String? date,
    double? latitude,
    double? longitude,
    String? method,
    String? tz,
    int? tzOffsetMinutes,
    int? utcOffsetSeconds,
  }) async {
    final response = await computePrayerTimesWithHttpInfo(
      date: date,
      latitude: latitude,
      longitude: longitude,
      method: method,
      tz: tz,
      tzOffsetMinutes: tzOffsetMinutes,
      utcOffsetSeconds: utcOffsetSeconds,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'PrayerTimesResponse',
      ) as PrayerTimesResponse;
    }
    return null;
  }

  /// `POST /api/v1/spiritual/relationships`: create one relative (care notes encrypted at rest).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [CreateRelationshipRequest] createRelationshipRequest (required):
  Future<Response> createRelationshipWithHttpInfo(
    CreateRelationshipRequest createRelationshipRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships';

    // ignore: prefer_final_locals
    Object? postBody = createRelationshipRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/spiritual/relationships`: create one relative (care notes encrypted at rest).
  ///
  /// Parameters:
  ///
  /// * [CreateRelationshipRequest] createRelationshipRequest (required):
  Future<RelationshipDto?> createRelationship(
    CreateRelationshipRequest createRelationshipRequest,
  ) async {
    final response = await createRelationshipWithHttpInfo(
      createRelationshipRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'RelationshipDto',
      ) as RelationshipDto;
    }
    return null;
  }

  /// `DELETE /api/v1/spiritual/relationships/{relationship_id}`: delete one relationship and its interaction history (ON DELETE CASCADE).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<Response> deleteRelationshipWithHttpInfo(
    String relationshipId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships/{relationship_id}'
        .replaceAll('{relationship_id}', relationshipId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'DELETE',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `DELETE /api/v1/spiritual/relationships/{relationship_id}`: delete one relationship and its interaction history (ON DELETE CASCADE).
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<void> deleteRelationship(
    String relationshipId,
  ) async {
    final response = await deleteRelationshipWithHttpInfo(
      relationshipId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
  }

  /// `GET /api/v1/spiritual/prayer-logs/today?date&tz&tz_offset_minutes`: the five-prayer day state for the local day.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Local day `YYYY-MM-DD`; defaults to today in `tz`/offset/UTC.
  ///
  /// * [String] tz:
  ///   IANA timezone (e.g. `Africa/Cairo`).
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used when `tz` is absent (-840..=840).
  Future<Response> getPrayerDayWithHttpInfo({
    String? date,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-logs/today';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (date != null) {
      queryParams.addAll(_queryParams('', 'date', date));
    }
    if (tz != null) {
      queryParams.addAll(_queryParams('', 'tz', tz));
    }
    if (tzOffsetMinutes != null) {
      queryParams
          .addAll(_queryParams('', 'tz_offset_minutes', tzOffsetMinutes));
    }

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/prayer-logs/today?date&tz&tz_offset_minutes`: the five-prayer day state for the local day.
  ///
  /// Parameters:
  ///
  /// * [String] date:
  ///   Local day `YYYY-MM-DD`; defaults to today in `tz`/offset/UTC.
  ///
  /// * [String] tz:
  ///   IANA timezone (e.g. `Africa/Cairo`).
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used when `tz` is absent (-840..=840).
  Future<PrayerDayResponse?> getPrayerDay({
    String? date,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    final response = await getPrayerDayWithHttpInfo(
      date: date,
      tz: tz,
      tzOffsetMinutes: tzOffsetMinutes,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'PrayerDayResponse',
      ) as PrayerDayResponse;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/prayer-settings`: persisted prayer settings (defaults with `saved: false` when nothing is stored yet).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> getPrayerSettingsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-settings';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/prayer-settings`: persisted prayer settings (defaults with `saved: false` when nothing is stored yet).
  Future<PrayerSettingsDto?> getPrayerSettings() async {
    final response = await getPrayerSettingsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'PrayerSettingsDto',
      ) as PrayerSettingsDto;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/relationships/{relationship_id}`: one relationship.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<Response> getRelationshipWithHttpInfo(
    String relationshipId,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships/{relationship_id}'
        .replaceAll('{relationship_id}', relationshipId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/relationships/{relationship_id}`: one relationship.
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<RelationshipDto?> getRelationship(
    String relationshipId,
  ) async {
    final response = await getRelationshipWithHttpInfo(
      relationshipId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'RelationshipDto',
      ) as RelationshipDto;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/zakat/profile`: persisted Zakat profile with derived Hawl completion fields.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] asOf:
  ///   Evaluation day `YYYY-MM-DD`; defaults to local today.
  ///
  /// * [String] tz:
  ///   IANA timezone used to resolve local today.
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used when `tz` is absent.
  Future<Response> getZakatProfileWithHttpInfo({
    String? asOf,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/zakat/profile';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (asOf != null) {
      queryParams.addAll(_queryParams('', 'as_of', asOf));
    }
    if (tz != null) {
      queryParams.addAll(_queryParams('', 'tz', tz));
    }
    if (tzOffsetMinutes != null) {
      queryParams
          .addAll(_queryParams('', 'tz_offset_minutes', tzOffsetMinutes));
    }

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/zakat/profile`: persisted Zakat profile with derived Hawl completion fields.
  ///
  /// Parameters:
  ///
  /// * [String] asOf:
  ///   Evaluation day `YYYY-MM-DD`; defaults to local today.
  ///
  /// * [String] tz:
  ///   IANA timezone used to resolve local today.
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used when `tz` is absent.
  Future<ZakatProfileResponse?> getZakatProfile({
    String? asOf,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    final response = await getZakatProfileWithHttpInfo(
      asOf: asOf,
      tz: tz,
      tzOffsetMinutes: tzOffsetMinutes,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'ZakatProfileResponse',
      ) as ZakatProfileResponse;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/cities?q=`: curated cities with IANA timezones and default regional calculation methods.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] q:
  ///   Case-insensitive search over English/Arabic name, country, or code.
  Future<Response> listPrayerCitiesWithHttpInfo({
    String? q,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/cities';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (q != null) {
      queryParams.addAll(_queryParams('', 'q', q));
    }

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/cities?q=`: curated cities with IANA timezones and default regional calculation methods.
  ///
  /// Parameters:
  ///
  /// * [String] q:
  ///   Case-insensitive search over English/Arabic name, country, or code.
  Future<List<CityDto>?> listPrayerCities({
    String? q,
  }) async {
    final response = await listPrayerCitiesWithHttpInfo(
      q: q,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(responseBody, 'List<CityDto>')
              as List)
          .cast<CityDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/spiritual/prayer-logs`: this user's logs in `[from, to]` (defaults: last 30 days ending today UTC).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Inclusive start date `YYYY-MM-DD`; defaults to 30 days before `to`.
  ///
  /// * [String] to:
  ///   Inclusive end date `YYYY-MM-DD`; defaults to today in the local tz.
  ///
  /// * [String] asOf:
  ///   Reference instant/date for the default `to` (`YYYY-MM-DD` or RFC 3339).
  ///
  /// * [String] tz:
  ///   IANA timezone used to resolve local `today` (e.g. `Africa/Cairo`).
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used to resolve local `today` when `tz` is absent.
  Future<Response> listPrayerLogsWithHttpInfo({
    String? from,
    String? to,
    String? asOf,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-logs';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (from != null) {
      queryParams.addAll(_queryParams('', 'from', from));
    }
    if (to != null) {
      queryParams.addAll(_queryParams('', 'to', to));
    }
    if (asOf != null) {
      queryParams.addAll(_queryParams('', 'as_of', asOf));
    }
    if (tz != null) {
      queryParams.addAll(_queryParams('', 'tz', tz));
    }
    if (tzOffsetMinutes != null) {
      queryParams
          .addAll(_queryParams('', 'tz_offset_minutes', tzOffsetMinutes));
    }

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/prayer-logs`: this user's logs in `[from, to]` (defaults: last 30 days ending today UTC).
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Inclusive start date `YYYY-MM-DD`; defaults to 30 days before `to`.
  ///
  /// * [String] to:
  ///   Inclusive end date `YYYY-MM-DD`; defaults to today in the local tz.
  ///
  /// * [String] asOf:
  ///   Reference instant/date for the default `to` (`YYYY-MM-DD` or RFC 3339).
  ///
  /// * [String] tz:
  ///   IANA timezone used to resolve local `today` (e.g. `Africa/Cairo`).
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used to resolve local `today` when `tz` is absent.
  Future<List<PrayerLogDto>?> listPrayerLogs({
    String? from,
    String? to,
    String? asOf,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    final response = await listPrayerLogsWithHttpInfo(
      from: from,
      to: to,
      asOf: asOf,
      tz: tz,
      tzOffsetMinutes: tzOffsetMinutes,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<PrayerLogDto>') as List)
          .cast<PrayerLogDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/spiritual/relationships/{relationship_id}/interactions`: interaction history, newest first.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<Response> listRelationshipInteractionsWithHttpInfo(
    String relationshipId,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/spiritual/relationships/{relationship_id}/interactions'
            .replaceAll('{relationship_id}', relationshipId);

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/relationships/{relationship_id}/interactions`: interaction history, newest first.
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  Future<List<InteractionDto>?> listRelationshipInteractions(
    String relationshipId,
  ) async {
    final response = await listRelationshipInteractionsWithHttpInfo(
      relationshipId,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<InteractionDto>') as List)
          .cast<InteractionDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/spiritual/relationships`: this user's relationships with decrypted care notes.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listRelationshipsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/relationships`: this user's relationships with decrypted care notes.
  Future<List<RelationshipDto>?> listRelationships() async {
    final response = await listRelationshipsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<RelationshipDto>') as List)
          .cast<RelationshipDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `GET /api/v1/spiritual/deen/tiny-habits`: Quran/Adhkar micro-habit presets (Doc 02 §6.2-5).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> listTinyHabitsWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/deen/tiny-habits';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/deen/tiny-habits`: Quran/Adhkar micro-habit presets (Doc 02 §6.2-5).
  Future<List<TinyHabitPresetDto>?> listTinyHabits() async {
    final response = await listTinyHabitsWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<TinyHabitPresetDto>') as List)
          .cast<TinyHabitPresetDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `POST /api/v1/spiritual/prayer-logs`: idempotent prayer log on `client_event_id`. 201 when persisted, 200 when a replay returned the stored row.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [LogPrayerRequest] logPrayerRequest (required):
  Future<Response> logPrayerWithHttpInfo(
    LogPrayerRequest logPrayerRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-logs';

    // ignore: prefer_final_locals
    Object? postBody = logPrayerRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/spiritual/prayer-logs`: idempotent prayer log on `client_event_id`. 201 when persisted, 200 when a replay returned the stored row.
  ///
  /// Parameters:
  ///
  /// * [LogPrayerRequest] logPrayerRequest (required):
  Future<LogPrayerResponse?> logPrayer(
    LogPrayerRequest logPrayerRequest,
  ) async {
    final response = await logPrayerWithHttpInfo(
      logPrayerRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'LogPrayerResponse',
      ) as LogPrayerResponse;
    }
    return null;
  }

  /// `POST /api/v1/spiritual/prayer-logs/batch`: outbox batch with per-entry idempotency (`client_event_id`) or deterministic per-day upsert.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PrayerBatchRequest] prayerBatchRequest (required):
  Future<Response> logPrayerBatchWithHttpInfo(
    PrayerBatchRequest prayerBatchRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-logs/batch';

    // ignore: prefer_final_locals
    Object? postBody = prayerBatchRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/spiritual/prayer-logs/batch`: outbox batch with per-entry idempotency (`client_event_id`) or deterministic per-day upsert.
  ///
  /// Parameters:
  ///
  /// * [PrayerBatchRequest] prayerBatchRequest (required):
  Future<PrayerBatchResponse?> logPrayerBatch(
    PrayerBatchRequest prayerBatchRequest,
  ) async {
    final response = await logPrayerBatchWithHttpInfo(
      prayerBatchRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'PrayerBatchResponse',
      ) as PrayerBatchResponse;
    }
    return null;
  }

  /// `POST /api/v1/spiritual/relationships/{relationship_id}/interactions`: 1-tap interaction logging (visit / call / message / gift); bumps `last_contact_at` monotonically.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  ///
  /// * [LogInteractionRequest] logInteractionRequest (required):
  Future<Response> logRelationshipInteractionWithHttpInfo(
    String relationshipId,
    LogInteractionRequest logInteractionRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path =
        r'/api/v1/spiritual/relationships/{relationship_id}/interactions'
            .replaceAll('{relationship_id}', relationshipId);

    // ignore: prefer_final_locals
    Object? postBody = logInteractionRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/spiritual/relationships/{relationship_id}/interactions`: 1-tap interaction logging (visit / call / message / gift); bumps `last_contact_at` monotonically.
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  ///
  /// * [LogInteractionRequest] logInteractionRequest (required):
  Future<InteractionDto?> logRelationshipInteraction(
    String relationshipId,
    LogInteractionRequest logInteractionRequest,
  ) async {
    final response = await logRelationshipInteractionWithHttpInfo(
      relationshipId,
      logInteractionRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'InteractionDto',
      ) as InteractionDto;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/prayer-analytics`: weekly consistency heat-strip plus the non-judgmental bedtime (> 01:00) vs missed Fajr rates.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [int] days:
  ///   Look-back window in days (1–90); defaults to 7.
  ///
  /// * [String] tz:
  ///   IANA timezone used to resolve the local end day.
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used when `tz` is absent.
  Future<Response> prayerAnalyticsWithHttpInfo({
    int? days,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-analytics';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (days != null) {
      queryParams.addAll(_queryParams('', 'days', days));
    }
    if (tz != null) {
      queryParams.addAll(_queryParams('', 'tz', tz));
    }
    if (tzOffsetMinutes != null) {
      queryParams
          .addAll(_queryParams('', 'tz_offset_minutes', tzOffsetMinutes));
    }

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/prayer-analytics`: weekly consistency heat-strip plus the non-judgmental bedtime (> 01:00) vs missed Fajr rates.
  ///
  /// Parameters:
  ///
  /// * [int] days:
  ///   Look-back window in days (1–90); defaults to 7.
  ///
  /// * [String] tz:
  ///   IANA timezone used to resolve the local end day.
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used when `tz` is absent.
  Future<PrayerAnalyticsResponse?> prayerAnalytics({
    int? days,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    final response = await prayerAnalyticsWithHttpInfo(
      days: days,
      tz: tz,
      tzOffsetMinutes: tzOffsetMinutes,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'PrayerAnalyticsResponse',
      ) as PrayerAnalyticsResponse;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/prayer-logs/summary?from&to`: per-day and total prayer summary over a bounded local range.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Inclusive start day `YYYY-MM-DD`; defaults to 29 days before `to`.
  ///
  /// * [String] to:
  ///   Inclusive end day `YYYY-MM-DD`; defaults to local today.
  ///
  /// * [String] tz:
  ///   IANA timezone used to resolve local today.
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used when `tz` is absent.
  Future<Response> prayerSummaryWithHttpInfo({
    String? from,
    String? to,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-logs/summary';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (from != null) {
      queryParams.addAll(_queryParams('', 'from', from));
    }
    if (to != null) {
      queryParams.addAll(_queryParams('', 'to', to));
    }
    if (tz != null) {
      queryParams.addAll(_queryParams('', 'tz', tz));
    }
    if (tzOffsetMinutes != null) {
      queryParams
          .addAll(_queryParams('', 'tz_offset_minutes', tzOffsetMinutes));
    }

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/prayer-logs/summary?from&to`: per-day and total prayer summary over a bounded local range.
  ///
  /// Parameters:
  ///
  /// * [String] from:
  ///   Inclusive start day `YYYY-MM-DD`; defaults to 29 days before `to`.
  ///
  /// * [String] to:
  ///   Inclusive end day `YYYY-MM-DD`; defaults to local today.
  ///
  /// * [String] tz:
  ///   IANA timezone used to resolve local today.
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used when `tz` is absent.
  Future<PrayerSummaryResponse?> prayerSummary({
    String? from,
    String? to,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    final response = await prayerSummaryWithHttpInfo(
      from: from,
      to: to,
      tz: tz,
      tzOffsetMinutes: tzOffsetMinutes,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'PrayerSummaryResponse',
      ) as PrayerSummaryResponse;
    }
    return null;
  }

  /// `PUT /api/v1/spiritual/prayer-settings`: validates and persists settings; revoking location consent disables Prayer Auto-Pause.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [PrayerSettingsUpdateRequest] prayerSettingsUpdateRequest (required):
  Future<Response> putPrayerSettingsWithHttpInfo(
    PrayerSettingsUpdateRequest prayerSettingsUpdateRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-settings';

    // ignore: prefer_final_locals
    Object? postBody = prayerSettingsUpdateRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'PUT',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `PUT /api/v1/spiritual/prayer-settings`: validates and persists settings; revoking location consent disables Prayer Auto-Pause.
  ///
  /// Parameters:
  ///
  /// * [PrayerSettingsUpdateRequest] prayerSettingsUpdateRequest (required):
  Future<PrayerSettingsDto?> putPrayerSettings(
    PrayerSettingsUpdateRequest prayerSettingsUpdateRequest,
  ) async {
    final response = await putPrayerSettingsWithHttpInfo(
      prayerSettingsUpdateRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'PrayerSettingsDto',
      ) as PrayerSettingsDto;
    }
    return null;
  }

  /// `PUT /api/v1/spiritual/zakat/profile`: validates (positive nisab) and persists the Zakat profile.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [ZakatProfileRequest] zakatProfileRequest (required):
  Future<Response> putZakatProfileWithHttpInfo(
    ZakatProfileRequest zakatProfileRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/zakat/profile';

    // ignore: prefer_final_locals
    Object? postBody = zakatProfileRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'PUT',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `PUT /api/v1/spiritual/zakat/profile`: validates (positive nisab) and persists the Zakat profile.
  ///
  /// Parameters:
  ///
  /// * [ZakatProfileRequest] zakatProfileRequest (required):
  Future<ZakatProfileResponse?> putZakatProfile(
    ZakatProfileRequest zakatProfileRequest,
  ) async {
    final response = await putZakatProfileWithHttpInfo(
      zakatProfileRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'ZakatProfileResponse',
      ) as ZakatProfileResponse;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/relationships/cadence`: cadence board with computed floor status per contact.
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> relationshipCadenceBoardWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships/cadence';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/relationships/cadence`: cadence board with computed floor status per contact.
  Future<List<CadenceEntryDto>?> relationshipCadenceBoard() async {
    final response = await relationshipCadenceBoardWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      final responseBody = await _decodeBodyBytes(response);
      return (await apiClient.deserializeAsync(
              responseBody, 'List<CadenceEntryDto>') as List)
          .cast<CadenceEntryDto>()
          .toList(growable: false);
    }
    return null;
  }

  /// `POST /api/v1/spiritual/relationships/floor-check`: run the Floor Guard for this user's guarded ties now (mirrors the daily runtime).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> relationshipFloorCheckWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships/floor-check';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'POST',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `POST /api/v1/spiritual/relationships/floor-check`: run the Floor Guard for this user's guarded ties now (mirrors the daily runtime).
  Future<FloorCheckResponse?> relationshipFloorCheck() async {
    final response = await relationshipFloorCheckWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'FloorCheckResponse',
      ) as FloorCheckResponse;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/floor-status`: read-only Floor Guard snapshot (breached / due-soon / ok guarded ties; emits no events).
  ///
  /// Note: This method returns the HTTP [Response].
  Future<Response> relationshipFloorStatusWithHttpInfo() async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/floor-status';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/floor-status`: read-only Floor Guard snapshot (breached / due-soon / ok guarded ties; emits no events).
  Future<FloorStatusResponse?> relationshipFloorStatus() async {
    final response = await relationshipFloorStatusWithHttpInfo();
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'FloorStatusResponse',
      ) as FloorStatusResponse;
    }
    return null;
  }

  /// `PATCH /api/v1/spiritual/relationships/{relationship_id}`: partial update.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  ///
  /// * [UpdateRelationshipRequest] updateRelationshipRequest (required):
  Future<Response> updateRelationshipWithHttpInfo(
    String relationshipId,
    UpdateRelationshipRequest updateRelationshipRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/relationships/{relationship_id}'
        .replaceAll('{relationship_id}', relationshipId);

    // ignore: prefer_final_locals
    Object? postBody = updateRelationshipRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'PATCH',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `PATCH /api/v1/spiritual/relationships/{relationship_id}`: partial update.
  ///
  /// Parameters:
  ///
  /// * [String] relationshipId (required):
  ///   Relationship UUID
  ///
  /// * [UpdateRelationshipRequest] updateRelationshipRequest (required):
  Future<RelationshipDto?> updateRelationship(
    String relationshipId,
    UpdateRelationshipRequest updateRelationshipRequest,
  ) async {
    final response = await updateRelationshipWithHttpInfo(
      relationshipId,
      updateRelationshipRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'RelationshipDto',
      ) as RelationshipDto;
    }
    return null;
  }

  /// `PUT /api/v1/spiritual/prayer-logs/{date}/{prayer_name}`: deterministic per-day upsert (one row per user/date/prayer).
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] date (required):
  ///   Calendar day YYYY-MM-DD
  ///
  /// * [String] prayerName (required):
  ///   fajr | dhuhr | asr | maghrib | isha
  ///
  /// * [UpsertPrayerRequest] upsertPrayerRequest (required):
  Future<Response> upsertPrayerLogWithHttpInfo(
    String date,
    String prayerName,
    UpsertPrayerRequest upsertPrayerRequest,
  ) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/prayer-logs/{date}/{prayer_name}'
        .replaceAll('{date}', date)
        .replaceAll('{prayer_name}', prayerName);

    // ignore: prefer_final_locals
    Object? postBody = upsertPrayerRequest;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    const contentTypes = <String>['application/json'];

    return apiClient.invokeAPI(
      path,
      'PUT',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `PUT /api/v1/spiritual/prayer-logs/{date}/{prayer_name}`: deterministic per-day upsert (one row per user/date/prayer).
  ///
  /// Parameters:
  ///
  /// * [String] date (required):
  ///   Calendar day YYYY-MM-DD
  ///
  /// * [String] prayerName (required):
  ///   fajr | dhuhr | asr | maghrib | isha
  ///
  /// * [UpsertPrayerRequest] upsertPrayerRequest (required):
  Future<PrayerLogDto?> upsertPrayerLog(
    String date,
    String prayerName,
    UpsertPrayerRequest upsertPrayerRequest,
  ) async {
    final response = await upsertPrayerLogWithHttpInfo(
      date,
      prayerName,
      upsertPrayerRequest,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'PrayerLogDto',
      ) as PrayerLogDto;
    }
    return null;
  }

  /// `GET /api/v1/spiritual/zakat/hawl`: stateless Zakat Lunar Hawl Calculator over exact `NUMERIC(18,4)` liquid zakatable assets from Module 4 Finance.
  ///
  /// Note: This method returns the HTTP [Response].
  ///
  /// Parameters:
  ///
  /// * [String] anchorDate:
  ///   Hawl anchor date `YYYY-MM-DD`; falls back to the saved profile.
  ///
  /// * [String] nisabEgp:
  ///   Nisab threshold in EGP, exact decimal string; falls back to the profile.
  ///
  /// * [String] asOf:
  ///   Evaluation day `YYYY-MM-DD`; defaults to local today.
  ///
  /// * [String] tz:
  ///   IANA timezone used to resolve local today.
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used when `tz` is absent.
  Future<Response> zakatHawlReportWithHttpInfo({
    String? anchorDate,
    String? nisabEgp,
    String? asOf,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    // ignore: prefer_const_declarations
    final path = r'/api/v1/spiritual/zakat/hawl';

    // ignore: prefer_final_locals
    Object? postBody;

    final queryParams = <QueryParam>[];
    final headerParams = <String, String>{};
    final formParams = <String, String>{};

    if (anchorDate != null) {
      queryParams.addAll(_queryParams('', 'anchor_date', anchorDate));
    }
    if (nisabEgp != null) {
      queryParams.addAll(_queryParams('', 'nisab_egp', nisabEgp));
    }
    if (asOf != null) {
      queryParams.addAll(_queryParams('', 'as_of', asOf));
    }
    if (tz != null) {
      queryParams.addAll(_queryParams('', 'tz', tz));
    }
    if (tzOffsetMinutes != null) {
      queryParams
          .addAll(_queryParams('', 'tz_offset_minutes', tzOffsetMinutes));
    }

    const contentTypes = <String>[];

    return apiClient.invokeAPI(
      path,
      'GET',
      queryParams,
      postBody,
      headerParams,
      formParams,
      contentTypes.isEmpty ? null : contentTypes.first,
    );
  }

  /// `GET /api/v1/spiritual/zakat/hawl`: stateless Zakat Lunar Hawl Calculator over exact `NUMERIC(18,4)` liquid zakatable assets from Module 4 Finance.
  ///
  /// Parameters:
  ///
  /// * [String] anchorDate:
  ///   Hawl anchor date `YYYY-MM-DD`; falls back to the saved profile.
  ///
  /// * [String] nisabEgp:
  ///   Nisab threshold in EGP, exact decimal string; falls back to the profile.
  ///
  /// * [String] asOf:
  ///   Evaluation day `YYYY-MM-DD`; defaults to local today.
  ///
  /// * [String] tz:
  ///   IANA timezone used to resolve local today.
  ///
  /// * [int] tzOffsetMinutes:
  ///   Fixed UTC offset in minutes used when `tz` is absent.
  Future<ZakatHawlResponse?> zakatHawlReport({
    String? anchorDate,
    String? nisabEgp,
    String? asOf,
    String? tz,
    int? tzOffsetMinutes,
  }) async {
    final response = await zakatHawlReportWithHttpInfo(
      anchorDate: anchorDate,
      nisabEgp: nisabEgp,
      asOf: asOf,
      tz: tz,
      tzOffsetMinutes: tzOffsetMinutes,
    );
    if (response.statusCode >= HttpStatus.badRequest) {
      throw ApiException(response.statusCode, await _decodeBodyBytes(response));
    }
    // When a remote server returns no body with a status of 204, we shall not decode it.
    // At the time of writing this, `dart:convert` will throw an "Unexpected end of input"
    // FormatException when trying to decode an empty string.
    if (response.body.isNotEmpty &&
        response.statusCode != HttpStatus.noContent) {
      return await apiClient.deserializeAsync(
        await _decodeBodyBytes(response),
        'ZakatHawlResponse',
      ) as ZakatHawlResponse;
    }
    return null;
  }
}
