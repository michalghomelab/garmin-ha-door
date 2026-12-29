# garmin-ha-door: working notes

Running log of what we decided and found. Newest status at the top of each section.

## Status (2026-12-26)

- Design doc approved by the owner (2026-12-26): `docs/superpowers/specs/2026-12-26-garmin-ha-door-design.md`.
- Implementation plan: `docs/superpowers/plans/2026-12-26-garmin-ha-door.md` (owner chose inline execution).
  Tasks 1-8 done 2026-12-26: app builds (release prg + store .iq), 31 unit tests pass in the simulator, both
  network paths wired (phone `makeWebRequest`, Wi-Fi `startSync2` + `DoorSyncDelegate`). Next: owner's tests
  on the real door (task 9), private beta (task 10).
- Checked while planning: house-of-abbey reads the `/api/services` 200 body as a JSON Array (so the empty-list
  check works); settings support `type="password"`; `fillPolygon` max 64 points; `drawArc` with equal angles
  draws a full circle; FR955 launcher icon 40x40, CIQ 5.2.0; the SDK simulator is Linux x86_64 only, its
  libraries exist in Ubuntu 24.04, so plan task 1 runs it in an amd64 container under Rosetta (OrbStack).
- HA buttons recreated: `button.przedpokoj_dom_otworz`, `button.przedpokoj_dom_zamknij` (real buttons, not
  locks; owner: no dummy test button, test on the real door). Dev builds: token etc. from a gitignored local
  file filled by the owner; owner will rotate the token afterwards.

- Toolchain works: Docker image `garmin-ha-door-ciq` (JDK 21 + lindell/connect-iq-sdk-manager-cli 0.8.4),
  Connect IQ SDK 9.3.1, FR955 device files, developer key in `~/.config/garmin-ha-door/developer_key.der`
  (outside the repo, keep it: store uploads are rejected if the key changes).
- Spike result on the real FR955: **Wi-Fi path works** (`WiFi: HTTP 401 OK`, phone Bluetooth off), so the
  TLS risk below did not materialise with our Caddy (ECDSA cert). Phone/Bluetooth path did not connect at all
  in the same session (cause not known yet; HA Remote does work over the phone).

## Goal

A tiny Connect IQ watch app for the owner's Forerunner 955 that opens and locks the front door
(Danalock) through Home Assistant, including without the phone (watch Wi-Fi).

## UI (owner's spec)

- One screen split in half: open padlock on top, closed padlock at the bottom, icons only, no text.
- Tap "open": a bubble with a button pops up; the door opens only after tapping that button.
- Tap "lock": locks right away.
- Proposed (not yet confirmed): short vibration + check/cross with error code after the action;
  the confirm bubble closes by itself after a few seconds.

## Settings (owner's spec)

- HA URL, long-lived token, entity for "open", entity for "lock" (button entities, `button.press`).
- App settings in Garmin Connect only work for store apps -> ship as a private **beta** app in the
  Connect IQ store (visible only to the owner's account; settings editable in Garmin Connect).
  Sideloaded .prg has no phone settings.
- Token: dedicated non-admin HA user `Garmin955` (HA has no per-entity permissions; token can be revoked alone).

## Home Assistant side

- The two template buttons were removed earlier; recreate `Otwórz`/`Zamknij` buttons on the Danalock device
  before the real app is tested. Buttons call the raw lock `lock.danalock_ble_3976b77a46cc_lock` (no PIN).
- Possible extra: condition on `context.user_id` in the button's press action (verified: template button
  scripts get `context` of the presser in HA 2026.12.3).

## Wi-Fi without the phone

- Normal path: `Communications.makeWebRequest` goes over Bluetooth through Garmin Connect on the phone.
- Wi-Fi path (same approach as house-of-abbey/GarminHomeAssistant v3, MIT): after confirmation call
  `Communications.startSync2({:message => ...})` (fallback `startSync()`), the app's `getSyncDelegate()`
  returns a `SyncDelegate` whose `onStartSync()` makes one POST, then `notifySyncProgress(100)` +
  `notifySyncComplete(errorOrNull)`.
- Risk: over Wi-Fi the watch does TLS itself. Fenix 7 / Epix 2 only offer legacy RSA key exchange suites
  (Garmin forum bug). FR955 shares the Fenix 7 platform. Our Caddy serves an ECDSA cert and rejects RSA
  key exchange (checked with `openssl s_client -cipher AES128-GCM-SHA256` -> handshake failure).
  Spike 2026-12-26: Wi-Fi request to https://ha.example.com/api/ returned 401, i.e. TLS works on FR955.
  If it ever fails with error 0, fallback idea: separate subdomain with RSA cert + RSA-kex ciphers only
  for the watch (a security trade-off, needs a decision).

