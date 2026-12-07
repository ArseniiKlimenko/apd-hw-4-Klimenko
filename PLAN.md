# Plan — HW4 Catinder

## Scope

A two-screen UIKit app (discovery + favorites) built on the provided `CatService` / `Cat` / `FixtureCatService`, plus the optional breed-filter bonus.

In scope:
- Discovery: load one cat at a time, with loading / success / error states, retry and next. Only one request may be in flight.
- Favorites: idempotent save, insertion order, remove, empty state. Favorites persist across termination and relaunch.
- Launch handling: `CATINDER_SCENARIO` (`success`, `loading`, `fail-first`, none) and `CATINDER_RESET=1`.
- Accessibility identifiers and values exactly as specified in `TASKS_AND_GRADES.md`.
- Bonus: breed filter (`breed.all` / `breed.tabby` / `breed.siamese`, `breed.selection`), persisted across relaunches.
- Own unit tests (`CatinderTests`) and UI tests (`CatinderUITests`), including fail-first and relaunch scenarios.

Out of scope / must not change:
- `Catinder/Fixtures.swift` (interfaces, values, delays, order).
- `CatinderTests/StarterTests.swift`, `CatinderUITests/StarterUITests.swift`.
- `Catinder.xcodeproj`: no scheme or target changes. New files are picked up by the filesystem-synchronized groups.
- The reserved grader names `HW4GradingTests.swift` / `HW4GradingTests`. The class name `CatinderUITests` is also taken by the starter test.
- Any network access. Default (no scenario) launches also use the offline fixture.

Baseline: the starter commit `4fb60e2` passes the README command (2 tests).

## Decisions

All decisions were made by the student. The agent proposed options and a recommendation for each; "Rec." shows whether the recommendation was followed.

