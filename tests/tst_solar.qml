import QtQuick
import QtTest
import "../lib/solar.js" as Solar

TestCase {
    name: "Solar"

    function test_subsolarPoint() {
        const at = Date.UTC(2026, 2, 20, 12);
        const point = Solar.subsolarPoint(at);
        verify(Math.abs(point.latitude) < 0.3);
        verify(point.longitude > 1 && point.longitude < 3);
        verify(Solar.elevationSine(at, point.latitude, point.longitude) > 0.999);
        verify(Solar.elevationSine(at, -point.latitude, point.longitude - 180) < -0.999);
    }

    function test_eventsInLocalDay() {
        const start = Date.UTC(2026, 5, 20, 21);
        const end = Date.UTC(2026, 5, 21, 21);
        const events = Solar.events(start, end, 55.7558, 37.6173);
        verify(Math.abs(events.rise - Date.UTC(2026, 5, 21, 0, 45)) < 120000);
        verify(Math.abs(events.set - Date.UTC(2026, 5, 21, 18, 18)) < 120000);
    }

    function test_polarDayAndNight() {
        const summer = Date.UTC(2026, 5, 21);
        const winter = Date.UTC(2026, 11, 21);
        compare(Solar.events(summer, summer + 86400000, 80, 0).state, "day");
        compare(Solar.events(winter, winter + 86400000, 80, 0).state, "night");
        compare(Solar.events(winter, winter + 86400000, -90, 0).state, "day");
    }

    function test_dateLine() {
        const start = Date.UTC(2026, 2, 19, 10);
        const end = start + 86400000;
        const events = Solar.events(start, end, 1.87, -157.4);
        verify(events.rise >= start && events.rise < events.set && events.set < end);
    }
}