## Toolchain

- Build: `docker compose run --rm -T ciq monkeyc -f <dir>/monkey.jungle -d fr955 -y /keys/developer_key.der -o bin/<name>.prg -w`
- Garmin login runs natively on macOS (the OAuth callback listens on localhost inside the process, which a
  container cannot receive): `connect-iq-sdk-manager login` without GARMIN_USERNAME/PASSWORD set
  (those force the password flow, which fails with 2FA). Token lands in `~/.Garmin/ConnectIQ/token.json`,
  shared with the container by a bind mount.
- Sideload: copy .prg to `GARMIN/APPS` with an MTP browser.
- Simulator works in Docker (2026-12-26): image `garmin-ha-door-sim` (`docker/sim.Dockerfile`, linux/amd64 under
  Rosetta in OrbStack, Xvfb). Unit tests: `docker compose run --rm -T sim tools/test.sh` (~15 s, exit 0 only when
  all pass; a failing `T.same` shows up as ERROR with a stack trace).
- Builds: `docker compose run --rm -T ciq tools/build.sh release|test|iq`. Dev build (owner only, contains the
  token): `app/dev.jungle` with `app/local/properties.xml`.

## Behaviour decisions made during implementation (2026-12-26)

- Watchdog: 60 s **per attempt**. When the phone path falls back to Wi-Fi the clock restarts, so the worst case
  before `t/o` is about 2 minutes (a slow phone timeout plus a Wi-Fi sync that never answers).
- Final review fixes (fresh reviewer, 2026-12-26):
  - A tap on the confirmation disc counts only 0.5 s after the bubble appeared (a double tap or a bounce on the
    open icon used to land on the disc and open the door at once). A bubble older than 5 s never accepts a tap,
    and the bubble is dropped whenever the app comes back to the screen.
  - Every attempt has a sequence number; an answer with another number belongs to an older attempt and is
    ignored (no stale answer can be credited to a newer command or trigger a second open).
  - A result gets its full 3 s on screen again when the app comes back (after the sync screen or a notification).
  - Wi-Fi hand-off through `Application.Storage` (module `Handoff`), because Connect IQ docs say `startSync2`
    "exits the AppBase and launches it in sync mode", so memory does not survive. The command (action, seq,
    time; no token) is taken at most once and never sent later than 60 s; `isSyncNeeded` is true only while one
    is pending; the watchdog drops it. The result (action, seq, ok, label, time) is shown when the app is shown
    again, for up to 2 minutes, also by a freshly relaunched app. A sync stopped by the system reports `-1003`;
    a sync with nothing to send shows "Brak polecenia".

## Simulator limits (Linux simulator in Docker, 2026-12-26)