| ID | Question | Decision | Reason | Rec. |
|---|---|---|---|---|
| R-1 | UIKit or SwiftUI | UIKit | Tab-bar identifiers and `isSelected` reach XCUITest (verified); in SwiftUI they did not on either tab API. `isHidden` removes elements from the accessibility tree (verified); `viewDidLoad` does not re-run on tab switch (verified). The starter is already UIKit. | yes |
| R-2 | Architecture and UI updates | `@MainActor` ViewModel with an `enum` state + a single `onStateChange` closure | Logic is unit-testable with a fake service and the data flow is explicit. Combine `@Published` emits before the property changes (verified pitfall). `@Observable` auto-tracking works on iOS 26 (verified) but is implicit, and iOS 18 would need an Info.plist key, i.e. a project change. | yes |
| R-3 | Navigation | `UITabBarController`: tab 0 Discovery (`nav.discovery`), tab 1 Favorites (`nav.favorites`) | "Discovery initially selected" maps to the tab button's `isSelected` (verified true on launch). | yes |
| R-4 | Visibility per state | loading: spinner only; next/favorite/retry hidden + disabled. loaded: image, name, next, favorite (favorite stays available after saving). failed: error, retry **and next** visible; favorite hidden | A disabled control is still hittable (verified), so controls must be hidden. Next in the error state keeps the "retry available" requirement and survives a grader that taps next after an error. | yes (option a) |
| R-5 | Prevent two requests in flight | Keep the current `Task` and `guard currentTask == nil` in the ViewModel, plus hidden controls in the UI | Two layers of protection; tests can `await` the stored task. | yes |
| R-6 | Launch environment handling | Pure `LaunchConfiguration(environment:)` struct; composition root in `SceneDelegate` performs the reset before building any screen | The parsing is unit-testable without launching. Reset only when the value is exactly `"1"`. An unknown or missing scenario uses `FixtureCatService(failFirst: false)`. | yes |
| R-7 | Persistence mechanism | JSON file in Application Support, written with `.atomic` | Synchronous write, so data is on disk before the call returns. UserDefaults also survived an immediate `terminate()` 3/3 (verified), but that is not a documented guarantee. | yes |
| R-8 | Persisted data | Full ordered `[Cat]` in a versioned envelope `{"version":1,"cats":[...]}`; a corrupt file reads as empty | The requirement says IDs **and** the associated displayed cat data. `Cat` is already `Codable`. | yes |
| R-9 | Favorites list UI | `UITableView` with a classic data source + `reloadData()`; row label `favorite.<id>` (value = id), button `favorite.remove.<id>` | All three list options passed identically in XCUITest (verified). The table is the standard, scalable iOS list. | yes |
| R-10 | Unit-test service | Own controllable fake service + a few integration tests with `FixtureCatService` | Fast and deterministic; the fake can hold a request "in flight" to test double taps. | yes |
| R-11 | Bonus: do it? Which controls? | Yes, after the base is green. Three `UIButton`s `breed.*` (with `isSelected`) + a visible label `breed.selection` whose value is the key | `UISegmentedControl` segments cannot carry hittable identifiers (verified: subview hack not found; image identifier not hittable). Buttons plus the label pass (verified). | yes |
| R-12 | Bonus: filter tap while loading | Filters are always available: cancel the current task, await its completion, then request the new filter | Filters are not in the "disable while loading" list. A cancelled fixture request throws `CancellationError` without advancing the sequence (verified). | yes |
| R-13 | Sharing favorites between screens | One store created in the composition root and injected into both screens | No global state; easy to substitute a temp directory in tests. | yes |
| R-14 | Favorites screen refresh | Re-read the store in `viewWillAppear`, and reload after its own remove | `viewWillAppear` runs on every tab switch (verified). | yes |
| R-15 | When to write to disk | Immediately on every change | The process may be killed without lifecycle callbacks. | yes |
| R-16 | Bonus: filter persistence | Same mechanism (JSON file), separate store | One persistence model; separate responsibilities. | yes |
| R-17 | Task order | T0 (docs) first, then T1–T7 | Secures the repository-evidence point and keeps the decision log current. | yes |
| R-18 | Bonus: tap on the already active filter | Every tap requests the next cat for that filter | The spec says selecting a filter requests a cat; one uniform rule. | yes |
| R-19 | Bonus: when `breed.selection` changes | Immediately on tap (and persisted immediately) | The value is observable right after the tap, even while loading; retry uses the selected filter. | yes |
| R-20 | When to add `cat.favorite` | In T2 with its per-state visibility; the save action is wired in T4 | The whole R-4 visibility rule is implemented and tested in one place, including "favorite not hittable while loading". | yes |
| R-21 | Failed disk write | Keep the in-memory change and log the error with `Logger`; no alert | Rare and not graded. An alert would add UI complexity and could interfere with UI tests. The trade-off: after a relaunch the unsaved change is gone. | yes |
| R-22 | Workaround for the crash when releasing an app class in a synchronous XCTest method | Write such unit tests as `async` (test-only change); app code unchanged | Verified locally: with default `MainActor` isolation, any app class released inside a synchronous test crashes the test host in the Swift runtime (`swift_task_deinitOnExecutor`, "pointer being freed was not allocated"). The same release in an `async` test, or in the running app, works. A `nonisolated deinit {}` also avoids it, but it would change app code to work around a test-environment defect. | yes |
| R-23 | Feedback after saving a cat | `cat.favorite` shows "Saved" with a filled heart; it stays enabled and hittable, and a repeated tap is a no-op | The user sees the result, and the grader's second tap still works. The state is read from the store, so it is correct after a relaunch or a removal on the other tab. | yes |
| R-24 | Does the favorites screen need a view model? | No: `FavoritesViewController` reads and removes through the store directly. Saving the current cat lives in `DiscoveryViewModel.favorite()` | The favorites screen has no logic beyond the store, which is already unit-tested; saving has a condition (only when loaded) worth testing. | yes |
| R-25 | Red run for tests of behaviour that already works (T5 persistence) | Mutation check in a scratch copy: disable the disk write (mutant A) and the write on remove (mutant B); the new tests must fail on each mutant and pass on the real code | A test that never failed may check nothing. The scratch copy keeps the repository untouched. | yes |
| R-26 | Record the clean-clone check of the submitted SHA in the repository? | No, report it in chat only; PLAN.md records the final local README run on the same code | Recording it would need another commit, i.e. a new SHA that the clean clone did not check. | yes |
| R-27 | Removing the displayed cat from favorites on discovery (student request) | Long press on `cat.favorite` while saved opens a menu with "Remove from Favorites"; a plain tap stays an idempotent save. Also exposed as a VoiceOver custom action | A tap-toggle would break the spec ("saving an already saved cat is idempotent") and the graded "idempotent re-add" (Favorites, 3 points). Verified locally: taps trigger only the primary action; the menu appears only on a long press. | yes |
| R-28 | Different colors for the three cats (student request) | Tint by cat ID in the UI: Milo `systemOrange`, Luna `systemGray`, Leo `systemBrown`, any other ID `secondaryLabel`; used on discovery and in favorites rows | The fixture gives all cats `cat.fill` and must not change; coloring by breed would give only two colors. | yes |

