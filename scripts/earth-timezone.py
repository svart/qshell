#!/usr/bin/env python3
"""Format solar events for a civil day using the local IANA time zone database."""
from datetime import datetime, time, timedelta, timezone
import json
import sys
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError


def civil_day(zone, now_ms, crossings):
    def local(at):
        return datetime.fromtimestamp(at / 1000, tz=timezone.utc).astimezone(zone)

    today = local(now_ms).date()
    tomorrow = today + timedelta(days=1)
    times = {}
    for kind, at in crossings:
        event = local(at)
        if event.date() == today:
            times.setdefault(kind, event.strftime("%H:%M"))
    return {
        "start": int(datetime.combine(today, time.min, tzinfo=zone).timestamp() * 1000),
        "end": int(datetime.combine(tomorrow, time.min, tzinfo=zone).timestamp() * 1000),
        "rise": times.get("rise"),
        "set": times.get("set"),
    }


if __name__ == "__main__":
    try:
        zone = ZoneInfo(sys.argv[1])
    except ZoneInfoNotFoundError:
        sys.exit(2)
    print(json.dumps(civil_day(zone, int(sys.argv[2]), json.loads(sys.argv[3]))))
