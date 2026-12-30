# Phone and watch in the Simulators: SimLink

Paired Simulators run WatchConnectivity, but not as devices do:

- a queued transfer (`transferUserInfo`, `transferCurrentComplicationUserInfo`, `transferFile`) is
  delivered only when the receiving app launches, never while it runs, so settings, bolus volumes
  and complication updates stop reaching a running watch app;
- there is no radio to turn off, so the phone never goes out of the watch's reach.

SimLink, by Jeremy Barnum (from [jeremybarnum/sportmode-sim](https://github.com/jeremybarnum/sportmode-sim)),
is a small library injected into both apps that fixes the first and adds the second:

- queued transfers go through a shared folder and reach the running app with the delegate call it
  would have had; `outstandingUserInfoTransfers` lists those not yet delivered, and they can be
  cancelled, as on a device. Application context, which the Simulators do deliver, stays with the system;
- `simlink.sh down` puts the phone out of reach: `isReachable` reads NO on both sides, the delegates
  hear `sessionReachabilityDidChange`, `sendMessage` fails at once, and queued transfers and
  application context are held, then handed over in order by `simlink.sh up`;
- `simlink.sh slow <s>` delays each live message by `<s>` seconds, still reachable (`slow <s> large`:
  only messages over 2 KB).

It needs no change to Loop: any Simulator build works.

## Use

```sh
cd Scripts/simulator
./simlink.sh create                    # a new paired phone and watch, booted (or: ./simlink.sh use <phone> <watch>)
./simlink.sh install <DerivedData>/Build/Products   # Loop.app and its watch app
./simlink.sh launch phone
./simlink.sh launch watch
./simlink.sh down; ./simlink.sh up     # the phone out of the watch's reach, and back
./simlink.sh status
```

Build with the `LoopWorkspace` scheme for a Simulator destination, so the plugins are in the app.
An app launched any other way (from Xcode, or tapped in the Simulator) runs without SimLink.

`launch` builds the library on first use (`./simlink.sh build` rebuilds it) into
`~/Library/Caches/LoopSimLink`, where the pair is also remembered. SimLink logs its state changes with
the prefix `SimLink:` (`xcrun simctl spawn <udid> log stream --predicate 'eventMessage BEGINSWITH "SimLink"'`).

To inject [ImpossiBLE](https://github.com/mickeyl/ImpossiBLE) too, for simulated pumps and CGMs, set
`IMPOSSIBLE_DYLIB` (phone) and `IMPOSSIBLE_DYLIB_WATCH` (watch) to its Simulator builds; other
`SIMCTL_CHILD_*` variables reach the apps as usual.

## The Digital Crown

`simlink.sh crown <points> [steps] [seconds]` turns the watch's crown from the Mac, with the event
Simulator.app sends when the pointer scrolls over the crown (`crown.m`, built on first use; it calls
SimulatorKit's private `IndigoHIDMessageForDigitalCrownEvent`). `<points>` is a scroll distance;
positive scrolls down and raises a crown-driven value. It needs no UI test runner.

watchOS accelerates fast turns, as on a device, so a distance gives no fixed change in value: slow
turns of 30-point events come to about 50 points per step of Loop's carb entry, a fast 400 points to
over 30. To set a value, `crown-to` turns and reads until a command prints it:

```sh
W=<watch udid>
./simlink.sh crown-to 42 "axe describe-ui --udid $W | grep -o '\"AXLabel\" : \"[0-9]*\"' | sed -n 2p | tr -dc 0-9"
```

([AXe](https://github.com/cameroncooke/AXe) reads the screen there; any command that prints the
current value will do.)

## Limits

- The control file (`/tmp/simlink`) and queue (`/tmp/simlink-queue`) are shared by every pair on the
  Mac; give each concurrent pair its own with `SIMLINK_FILE` and `SIMLINK_QUEUE`.
- Down cuts the phone–watch link only; each device keeps whatever else it reaches.
- Backgrounded apps are not suspended in the Simulators, so a suspended app's missed messages are
  not reproduced.
