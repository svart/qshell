#!/bin/sh
# Lint all QML files with Qt 6 qmllint.
#
# Quickshell exposes the config as the module "qs" (and "qs.<subdir>") through
# generated qmldir files that only exist in its runtime VFS. qmllint follows
# symlinks back to the repo, where no qmldir exists, so it cannot see
# singletons. This script copies the QML files into a temporary tree, writes the
# same qmldir files Quickshell would, and lints there. Paths in the output are
# rewritten back to repo paths.
set -eu

QMLLINT=${QMLLINT:-/usr/lib/qt6/bin/qmllint}
repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

cd "$repo"
files=$(find . -name '*.qml' -not -path './tests/*' -not -path './spikes/*' -not -path './.git/*' -not -path './.build/*' | sed 's|^\./||' | sort)

for f in $files; do
    mkdir -p "$tmp/qs/$(dirname "$f")"
    cp "$f" "$tmp/qs/$f"
done
[ -d lib ] && cp -r lib "$tmp/qs/lib"

# One qmldir per directory: "module qs.<dir>", singletons marked as such.
for dir in $(printf '%s\n' $files | xargs -n1 dirname | sort -u); do
    if [ "$dir" = . ]; then module=qs; else module="qs.$(echo "$dir" | tr / .)"; fi
    {
        echo "module $module"
        for f in "$tmp/qs/$dir"/*.qml; do
            name=$(basename "$f" .qml)
            if grep -q '^pragma Singleton' "$f"; then
                echo "singleton $name 1.0 $name.qml"
            else
                echo "$name 1.0 $name.qml"
            fi
        done
    } > "$tmp/qs/$dir/qmldir"
done

# Absolute paths: with relative ones qmllint ignores the file's own qmldir.
abs=$(for f in $files; do printf '%s ' "$tmp/qs/$f"; done)

# uncreatable-type: Quickshell's type info marks PanelWindow uncreatable,
# but the Wayland plugin provides it at runtime (false positive).
out=$("$QMLLINT" -I "$tmp" --uncreatable-type disable --max-warnings 0 $abs 2>&1) && status=0 || status=$?
[ -n "$out" ] && printf '%s\n' "$out" | sed "s|$tmp/qs/||g"
exit $status