## Milestones

| # | Task | Decisions | Own tests |
|---|---|---|---|
| T0 | `PLAN.md` + `AGENT_WORKLOG.md` | all | — |
| T1 | `LaunchConfiguration`, composition root, tab bar with placeholder screens | R-1, R-2, R-3, R-6, R-13 | unit: env parsing; UI: nav identifiers hittable, discovery selected |
| T2 | Discovery ViewModel + screen | R-4, R-5, R-10 | unit (fake + fixture); UI: `success`, `loading`, `fail-first`, next cycle |
| T3 | `FavoritesStore` (JSON) + reset | R-7, R-8, R-15 | unit: temp directory, order, idempotency, corrupt file |
| T4 | Favorite button + favorites screen | R-9, R-14 | UI: empty, add, re-add, order, remove, navigation keeps the discovery cat |
| T5 | Persistence across relaunch | — | UI: terminate + launch without reset; removed stays removed |
| T6 | Bonus breed filter | R-11, R-12, R-16, R-18, R-19 | unit + UI: selection, cycles, persistence, reset, favorites unchanged |
| T7 | Full README run, CI check, submission | — | — |

Every task is done test-first: write the tests, run them red for the right reason, implement, run them green. Each task ends with `git diff 4fb60e2 -- Catinder/Fixtures.swift CatinderTests/StarterTests.swift CatinderUITests/StarterUITests.swift Catinder.xcodeproj` being empty.

## Acceptance criteria

### Loading and recovery (3)
- Launching with `CATINDER_SCENARIO=loading` shows `cat.loading`. `cat.image` and `cat.name` are absent, and `cat.next` / `cat.favorite` are not hittable. `nav.favorites` / `nav.discovery` remain hittable.
- `success`: the first cat shows `cat.image` and `cat.name` with value `milo`.
- `fail-first`: `cat.error` and `cat.retry` appear; tapping retry shows `milo` from the same service instance.
- A double tap never starts a second request (unit test with the fake service).

### Next cat (2)
- Repeated `cat.next` shows `luna`, `leo`, `milo`.
- A failed request leaves the error state with retry available.

### Favorites (3)
- An empty store shows `favorites.empty`.
- Saving adds `favorite.<id>` (value = id) with `favorite.remove.<id>`. Saving again does not duplicate.
- Rows are in insertion order, top to bottom. Remove deletes; saving again appends at the end.
- Switching tabs does not start a request and does not change the displayed cat or the favorites.

### Persistence (2)
- Favorites (full `Cat` data) survive terminate + launch without `CATINDER_RESET`.
- A removed cat stays removed after another relaunch.
- `CATINDER_RESET=1` clears favorites (and the bonus filter) before the first screen. Relaunching without it never clears them.

### Navigation and accessibility (1)
- `nav.discovery` and `nav.favorites` exist and are hittable. `nav.discovery` is selected on launch.
- Every control is hittable whenever its action is available.

### Repository evidence (1)
- `PLAN.md` and `AGENT_WORKLOG.md` exist at the root, are UTF-8, and each has at least 100 non-whitespace characters.

