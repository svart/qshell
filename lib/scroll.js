// Turns Qt wheel deltas into whole scroll steps, as waybar does.
.pragma library

const NOTCH = 120; // Qt angleDelta per mouse-wheel notch

// Add delta (Qt angleDelta, positive = up) to the accumulator acc.
// Returns { steps, rest }: steps follows waybar's sign (up = -1 per notch),
// rest is the new accumulator. Touchpads send small deltas that add up.
function steps(acc, delta) {
    const total = acc + delta;
    const notches = Math.trunc(total / NOTCH);
    return { steps: notches === 0 ? 0 : -notches, rest: total - notches * NOTCH };
}
