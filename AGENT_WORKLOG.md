# Agent worklog

AI disclosure: an AI coding agent (Claude Opus 5.5 in the Claude Code desktop app) was used for reading the assignment, running local experiments, proposing options, and drafting code, tests and docs. All decisions are the student's own (see `PLAN.md`, Decisions). The student reviews every diff and makes every git commit. Chat language is Ukrainian; repository docs are in English.

Each entry has: task / output reviewed / decision / verification / artifacts. The agent's own mistakes and corrections are recorded honestly. The "Accepted/rejected/revised decision" section is written by the student.

---

## Entry 1 — Setup: read the assignment, clone, baseline run (2026-12-06)

**Task.** Read `README.md`, `TASKS_AND_GRADES.md`, `SUBMISSION.md`, the sources, starter tests, `.github/workflows/test.yml` and `project.pbxproj`; clone the repository; check the toolchain.

**Output reviewed.**
- The `Catinder` scheme is not stored in the repo; Xcode autocreates it (`xcodebuild -list` shows it). All three targets use filesystem-synchronized groups, so new files need no project edits.
- The app target uses `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, Swift 5 mode, iOS 18.0 deployment target. Test targets do not default to MainActor.
- `FixtureCatService` is `@MainActor`, reads `CATINDER_SCENARIO == "loading"` itself (30 s delay), and `failFirst` fails the first request regardless of breed.
- Toolchain: Xcode 26.3 (17C529), iPhone 17 simulator, iOS 26.3 runtime. The repository is public.

**Decision.** None needed (read-only).

**Verification.** The README command on the untouched starter gave `TEST SUCCEEDED` (1 unit + 1 UI test, about 1 min). The working tree stayed clean.

**Artifacts.** Clone at `4fb60e2`. Local baseline log (not committed).

**Agent mistakes / corrections.**
- The agent first cloned into a temporary session folder. When the student asked for the usual assignments folder, the session moved there, but the app does not copy `.git`. The agent noticed and restored `.git` from a fresh clone; `git status` was then clean on `4fb60e2`.

**Accepted/rejected/revised decision.** This is the foundational phase for all assignments in this course; the format that yields the best results from AI has already been determined, so the prompt has been written accordingly.

---

## Entry 2 — Theory and local verification of platform behavior (2026-12-06/07)

**Task.** Explain the assignment and the theory behind it, and verify each UIKit/SwiftUI/XCTest/Foundation claim locally instead of from memory. All experiments ran in scratch copies of the project (not in this repository) with `-only-testing` on the iPhone 17 / iOS 26.3 simulator.

**Output reviewed (verified findings).**

| Finding | Used in |
|---|---|
| A disabled button (`isEnabled = false` / SwiftUI `.disabled(true)`) is still `isHittable == true` | R-4 |
| UIKit `isHidden = true` or `alpha = 0`: the element does not exist and is not hittable. SwiftUI `.hidden()` / `.opacity(0)`: still exists and is hittable. A missing element: `isHittable == false` | R-1, R-4 |
| UIKit `tabBarItem.accessibilityIdentifier` works; `nav.discovery` has `isSelected == true` on launch. SwiftUI `TabView` (`.tabItem` and the iOS 18 `Tab` API): the identifiers do not reach XCUITest | R-1, R-3 |
| A `UILabel` `accessibilityValue` is exposed as the static text's `value`; a `UIImageView` with an identifier is found as an image | R-4 |
| `UserDefaults` and an `.atomic` file write both survived an immediate `app.terminate()` (3/3 each) | R-7 |
| SwiftUI `onAppear` and `.task` run again after a tab round trip; UIKit `viewDidLoad` does not (`viewWillAppear` does) | R-1, R-14 |
| Closure, Combine and `@Observable` (via `viewWillLayoutSubviews` and iOS 26 `updateProperties`) all update UIKit. A control property proved the `@Observable` updates come from observation tracking, not from the tap. Combine `@Published` delivers the new value before the property is updated (reading the property inside `sink` gives the old value) | R-2 |
| `UITableView`, `UIStackView`-in-`UIScrollView` and `UICollectionView` list all expose `favorite.<id>` (value = id) and a hittable `favorite.remove.<id>`, keep the order and remove correctly. Off-screen rows differ, but at most 3 favorites exist | R-9 |
| `UISegmentedControl`: identifiers on private segment subviews are not found; an identifier on the segment image is found but not hittable; the control has no value by default. Three `UIButton`s + a label work, including `isSelected` | R-11 |
| Cancelling an in-flight `FixtureCatService` request throws `CancellationError` without advancing the sequence (next `tabby` is `milo`). In `fail-first`, a cancelled first request leaves the failure pending, so the next request fails | R-12, Risks |

**Decision.** The student made R-1 … R-19 (all following the agent's recommendations; see `PLAN.md`).

**Verification.** Every finding above comes from a passing scratch test run. Logs were kept locally and are not committed.

**Artifacts.** No repository changes in this entry.

**Agent mistakes / corrections.**
- Experiment 1: the agent gave buttons titles equal to their identifiers, so `descendants(...)[id]` matched two elements and the test failed. The subscript also matches labels; fixed by using distinct titles. This is also a rule for the app: visible text must not equal an identifier.
- Experiment 3: the first "control" property was read in the same callback as the observable one, so it updated along with it and proved nothing. The experiment was redesigned with separate plain-only and observable-only changes.
- Experiment 5: `UIImage(systemName:)` returns a shared cached instance, so setting an identifier on "each" image overwrote all three. Fixed by using distinct symbols before drawing conclusions.
- R-9: the agent predicted that making a table cell a single accessibility element would hide the remove button from XCUITest. The experiment did not confirm this; the risk was withdrawn.

**Accepted/rejected/revised decision.** This is also a very important step for ensuring high-quality work. It allows me to review the material, while the agent can immediately test various theoretical aspects of the assignment that we intend to use. Furthermore, since Claude’s memory contains a significant amount of outdated information regarding Swift, it is an excellent practice to have the agent test these components right at the start—before proceeding to the main work to avoid relying on unverified information.

---

## Entry 3 — Plan and decision options (2026-12-07)

**Task.** Produce a plan without code: approach, edge cases and risks per grading category, with the student's decisions marked as R-n options with a recommendation.

**Output reviewed.** Plan with categories A1–A7, decisions R-1 … R-12 and tasks T0–T7.

**Decision.** The student chose R-1 … R-19 one by one; every choice matched the agent's recommendation, so no extra risks were logged.

**Verification.** The student questioned whether part A contained decisions the agent had made alone.

**Artifacts.** None (chat only).

**Agent mistakes / corrections.**
- Part A was written as if UIKit, the ViewModel and the tab bar had already been chosen, and it contained five choices the agent had not flagged as decisions: a shared store, refresh on appear, write timing, filter persistence and task order. After the student asked, the agent listed them and turned them into R-13 … R-17.
- Two bonus choices (tap on the active filter, when to update `breed.selection`) were missed at first and added later as R-18 and R-19.

**Accepted/rejected/revised decision.** We established a work plan right at the start to ensure the agent would follow it. I accepted all of the agent’s recommendations, but only after personally analyzing the pros and cons of each decision. In instances where the risks or the implementation details were not fully spelled out, I requested further clarification to ensure that every decision was well-considered. On one occasion, the agent made a decision without consulting me; I pointed this out to him, after which he provided an analysis of his architectural choice, which I then approved.

---

## Entry 4 — T0: PLAN.md and AGENT_WORKLOG.md (2026-12-07)

**Task.** Fill `PLAN.md` (scope, decisions, milestones, acceptance criteria, risks, test runs) and this worklog.

**Output reviewed.** This file and `PLAN.md`.

**Decision.** Docs in English; no logs committed, only short excerpts in the `PLAN.md` run table.

**Verification.** Both files are UTF-8 and exceed 100 non-whitespace characters. `git diff 4fb60e2` is empty for `Catinder/Fixtures.swift`, both starter tests and `Catinder.xcodeproj`.

**Artifacts.** `PLAN.md`, `AGENT_WORKLOG.md`.

**Accepted/rejected/revised decision.** The plan and the worklog were written correctly, so let's move on.

---

## Entry 5 — T1: launch configuration, composition root, tab bar (2026-12-07)

**Task.** Parse `CATINDER_SCENARIO` / `CATINDER_RESET` into a pure value, build the app from one composition root, and show a tab bar with `nav.discovery` (initially selected) and `nav.favorites`. Test-first.

**Output reviewed.**
- `Catinder/LaunchConfiguration.swift`: `Scenario` (`success`, `loading`, `failFirst`, `unspecified`), `shouldReset` (exactly `"1"`), and `makeCatService()` returning a new `FixtureCatService(failFirst:)` on each call.
- `Catinder/AppComposition.swift`: builds the `UITabBarController` with discovery at index 0. `Catinder/SceneDelegate.swift`: the starter placeholder is replaced by `LaunchConfiguration` + `AppComposition`.
- `Catinder/DiscoveryViewController.swift`, `Catinder/FavoritesViewController.swift`: placeholder screens that configure their own `tabBarItem` and its identifier. `Catinder/AccessibilityID.swift`: identifier constants.
- Tests: `CatinderTests/LaunchConfigurationTests.swift` (parsing table, reset values, independence, fixture integration for `fail-first` and new-instance-per-call); `CatinderUITests/NavigationUITests.swift` (initial selection, both tabs hittable, switching, hittable while the `loading` request is pending); `CatinderUITests/CatinderUITestLauncher.swift` (launch helper).

**Decision.** Implements R-1, R-3, R-6 and prepares R-13 (the composition root is where the favorites store will be created in T3). Reset handling itself lands in T3 together with the store; T1 only parses the flag. The visible tab titles "Discover" / "Favorites" differ from the identifiers.

**Verification.**
- Red: UI tests failed on the starter with `nav.discovery missing` / `nav.favorites missing`; unit tests failed to build with `cannot find 'LaunchConfiguration' in scope`.
- Green: 10 tests passed (5 new unit, 3 new UI, 2 starter), no compiler warnings.
- Simulator: Discover is selected on launch; tapping Favorites selects it.
- The protected-files check caught a change to `Catinder.xcodeproj/project.pbxproj`. The agent did not edit it: the project was open in Xcode, which re-serialized it when the new files appeared (removed the empty `PBXBuildFile` section and trailing blank lines). The change was cosmetic. It was restored with `git restore`, and `build-for-testing` succeeded with the original file. Afterwards `git diff 4fb60e2` is empty for `Catinder/Fixtures.swift`, both starter tests and `Catinder.xcodeproj`.

**Artifacts.** The files listed above; PLAN.md run-table rows for T1.

**Agent mistakes / corrections.**
- Two assertions in the first red run had no messages, so their failures read only `XCTAssertTrue failed`. Messages were added before implementing.
- In chat the agent first reported the green run as "9 tests"; the correct count is 10.

**Accepted/rejected/revised decision.** I checked the agent's report for this step and everything went exactly as we planned. I tested it myself, and it all works. It’s really convenient that Claude Code now includes a fully functional iOS simulator; you can test and view the changes the agent makes without ever leaving the application.

---

## Entry 6 — T2: discovery view model and screen (2026-12-07)

**Task.** Implement discovery: loading / loaded / failed states, retry and next against the same service, one request in flight, per-state visibility (R-4), and `cat.favorite` visibility (R-20). Test-first.

**Output reviewed.**
- `Catinder/DiscoveryViewModel.swift`: `@MainActor` class with `State { loading, loaded(Cat), failed }`, `onStateChange`, and a stored `currentTask`. `requestNextCat()` checks and sets `currentTask` synchronously before any `await`. `start()` runs once per view model.
- `Catinder/DiscoveryViewController.swift`: renders the state. Unavailable controls are hidden **and** disabled; `cat.name` has value = cat ID and a capitalized visible name; `cat.image` shows the SF Symbol from `imageName`. The favorite button has no action yet (T4).
- `Catinder/AppComposition.swift`: creates the view model with the launch's service. `Catinder/AccessibilityID.swift`: discovery identifiers.
- Tests: `CatinderTests/ControlledCatService.swift` (fake whose requests stay pending until the test resolves them), `CatinderTests/DiscoveryViewModelTests.swift` (9 fake-based + 2 fixture integration tests), `CatinderUITests/DiscoveryUITests.swift` (loading, success, next cycle, fail-first + retry, no request on tab return). `CatinderUITestLauncher.waitForValue` was added.

**Decision.** Implements R-2, R-4 (option a), R-5, R-10 and R-20 (new: add `cat.favorite` in T2, wire saving in T4). The element types follow UIKit defaults; the grader querying another type is listed as a risk in PLAN.md.

**Verification.**
- Red: UI 5/5 failed on missing elements; unit tests failed to build (`cannot find type 'DiscoveryViewModel'`).
- Green: 26 tests passed (17 unit, 9 UI).
- Simulator: success (Milo, Tabby, Favorite, Next), loading (spinner only), fail-first (error, Retry, Next) and Retry leading to Milo.
- Protected files unchanged vs `4fb60e2`.

**Artifacts.** The files above; PLAN.md: R-20, a risk row and run rows.

**Agent mistakes / corrections.**
- The agent repeated a T1 mistake: two `waitForValue` assertions in the new UI tests had no messages. They were added after the red run.
- The first green build had 3 warnings in the test helper: static `Cat.milo` etc. read the `@MainActor` fixture array from a nonisolated context, which is an error in Swift 6. Fixed with `@MainActor` computed properties; unit tests rerun 17/17 without warnings.
- The open Xcode re-serialized `project.pbxproj` twice during T2; both times it was restored with `git restore` before the next run.

**Accepted/rejected/revised decision.** The main working screen has been completed; it functions as expected and in accordance with the requirements. As with the previous step, I have reviewed the code and performed all feasible self-testing.

---

## Entry 7 — T3: favorites store on disk and reset (2026-12-07)

**Task.** Persist favorites as a JSON file with immediate writes, and clear them for `CATINDER_RESET=1` before the first screen. Test-first.

**Output reviewed.**
- `Catinder/FavoritesStore.swift`: `@MainActor` class with `cats` (insertion order), `contains(id:)`, `add(_:)` (idempotent, returns `false` for duplicates), `remove(id:)`, `removeAll()`. Every change writes `{"version":1,"cats":[...]}` with `.atomic`. A missing file, unreadable JSON or an unknown version reads as empty. A failed write keeps the in-memory change and logs it (R-21). `defaultFileURL()` is `Application Support/Favorites.json`.
- `Catinder/AppComposition.swift`: `makeFavoritesStore(configuration:fileURL:)` opens the store and calls `removeAll()` only when `shouldReset`. The root builds the store before any screen and injects it into `FavoritesViewController` (used in T4).
- Tests: `CatinderTests/FavoritesStoreTests.swift` (11 tests: order, idempotency, remove/re-add, relaunch via a second instance on the same file, full cat data, file format, corrupt and unknown-version files, `removeAll`, reset / no reset in the composition root). Each test uses its own temporary directory.

**Decision.** Implements R-7, R-8, R-13 (store side), R-15, and R-21 (new). New decision R-22: unit tests that release app classes are written `async`.

**Verification.**
- Red: build failed with `cannot find type 'FavoritesStore' in scope`.
- First full run: build error, because a `@MainActor` static method was used as a default argument. Fixed with `nonisolated`.
- Second full run: every `FavoritesStoreTests` test crashed the test host. Scratch experiments (not in the repo) showed: (1) any default-`MainActor` class (even an empty one) released inside a synchronous XCTest method crashes in `swift_task_deinitOnExecutor`; (2) the same in an `async` test works; (3) a `nonisolated` class or `nonisolated deinit {}` works; (4) a deployment target of 26 via a command-line override still crashes; (5) the running app releasing such an object synchronously at launch does not crash. The student chose option A (async tests).
- Green: README command, 37 tests passed (28 unit, 9 UI), no warnings. Protected files unchanged vs `4fb60e2`.

**Artifacts.** `Catinder/FavoritesStore.swift`, `Catinder/AppComposition.swift`, `Catinder/FavoritesViewController.swift`, `CatinderTests/FavoritesStoreTests.swift`; PLAN.md: R-21, R-22, a risk row and run rows.

**Agent mistakes / corrections.**
- The agent missed that a default argument is evaluated outside the main actor and used a `@MainActor` method there (build error).
- The agent's first explanation of the crash (the iOS 18 back-deploy shim) was wrong; the deployment-target-26 experiment disproved it before any fix was chosen.

**Accepted/rejected/revised decision.** At this stage, the agent encountered some initial issues; however, these stemmed from discrepancies already present in the assignment template itself, so the matter was resolved quite easily.

---

## Entry 8 — T4: saving from discovery and the favorites screen (2026-12-07)

**Task.** Wire `cat.favorite` to the shared store with "Saved" feedback (R-23), and build the favorites list with `favorites.empty`, `favorite.<id>` and `favorite.remove.<id>`. Test-first.

**Output reviewed.**
- `Catinder/DiscoveryViewModel.swift`: receives the `FavoritesStore`. `favorite()` saves only in the `loaded` state and does not emit a state change; `isCurrentCatSaved` is read from the store.
- `Catinder/DiscoveryViewController.swift`: the favorite button calls `favorite()` and shows "Saved" + `heart.fill` while staying enabled. `viewWillAppear` re-renders (no request) so a removal on the other tab resets the feedback.
- `Catinder/FavoritesViewController.swift`: `UITableView` (classic data source, `reloadData()`), reloads from the store in `viewWillAppear` and after a remove; shows `favorites.empty` when the list is empty. `Catinder/FavoriteCell.swift`: name label `favorite.<id>` (value = id), breed, image, Remove button `favorite.remove.<id>`; identifiers are set on every configure because cells are reused.
- `Catinder/AccessibilityID.swift`: `favoritesEmpty`, `favorite(_:)`, `favoriteRemove(_:)`. `Catinder/AppComposition.swift`: the store is injected into the discovery view model.
- Tests: `CatinderUITests/FavoritesUITests.swift` (6: empty state, value + remove button, idempotent double save with "Saved", insertion order + remove + re-add appends, removing the last cat, switching screens keeps both). `CatinderTests/DiscoveryViewModelTests.swift` (+5 favorite tests; a temporary store per test; all tests async and objects released in an async `tearDown`, per R-22).

**Decision.** Implements R-9, R-13, R-14 and R-20 (action), plus the new R-23 ("Saved", stays enabled) and R-24 (no favorites view model).

**Verification.**
- Red: UI 6/6 failed on missing elements and the "Saved" label; unit tests failed to build on the new API.
- Green: README command, 48 tests passed (33 unit, 15 UI), no warnings.
- Simulator: "Saved" after tapping Favorite; Milo and Luna listed in insertion order with Remove buttons; both still listed after terminate + relaunch without reset.
- Protected files unchanged vs `4fb60e2`.

**Artifacts.** The files above; PLAN.md: R-23, R-24 and run rows.

**Agent mistakes / corrections.**
- When adding R-23 and R-24 to PLAN.md the agent first inserted them above R-22; the row order was fixed before continuing.

**Accepted/rejected/revised decision.** As in the previous steps, everything is as expected.

---

## Entry 9 — T5: persistence across real relaunches (2026-12-07)

**Task.** Prove with UI tests that favorites survive `terminate` + `launch` without `CATINDER_RESET`, that removed cats stay removed, and that reset works for later launches too. Persistence already existed (T3/T4), so the red run used mutation checks (R-25).

**Output reviewed.**
- `CatinderUITests/PersistenceUITests.swift` (5 tests): saved cats survive a relaunch in order; a removed cat stays removed across two relaunches; reset on a later launch clears favorites, and a relaunch without reset after it is still empty; "Saved" feedback follows the disk in both directions; a relaunch in another scenario (`fail-first`) keeps favorites. Every relaunch is a new `XCUIApplication`.
- `CatinderUITests/CatinderUITestLauncher.swift`: `favoriteIDsTopToBottom(in:)` moved here from `FavoritesUITests`, which now uses it.

**Decision.** New R-25: red runs for already-working behaviour come from mutants in a scratch copy, never from breaking the repository code.

**Verification.**
- Mutant A (`save()` never writes) and mutant B (removal not written) were built from the working tree in scratch copies, with `project.pbxproj` taken from git.
- First version on mutant A: three tests failed, but two were too weak. The feedback test passed because a stale file from earlier runs happened to contain `milo`. The reset test passed because reset clears memory, so the same launch looks empty even when nothing is written. Fixes: the feedback test now checks both directions (save → relaunch → "Saved"; remove → relaunch → "Favorite"); the reset test adds a relaunch without reset that must still be empty, as in the grader's flow.
- Strengthened tests: mutant A 5/5 failed; mutant B 2/5 failed (exactly the tests that remove a cat).
- Green: README command, 53 tests passed (33 unit, 20 UI), no warnings. Protected files unchanged vs `4fb60e2`.

**Artifacts.** `CatinderUITests/PersistenceUITests.swift`, `CatinderUITests/CatinderUITestLauncher.swift`, `CatinderUITests/FavoritesUITests.swift`; PLAN.md: R-25 and run rows. The mutant copies were scratch-only and are not committed.

**Agent mistakes / corrections.**
- Two of the agent's first persistence tests could pass with broken persistence (stale disk state; reset checked only within one launch). The mutation check exposed both, and both were strengthened before the green run.

**Accepted/rejected/revised decision.** As in previous assignments, I used what I call a "mutant" method to verify the tests—specifically, to check that they remained green when changes were introduced to the main codebase. This proved effective once again, allowing us to identify areas where the tests needed to be strengthened.

---

## Entry 10 — T6 (bonus): breed filter (2026-12-07)

**Task.** Add `breed.all` / `breed.tabby` / `breed.siamese` and `breed.selection`; next and retry use the active filter; the filter persists and reset restores `all`; filter taps during a request cancel it and request the new filter with at most one request in flight. Test-first.

**Output reviewed.**
- `Catinder/BreedFilter.swift`: `BreedFilter` (`all`, `tabby`, `siamese`; `breedID` is `nil` for all) and `BreedFilterStore` (JSON `{"version":1,"selection":...}`, immediate atomic writes, unreadable file → `all`).
- `Catinder/DiscoveryViewModel.swift`: receives the filter store; `selectedBreed`; `selectBreed(_:)` saves the selection immediately, cancels the current task and starts a request that first awaits the cancelled one. A generation counter lets only the latest request change `state` or clear `currentTask`. A `CancellationError` never produces `.failed`. `next()` / `retry()` keep the single-request guard and use the active filter.
- `Catinder/DiscoveryViewController.swift`: filter row (three always-enabled buttons; the selected one has `isSelected` and a filled style) and the `breed.selection` label (value = key). The content's vertical centering has a lower priority so it never overlaps the filter row.
- `Catinder/AppComposition.swift`: `makeBreedFilterStore(configuration:fileURL:)` resets to `all` for `CATINDER_RESET=1`, before any screen. `Catinder/AccessibilityID.swift`: `breedSelection`, `breed(_:)`.
- Tests: `CatinderTests/BreedFilterStoreTests.swift` (6); `CatinderTests/DiscoveryViewModelTests.swift` (+7: breed in requests, next/retry use the filter, cancel-then-request without an error and with `maxInFlight == 1`, rapid taps, re-tap requests again, start uses the persisted filter, fixture sequences shared across filters); `CatinderTests/ControlledCatService.swift` (cancellation via `withTaskCancellationHandler`, `maxInFlight`); `CatinderUITests/BreedFilterUITests.swift` (6: selection values, tabby and siamese cycles, persistence + reset, favorites unchanged + filtered save/remove, filter tap while loading).

**Decision.** Implements R-11, R-12, R-16, R-18 and R-19. Superseded requests that are still waiting never reach the service.

**Verification.**
- Red: UI 6/6 failed (no `breed.*` elements); unit tests failed to build (`cannot find type 'BreedFilterStore'`).
- Green: README command, 72 tests passed (46 unit, 26 UI), no warnings.
- Simulator: filter row with "Filter: All"; tapping Siamese shows Luna and "Filter: Siamese"; the app log has no Auto Layout conflicts.
- Protected files unchanged vs `4fb60e2`.

**Artifacts.** The files above; PLAN.md: a risk row (a late result dropped in a narrow window) and run rows.

**Agent mistakes / corrections.**
- While editing `DiscoveryViewModelTests.swift` with a script, the agent expected 3 matches where there were 2 (it had already replaced one earlier in the same script). The assertion stopped the script before writing. The agent's second attempt also wrote nothing (it had dropped the write and the test block). The third attempt applied all edits. The file was confirmed unchanged between attempts.

**Accepted/rejected/revised decision.** The bonus task was also completed without any issues, thanks to the well-chosen work format and appropriate solutions selected earlier.

---

## Entry 11 — Polish: per-cat colors and long-press removal (2026-12-07)

**Task.** Student request: give the three cats different colors, and let a second press on the filled favorite button remove the cat and reset the button.

**Output reviewed.**
- The agent pointed out that a tap-toggle on `cat.favorite` contradicts the spec ("saving an already saved cat is idempotent") and the graded "idempotent re-add" (Favorites, 3 points). It proposed a tap-toggle (risky), a long-press menu, or a separate Remove button. The long-press approach was first verified in a scratch app: taps trigger only the primary action, and the menu appears only on a long press.
- `Catinder/CatAppearance.swift`: tint by cat ID (Milo `systemOrange`, Luna `systemGray`, Leo `systemBrown`, others `secondaryLabel`), used by `DiscoveryViewController` and `FavoriteCell`.
- `Catinder/DiscoveryViewModel.swift`: `unfavorite()` removes the displayed cat (only when loaded; never requests).
- `Catinder/DiscoveryViewController.swift`: while saved, `cat.favorite` has a `UIMenu` with a destructive "Remove from Favorites" item (`showsMenuAsPrimaryAction = false`), a VoiceOver custom action with the same name, and a hint. While not saved, there is no menu.
- Tests: `CatinderTests/CatAppearanceTests.swift` (2), `CatinderTests/DiscoveryViewModelTests.swift` (+3 `unfavorite` tests), `CatinderUITests/FavoriteMenuUITests.swift` (3: long press removes and resets the button; taps never open the menu or remove; long press on an unsaved cat offers no removal).

**Decision.** The student chose R-27 = long press (the agent's recommendation) and R-28 = the proposed palette. R-26 = clean-clone result in chat only.

**Verification.**
- UI red (with the unit edits temporarily set aside): the main test failed on the missing menu. The unsaved long-press test failed on a wrong expectation of the agent's (see below). The idempotency guard passed, since that behaviour already existed.
- Unit red: build failed with `cannot find 'CatAppearance' in scope`.
- Green: README command, 80 tests passed (51 unit, 29 UI), no warnings.
- Simulator: three distinct colors on discovery and in favorites; long press on "Saved" shows "Remove from Favorites"; dismissing the menu keeps the cat saved.
- Protected files unchanged vs `4fb60e2`.

**Artifacts.** The files above; PLAN.md: R-26, R-27, R-28 and run rows.

**Agent mistakes / corrections.**
- The agent added the unit tests before running the UI tests red. The non-compiling unit tests then blocked the whole scheme, so the UI red run did not execute. Fix: both unit-test files were copied to the scratchpad, set aside (one removed, one restored from `HEAD`), the UI red run was done, and the files were copied back (compared byte-for-byte).
- The agent's first unsaved long-press test also asserted the label stays "Favorite". UIKit treats a long press on a button without a menu as a tap, which saves. The test was over-specified and now only asserts that no removal menu appears.

**Accepted/rejected/revised decision.** Everything is done. I also made the cats different colors and added the ability to remove cats from your favorites list directly from the Discovery screen—it’s just more intuitive and convenient that way.

---

## Entry 12 — T7: final verification and submission prep (2026-12-08)

**Task.** Run the exact README command on a clean tree, audit the repository before submission, then (after the student's push) check CI and verify a clean clone of the submitted SHA.

**Output reviewed.**
- README command at `43940b2` on a clean working tree: `TEST SUCCEEDED`, 80 tests (51 unit: BreedFilterStore 6, CatAppearance 2, DiscoveryViewModel 26, FavoritesStore 11, LaunchConfiguration 5, starter 1; 29 UI: BreedFilter 6, Discovery 5, FavoriteMenu 3, Favorites 6, Navigation 3, Persistence 5, starter 1), no warnings.
- Audit: `Catinder/Fixtures.swift`, both starter tests, `Catinder.xcodeproj` and `.github` are unchanged vs `4fb60e2`. No `HW4GradingTests` file or class; `CatinderUITests` is only the starter's class. No `.DS_Store`, `xcuserdata`, DerivedData, `.xcresult` or logs are tracked. Both docs are UTF-8 and far above 100 non-whitespace characters. No network APIs in app code. No absolute paths or personal data in tracked files.

**Decision.** R-26: the clean-clone result of the submitted SHA is reported in chat, not committed, so the verified SHA is the submitted SHA.

**Verification.** As above. CI status and the clean-clone run follow after the push.

**Artifacts.** PLAN.md run row; this entry.

**Agent mistakes / corrections.**
- The first class-name audit used `\b` in `git grep -E`, which did not match and returned nothing, not even the starter's `CatinderUITests`. The agent noticed the impossible empty result and reran the check with an explicit pattern.

**Accepted/rejected/revised decision.** I completed this assignment and it was very interesting to see how many of the things we covered actually work in practice, even in such a small-scale example.
