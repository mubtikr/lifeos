"""Fixtures: deterministic mock backend, known key, Doc 04 §2.2 example states."""

import os

import pytest

os.environ.setdefault("LAYA_MODEL_BACKEND", "mock")
os.environ.setdefault("LAYA_EMBED_BACKEND", "mock")
os.environ.setdefault("LAYA_API_KEY", "test-key")
os.environ.setdefault("LAYA_CONFORMAL_THRESHOLD", "0.6")

from fastapi.testclient import TestClient  # noqa: E402

import main  # noqa: E402

HEADERS = {"X-API-Key": "test-key"}

STATES = {
    "finance_triage": {
        "raw_sms_or_wallet_event": "Card 4821 used for EGP 450.00 at WATANIYA PETROL",
        "merchant": "WATANIYA PETROL", "amount_egp": "450.00", "hour_of_day": 14,
        "energy_readiness": 80, "daily_drift_minutes": 12, "active_season": "Business Launch",
    },
    "screen_telemetry": {
        "app_name": "Safari", "window_title": "YouTube — recommended",
        "browser_domain": "youtube.com", "active_highlight_title": "Build MVP checkout flow",
        "laser_mode_active": False, "minutes_in_app": 22,
    },
    "notification_urgency": {
        "event_type": "biometric.anomaly", "metric_delta": -18.5, "baseline": 62,
        "active_mode": "standard", "prayer_proximity_min": None, "recent_alerts_count_2h": 0,
    },
    "listing_sanitizer": {
        "listing_title": "سبرانزا A113 موديل 2012",
        "listing_description": "مقدم 65,000 وقسط شهري", "raw_price_egp": "65000",
        "platform": "dubizzle", "asset_category": "vehicle",
    },
    "utterance_gatekeeper": {
        "transcript_utterance_ar_en": "تمام يا خالد هبعتلك الـ API spec يوم التلات الصبح",
        "speaker_role_or_id": "self", "source_modality": "room_mic",
        "active_meeting_title": "Sprint sync", "prayer_or_private_zone": False,
        "visual_scene_tags": ["laptop"],
    },
}


@pytest.fixture()
def client() -> TestClient:
    return TestClient(main.app)
