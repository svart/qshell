# Build and test the existing QtBase review pair

The recorded validation used upstream `dev` commit
`0773c28c554b3c4c2242ccf4ccb1b4d42f6c6676`, GCC 16.2.1, Linux x86_64
and the offscreen platform. It built the actual framework libraries and
ran QtBase's accessibility suite, including the reviews' tests.

Use a full QtBase source checkout with reviews 783317/1 and 783318/1
applied, as described in [the validation record](existing-review.md). The prepared
Git checkout in `/tmp/qt3-upstream/qtbase` is sparse; obtain the full
sources before using it for a new framework build. The existing isolated
validation build remains in `/tmp/qt3-upstream/framework-build`, with
the test executable in `/tmp/qt3-upstream/existing-validation-build`.
That build now contains the existing review pair. The separate sparse
Git checkout retains the insufficient original candidate for comparison.

From the full source checkout:

```sh
qtbase_source=$PWD
qtbase_build=$(mktemp -d)
qtbase_tests=$(mktemp -d)

cmake -S "$qtbase_source" -B "$qtbase_build" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DFEATURE_developer_build=ON \
    -DQT_BUILD_TESTS=OFF -DQT_BUILD_EXAMPLES=OFF \
    -DQT_FEATURE_opengl=OFF -DQT_FEATURE_vulkan=OFF \
    -DQT_FEATURE_xcb=OFF -DQT_FEATURE_wayland=OFF
cmake --build "$qtbase_build" \
    --target Widgets Test QOffscreenIntegrationPlugin --parallel 10

cmake -S "$qtbase_source/tests/auto/other/qaccessibility" \
    -B "$qtbase_tests" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_PREFIX_PATH="$qtbase_build"
cmake --build "$qtbase_tests" --parallel 4

QT_QPA_PLATFORM=offscreen \
QT_PLUGIN_PATH="$qtbase_build/plugins" \
QT_QPA_PLATFORM_PLUGIN_PATH="$qtbase_build/plugins/platforms" \
QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE=Fusion \
LD_LIBRARY_PATH="$qtbase_build/lib" \
XDG_CONFIG_HOME="$qtbase_tests/config" \
XDG_CACHE_HOME="$qtbase_tests/cache" \
    "$qtbase_tests/tst_qaccessibility" -o "$qtbase_tests/results.txt",txt
```

Do not run an install step. The developer build supplies its own libraries
and tools; the test environment points only this process at that build.
The minimal feature selection is for offscreen accessibility validation,
not a replacement for Qt's normal platform CI configuration.

Expected result for the recorded base and review pair:

```text
Totals: 233 passed, 0 failed, 0 skipped, 0 blacklisted
```

Pass `popupTest` to run the popup review's new regression alone.
The independent combo-box/split-button checks also passed; their results
are linked from the validation record.

The earlier 234-test suite and native red/green logs belong to the
original parent-only candidate, which added two different test functions.
Those results are historical evidence, not evidence that the candidate
handles all popup ownership cases. The expanded tests found failures,
so do not upload or deploy that candidate.
