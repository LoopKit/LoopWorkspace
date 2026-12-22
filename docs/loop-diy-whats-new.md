# Loop DIY — What's New

*User-facing guide to the changes on the `dev` line, from the Tidepool → DIY
syncs (2026-03-10, 2026-05-11, 2026-10-12 and 2026-12-14) plus everything DIY has added since.*

Last updated: 2026-12-21.

This document explains **what changed for you as a user**.

---

## The short version

DIY Loop absorbed roughly two years of Tidepool's work on Loop, then kept going with
DIY-only features on top. The headline user-visible changes:

- **Presets are completely redesigned** — typed presets (Pre-Meal / Activity / Custom),
  evidence-based activity presets you can hide, day-of-week scheduling, safety guardrails,
  and a short required training before you can create custom presets.
- **A new Glucose Alerts system** — your own high/low/urgent-low/predicted-low
  thresholds with purpose-made alarm sounds, shown and edited in **your** glucose unit
  (mg/dL *or* mmol/L), alarms that play through silent mode, and true critical alerts on
  iOS 26 without a special entitlement.
- **A Statistics page** — a standard Ambulatory Glucose Profile (AGP) report with
  time-in-range, GMI, and glucose variability over 7–90 days, plus daily insulin totals.
- **Current Setup** — see how your results have changed since your last settings change
  or experiment, and optionally share them with the Loop developers.
- **More devices** — Omnipod, Medtrum, Tandem Mobi, Dana, Eversense, FreeStyle Libre 3
  and Libre 2 Gen 2 are all supported alongside the existing pumps and CGMs, and a Dexcom
  G7 can be paired directly, without the Dexcom app, and read by the Apple Watch.
- **A smarter forecast and a cleaner algorithm** under the hood, plus opt-in
  **Algorithm Experiments**.
- **A redesigned main screen** with display options, plus Apple Watch, HUD, history, and
  support improvements.

---

## Presets — a full redesign

This is the biggest change you'll notice day-to-day.

### Preset types

Presets are now one of three kinds, each with its own abilities:

| | Pre-Meal | Activity | Custom |
|---|---|---|---|
| Adjust correction range | ✅ | ✅ | ✅ |
| Adjust insulin needs | — | ✅ | ✅ |
| Set a duration | ends when carbs entered | ✅ | ✅ |
| Run indefinitely | — | — | ✅ |
| Rename / delete | — | — | ✅ |
| Schedule by day & time | — | ✅ | ✅ |

### Activity presets with evidence-based defaults

Four ready-made activity presets ship for everyone (customizable, not deletable):

| Activity | Target range | Insulin needs |
|---|---|---|
| Jogging | 150–170 mg/dL | 21% of normal |
| Biking | 150–170 mg/dL | 23% of normal |
| Walking | 150–170 mg/dL | 23% of normal |
| Strength Training | 150–170 mg/dL | 37% of normal |

"Insulin needs" is a single control that scales basal, carb ratio, and ISF together —
so *"give me 21% of normal insulin"* is one number instead of three. If you change a
preset from its defaults, it's marked as **modified**.

**Don't want them?** Turn off **Show Activity Presets** in the Options section of the
Presets screen. They disappear from the phone and watch preset lists, their scheduled
reminders stop, and the exercise chapter of the training becomes optional. History and a
preset that's already running keep their names.

### New safety behavior

- **High insulin-needs mitigation** — if you push a preset's insulin needs above ~165%,
  the correction target is automatically floored at **110 mg/dL**. This prevents the
  dangerous combination of a lot of insulin *and* a very low target. The app shows you
  when this is in effect.
- **Guardrails while editing** — settings outside the recommended range are flagged in
  yellow, and outside the safe range in red, before you can save.
- **Indefinite-preset reminder** — a custom preset with no end time reminds you every
  24 hours that it's still running, so you don't leave one on by accident.

### Scheduling

Presets can be scheduled to start at a specific time, optionally repeating on any
combination of days of the week. When a scheduled start time arrives, a time-sensitive
alert asks whether to start it ("Yes, Start Now" / "Don't Start").

### Required training

Before creating your first custom preset, you complete a short in-app training covering
how presets work, illness, daily activities, and exercise. You can review it any time
from the Presets screen.

### The Presets screen

A dedicated full-screen view with an active-preset card (showing expected end time),
a sortable list of all presets, and a **Performance History** view of past activations.
Performance History and the Insulin Delivery Log show each past preset with the name and
icon it had when it ran, so renaming or deleting a preset no longer changes its history.
While entering carbs, a banner now shows any active preset.

---