### Bonus (4)
- `breed.all` / `breed.tabby` / `breed.siamese` set the `breed.selection` value to `all` / `tabby` / `siamese`.
- Tabby cycles `milo`, `leo`, `milo`; Siamese cycles `luna`. Next and retry use the active filter.
- The selected filter survives a relaunch; reset restores `all`.
- Switching filters leaves favorites unchanged; a filtered cat can be saved and removed.

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Build failure | No score at all | Every commit builds and runs its tests; the final run uses the exact README command |
| "Disabled" mistaken for "not hittable" | Loading category lost | Hide controls (R-4); a UI test in the `loading` scenario asserts `isHittable == false` |
| Request restarted on tab switch | Favorites category lost | Start the first request once (`viewDidLoad` / ViewModel init); UI test for navigation |
| Reset at the wrong time or condition | Persistence category lost | Reset only when the value is `"1"`, in the composition root before any screen; unit + relaunch UI tests |
| Flaky UI tests (timing) | False failures | `waitForExistence` / value predicates with explicit timeouts; the `loading` scenario for pending-state checks |
| Xcode rewrites `project.pbxproj` | Broken scheme or target | Add files only on disk; check the diff of `Catinder.xcodeproj` before each commit. Observed in T1: open Xcode re-serialized the file when new files appeared (cosmetic only); restored with `git restore` |
| Name clash with grader files | Ungradable submission | Never use `HW4GradingTests` or `CatinderUITests` as names. Shared UI-test helpers use `Catinder`-prefixed type names (`CatinderUITestLauncher`), not generic extensions on `XCUIApplication`, because grader files compile into the same target |
| A new synchronous unit test releases an app class (R-22) | The test host crashes ("Restarting after unexpected exit") | Unit tests that create app classes are written `async`; the reason is documented at the top of `FavoritesStoreTests.swift`. A crash report names `swift_task_deinitOnExecutor` |
| Grader queries an element by a different type than ours | Element not found | Use the natural UIKit type for each contract element: `cat.loading` is a `UIActivityIndicatorView` (activity indicator), `cat.name` / `cat.error` are labels (static text), `cat.image` is a `UIImageView` (image), actions are `UIButton`s |
| A filter tap lands after the fixture already returned a cat but before the view model handled it | That (now superseded) cat is dropped, so its filter's sequence silently advances by one | Very narrow window: cancellation during the fixture's 1 s sleep throws before the sequence advances (verified). Only the latest request may update the screen (generation counter) |
| `fail-first` + filter tap during the first request | The second request also fails (verified fixture behavior) | Expected: error state with retry; covered by a test in T6 |

## Test runs

