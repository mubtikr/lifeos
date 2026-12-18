"""Sanctuary Privacy Engine local guard (Doc 03 §5.5).

Blocks capture during daily prayer windows, sleep hours and private rooms so the
edge worker never buffers audio inside a sanctuary zone.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from datetime import datetime, timezone


@dataclass(frozen=True)
class ClockWindow:
    """Daily local-time window in minutes (`start` inclusive, `end` exclusive)."""

    start_minute: int
    end_minute: int

    def contains(self, minute: int) -> bool:
        if self.start_minute == self.end_minute:
            return False
        if self.start_minute < self.end_minute:
            return self.start_minute <= minute < self.end_minute
        return minute >= self.start_minute or minute < self.end_minute


@dataclass(frozen=True)
class SanctuaryPolicy:
    """Tenant sanctuary policy (validated on construction)."""

    utc_offset_minutes: int = 120
    prayer_windows: tuple[ClockWindow, ...] = ()
    sleep_window: ClockWindow | None = None
    private_rooms: tuple[str, ...] = field(default_factory=tuple)

    @classmethod
    def from_dict(cls, data: dict | None) -> "SanctuaryPolicy":
        if not data:
            return cls()
        prayer_windows = tuple(
            ClockWindow(int(item["start_minute"]), int(item["end_minute"]))
            for item in data.get("prayer_windows", [])
        )
        sleep = data.get("sleep_window")
        sleep_window = (
            ClockWindow(int(sleep["start_minute"]), int(sleep["end_minute"]))
            if sleep
            else None
        )
        rooms = tuple(
            str(room).strip().lower()
            for room in data.get("private_rooms", [])
            if str(room).strip()
        )
        offset = int(data.get("utc_offset_minutes", 120))
        if not -14 * 60 <= offset <= 14 * 60:
            raise ValueError("utc_offset_minutes out of range")
        for window in (*prayer_windows, *((sleep_window,) if sleep_window else ())):
            if not (0 <= window.start_minute < 1440 and 0 <= window.end_minute < 1440):
                raise ValueError("clock window minutes must be within 0..1440")
        return cls(
            utc_offset_minutes=offset,
            prayer_windows=prayer_windows,
            sleep_window=sleep_window,
            private_rooms=rooms,
        )

    def active_reason(self, now: datetime, room: str | None = None) -> str | None:
        """Returns the active sanctuary reason key, if any."""
        if now.tzinfo is None:
            now = now.replace(tzinfo=timezone.utc)
        local = now.astimezone(timezone.utc).timestamp() + self.utc_offset_minutes * 60
        local_dt = datetime.fromtimestamp(local, tz=timezone.utc)
        minute = local_dt.hour * 60 + local_dt.minute
        if any(window.contains(minute) for window in self.prayer_windows):
            return "prayer_window"
        if self.sleep_window is not None and self.sleep_window.contains(minute):
            return "sleep_hours"
        if room is not None:
            normalized_room = room.strip().lower()
            if normalized_room and normalized_room in self.private_rooms:
                return "private_room"
        return None

    def status_for(self, reason: str) -> str:
        """Device status implied by a sanctuary reason."""
        return "paused" if reason == "private_room" else "sanctuary_muted"


def is_sanctuary_active(policy: SanctuaryPolicy, now: datetime, room: str | None) -> str | None:
    """Convenience wrapper returning the active sanctuary reason."""
    return policy.active_reason(now, room)