## Glucose Alerts (DIY, new since the sync)

A new glucose-alert system, styled after standalone-receiver alerts:

- **Your own thresholds** for **Urgent Low**, **Low**, **High**, and **Predicted Low**.
- **Displayed and edited in your glucose unit** — mg/dL or mmol/L, matching every other
  screen. The picker steps by 1 mg/dL or 0.1 mmol/L as appropriate, and opens as an
  inline wheel, like Glucose Safety Limit.
- **A "Delay 1st Alert"** option for highs, so you aren't nagged the moment you cross the
  line.
- **Only the most severe low-side alert fires** — you won't get a Low and an Urgent Low
  buzzing at the same time, and a predicted-low alert is suppressed if you're already
  at or below your Low threshold.
- **A test alert on every alarm**, so you can hear exactly what it will sound like.

### Alarm sounds

Each glucose alarm has its own purpose-made sounds, contributed by @dnzxy from Trio, where
they replaced a much-complained-about tone set:

- **Acoustic** and **Electronic** sets, each at **Mild**, **Medium** or **Harsh**. Every
  level is its own recording, not the same file made louder, and each alarm's set is
  written for that alarm, so you can tell Urgent Low from High by ear.
- **Voice** alerts in a male or female voice.
- **New default: Acoustic Medium** for all four alarms. If you never picked a sound,
  you'll hear the new one after updating; if you did pick one, you keep it. All the
  previous tones (and a few new ones) are under **Other Sounds** in the picker.

### Alarms through silent mode

Low, High and Predicted Low each have a **Play Through Silent Mode** switch next to their
sound. With it on, Loop plays the sound itself, so the ring/silent switch doesn't mute it.
It's on by default for Low and Predicted Low and off for High. Urgent Low already broke
through silent mode and is unchanged. All alarms are also normalized to an even loudness.

The Low alert also has a **Sound Until Acknowledged** option, off by default. With it on
(and alarms allowed), the Low alert rings like Urgent Low: it keeps sounding through
silent mode and Focus until you stop it, and a paired Apple Watch repeats haptics until
then.

### Bluetooth Off alert

Turning Bluetooth off no longer sets off a critical alarm straight away. The alert now
waits 10 minutes (turning Bluetooth back on cancels it) and is time sensitive rather than
critical. Longer outages are still covered by the Loop-not-running and CGM signal-loss
alerts.

### Critical alerts on iOS 26 without an entitlement

DIY builds don't have Apple's official critical-alert entitlement. On **iOS 26 and
later**, Loop now uses Apple's **AlarmKit** to deliver true critical alerts that break
through silent mode and Focus — no entitlement required. When it can't, it falls back to
boosting system volume and playing the whole alarm sound. Tapping **Stop** on the alarm
acknowledges the underlying Loop alert, and alarms are stopped correctly after Loop
relaunches. Builds without the entitlement include an in-app FAQ explaining how alerts
behave.

### Alert History

**Settings → Alert Management → History** lists every alert Loop has recorded over the
last ~90 days, grouped by day, with when it was issued, acknowledged or retracted.

---

## Statistics (DIY, new since the sync)

### Ambulatory Glucose Profile

**Settings → Statistics** opens a standard **AGP report**:

- Time-in-range across the consensus bands (very low / low / in-range / high / very high).
- **GMI** (Glucose Management Indicator), **average glucose**, and **glucose variability**
  (coefficient of variation).
- The AGP percentile curves (median with 25–75% and 5–95% bands) by time of day, colored
  to match the clinical captūrAGP / IDC report style.
- Selectable window of **7, 14, 30, or 90 days**, with a notice when a window doesn't have
  complete data.

This is powered by a longer on-device glucose history (now kept for **90 days**), so the
report has enough data to be meaningful without waiting on slow HealthKit queries.

### Daily insulin

A **Daily Insulin** section shows your average total per day, today so far, and the split
between basal and bolus (and how much of the bolus was automatic), with a chart of each
day. **"Usually X U by <time>"** compares today against the median of your last 14 days
up to the same clock time, so you can see in the morning whether the day is running ahead
of normal. The same line appears in the Insulin Delivery Log.

Today's total also no longer counts a bolus logged late the previous evening, which could
make Loop's total read higher than Apple Health's.

### Current Setup

A **Current Setup** row under Statistics shows how long your setup has been unchanged and
what the last change was (therapy settings, insulin type, dosing strategy, or turning an
Algorithm Experiment on or off). Its screen compares time in range, lows and insulin per
day since that change with the 3 weeks before it; pick an earlier change in **Setup
History** to compare from there until now. **Mark a Change** records something of your own,
such as a new routine, with an optional note, so you can see results since then too.

