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
part 'api/knowledge_api.dart';
part 'api/memory_api.dart';
part 'api/spiritual_api.dart';
part 'api/time_focus_api.dart';

part 'model/account_dto.dart';
part 'model/ack_dto.dart';
part 'model/acquire_research_request.dart';
part 'model/acquire_research_response.dart';
part 'model/acquisition_record_dto.dart';
part 'model/add_chunk_request.dart';
part 'model/anchor_response.dart';
part 'model/authorize_url_response.dart';
part 'model/bedtime_fajr_correlation_dto.dart';
part 'model/biometric_sample_request.dart';
part 'model/boss_fight_request.dart';
part 'model/budget_dto.dart';
part 'model/busy_interval_dto.dart';
part 'model/cadence_entry_dto.dart';
part 'model/calendar_event_dto.dart';
part 'model/calendar_window_response.dart';
part 'model/capture_request.dart';
part 'model/capture_response.dart';
part 'model/capture_source.dart';
part 'model/capture_source_one_of.dart';
part 'model/capture_source_one_of1.dart';
part 'model/capture_source_one_of2.dart';
part 'model/catalog_hit_dto.dart';
part 'model/catalog_item_dto.dart';
part 'model/chunk_dto.dart';
part 'model/cleanup_request.dart';
part 'model/cleanup_summary_response.dart';
part 'model/condition_dto.dart';
part 'model/contraindication_dto.dart';
part 'model/convert_experiment_request.dart';
part 'model/convert_experiment_response.dart';
part 'model/create_account_request.dart';
part 'model/create_condition_request.dart';
part 'model/create_habit_request.dart';
part 'model/create_item_request.dart';
part 'model/create_lab_result_request.dart';
part 'model/create_recurring_request.dart';
part 'model/create_regimen_request.dart';
part 'model/create_relationship_request.dart';
part 'model/daily_lever_request.dart';
part 'model/day_stack_response.dart';
part 'model/delete_event_response.dart';
part 'model/delete_workspace_response.dart';
part 'model/device_list_item.dart';
part 'model/device_list_response.dart';
part 'model/device_register_request.dart';
part 'model/device_response.dart';
part 'model/drift_context_dto.dart';
part 'model/edit_fact_request.dart';
part 'model/experiment_dto.dart';
part 'model/external_task_dto.dart';
part 'model/external_task_list_response.dart';
part 'model/fact_dto.dart';
part 'model/filmstrip_response.dart';
part 'model/filmstrip_slot_dto.dart';
part 'model/floor_breach_dto.dart';
part 'model/floor_check_response.dart';
part 'model/focus_time_request.dart';
part 'model/forgot_password_request.dart';
part 'model/goal_dto.dart';
part 'model/google_calendar_status_response.dart';
part 'model/habit_dto.dart';
part 'model/heat_day_dto.dart';
part 'model/highlight_dto.dart';
part 'model/highlight_response.dart';
part 'model/ingest_fact_request.dart';
part 'model/ingest_request.dart';
part 'model/ingest_response.dart';
part 'model/interaction_dto.dart';
part 'model/interaction_warning_dto.dart';
part 'model/item_dto.dart';
part 'model/lab_result_dto.dart';
part 'model/lab_summary_response.dart';
part 'model/laser_session_dto.dart';
part 'model/laser_start_request.dart';
part 'model/laser_toggle_response.dart';
part 'model/list_lab_results_response.dart';
part 'model/lock_highlight_request.dart';
part 'model/log_dose_request.dart';
part 'model/log_dose_response.dart';
part 'model/log_habit_request.dart';
part 'model/log_interaction_request.dart';
part 'model/log_prayer_request.dart';
part 'model/log_prayer_response.dart';
part 'model/login_request.dart';
part 'model/me_response.dart';
part 'model/memory_anchor_dto.dart';
part 'model/o_auth_callback_request.dart';
part 'model/onboarding_status_dto.dart';
part 'model/owned_hit_dto.dart';
part 'model/paid_option_dto.dart';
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
part 'model/prayer_analytics_response.dart';
part 'model/prayer_auto_pause_settings_dto.dart';
part 'model/prayer_location_request.dart';
part 'model/prayer_location_response.dart';
part 'model/prayer_log_dto.dart';
part 'model/problem_details.dart';
part 'model/profile_dto.dart';
part 'model/progression_dto.dart';
part 'model/put_goals_request.dart';
part 'model/put_pillars_request.dart';
part 'model/put_profile_request.dart';
part 'model/ramadan_adaptation_dto.dart';
part 'model/ramadan_mode_request.dart';
part 'model/ramadan_mode_response.dart';
part 'model/reality_audit_request.dart';
part 'model/recurring_alert_dto.dart';
part 'model/recurring_schedule_dto.dart';
part 'model/refresh_request.dart';
part 'model/regimen_dto.dart';
part 'model/regimen_log_dto.dart';
part 'model/regimen_mutation_response.dart';
part 'model/register_request.dart';
part 'model/register_subscription_request.dart';
part 'model/register_workspace_request.dart';
part 'model/rejected_mutation_dto.dart';
part 'model/relationship_dto.dart';
part 'model/reset_password_request.dart';
part 'model/restock_request.dart';
part 'model/revoke_device_response.dart';
part 'model/ripple_shift_dto.dart';
part 'model/schedule_proposal_request.dart';
part 'model/scheduled_event_response.dart';
part 'model/search_hit_dto.dart';
part 'model/stack_proposal_dto.dart';
part 'model/stack_slot_dto.dart';
part 'model/subscription_dto.dart';
part 'model/subscription_summary_dto.dart';
part 'model/sync_response.dart';
part 'model/sync_summary_dto.dart';
part 'model/telemetry_batch_request.dart';
part 'model/telemetry_batch_response.dart';
part 'model/telemetry_session_request.dart';
part 'model/telemetry_summary_response.dart';
part 'model/tiny_habit_preset_dto.dart';
part 'model/token_response.dart';
part 'model/transaction_dto.dart';
part 'model/unlock_criteria_dto.dart';
part 'model/update_condition_request.dart';
part 'model/update_highlight_request.dart';
part 'model/update_item_request.dart';
part 'model/update_lab_result_request.dart';
part 'model/update_regimen_request.dart';
part 'model/update_relationship_request.dart';
part 'model/upsert_anchor_request.dart';
part 'model/workspace_dto.dart';
part 'model/workspace_list_response.dart';
part 'model/zakat_hawl_response.dart';
part 'model/zakatable_assets_dto.dart';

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
