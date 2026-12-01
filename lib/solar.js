// Solar coordinates from NOAA's Julian-century calculator (Meeus).
// Angles at the public boundary use degrees east/north, times use UTC ms.
.pragma library

const radians = Math.PI / 180;
const minute = 60000;
const day = 1440 * minute;
const horizon = Math.sin(-0.833 * radians);

function wrap(value, period) {
    return ((value % period) + period) % period;
}

function subsolarPoint(at) {
    const t = (at / day + 2440587.5 - 2451545) / 36525;
    const meanLongitude = wrap(280.46646 + t * (36000.76983 + 0.0003032 * t), 360) * radians;
    const anomaly = (357.52911 + t * (35999.05029 - 0.0001537 * t)) * radians;
    const eccentricity = 0.016708634 - t * (0.000042037 + 0.0000001267 * t);
    const center = (Math.sin(anomaly) * (1.914602 - t * (0.004817 + 0.000014 * t))
                  + Math.sin(2 * anomaly) * (0.019993 - 0.000101 * t)
                  + Math.sin(3 * anomaly) * 0.000289) * radians;
    const omega = (125.04 - 1934.136 * t) * radians;
    const longitude = meanLongitude + center - (0.00569 + 0.00478 * Math.sin(omega)) * radians;
    const obliquity = (23 + (26 + (21.448 - t * (46.815 + t * (0.00059 - 0.001813 * t))) / 60) / 60
                     + 0.00256 * Math.cos(omega)) * radians;
    const y = Math.pow(Math.tan(obliquity / 2), 2);
    const equationMinutes = 4 / radians * (y * Math.sin(2 * meanLongitude) - 2 * eccentricity * Math.sin(anomaly)
        + 4 * eccentricity * y * Math.sin(anomaly) * Math.cos(2 * meanLongitude)
        - 0.5 * y * y * Math.sin(4 * meanLongitude) - 1.25 * eccentricity * eccentricity * Math.sin(2 * anomaly));

    return {
        latitude: Math.asin(Math.sin(obliquity) * Math.sin(longitude)) / radians,
        longitude: wrap(360 - (wrap(at, day) / minute + equationMinutes) / 4, 360) - 180
    };
}

function elevationSine(at, latitude, longitude) {
    const sun = subsolarPoint(at);
    const phi = latitude * radians;
    const declination = sun.latitude * radians;
    return Math.sin(phi) * Math.sin(declination)
         + Math.cos(phi) * Math.cos(declination) * Math.cos((longitude - sun.longitude) * radians);
}

function aboveHorizon(at, latitude, longitude) {
    return elevationSine(at, latitude, longitude) >= horizon;
}

// Crossings of the apparent horizon within a half-open UTC interval.
function crossings(start, end, latitude, longitude) {
    const above = at => aboveHorizon(at, latitude, longitude);
    const times = [];
    let a = start - 1;
    let wasAbove = above(a);
    while (a < end - 1) {
        const b = Math.min(a + 5 * minute, end - 1);
        const isAbove = above(b);
        if (isAbove !== wasAbove) {
            let lo = a;
            let hi = b;
            while (hi - lo > 1000) {
                const mid = Math.floor((lo + hi) / 2);
                if (above(mid) === wasAbove)
                    lo = mid;
                else
                    hi = mid;
            }
            times.push([isAbove ? "rise" : "set", hi]);
        }
        a = b;
        wasAbove = isAbove;
    }
    return { times: times, above: wasAbove };
}

// A civil day can contain one event or none.
function events(start, end, latitude, longitude) {
    const result = crossings(start, end, latitude, longitude);
    return {
        rise: result.times.find(event => event[0] === "rise")?.[1] ?? null,
        set: result.times.find(event => event[0] === "set")?.[1] ?? null,
        state: result.times.length ? "events" : result.above ? "day" : "night"
    };
}