- Needs `GIGACAGE_ENABLED=no`, otherwise it dies showing the device ("rosetta error: could not find free
  space for allocation size 800000001000" from JavaScriptCore).
- ~~Mouse clicks arrive as `onSelect` only~~ (wrong conclusion, corrected 2026-12-26 evening): a click is
  offered to `onSelect` first and reaches `onTap` only if `onSelect` returns false. The app's `onSelect`
  returned true, which hid every tap in the simulator *and on the watch*. With that fixed, xdotool clicks
  drive the real app: `tools/sim-shot.sh <prg> <png> 130,60` (top) or `130,200` (bottom).
- `dc.drawText` segfaulted it until the device fonts were downloaded:
  `connect-iq-sdk-manager device download -d fr955 --include-fonts` (fonts land in `~/.Garmin/ConnectIQ/Fonts`).
  Not a Rosetta problem.
- ~~Running several simulators at once in parallel crashes some of them~~ (fixed 2026-12-29: each gets its own
  settings copy, see 1.1.0).
- What was checked anyway (throwaway builds where `onSelect` replays scripted taps and the stub io answers
  without network; never committed): main screen matches the mockup pixel for pixel, bubble V1b with the
  ring starting at 12 o'clock, spinner turning, check after success, cross + code after an error (both halves).

## Watch quirks observed

- 2026-12-26: on the FR955 a tap on the top half also started the Wi-Fi sync, which the spike had bound
  only to `onSelect` (START). So a screen tap fires `onSelect` too. The sync then cancels the phone request.
  Real app: do not bind separate actions to `onSelect` and `onTap`. (Spike rebuilt touch-only to confirm.)
- 2026-12-26 evening, first dev build on the watch: taps on the halves did nothing. Cause: a tap goes to
  `onSelect` **first** and reaches `onTap` only if `onSelect` returns false (the spike never overrode
  `onSelect`, so the default false let taps through). Fixed: `onSelect` returns false
  (test `delegateLetsTapsReachOnTap`); confirmed in the simulator with real clicks.

## Screen design (in progress)

- 2026-12-26: owner wants each half drawn as an inner semicircle (inset from the bezel) with both ends of
  the flat cut rounded. Mockups: `docs/mockups/halves.html` (inset 6 px, gap 8 px, corner radius 18 px,
  MIP 64-colour palette). Icon candidates: Material Symbols Rounded lock/lock_open_right (Apache-2.0),
  Phosphor lock-simple(-open) fill (MIT), Lucide lock/lock-open (ISC); SVG sources copied next to the mockup.
- **Chosen colours (2026-12-26): G6** — open half `#550055` (plum), lock half `#005500` (bottle green),
  white Lucide icons on both. Owner: "bosko".
- Owner picked **C1 = Lucide outline icons** (ISC licence, keep the licence notice). Colour palettes
  under discussion: `docs/mockups/colors.html` and, at the owner's request (purple + green),
  `docs/mockups/purple-green.html` (generator `gen_colors.py [dir] [mix|purple-green]`).
- Spike result: both paths work (phone and Wi-Fi each returned 401).
- Confirmation bubble + result states mockups: `docs/mockups/confirm.html` (`gen_confirm.py`):
  V1 round bubble in the centre with countdown ring, V2 pill with text, V3 full screen with ring on the
  bezel; states: sending (phone path), done (check + vibration), error (cross + code). On the Wi-Fi path
  the system sync screen replaces the "sending" state.
- **Final bubble: V1b** (owner, 2026-12-26).
- Owner picked **V1** (round bubble in the centre) "but make it nice": refined variants in
  `docs/mockups/bubble.html` (`gen_bubble.py`): V1a halves stay + bright plum bubble + white ring,
  V1b halves fade to outlines + plum bubble with white rim + lilac ring, V1c white disc + plum icon,
  V1d outlines + white disc + white ring.
- Proposal (not yet confirmed): try the phone first, fall back to Wi-Fi automatically when the phone is
  not connected / BLE unavailable (-104).

## First tests on the watch (2026-12-26 evening)

- Phone path works for both buttons. Time from the press in HA to the lock having moved: about 4-5 s when
  the lock was used shortly before; 12.5-14 s for the first command after a pause. Those slow ones end in
  `500`: `pydanalock-ble` (used by danalock_ble 0.10.0) waits at most 10 s for the lock's result
  ("Failed to reach the lock over Bluetooth: no result within 10.0s"), HA fails the button press, yet the
  lock still finishes a few seconds later. Not configurable in the integration. The time is the Bluetooth
  link HA → proxy → lock, not the watch or the phone (the phone adds about a second).
- Wi-Fi path works: the command went to the right button (logbook, 22:07, "Zamknij"). But the system sync
  screen said "Otwieram drzwi" while locking although the app passed "Zamykam drzwi": the FR955 seems to
  keep the first message it was given. Fix: one neutral message `Wysyłam przez Wi-Fi`.

- Owner, 22:15: "appka na garmina działa" (dev build on the watch, phone and Wi-Fi paths).
- Remaining: rest of the Task 9 checklist incl. glance (13-14), Task 10 private beta, token rotation, second
  BT proxy at the front door (Danalock RSSI about -90 dBm is behind the slow first commands and the 500s).

## Glance (widgets list), 2026-12-26

- FR955 (CIQ 5.2) has no separate widget type: a watch-app appears in the glance loop when it provides a
  glance (`getGlanceView`), like house-of-abbey's app. Owner's choice: a row with the name and two small
  padlock discs (plum open, green closed); selecting it opens the main screen.
- The glance runs in a separate process with 64 KB: `DoorApp` and `DoorGlanceView` are `(:glance)`, the app
  builds the controller only in `getInitialView`, and every resource the glance uses needs `scope="glance"`
  (without it: "Could not access symbol 'Rez'", found in the simulator).
- FR955 glance area: 176x93 content plus the 40x40 launcher icon on its left. The far right of the area lies
  under the round bezel when the glance is not centred, so the discs follow the name instead of hugging the
  right edge.
- The simulator starts a glance-capable app in its glance; a click opens the main screen.
  `tools/sim-shot.sh` does that click itself.

## Private beta (2026-12-27)

- Uploaded `bin/garmin-ha-door.iq` as a beta. The store page says "App pending: only you will be able to
  download and test the app". A beta app ID can never go public: a public release needs a new UUID in
  `manifest.xml`.
- The beta does not show up in the Connect IQ phone app (no search hit, not in "my apps"). Garmin forum
  reports (CIQQA-3722, acknowledged, not fixed) give one route: open the app's `apps.garmin.com/...` link
  on the phone so it opens in the Connect IQ store app, then install. Links on `apps-developer.garmin.com`
  do not open the app.
- Risk: a 2020 forum report, answered by Garmin with "working as intended", says Garmin Connect cannot show
  settings for beta/pending apps; the Connect IQ app and Garmin Express could. Without settings the beta
  is useless, so if they are missing the fallback is the sideloaded dev build with the token from
  `app/local/`.

## Public release (2026-12-27)

- The beta installs and works on the watch (owner: "działa ekstra"). Owner decided to publish it.
- New app ID `a9eb199e-8a52-45bb-a2d5-44b6bdebe5d7` for the public app; the beta keeps
  `857f720a-89ba-442c-be8c-662104f0f269`. App IDs are not secret (they ship inside every `.prg`).
- English became the base language, Polish moved to `app/resources-pol`, manifest lists `eng` and `pol`.
  Owner's Polish watch still shows "Drzwi" and "Wysyłam przez Wi-Fi".
- Devices: FR955 only, the only one tested.
- Garmin review: up to 3 days per their page, forum reports of 1-2 weeks. After approval: install from the
  store, enter settings again (different app), remove the beta from the watch.

## Phone path without an answer (2026-12-27, beta)

- Owner: lock over the phone moves the lock, but the spinner keeps going and the command goes out again
  over Wi-Fi. HA logbook: lock presses in pairs 26-30 s apart (09:53:36/09:54:06, 10:29:10/10:29:36);
  each time the lock reported locked about 4 s after the first press and the integration logged no
  error. HA answered in time, so the answer was lost or late between HA and the watch (phone relay).
- The app did what it is built to do: phone timeout, then lock retried over Wi-Fi. Open is never
  retried after a timeout; logbook has one open in 24 h, never twice.
- 10:34-10:36: HA itself could not reach the lock: every attempt ended with "Timeout waiting for connect
  response after 20 s" plus a 20 s disconnect timeout, so one press holds the script for about 40 s
  (Danalock RSSI -88...-99 dBm, signal 16 %). The watch gave up on the phone path sooner and retried over
  Wi-Fi; HA dropped that press with "Zamknij press: Already running" (template button script, mode single).
- 11:10: second Bluetooth proxy (XIAO ESP32-C6) placed near the door; Danalock RSSI went from -88...-99 to
  -66...-71 dBm right away.
- App bug found: "Already running" is only a warning, so HA answers 200 and the changed-states list still
  holds the button's own new state. `Outcome.classify` treats any non-empty list as success, so the app can
  show a check for a press that did nothing.
- Next: owner compares phone unlocked with Garmin Connect in the foreground against phone locked in a
  pocket. If that does not explain it, show the phone error code on the result screen after a fallback.

## Buttons answer at once (2026-12-27 evening)

- 18:49: an open showed -2 (BLE_HOST_TIMEOUT, the watch's own timer ran out waiting for the phone). HA got
  the open at 18:49:21.43 (lock unlocked at 25.96) and a second open from the same token at 26.31; the door
  opened at 28.80. The app cannot send twice by itself, so it was a re-tap or a relay duplicate; not resolved.
- Research (Garmin forums, SDK docs, Apple docs, HA source, adversarially checked): makeWebRequest always
  goes through Garmin Connect on the phone, and there is no better phone path on iOS (companion apps also go
  through Garmin Connect). iOS gives a Bluetooth-woken background app about 10 s. Our requests stayed open
  for the whole lock move: 4-6 s, 10-14 s for the first command after a pause, about 40 s when the lock is
  unreachable. But failed and successful lock presses on 12-27 took the same time in HA (4.1-6.1 s vs
  2.4-6.5 s), so request length is not the whole story.
- Owner constraints: everything goes through HA, no new hardware (no extra ESP).
- Change (stage 0, HA only, app unchanged): the two template buttons have no press action any more, so
  button.press returns at once. One automation, `automation.dom_przyciski_otworz_i_zamknij`, does the work:
  two `button.pressed` triggers (ids `otworz` / `zamknij`), a choose on `condition: trigger`, lock.unlock /
  lock.lock on `lock.danalock_ble_3976b77a46cc_lock`, mode single. The answer still lists the button's new
  state, so the app shows a check. (First done with two worker scripts started by script.turn_on; the owner
  asked for one object, so they were replaced the same evening.)
- Checked in HA 2026.12.3 source (button/trigger.py, helpers/trigger/entity_trigger.py): `button.pressed`
  accepts `button` entities and skips a change with no old state or from `unavailable`, so an HA restart or
  a reload of the button helper cannot fire it (it would otherwise restore the last press and open the door).
- Mode single, not queued: a queued open stuck behind an unreachable lock (about 40 s) would run late. A
  press while the lock is moving is dropped with a warning, and the app still shows a check.
- Undo: delete the automation and set the buttons' press actions back to lock.unlock / lock.lock on
  `lock.danalock_ble_3976b77a46cc_lock`.
- Trade-off: a check now means "HA accepted the command", not "the lock moved". The lock's logbook entry
  names the automation (triggered by the button) instead of the Garmin955 user directly.
- Owner declined the failure push and the door-contact relock safety net.
- Measure: lock presses followed by a second press 20-45 s later (the Wi-Fi retry). Baseline 12-27: about
  4 of 11 lock presses (10:34-10:37, when the lock was unreachable, left out). If the pairs go away,
  long-held requests were the cause.
- Kept for later (app 1.0.1, if still needed): a script endpoint that answers with a verdict at once (an id
  per tap, a timestamp per send, at most one run per id, late copies rejected), so open can be retried
  safely.

## 1.1.0: round watches and "no answer" (2026-12-29)

- Garmin approved 1.0.0 (owner, 2026-12-29).
- Stage 0 measure, 12-27 20:40 to 12-29 09:30: 8 lock presses, no second press 20-45 s later (baseline about
  4 of 11), 3 opens, none doubled. One lock pair 10.6 s apart (12-29 09:25:53/09:26:04), cause not known. So
  the script endpoint with ids stays shelved, and so does showing the phone error after a fallback.
- Dropped: "success only when the lock's state is in the answer". Since stage 0 the answer lists only the button.
- New result state: a question mark when no answer came back (-2, -3, -300, -1004, t/o), because the door may
  have moved. The old `?` label (200 with nothing changed) became `cfg`, so the sign has one meaning.
- Watches: every device in SDK 9.3.1 that is round, has touch, a glance and `startSync2`: 64, minus Bounce 2
  (its device files cannot be downloaded) = 63. Left out: 50 round ones without touch (need button controls), 15
  older touch ones without a glance.
- Watches without Wi-Fi/LTE: `connectionInfo` has no `:wifi`/`:lte` key (simulator: FR165 no, FR955 yes). The app
  then shows "No phone" / "Brak telefonu" (owner: words, not `-104`) at once instead of starting a sync that
  cannot work. **To check on the owner's FR955 before
  the store upload: with the phone's Bluetooth off the command must still go over Wi-Fi.**
- FR955 looks the same: main screen and glance are pixel-identical to 1.0.0, old icons byte-identical.
- AMOLED icons: transparency is drawn as on/off only (jagged edges), so icons stay opaque; the default reduced
  palette made their background a visible square, fixed with `automaticPalette="false"`
  plus green `#005900` instead of `#005500` on AMOLED (bitmap and fill both come out as 89; `#005500` gave 80 vs 85).
- monkeyc in the emulated sim container took minutes with all 63 device folders present, 3 s in the native ciq one:
  `tools/test.sh` no longer compiles.
- "Several simulators at once crash" was at least partly the shared `simulator.ini`: with a private copy each
  (`tools/sim-env.sh`) four ran in parallel without a failure.

## Open

- 1.1.0 is not uploaded yet: owner tests it on the watch first (Wi-Fi without the phone, see above).
- Touch only for now; with gloves in winter the physical buttons might be wanted (they deliberately do
  nothing today, because a screen tap is offered to `onSelect` first on the FR955).
- The spike (`spike/`, removed 2026-12-26, in git history) proved the phone and Wi-Fi paths; its findings
  are above.