**Share Outcomes** sends the last 6 weeks of settings, glucose, carbs, doses and dosing
decisions to the Loop developers, only when you tap Send. It lists what's sent and what
isn't (device names, serial numbers and food descriptions are removed), takes an optional
note, and lets you delete a share from the server later.

---

## More devices

Device support expanded well beyond the original sync set. Adding a device now opens a
full-screen chooser that groups devices by manufacturer and services by category, with an
icon and a list of supported models for each.

### Pumps
- **Omnipod** (Eros, DASH, and **Omnipod 5**) — now via the consolidated **OmnipodKit**
  driver, which adds Omnipod 5 support, plus many connection-reliability fixes. Pairing
  an Omnipod 5 now asks before going ahead with a pod whose certificate isn't Insulet's,
  and finds unpaired pods that advertise a different status (seen on pods from a
  G6-labeled box). Pod expiry shows hours and minutes through the final day, and the
  manual temp basal uses the standard rate and duration wheels.
- **Medtrum** (Nano / TouchCare) — **new**, now including the Medtrum fixes from the
  released build, and an early patch change no longer leaves the old patch's expiry
  reminder behind.
- **Tandem Mobi** — **new**, via **TandemKit**.
- **Dana-i, Dana-i2 and Dana RS** — **new**, via **DanaKit**.
- **Medtronic (Minimed)** — retained, including DIY's cannula-age / insulin-age tracking.
- **Current reservoir level** — the pump settings and the Apple Watch show the pump's
  current reading, so the watch no longer shows the previous pod's last amount after a
  change. A pod above what it can measure shows **50+ U** on both.

Omnipod insulin accounting now errs toward more insulin when it can't be sure: a bolus cut
short by a pod fault records only what was delivered even when the fault is read late,
a fault never ends delivery before the pod's last answer, and doses confused by a clock
set back are counted in full instead of stopping looping. Pod setup also recovers more
reliably after a communication loss during pairing and priming.

**Switching pumps no longer leaves a stale suspend.** Before, if a pump was suspended
when you removed it, Loop kept counting the suspend after the switch: the suspend bar
stayed up and active insulin kept falling, so Loop dosed more than it should. Now a
suspend ends as soon as the new pump reports that it is delivering insulin. When you
delete a pump in Loop, the first hour without a pump counts as no insulin delivered and
any time after that as your scheduled basal. A Medtronic pump that is actually suspended
when you set it up is now shown as suspended.

### CGMs
- **Dexcom G7, ONE+ and Stelo, paired directly** — **new**. Pair the sensor with its
  4-digit code; the Dexcom app isn't needed. Loop handles warm-up, backfill, calibration
  and sensor-lifecycle alerts, and can upload readings to **Dexcom Share** for your
  followers (manage followers in the Dexcom Follow app). Using the Dexcom app alongside
  Loop is still supported.
  G7 settings are split into **Sensor** and **Session** sections, a failed sensor stays
  shown as **Sensor Failed** until it's replaced, and calibration advice is shown once,
  split into before, how, and after. Reading alongside the Dexcom app misses fewer
  readings, and a new sensor starting in the Dexcom app no longer gets failed pairing
  attempts from Loop. Switching a sensor from reading alongside the Dexcom app to pairing
  it directly now finds the sensor, and direct pairing sends the sensor its certificates
  without pauses, so it finishes sooner.
- **G7 on the Apple Watch** — with **Read on Apple Watch** on in the G7 settings, the
  watch reads the sensor itself, so readings carry on when your phone is out of range.
- **FreeStyle Libre 2 Gen 2** — **new**, via LibreTransmitter (pair over NFC, stream
  over BLE). The first Gen 2 pairing needs an internet connection. Newer EU Libre 2
  sensors (serials starting 303) pair again. Libre 1 / 2 readings now wait out the first
  hour after a sensor start, report out-of-range values as **LO** (40) and **HI** (500),
  and have a setting for how much smoothing is applied.
- **FreeStyle Libre 3 / 3 Plus** — **new**, via the native **LibreLoop** integration
  (direct BLE pairing, backfill of missed readings, and sensor-failure guidance UI).
  Readings and settings respect your mg/dL vs mmol/L preference.
- **Eversense** (Senseonics E3 / 365) — **new**, via **EversenseKit**.
- **Dexcom G6**, **older Libre (via LibreTransmitter)**, and **Nightscout-as-CGM** —
  all retained. A Dexcom G6 in the "???" state now reads "Temporary sensor issue" instead
  of "Sensor is warming up".

