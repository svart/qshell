// Pure formatting helpers shared by modules. No QML or Quickshell imports.
.pragma library

// Integer percentage of part in total, clamped to 0..100; 0 when total is not positive.
function percent(part, total) {
    if (!(total > 0))
        return 0;
    return Math.max(0, Math.min(100, Math.round(part * 100 / total)));
}
