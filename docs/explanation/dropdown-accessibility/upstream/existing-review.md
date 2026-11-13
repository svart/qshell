# Existing Qt review and candidate comparison

Checked 2026-11-13 through authenticated Gerrit SSH queries and read-only
Git archives. A comment was subsequently posted as `svart`; see
[progress and resumption](#progress-and-resumption). No vote, patch set,
new change or issue has been submitted.

## Existing work

- [QTBUG-110624](https://qt-project.atlassian.net/browse/QTBUG-110624) is
  the issue referenced by the matching review.
- [783318, patch set 1](https://codereview.qt-project.org/c/qt/qtbase/+/783318/1):
  expose visible standalone popup roots. Status at this check: `NEW`.
  Revision: `f61df825b4d26a69d3019ef945c2d4dcca1e3e10`.
- Its prerequisite is [783317, patch set 1](https://codereview.qt-project.org/c/qt/qtbase/+/783317/1):
  repair the split tool button/menu parent and index relationship.
  Status at this check: `NEW`.
  Revision: `72176bef046ebf757aca52029f775de11571b3a5`.

The reviews belong to another contributor. The original local candidate
must not be uploaded as a competing fix without first resolving the
overlap and its missing cases.

Filtered public metadata: [popup review](evidence/existing-change.json),
[prerequisite](evidence/existing-783317.json),
[dependency relationship](evidence/existing-dependencies.json).

## Why the parent-only candidate is insufficient

Local commit `d6483d5` includes a popup whenever its accessible parent is
the application. It repairs the plain popup traversal and preserves a
submenu's menu-item relationship. Its original 234-test run passed,
but that suite did not exercise these additional cases:

| Case | Parent-only candidate | Existing review pair |
|---|---|---|
| Closed context menu | remains an application child | removed when hidden |
| Combo-box list | appears under the combo box and under an exposed popup frame | popup frame excluded; list stays under the combo box |
| Split tool button menu | same menu appears under the button and the application; parent/index relationship is inconsistent | menu stays under the button, with matching parent and index |

The candidate fails the existing review's context-menu close assertion:
[result](evidence/candidate-existing-popup-test.txt). Independent tests
also fail both the combo-box and split-button cases:
[result](evidence/candidate-additional-popup-checks.txt).

The popup review requires a visible window and an application parent,
then checks that each accessible child identifies the popup root as its
parent. That prevents exposing a frame whose contents are already
represented under another control. The split-button prerequisite fixes
its menu's existing parent/index inconsistency before applying that rule.

These failures supersede the earlier assessment that the small candidate
was ready to submit. Keep its patch and test results as investigation
evidence, not as the recommended fix.

## Validation of the existing pair

Applied the source changes of 783317/1 and 783318/1 to the isolated
QtBase development build based on
`0773c28c554b3c4c2242ccf4ccb1b4d42f6c6676`.

The reviews have an older base. The new `popupTest()` declaration was
placed beside the current test declarations, retaining the newer
menu-attribute tests. Its body and the prerequisite's assertions were
kept intact. No assertions were removed to get a passing result.

Rebuilt QtGui and QtWidgets with both reviews, and built the current
base accessibility suite with their tests:

- **233 passed, 0 failed, 0 skipped**:
  [suite results](evidence/existing-stack-suite.txt).
- Both independent combo-box and split-button tests pass:
  **4 passed, 0 failed**, including setup/cleanup:
  [results](evidence/existing-stack-additional-checks.txt).

The original candidate's run had 234 tests because it added two tests;
this pair adds one test function plus assertions in an existing function.
The totals refer to different test sets, not a deleted or skipped failure.

The current private framework build in
`/tmp/qt3-upstream/framework-build` contains the existing review pair.
Its test executable is
`/tmp/qt3-upstream/existing-validation-build/tst_qaccessibility`.
The original candidate Git branch remains clean at `d6483d5` and is kept
separately for comparison. No system Qt library was replaced.

Evidence is Linux/offscreen. Native Qt Quick/AT-SPI lifecycle tests of
this exact pair and cross-platform Qt CI remain separate qualification.

## Progress and resumption

2026-11-13:

- Both reviews were still open (`NEW`), on patch set 1. Before our comment,
  their last updates were 2026-10-23; only an automated Sanity-Review +1
  was recorded. They were quiet, not formally abandoned.
- The user observed merge conflicts in Gerrit. The local validation above
  adapted the test declaration placement, but **a proper rebased Git
  commit stack has not been prepared or uploaded**.
- With explicit user approval, posted [this comment](review-comment.md)
  as `svart` on 783318/1, offering conflict resolution, Qt Quick/AT-SPI
  validation and rebased patch sets. Read-back confirmed publication.
- Waiting for an author/reviewer response. No response has yet been
  recorded in these notes; re-read the discussion when resuming.
- No fix is installed. The insufficient parent-only candidate is archived;
  do not upload it as a new fix or file a duplicate issue.

When a response arrives:

1. Re-read both review discussions, current patch sets and dependencies.
   Check whether the author has already rebased or changed the approach.
2. If helping with the rebase is still appropriate, prepare a separate
   branch from the current QtBase `dev`: prerequisite 783317 first,
   followed by popup fix 783318. Preserve original authorship and each
   review's existing `Change-Id`. Resolve conflicts without losing newer
   tests or weakening assertions. Author agreement on Gerrit is not a
   substitute for the user's authorization to publish under their account.
3. Rebuild and rerun the accessibility suite and combo-box/split-button
   checks. Add native Qt Quick/AT-SPI lifecycle validation of the exact
   rebased pair; earlier diagnostic-root results do not qualify that pair.
4. Present the rebased commits and results for the user's approval before
   uploading patch sets. Then request a relevant accessibility maintainer's
   review. This session authorized posting the recorded comment only.
5. After upstream integration, check the applicable 6.12 backport and
   packaged Qt version; repeat qshell's popup checks before marking QT-3
   fixed. Keep application roles/actions and activation/grab issues separate.

Local workspace at handoff (temporary paths may disappear):

- `/tmp/qt3-upstream/qtbase`: original candidate branch
  `fix/application-popup-accessibility`, commit `d6483d5`; comparison only.
- `/tmp/qt3-upstream/framework-build`: libraries built with existing
  reviews 783317/1 + 783318/1.
- `/tmp/qt3-upstream/existing-validation-build/tst_qaccessibility`:
  the 233-test suite for that pair.
- `/tmp/qt3-upstream/additional-popup-checks`: independent checks.
- Gerrit remote: `ssh://svart@codereview.qt-project.org:29418/qt/qtbase`.
  SSH authentication was verified. The temporary verified known-host file
  is `/tmp/qt3-upstream/gerrit_known_hosts`; recreate and verify it if lost.

Durable revisions, evidence and build instructions are in this directory.
Use [the build instructions](build-and-test.md) to recreate an isolated
build if the temporary workspace is gone.
