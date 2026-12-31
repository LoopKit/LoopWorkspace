# Submodule upstreams

Some submodules come from repositories that LoopKit doesn't own. This file lists the official upstream for each submodule, and says which LoopKit forks exist only for integration.

## Policy

- **Changes go to the official upstream.** Submit every change as a PR to the repository listed under "Official upstream", even when LoopWorkspace currently pins a LoopKit fork.
- **A LoopKit fork is fine for integration.** If a change LoopWorkspace needs hasn't landed upstream yet, put it on the LoopKit fork and point the submodule there. Open the upstream PR at the same time.
- **Switch back when you can.** Once the upstream has everything LoopWorkspace needs, point `.gitmodules` (and `Scripts/define_common.sh`) back at the upstream.
- **Keep this file current.** Update it in the same PR that changes a submodule URL.

## LoopKit forks used for integration

LoopWorkspace pins a LoopKit fork of these, but the original author maintains the official upstream.

| Submodule | Official upstream | LoopKit fork (branch) | Why the fork is used | Upstream PRs |
|---|---|---|---|---|
| AccuChekKit | [bastiaanv/AccuChekKit](https://github.com/bastiaanv/AccuChekKit) (`loop-next-dev`) | [LoopKit/AccuChekKit](https://github.com/LoopKit/AccuChekKit) (`dev`) | Adapts to our `dev` LoopKit APIs. Starts from loopandlearn/AccuChekKit `trio-next-dev`, which has the async deletion and LoopKit imports, and adds the async delegate calls | bastiaanv/AccuChekKit#17 (open) |
| EversenseKit | [bastiaanv/EversenseKit](https://github.com/bastiaanv/EversenseKit) (`dev`) | [LoopKit/EversenseKit](https://github.com/LoopKit/EversenseKit) (`dev`) | Adapts to our `dev` LoopKit APIs. Upstream `dev` follows released Loop | Fixes go to bastiaanv first (e.g. bastiaanv/EversenseKit#71, bastiaanv/EversenseKit#72) |
| MedtrumKit | [jbr7rr/MedtrumKit](https://github.com/jbr7rr/MedtrumKit) (`dev`) | [LoopKit/MedtrumKit](https://github.com/LoopKit/MedtrumKit) (`dev`) | Adapts to our `dev` LoopKit APIs. Upstream `dev` follows released Loop | jbr7rr/MedtrumKit#221 (open) |
| TidepoolService | [tidepool-org/TidepoolService](https://github.com/tidepool-org/TidepoolService) (`dev`) | [LoopKit/TidepoolService](https://github.com/LoopKit/TidepoolService) | Carries DIY and `dev` changes. The pin is 103 commits ahead of tidepool-org `dev` | Tidepool's own changes come in through [LOOPKIT_SYNC_PROCESS.md](LOOPKIT_SYNC_PROCESS.md) |

## Third-party upstreams used directly

LoopWorkspace points straight at the official upstream. Send PRs there.

| Submodule | Official upstream (branch) |
|---|---|
| OmnipodKit | [loopandlearn/OmnipodKit](https://github.com/loopandlearn/OmnipodKit) (`next-dev`) |
| GlookoService | [Nutcasey/GlookoService](https://github.com/Nutcasey/GlookoService) (`main`) |
| RoundWhiteDiscKit | [airedev326/RoundWhiteDiscKit](https://github.com/airedev326/RoundWhiteDiscKit) |
| TandemKit | [jwoglom/TandemKit](https://github.com/jwoglom/TandemKit) (`loop-dev`) |
| DanaKit | [bastiaanv/DanaKit](https://github.com/bastiaanv/DanaKit) (`loop-dev`) |

TandemKit's `dev` still follows Loop's previous LoopKit APIs, which Trio also uses. Its `loop-dev` branch, in the same repository, adds the changes Loop `dev` needs. They go to TandemKit `dev` as PRs (jwoglom/TandemKit#681 is open; the LoopKit API port is to follow).

## LoopKit is the upstream

For these, LoopKit is the official upstream, so PRs go to the LoopKit repository.

- **LoopKit originals:** Loop, LoopKit, CGMBLEKit, G7SensorKit, MinimedKit, MixpanelService, LibreLoop, LoopAlgorithm.
- **Forked from an original that is inactive, archived or moved to LoopKit:**

  | Submodule | Original | Original's state |
  |---|---|---|
  | RileyLinkKit | ps2/rileylink_ios | Moved to LoopKit, last push 2023 |
  | dexcom-share-client-swift | mddub/dexcom-share-client-swift | Last push 2021 |
  | NightscoutRemoteCGM | ivalkou/NightscoutAPIClient | Last push 2022 |
  | LibreTransmitter | dabear/LibreTransmitter | Archived |
  | TrueTime.swift | instacart/TrueTime.swift | Last push 2023 |
  | Minizip | dexman/Minizip | Last push 2018 |
  | NightscoutService | tidepool-org/NightscoutService | LoopKit maintains it |
  | AmplitudeService | tidepool-org/AmplitudeService | LoopKit maintains it |
  | LogglyService | tidepool-org/LogglyService | LoopKit maintains it |

  GitHub shows NightscoutService, AmplitudeService and LogglyService as forks of tidepool-org repositories, which is backwards. LoopKit is where they're maintained, so PRs go there.

- **Shared with Tidepool:** LoopOnboarding and LoopSupport are also GitHub forks of tidepool-org repositories. Loop, LoopKit and several others have tidepool-org counterparts too. LoopKit is the upstream for DIY changes. Tidepool changes come in through the sync process in [LOOPKIT_SYNC_PROCESS.md](LOOPKIT_SYNC_PROCESS.md).

## Checking a repository

```bash
gh api repos/LoopKit/<Repo> --jq '.parent.full_name'   # what it was forked from, or null
git show origin/dev:.gitmodules                        # what LoopWorkspace pins
```

GitHub's fork relationship doesn't settle which repository is the upstream. Several repositories above are GitHub forks, but LoopKit is now their upstream. When the two disagree, this file decides.