Readings a CGM recovers after a gap are now marked as **backfill**, and sensor starts and
states without reliable glucose (such as a failed or temporarily unreliable sensor) are
recorded as CGM events and uploaded to Nightscout as notes.

Every pump command is now tagged with the algorithm **decision** that produced it, which
improves troubleshooting and the accuracy of what's uploaded to Nightscout/Tidepool.

---

## Under the hood: a cleaner, smarter algorithm

The dosing math moved into a dedicated **LoopAlgorithm** package. For you, that mostly
means faster, more predictable behavior and some concrete improvements Tidepool made:

- **Smoother forecasts** — insulin and carb effects now ramp up gradually at the start of
  absorption instead of jumping to full effect.
- **Selectable carb-absorption model** (parabolic / linear / piecewise-linear).
- **A max-active-insulin cap** expressed as a multiple of your max bolus (default 2×).
- **Insulin dose effects now follow your ISF schedule as the dose absorbs** — a bolus or
  basal keeps acting for hours. Previously Loop valued that whole absorption with a single
  ISF: the one in effect at the moment the dose was delivered. Now it uses your insulin
  sensitivity *timeline*, so if your ISF changes while an earlier dose is still absorbing,
  the remaining effect of that dose is recalculated at the new sensitivity — more accurate
  insulin-effect and IOB accounting across ISF changes.
- **Your correction range is checked at each point of the forecast** — if your range
  changes partway through the forecast (a schedule boundary), each point is compared with
  the range in effect at that time, which can change dosing near the boundary.
- **A "gradual transitions" guard against noisy CGM data** — if your glucose readings jump
  sharply from one reading to the next (more than ~40 mg/dL between consecutive readings),
  the algorithm skips **glucose momentum and retrospective correction** for that cycle.
  Those two effects extrapolate your recent short-term trend, so on a big jump — a sensor
  glitch, a compression low, or a one-off spike — they'd amplify the noise instead of
  reflecting a real trend. Skipping them keeps dosing steadier through jumpy data.
- **Manual glucose entries and calibrations don't drive momentum** — they're kept out of
  momentum and insulin counteraction, and show as a slightly larger red dot on the phone
  and watch charts.
- **A fingerstick runs the loop** — when your CGM is down and you enter a fingerstick
  from the bolus screen, Loop runs right away instead of staying red until the CGM comes
  back, and automatic dosing can act on it. The loop goes red again about 15 minutes
  later if the CGM is still down.
- **The display forecast now projects ongoing suspends and manual temp basals**, so the
  prediction curve reflects what the pump is actually doing.

### Algorithm Experiments (opt-in)

**Settings → Algorithm Experiments** has optional changes to the algorithm, all **off by
default**, listed in order of how much they improved time in range in testing:

- **Guard + Runway v2** — **new**. Aimed at people who enter fewer meals. When your
  glucose has been volatile, it lowers the forecast Loop checks for lows over the next two
  hours, so Loop is more careful about lows (the displayed forecast and correction sizes
  are unchanged); adds a little more automatic insulin when you're high and calm, fading
  out as carbs on board reach 20 g; and, for 12 hours after a low, weakens the rebound's
  effect on retrospective correction. When it's on, the Predicted Glucose screen shows
  what it did and draws the forecast the low guard checks.
- **Slow Retrospective Correction** — **new**. Looks back up to 3 days for glucose
  changes your settings didn't explain and adjusts ISF for each run by up to ±30%. The
  Predicted Glucose screen shows the multiplier it applied.
- **Glucose Based Partial Application** and **Integral Retrospective Correction** — as
  before.

The experiments in effect are recorded with each dosing decision and uploaded to
Nightscout and Tidepool.

---

## Main screen, Watch, HUD, and everyday UI

### A redesigned main screen
- **A single insulin delivery chart** replaces the previous two-chart layout (a separate
  delivery chart and Active Insulin chart), for a cleaner status view.
- **Time since last loop** is shown, so you can tell at a glance how recently Loop ran.
- **An updated loop-status dialog** appears when you tap the loop-status icon, with clearer
  detail about the current loop state.
- **A redesigned Insulin Delivery Log** — tapping the Active Insulin chart opens a new log
  showing the day's total insulin delivery, with a filter to show *all* delivery or just
  your *user-initiated* doses (hiding automated temp basals). Tap any dose to see its
  details, including the dosing decision that produced it, and log a manual (non-pump) dose
  from the same screen. (When no pump is set up, the classic event-history screen is shown
  instead, since the new log relies on live pump state.)
