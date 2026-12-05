# QT-3 upstream preparation

Prepared 2026-11-13. **Use the existing Qt review, not the local
parent-only candidate.** Authenticated search found
[783318](https://codereview.qt-project.org/c/qt/qtbase/+/783318), referencing
[QTBUG-110624](https://qt-project.atlassian.net/browse/QTBUG-110624), with
the split-button prerequisite
[783317](https://codereview.qt-project.org/c/qt/qtbase/+/783317).
See the [comparison and validation](existing-review.md).

A [review comment](review-comment.md) was posted on 2026-11-13,
offering to rebase and help validate the pair.
Waiting for an author/reviewer response. No patch set, vote, new change or
issue has been submitted. See [progress and resumption steps](existing-review.md#progress-and-resumption).

## Original local candidate: comparison only

[QtBase patch](qtbase-application-popup-accessibility.patch), based on
upstream `dev` commit `0773c28c554b3c4c2242ccf4ccb1b4d42f6c6676`.
It changes two files:

- `src/gui/accessible/qaccessibleobject.cpp`: include a popup root when
  its accessible parent is the application; preserve menus already
  attached below menu-item actions.
- `tests/auto/other/qaccessibility/tst_qaccessibility.cpp`: test popup
  traversal and preservation of the submenu hierarchy, without a Qt Quick
  dependency or compositor input.

The isolated checkout is `/tmp/qt3-upstream/qtbase`, on branch
`fix/application-popup-accessibility`, with local commit `d6483d5` and
`Change-Id: Idf86831d0462b8324b79ecb15b317fa3ba0d4486`.
The checkout is clean. The patch is the durable copy of that original
candidate, which is **not recommended for upload or deployment** after
the additional ownership tests. No installed Qt libraries or qshell
runtime files change.

### QtBase patch license

The [QtBase patch](qtbase-application-popup-accessibility.patch) is
distributed under [GPL-3.0-only](../../../../icons/LICENSE-GPL-3.0.txt).
The upstream Qt source is Copyright (C) 2016 The Qt Company Ltd.

## Original candidate validation and its limits

- The new popup regression fails against installed Qt 6.12.0; the menu
  regression passes: [baseline result](evidence/installed-regression-red.txt).
- Built Qt 6.13.0 development Core, Gui, Widgets, Test and the offscreen
  platform plugin from the exact upstream base plus the patch, without
  installing them: [build record](evidence/framework-build.txt).
- The full existing accessibility suite, including the new tests, passed
  against those rebuilt libraries: **234 passed, 0 failed, 0 skipped**.
  The saved [suite result](evidence/framework-suite.txt) contains the test
  results and summary; unrelated Qt warning output is omitted.
- Rebuilt QtGui with the original implementation and ran the two new
  tests: the popup regression fails, while the menu regression passes
  ([native red](evidence/framework-regression-red.txt)). Restoring the
  patch and rebuilding makes both pass
  ([native green](evidence/framework-regression-green.txt)).
- The original hidden-popup minimal program also changed from
  [an omitted popup](evidence/bug-repro-baseline.txt) with installed Qt to
  [a reachable child](evidence/bug-repro-framework-green.txt) with the
  original candidate's development libraries. Hidden popups are
  intentionally excluded by the existing review; use the visible
  reproduction below for that pair.
- The exported patch applies cleanly to the recorded upstream base and
  reverses cleanly against the prepared checkout. Independent review
  initially found no required changes within that test coverage.

Authenticated upstream comparison then exposed missing cases: closed
popups, combo-box frames and split-button menus. Those failures override
the earlier submission-readiness assessment. The existing review pair
passes the expanded validation: **233 suite tests passed**, plus both
independent ownership checks. See [existing-review.md](existing-review.md)
for the separate test sets and saved results.

The [visible-popup reproduction](bug-report.md) also changes from
[missing on installed Qt](evidence/visible-popup-baseline.txt) to
[reachable with the existing pair](evidence/visible-popup-existing-pair.txt).

See [build and test instructions](build-and-test.md) to reproduce the
framework validation. It covers Linux with the offscreen platform;
cross-platform Qt CI and native AT-SPI lifecycle qualification remain
separate checks.

The [original investigation](../README.md) also records a plain Qt Quick
reproduction and successful AT-SPI lookup/activation after a diagnostic
application-root replacement. Those checks are separate from the exact
rebuilt-library tests above.

## Submission records and drafts

- [Existing-issue reproduction](bug-report.md): a minimal visible-popup
  example for QTBUG-110624. Do not file it as a new issue.
- [Published review comment](review-comment.md): exact text,
  offering rebase and validation help. Detailed evidence limits remain in
  [the validation record](existing-review.md).
- [Original commit message](commit-message.txt): archived candidate's
  rationale, changelog and generated `Change-Id`; not an upload recommendation.

Anonymous HTTP change searches returned 403. Once SSH access was set up,
authenticated Gerrit queries found the existing work. Read-only Git
archives provided its source and prerequisite for local qualification.

## Gerrit setup and next action

Qt uses [Gerrit, not GitHub pull requests](https://contribute.qt-project.org/).
Follow the [contribution guidelines](https://wiki.qt.io/Qt_Contribution_Guidelines)
and [commit policy](https://wiki.qt.io/Commit_Policy).

SSH authentication succeeds for the supplied account. The isolated
checkout has its Gerrit remote and the inspected official `commit-msg`
hook configured. The host ED25519 key was compared with Qt's published
fingerprint; known-host state is stored only in
`/tmp/qt3-upstream/gerrit_known_hosts`. Global SSH configuration and keys
were not changed. The registered commit email is not publicly visible,
so matching it to the local Git identity remains unverified.

The next step is to re-read the discussion when an author/reviewer replies,
then follow the [resumption steps](existing-review.md#progress-and-resumption).
A rebased commit stack remains to be prepared; no upload has been authorized.
Account/CLA requirements are documented in
[Setting up Gerrit](https://wiki.qt.io/Setting_up_Gerrit).

The patch, tests and draft text were prepared with Codex assistance.
