# Tidepool → LoopKit Sync

Tidepool's repos at `github.com/tidepool-org/*` are forks of the LoopKit repos. Small syncs
bring their merged work into DIY's `dev` every few weeks. Each sync is a normal merge PR
per repo; the PR descriptions are the record of what came in and how conflicts were resolved.

## Rule of thumb: prefer Tidepool, protect DIY

- Take Tidepool's side for algorithm and logic changes, bug fixes, refactors, tests and
  cosmetic changes.
- Keep both when a Tidepool addition and a DIY feature can coexist. Keep Tidepool-only
  integrations; they don't hurt DIY and dropping them creates future conflicts.
- Never silently drop a DIY capability. If a Tidepool change would remove one, keep DIY's
  side and add it to the divergences table below.

## Repos

| Repo | DIY base | Tidepool branch |
|---|---|---|
| LoopAlgorithm | `main` | `main` |
| LoopKit | `dev` | `dev` |
| Loop | `dev` | `dev` |
| TidepoolService, NightscoutService, LoopOnboarding, LoopSupport, CGMBLEKit, dexcom-share-client-swift, RileyLinkKit, NightscoutRemoteCGM, AmplitudeService, LogglyService | `dev` | `dev` |
| G7SensorKit, MinimedKit, LibreTransmitter, MixpanelService | `dev` | `main` |

Not synced: Minizip, TrueTime.swift, OmnipodKit, LibreLoop, EversenseKit, MedtrumKit,
RoundWhiteDiscKit (no Tidepool fork). Tidepool's OmniBLE and OmniKit are retired in DIY
in favour of OmnipodKit; port any pod fixes there by hand.

Setup, once per clone: `git remote add tidepool https://github.com/tidepool-org/<repo>.git`
in each synced submodule.

## Checking for new work

```bash
git fetch -q origin dev
for r in <repos>; do
  pin=$(git ls-tree origin/dev $r | awk '{print $3}')
  (cd $r && git fetch -q tidepool && git rev-list --count $pin..tidepool/<branch> \
     && git merge-tree --write-tree --name-only $pin tidepool/<branch>)
done
```

Lines after the tree id from `merge-tree` are the conflicting files.

## Doing a sync

1. In each repo with new work: `git switch -c tidepool-sync/YYYY-MM-DD origin/dev`, then
   `git merge tidepool/<branch>`.
2. Resolve conflicts with the rule of thumb and the divergences table. For each conflict, read
   both sides' history since the merge base (`git log $(git merge-base HEAD tidepool/<branch>)..tidepool/<branch> -- <file>`)
   and the PRs behind it.
3. Build the `LoopWorkspace` scheme, run the LoopKit `Shared` and `LoopTests` suites, and
   check the changed screens in the simulator.
4. Open PRs into `dev` with merge commits only (no squash, no rebase). List what came in
   (as `tidepool-org/<repo>#N`) and each conflict resolution in the PR description.
   Don't cite Tidepool's ticket keys (`LOOP-…`, `KELP-…`) in PRs, comments or docs: their
   tracker is private, so cite the public `tidepool-org/<repo>#N` instead.
   Merge LoopKit before Loop.
5. Open the LoopWorkspace submodule bump last, pinned to the merged SHAs.

## project.pbxproj rules

- Keep `LOCALIZATION_PREFERS_STRING_CATALOGS = YES` and DIY's `.xcstrings`. Drop any `.strings`
  references from Tidepool; DIY deleted those files and Tidepool doesn't maintain translations.
- Don't add a per-repo `XCRemoteSwiftPackageReference "LoopAlgorithm"`; the workspace provides it.
- Keep new file references from both sides, then remove duplicate `children`/`files` entries.
- Keep both sides' bundle IDs; they belong to different targets.
- "Keep both" is wrong across a group boundary. Check that braces balance, and run
  `xcodebuild -project <Name>.xcodeproj -list` after resolving.

## Architecture: LoopAlgorithm

LoopKit must not import LoopAlgorithm (LoopKit/LoopKit#674). The algorithm takes plain
canonical numbers, LoopKit owns units, and Loop bridges between them. Tidepool's LoopKit
still imports it, so remove `import LoopAlgorithm` and any algorithm types when taking a
Tidepool change to LoopKit, and move the bridging into Loop.

## DIY divergences (defend these on every sync)

Places where DIY deliberately keeps its own behaviour. Auto-merge has silently reverted some
of these before, so check them even when a file merges cleanly.

| Divergence | Repo | Why |
|---|---|---|
| BasalRateScheduleEditor max-basal filtering | LoopKit | DIY doesn't take tidepool-org/LoopKit#734 (`maximumBasalRate: nil`), which allowed basal entries above the configured maximum. |
| `updateLastEventDates` | MinimedKit | Cannula and insulin age tracking. |
| `RemoteNotificationResponseManager` | NightscoutService | Feedback for remote bolus, carb and override commands. |
| Mock debug settings views | LoopKit (MockKitUI) | `MockCGMManagerSettingsView` / `MockPumpManagerSettingsView` gated by `allowDebugFeatures`. |
| Watch last loop time when the phone is unreachable | Loop | DIY doesn't take tidepool-org/Loop#930, which shows "- - -" whenever `WCSession` is unreachable. |
| Minimum iOS 17.6 | Loop | Tidepool is on 18.6 (tidepool-org/Loop#931). DIY sets 17.6 in `Loop.xcconfig`. |
| `.xcstrings` localization | all | See the pbxproj rules. |
| Mute All App Sounds callout | LoopKit | The critical-alerts warning shows only when critical alerts are on; otherwise "All app sounds will be muted". Tidepool always shows the critical one. |
| Favorite food saves without a food type | Loop | `saveFavoriteFoodButtonDisabled` has no food-type check (LoopKit/Loop#2136). |
| LoopKit CI config | LoopKit | Keep DIY's inline `working_directory` (LoopKit/LoopKit#607) and `package` job; take only Tidepool's Xcode version bumps. |
| Uncertain bolus delivery is not rethrown | Loop | `DeviceDataManager.enactBolus` rethrows pump failures (tidepool-org/Loop#951) but not `uncertainDelivery`: DIY treats an uncertain bolus as delivered, and a remote bolus reported as failed could be resent. |
| Widget pre-meal button | Loop | DIY doesn't take tidepool-org/Loop#956, which removes the widget's separate pre-meal button and adds Tidepool's presets color. |
| Siri and Shortcuts intents | Loop | Enabled in DIY. Tidepool's `SIRI_DISABLED` only skips the authorization prompt; if Tidepool starts stripping the intent extension, keep it in DIY. |
