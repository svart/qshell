#!/usr/bin/env python3
"""Read occurrences from enabled, visible EDS calendars for the dropdown."""

from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, time, timedelta
import json
import sys

import gi

gi.require_version("EDataServer", "1.2")
gi.require_version("ECal", "2.0")
from gi.repository import ECal, EDataServer as EDS, GLib, ICalGLib

EPOCH = date(1970, 1, 1)
# EDS uses (guint32) -1 to open immediately and read the backend cache.
NO_CONNECTION_WAIT = GLib.MAXUINT32


def midnight(day):
    return int(datetime.combine(EPOCH + timedelta(days=day), time.min).timestamp())


def date_key(value):
    return (date(value.get_year(), value.get_month(), value.get_day()) - EPOCH).days


def local_key(timestamp):
    return (datetime.fromtimestamp(timestamp).date() - EPOCH).days


def add_instances(client, first, end, timezone, days):
    def add(component, start, finish, *_):
        if component.get_status() == ICalGLib.PropertyStatus.CANCELLED:
            return True

        all_day = start.is_date()
        if all_day:
            start_time = None
            start_day = date_key(start)
            last_day = start_day if finish.is_null_time() else date_key(finish) - 1
        else:
            start_time = start.as_timet_with_zone(start.get_timezone() or timezone)
            end_time = finish.as_timet_with_zone(finish.get_timezone() or timezone)
            start_day = local_key(start_time)
            last_day = local_key(max(start_time, end_time - 1))

        title = component.get_summary() or ""
        for day in range(max(first, start_day), min(end, max(start_day, last_day) + 1)):
            days.setdefault(day, []).append({
                "title": title,
                "start": start_time,
                "continues": not all_day and day > start_day,
            })
        return True

    client.generate_instances_sync(midnight(first), midnight(end), None, add, None)


def read_client(client, windows, timezone):
    days = {}
    for first, end in windows:
        add_instances(client, first, end, timezone, days)
    return days


def read_events(args, registry, clients, pool):
    first, end, *extra = map(int, args)
    windows = [(first, end)] + [(day, day + 1) for day in extra]
    extension = EDS.SOURCE_EXTENSION_CALENDAR
    timezone = ECal.util_get_system_timezone() or ICalGLib.Timezone.get_utc_timezone()
    sources = {
        source.get_uid(): source
        for source in registry.list_enabled(extension)
        if source.get_extension(extension).get_selected()
    }
    for uid in clients.keys() - sources.keys():
        del clients[uid]

    incomplete = False
    queries = []
    for uid, source in sources.items():
        try:
            if uid not in clients:
                client = ECal.Client.connect_sync(source, ECal.ClientSourceType.EVENTS, NO_CONNECTION_WAIT, None)
                client.set_default_timezone(timezone)
                clients[uid] = client
            queries.append(pool.submit(read_client, clients[uid], windows, timezone))
        except GLib.Error:
            incomplete = True

    days = {}
    for query in queries:
        try:
            for day, events in query.result().items():
                days.setdefault(day, []).extend(events)
        except GLib.Error:
            incomplete = True

    for events in days.values():
        events.sort(key=lambda event: (event["start"] is not None, event["start"], event["title"].casefold()))
    return {"days": days, "incomplete": incomplete}


def main():
    registry = EDS.SourceRegistry.new_sync(None)
    context = GLib.MainContext.default()
    clients = {}
    requests = [sys.argv[1:]] if len(sys.argv) > 1 else (line.split() for line in sys.stdin)
    # Keep the backend alive between requests. Its first cache read can wait
    # for a background refresh. Read separate calendars concurrently.
    with ThreadPoolExecutor(max_workers=4) as pool:
        for args in requests:
            while context.pending():
                context.iteration(False)
            result = read_events(args, registry, clients, pool)
            print(json.dumps(result, separators=(",", ":")), flush=True)


if __name__ == "__main__":
    try:
        main()
    except GLib.Error:
        sys.exit(1)
