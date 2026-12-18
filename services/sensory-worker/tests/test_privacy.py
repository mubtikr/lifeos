from datetime import datetime, timezone

from privacy import ClockWindow, SanctuaryPolicy


def test_prayer_window_blocks_and_reports_reason():
    policy = SanctuaryPolicy.from_dict(
        {
            "utc_offset_minutes": 120,
            "prayer_windows": [{"start_minute": 720, "end_minute": 750}],
        }
    )
    now = datetime(2026, 12, 18, 10, 5, tzinfo=timezone.utc)
    assert policy.active_reason(now) == "prayer_window"
    assert policy.status_for("prayer_window") == "sanctuary_muted"
    later = datetime(2026, 12, 18, 10, 40, tzinfo=timezone.utc)
    assert policy.active_reason(later) is None


def test_wraparound_sleep_window_blocks_midnight():
    policy = SanctuaryPolicy.from_dict(
        {"sleep_window": {"start_minute": 1380, "end_minute": 360}}
    )
    late = datetime(2026, 12, 18, 22, 30, tzinfo=timezone.utc)
    early = datetime(2026, 12, 18, 1, 0, tzinfo=timezone.utc)
    midday = datetime(2026, 12, 18, 9, 0, tzinfo=timezone.utc)
    assert policy.active_reason(late) == "sleep_hours"
    assert policy.active_reason(early) == "sleep_hours"
    assert policy.active_reason(midday) is None


def test_private_room_mutes_case_insensitively():
    policy = SanctuaryPolicy.from_dict({"private_rooms": ["Bedroom"]})
    now = datetime(2026, 12, 18, 9, 0, tzinfo=timezone.utc)
    assert policy.active_reason(now, "bedroom") == "private_room"
    assert policy.status_for("private_room") == "paused"
    assert policy.active_reason(now, "office") is None


def test_invalid_window_minutes_raise():
    try:
        SanctuaryPolicy.from_dict({"prayer_windows": [{"start_minute": 1500, "end_minute": 10}]})
    except ValueError:
        return
    raise AssertionError("expected validation error")