- **Settings → Display** — an optional **Now Line** on each chart, a **Fixed** glucose
  scale (40–400 mg/dL / 2–22 mmol/L) instead of Auto, and a **Time Window** of 3, 6 or 12
  hours instead of the full forecast. The defaults match the previous behavior.
- **Automatic boluses show progress** on the status screen, so you can stop one there.
  Stopping one offers to explain why Loop bolused and to send an issue report.
- **Charts keep going without fresh glucose** — when there's no recent reading, Active
  Insulin and Active Carbohydrates still show their values and charts instead of going flat.
- **A bolus the pump refuses** is no longer recorded as delivered, and the last bolus shown
  on the main screen is the newest one that actually delivered insulin.
- **Setup and settings screens on iOS 26** use rounded (pill-shaped) buttons and a floating
  glass action area at the bottom, including pump and CGM setup.
- **Carbohydrates history** covers two days, with the day shown next to each entry's time.
- **Finished basal events** show the units delivered, with the rate on its own row.
- **Share Therapy Settings** — a Share button in Therapy Settings sends a plain-text
  summary of your settings through the iOS share sheet.
- **A brighter app icon**, with its own dark and tinted versions.
- **Wider screens** — layouts adapt to iPhone Duo's inner display and rotation.
- **VoiceOver labels** on many more controls in Loop and the device settings.

### Watch, HUD, and history
- **Watch** refreshes glucose the moment you raise your wrist / open the app, and backfills
  from the latest stored reading. Bolus recommendations after a carb entry from the watch
  no longer double, and a carbs-only entry no longer sends a 0 U bolus to the pump.
  Active Insulin is back as the first row below the watch chart, and watch carb entries
  are limited to one hour ahead, as on the phone. The complication's loop time no longer
  lags a cycle behind.
- **Manual temp basal** now pauses looping while it runs and is clearly surfaced in the
  status HUD, so it's obvious when the loop is intentionally paused. The loop icon shows
  the loop as open (not failing), and Loop Failure notifications don't fire for it.
- **Live Activity** survives iOS relaunching Loop in the background, and while the loop is
  open its icon is colored by the age of the latest glucose reading.
- **Longer history** — the app keeps 90 days of glucose locally (up from a shorter window),
  feeding the new Statistics page.
- **Glucose stays in Apple Health** — Loop no longer deletes its own readings from Health
  when no other app (such as the Dexcom app) has written a copy.
- **Clearer alert-permission warnings** — instead of one generic "notifications off"
  message, the app tells you specifically which permission (notifications, critical
  alerts, or time-sensitive) is disabled.
- **Required app-update flow** — the app can prompt you when a mandatory update is needed.
- **Minimum iOS 17.6** (watchOS 10.6).

### Support and reporting problems
- **Settings → Support** shows the app version, branch, revision, any build
  customizations, and when Loop was launched.
- **Report a Problem** offers four options: send a report straight to the Loop developers
  (anonymous by default, with optional screenshots and diagnostic report), share the
  diagnostic report yourself, open a GitHub issue, or export critical event logs. You can
  view the diagnostic report before sending it. The diagnostic report now includes your
  services' state and the history of Loop builds installed on the phone, and exported
  critical event logs include preset history. When the diagnostic report is too large and
  has to be trimmed, it keeps the newest log entries.
- **Analytics** is version-only by default; you can opt in to share more. Analytics never
  includes health data.

---

## Exercise data, Nightscout and Tidepool

- **Read Exercise Data** — a new switch in Health access settings, off by default. With
  it on, Loop reads workouts and related Health data (heart rate, steps, active energy and
  similar) and uploads them to services that accept them: Nightscout as Exercise
  treatments, Tidepool as physical activity. Loop doesn't use it for dosing yet.
- **Adding a service later** now uploads your earlier presets and CGM events too, not just
  glucose, carbs and doses.
- **Nightscout** — Site Change notes include why a pod was replaced (for example a fault),
  and a profile is uploaded only when it has actually changed, so Nightscout reports no
  longer see spurious schedule changes.
- **Tidepool** — pump component changes, such as a new pod, upload as reservoir-change
  and cannula-prime events, and if your Tidepool login expires the service is kept,
  showing **Login**, and the re-login alert clears once you log back in.

---

## If you're moving between the released build and this build

Upgrading to a `dev` build migrates your local data store forward automatically.
**Going back to a `main` or `dev-3.14` build in place also works** — it migrates the store
back down and keeps your glucose, carbs, insulin and dosing history. Only the details
added by the newer build are dropped, such as backfill flags and when each reading was
received.
