//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

library openapi.api;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:http/http.dart';
import 'package:intl/intl.dart';
import 'package:meta/meta.dart';

part 'api_client.dart';
part 'api_helper.dart';
part 'api_exception.dart';
part 'auth/authentication.dart';
part 'auth/api_key_auth.dart';
part 'auth/oauth.dart';
part 'auth/http_basic_auth.dart';
part 'auth/http_bearer_auth.dart';

part 'api/account_api.dart';
part 'api/auth_api.dart';
part 'api/calendar_api.dart';
part 'api/connectors_api.dart';
part 'api/devices_api.dart';
part 'api/finance_api.dart';
part 'api/health_api.dart';
part 'api/identity_api.dart';
part 'api/time_focus_api.dart';

part 'model/account_dto.dart';
part 'model/ack_dto.dart';
part 'model/anchor_response.dart';
part 'model/authorize_url_response.dart';
part 'model/biometric_sample_request.dart';
part 'model/boss_fight_request.dart';
part 'model/busy_interval_dto.dart';
part 'model/calendar_event_dto.dart';
part 'model/calendar_window_response.dart';
part 'model/capture_request.dart';
part 'model/capture_response.dart';
part 'model/capture_source.dart';
part 'model/capture_source_one_of.dart';
part 'model/capture_source_one_of1.dart';
part 'model/capture_source_one_of2.dart';
part 'model/cleanup_request.dart';
part 'model/cleanup_summary_response.dart';
part 'model/condition_dto.dart';
part 'model/contraindication_dto.dart';
part 'model/create_account_request.dart';
part 'model/create_condition_request.dart';
part 'model/create_habit_request.dart';
part 'model/create_recurring_request.dart';
part 'model/daily_lever_request.dart';
part 'model/delete_event_response.dart';
part 'model/delete_workspace_response.dart';
part 'model/device_list_item.dart';
part 'model/device_list_response.dart';
part 'model/device_register_request.dart';
part 'model/device_response.dart';
part 'model/drift_context_dto.dart';
part 'model/external_task_dto.dart';
part 'model/external_task_list_response.dart';
part 'model/filmstrip_response.dart';
part 'model/filmstrip_slot_dto.dart';
part 'model/focus_time_request.dart';
part 'model/forgot_password_request.dart';
part 'model/goal_dto.dart';
part 'model/google_calendar_status_response.dart';
part 'model/habit_dto.dart';
part 'model/highlight_dto.dart';
part 'model/highlight_response.dart';
part 'model/ingest_request.dart';
part 'model/ingest_response.dart';
part 'model/laser_session_dto.dart';
part 'model/laser_start_request.dart';
part 'model/laser_toggle_response.dart';
part 'model/lock_highlight_request.dart';
part 'model/log_habit_request.dart';
part 'model/login_request.dart';
part 'model/me_response.dart';
part 'model/memory_anchor_dto.dart';
part 'model/o_auth_callback_request.dart';
part 'model/pair_confirm_request.dart';
part 'model/pair_confirm_response.dart';
part 'model/pair_request_request.dart';
part 'model/pair_request_response.dart';
part 'model/patch_calendar_event_request.dart';
part 'model/photo_upload_request.dart';
part 'model/photo_upload_response.dart';
part 'model/pillar_dto.dart';
part 'model/pillar_floor_request.dart';
part 'model/pillar_vision_request.dart';
part 'model/prayer_auto_pause_settings_dto.dart';
part 'model/prayer_location_request.dart';
part 'model/prayer_location_response.dart';
part 'model/problem_details.dart';
part 'model/profile_dto.dart';
part 'model/progression_dto.dart';
part 'model/put_goals_request.dart';
part 'model/put_pillars_request.dart';
part 'model/put_profile_request.dart';
part 'model/reality_audit_request.dart';
part 'model/recurring_alert_dto.dart';
part 'model/recurring_schedule_dto.dart';
part 'model/refresh_request.dart';
part 'model/register_request.dart';
part 'model/register_workspace_request.dart';
part 'model/rejected_mutation_dto.dart';
part 'model/reset_password_request.dart';
part 'model/revoke_device_response.dart';
part 'model/schedule_proposal_request.dart';
part 'model/scheduled_event_response.dart';
part 'model/sync_summary_dto.dart';
part 'model/telemetry_batch_request.dart';
part 'model/telemetry_batch_response.dart';
part 'model/telemetry_session_request.dart';
part 'model/telemetry_summary_response.dart';
part 'model/token_response.dart';
part 'model/transaction_dto.dart';
part 'model/unlock_criteria_dto.dart';
part 'model/update_condition_request.dart';
part 'model/update_highlight_request.dart';
part 'model/upsert_anchor_request.dart';
part 'model/workspace_dto.dart';
part 'model/workspace_list_response.dart';

/// An [ApiClient] instance that uses the default values obtained from
/// the OpenAPI specification file.
var defaultApiClient = ApiClient();

const _delimiters = {'csv': ',', 'ssv': ' ', 'tsv': '\t', 'pipes': '|'};
const _dateEpochMarker = 'epoch';
const _deepEquality = DeepCollectionEquality();
final _dateFormatter = DateFormat('yyyy-MM-dd');
final _regList = RegExp(r'^List<(.*)>$');
final _regSet = RegExp(r'^Set<(.*)>$');
final _regMap = RegExp(r'^Map<String,(.*)>$');

bool _isEpochMarker(String? pattern) =>
    pattern == _dateEpochMarker || pattern == '/$_dateEpochMarker/';