| Date | Command | Result | Follow-up |
|---|---|---|---|
| 2026-12-06 | README command on the untouched starter (`4fb60e2`) | `TEST SUCCEEDED`: `StarterCatinderTests.testFixtureCyclesOffline` passed, `CatinderUITests.testStarterApplicationLaunches` passed | Baseline for later comparison |
| 2026-12-06/07 | Scratch-copy experiments (not in the repo), `-only-testing` on `iPhone 17` / iOS 26.3 | All passed; findings are recorded in R-1, R-2, R-4, R-7, R-9, R-11, R-12 and in `AGENT_WORKLOG.md` | Used as evidence for the decisions |
| 2026-12-07 | T1 red: `-only-testing:CatinderUITests/NavigationUITests` on the starter app | `TEST FAILED` as expected: `nav.discovery missing`, `nav.favorites missing` (3/3 failed) | Implement the tab bar |
| 2026-12-07 | T1 red: `-only-testing:CatinderTests/LaunchConfigurationTests` | Build failed as expected: `cannot find 'LaunchConfiguration' in scope` | Implement `LaunchConfiguration` |
| 2026-12-07 | T1 green: `-only-testing` `LaunchConfigurationTests`, `NavigationUITests` + both starter tests | `TEST SUCCEEDED`: 10 tests, 0 failures, no compiler warnings | Simulator screenshots: Discover selected on launch; Favorites selected after tap |
| 2026-12-07 | T2 red: `-only-testing:CatinderUITests/DiscoveryUITests` | `TEST FAILED` as expected (5/5): `cat.loading missing`, `cat.error missing`, `first cat must be milo` | Implement the discovery screen |
| 2026-12-07 | T2 red: `-only-testing:CatinderTests/DiscoveryViewModelTests` | Build failed as expected: `cannot find type 'DiscoveryViewModel' in scope` | Implement the view model |
| 2026-12-07 | T2 green: `-only-testing:CatinderTests` + `DiscoveryUITests`, `NavigationUITests`, starter UI test | `TEST SUCCEEDED`: 26 tests (17 unit, 9 UI), 0 failures | 3 Swift 6 isolation warnings in the test helper fixed; unit tests rerun: 17/17, no warnings. Simulator: success, loading, fail-first and retry states checked |
| 2026-12-07 | T3 red: `-only-testing:CatinderTests/FavoritesStoreTests` | Build failed as expected: `cannot find type 'FavoritesStore' in scope` | Implement the store |
| 2026-12-07 | T3 first full run (README command) | Build failed: `call to main actor-isolated static method 'defaultFileURL()' in a synchronous nonisolated context` (default argument) | Marked `defaultFileURL()` `nonisolated` |
| 2026-12-07 | T3 second full run (README command) | `TEST FAILED`: every `FavoritesStoreTests` test crashed the host (`malloc: pointer being freed was not allocated` in `FavoritesStore` deinit via `swift_task_deinitOnExecutor`); 26 other tests passed | Scratch experiments isolated the cause (see R-22); tests made `async` |
| 2026-12-07 | T3 green: README command | `TEST SUCCEEDED`: 37 tests (28 unit, 9 UI), 0 failures, no warnings | — |
| 2026-12-07 | T4 red: `-only-testing:CatinderUITests/FavoritesUITests` | `TEST FAILED` as expected (6/6): `favorites.empty missing`, `favorite.milo missing`, `"Favorite" is not equal to "Saved"`, no `favorite.remove.milo` | Implement saving and the favorites screen |
| 2026-12-07 | T4 red: `-only-testing:CatinderTests/DiscoveryViewModelTests` | Build failed as expected: `extra argument 'favoritesStore'`, `no member 'favorite'` / `'isCurrentCatSaved'` | Inject the store into the view model |
| 2026-12-07 | T4 green: README command | `TEST SUCCEEDED`: 48 tests (33 unit, 15 UI), 0 failures, no warnings | Simulator: "Saved" feedback; Milo and Luna listed in order; still listed after terminate + relaunch without reset |
| 2026-12-07 | T5 mutant A (scratch copy, `save()` never writes), `-only-testing:CatinderUITests/PersistenceUITests` | First version: 3/5 failed (stale data instead of saved cats). The feedback test passed by accident (stale file contained `milo`) and the reset test checked only the same launch | Both tests strengthened (see AGENT_WORKLOG entry 9) |
| 2026-12-07 | T5 mutant A, strengthened tests | 5/5 failed as expected | — |
| 2026-12-07 | T5 mutant B (scratch copy, removal not written) | 2/5 failed as expected: `testRemovedCatStaysRemovedAcrossTwoRelaunches` (`["milo", "luna"]` ≠ `["luna"]`), `testSavedFeedbackFollowsDiskAcrossRelaunches` (`"Saved"` ≠ `"Favorite"`); the other 3 do not remove cats | — |
| 2026-12-07 | T5 green: README command on the real code | `TEST SUCCEEDED`: 53 tests (33 unit, 20 UI), 0 failures, no warnings | — |
| 2026-12-07 | T6 red: `-only-testing:CatinderUITests/BreedFilterUITests` | `TEST FAILED` as expected (6/6): `breed.tabby` / `breed.siamese` not found, `breed.selection must start as all`, filters not hittable while loading | Implement the filter |
| 2026-12-07 | T6 red: `-only-testing:CatinderTests` | Build failed as expected: `cannot find type 'BreedFilterStore' in scope` | Implement the store and view model API |
| 2026-12-07 | T6 green: README command | `TEST SUCCEEDED`: 72 tests (46 unit, 26 UI), 0 failures, no warnings | Simulator: filter row, `Filter: All` → tap Siamese → Luna, `Filter: Siamese`; no Auto Layout conflicts in the app log |
| 2026-12-07 | Polish red: `-only-testing:CatinderUITests/FavoriteMenuUITests` (unit edits set aside, see AGENT_WORKLOG entry 11) | `TEST FAILED`: the long press offered no "Remove from Favorites" (right reason). The unsaved long-press test failed on its own wrong expectation (`"Saved"` ≠ `"Favorite"`; a long press without a menu acts as a tap) and was corrected. The tap-idempotency guard passed (behaviour already existed) | Implement the menu |
| 2026-12-07 | Polish red: unit tests | Build failed as expected: `cannot find 'CatAppearance' in scope` | Implement colors and `unfavorite()` |
| 2026-12-07 | Polish green: README command | `TEST SUCCEEDED`: 80 tests (51 unit, 29 UI), 0 failures, no warnings | Simulator: Milo orange, Luna gray, Leo brown on discovery and in favorites; long press on "Saved" shows "Remove from Favorites"; dismissing the menu keeps the cat |
| 2026-12-08 | T7 final: exact README command on a clean tree at `43940b2` (code identical to the submitted commit; later commits change docs only) | `TEST SUCCEEDED`: 80 tests (51 unit, 29 UI), 0 failures, no warnings | Pre-submission audit passed (see AGENT_WORKLOG entry 12). The clean-clone run of the submitted SHA is reported in chat (R-26) |
