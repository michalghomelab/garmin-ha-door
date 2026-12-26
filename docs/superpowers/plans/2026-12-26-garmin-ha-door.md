# garmin-ha-door Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A single-purpose Connect IQ watch app for the owner's Forerunner 955 that opens (with a confirmation bubble) and locks the front door through two Home Assistant template buttons, over the phone or, without it, over the watch's own Wi-Fi.

**Architecture:** Pure logic lives in small modules (`Geometry`, `Command`, `Outcome`) and a `DoorController` state machine that talks to the outside world only through an injected `io` object, so all of it runs as Monkey C unit tests with a fake `io`. `DoorView`/`DoorDelegate` draw and forward taps; `RealIo` + `DoorSyncDelegate` do the network (phone `makeWebRequest`, Wi-Fi `startSync2` + `SyncDelegate`, the house-of-abbey approach). Three jungles: release (empty settings, uploaded as a private beta), dev (owner's local, gitignored settings baked in, sideloaded), test (adds `test/`).

**Tech Stack:** Monkey C, Connect IQ SDK 9.3.1, device `fr955` (CIQ 5.2.0); Docker (OrbStack) images `garmin-ha-door-ciq` (arm64, compiler) and `garmin-ha-door-sim` (amd64 under Rosetta, simulator + Xvfb); `rsvg-convert` for icons.

**Spec:** `docs/superpowers/specs/2026-12-26-garmin-ha-door-design.md` (approved by the owner 2026-12-26). Working log: `docs/NOTES.md`. Visuals: `docs/mockups/` (`confirm.html` main screen + result states, `bubble.html` V1b).

## Global Constraints

- Device: `fr955` only, 260x260 round MIP, 64 colours. Manifest: `type="watch-app"`, permission `Communications`, `minApiLevel="3.0.0"` (as in the working spike).
- Colours: background `#000000`; open half `#550055`; lock half `#005500`; icons, disc rim `#FFFFFF`; countdown ring `#AA55FF`.
- Geometry (screen centre C = 130): halves inset 6 px from the bezel, 8 px gap, both ends of each flat cut rounded with radius 18. Main icons 68 px, centred 56 px above/below the centre line. Bubble: disc radius 64, fill `#550055`, 3 px white rim, white `lock-open` icon 60 px at (C, C-1); countdown ring radius 78, 7 px, starts full at 12 o'clock and shrinks clockwise. In the bubble state the halves become 3 px outlines in their own colours, without icons.
- Timing: bubble 5000 ms, result 3000 ms, watchdog for a command with no answer 60000 ms.
- Never bind different actions to `onTap` and `onSelect` (on the FR955 a screen tap also fires `onSelect`). Physical buttons do nothing except BACK (exits).
- Command: `POST {url}/api/services/button/press`, JSON body `{"entity_id": "<entity>"}`, headers `Content-Type: application/json`, `Authorization: Bearer <token>`, response type JSON. Success = HTTP 200 **and** the body is a non-empty Array; HTTP 200 with anything else = error label `?`; any other code = error label `code.toString()`.
- Fallback: phone not connected → Wi-Fi directly. Phone path fails with `-104` (`BLE_CONNECTION_UNAVAILABLE`) → Wi-Fi once, both actions. Phone path fails with `-2`, `-3` or `-300` (timeouts) → Wi-Fi once for **lock only**; for **open** show the error, never retry. Anything else, and any Wi-Fi failure → show the error, no retry.
- One command at a time: taps while a command is in flight are ignored.
- No lock state anywhere; no text on the main screen; only error labels under the cross. Wi-Fi sync screen messages: `Otwieram drzwi` / `Zamykam drzwi`.
- Settings (properties, all `string`): `ha_url`, `ha_token`, `open_entity`, `lock_entity`. Values are trimmed before use; a URL with a trailing `/` or `/api` still works; missing values or a non-`https://` URL → error label `cfg`, no request.
- Secrets: the token never enters git, the conversation or any file Claude reads. `app/local/` is gitignored and filled only by the owner; Claude never reads it and never builds `app/dev.jungle` (its compiler errors could echo the token). Builds containing the token never run in the simulator.
- No dummy test button: every acceptance test on the watch acts on the real door (`button.przedpokoj_dom_otworz`, `button.przedpokoj_dom_zamknij`). Only the owner runs them.
- Toolchain only through Docker: `docker compose run --rm -T ciq ...` (compile, icons) and `docker compose run --rm -T sim ...` (simulator). Nothing Java/SDK installed on the Mac.
- Developer key `~/.config/garmin-ha-door/developer_key.der` (mounted at `/keys/developer_key.der`); never regenerate it.
- Repo text, code, comments and commits in English. Commits are local on `main`; never push.
- Lucide icons are ISC: keep the licence text next to the SVG sources.
- Every decision or finding made during execution goes into `docs/NOTES.md` (owner's standing request).

## Review Focus

1. A URL typed as `https://host/`, `https://host/api` or `https://host/api/` must still post to `https://host/api/services/button/press` (test in Task 4).
2. A token or entity pasted with a trailing space or newline must still work (trim; test in Task 4).
3. A fresh beta install with empty settings: a tap shows a cross + `cfg` and sends nothing (tests in Tasks 4 and 6).
4. A second tap on the disc, or taps on either half while a command is in flight, must not send a second command (test in Task 6).
5. A Wi-Fi sync that never reports back (no known network, system abort) must not leave the spinner forever: `onStopSync` reports `-1003`, and the 60 s watchdog shows `t/o` and ignores a late answer (tests in Task 6).

## File Structure

```
app/manifest.xml                     app id, fr955, Communications, version
app/monkey.jungle                    release/beta: resources;resources-release
app/dev.jungle                       owner's dev build: resources;local
app/test.jungle                      unit tests: source;test + resources;resources-release
app/resources/strings/strings.xml    AppName "Drzwi", settings titles (Polish), sync messages
app/resources/settings/settings.xml  4 settings (token as type="password")
app/resources/drawables/             drawables.xml + generated PNGs (committed)
app/resources-release/properties.xml empty defaults (committed)
app/local/properties.xml             owner's values (gitignored, never read by Claude)
app/source/Geometry.mc               shapes, hit zones, ring angles
app/source/Settings.mc               read the 4 properties
app/source/Command.mc                trim, URL, body, headers, validation
app/source/Outcome.mc                classify a response, path decisions
app/source/DoorController.mc         state machine, depends only on io
app/source/DoorView.mc               drawing + animation timer
app/source/DoorDelegate.mc           taps → controller, swallow keys
app/source/RealIo.mc                 phone request, start Wi-Fi sync, vibrate, clock
app/source/DoorSyncDelegate.mc       Wi-Fi request inside the sync
app/source/DoorApp.mc                wiring
app/test/TestUtil.mc                 T.same(a, b) comparisons
app/test/*Test.mc, app/test/FakeIo.mc
assets/icons/                        Lucide SVGs + LICENSE (ISC)
docker/sim.Dockerfile                amd64 simulator image
tools/build.sh                       release | test | iq
tools/icons.sh                       SVG → PNG (inside ciq)
tools/test.sh                        unit tests in the simulator (inside sim)
tools/sim-shot.sh                    run a prg in the simulator, screenshot
```

---

### Task 1: Skeleton, builds and the test harness

**Files:**
- Create: `app/manifest.xml`, `app/monkey.jungle`, `app/dev.jungle`, `app/test.jungle`, `app/resources/strings/strings.xml`, `app/resources/settings/settings.xml`, `app/resources/drawables/drawables.xml` (+ temporary `launcher.png` copied from `spike/resources/drawables/launcher_icon.png`), `app/resources-release/properties.xml`, `app/source/DoorApp.mc` (blank black view), `app/test/TestUtil.mc`, `app/test/SmokeTest.mc`, `docker/sim.Dockerfile`, `tools/build.sh`, `tools/test.sh`
- Modify: `compose.yaml` (add `sim`), `.gitignore` (add `app/local/`, `.DS_Store`, `bin/test.log`)

**Interfaces:**
- Produces: `tools/build.sh release|test|iq` (outputs `bin/garmin-ha-door.prg`, `bin/test.prg`, `bin/garmin-ha-door.iq`); `tools/test.sh` (exit 0 only when all tests pass); `T.same(expected, actual) as Void` in module `T` (compares Numbers, Floats, Strings via `equals`, Symbols, null, and Arrays element-wise recursively; on mismatch throws through `Test.assertMessage(false, "expected X got Y")`). Property ids `ha_url`, `ha_token`, `open_entity`, `lock_entity`. String ids `AppName`, `SyncOpen` (`Otwieram drzwi`), `SyncLock` (`Zamykam drzwi`).

- [ ] **Step 1: Commit what already exists.** `git add .gitignore Dockerfile compose.yaml docker docs spike` (after adding `.DS_Store` to `.gitignore`), commit `chore: toolchain, spike and design docs`.
- [ ] **Step 2: Skeleton.** New random app UUID (not the spike's), `version="1.0.0"`, name `@Strings.AppName`, language `pol`. Settings: titles `Adres Home Assistanta`, `Token`, `Przycisk: otwórz`, `Przycisk: zamknij`; `settingConfig type="alphaNumeric"` except the token: `type="password"`; prompts `https://…` and `button.…`. Release properties: all four empty strings. Jungles per File Structure (paths relative to the jungle).
- [ ] **Step 3: Release build compiles.** Run `docker compose run --rm -T ciq tools/build.sh release`. Expected: `BUILD SUCCESSFUL`, `bin/garmin-ha-door.prg` exists.
- [ ] **Step 4: Simulator image.** `docker/sim.Dockerfile`: `FROM eclipse-temurin:21-jdk-noble`, `platform: linux/amd64` in compose, apt: `xvfb imagemagick xdotool libgtk-3-0t64 libwebkit2gtk-4.1-0 libsoup-3.0-0 libsecret-1-0 libusb-1.0-0 libjpeg-turbo8 libsm6 libxxf86vm1` (+ whatever `ldd simulator | grep "not found"` still lists). Same volumes as `ciq`. SDK bin = newest `/root/.Garmin/ConnectIQ/Sdks/connectiq-sdk-lin-*/bin` (no SDK manager needed in this image).
- [ ] **Step 5: `tools/test.sh`.** Builds `bin/test.prg` (`monkeyc -f app/test.jungle -d fr955 -t -w -y /keys/developer_key.der`), starts `Xvfb :99`, starts the SDK `simulator`, retries `monkeydo bin/test.prg fr955 -t` until it connects (max 60 s), tees to `bin/test.log`, exits 0 iff the log contains `PASSED` and no `FAILED`/`ERROR`.
- [ ] **Step 6: Harness proves pass and fail.** `SmokeTest.mc`: `(:test) function smokeSame(logger)` calls `T.same(4, 2 + 2)`, `T.same("ab", "a" + "b")`, `T.same([1, [2]], [1, [2]])`, returns true. Run `docker compose run --rm -T sim tools/test.sh` → exit 0, `PASSED`. Temporarily add `T.same(5, 2 + 2)`, run again → non-zero exit; remove it.
- [ ] **Step 7: Fallback ruling if the simulator cannot run under Rosetta** after a reasonable attempt: record it in `docs/NOTES.md` ("Watch quirks"/"Toolchain"), make `tools/test.sh` compile-only (tests still compiled with `-t`), tell the owner in the task report. Later tasks then rely on compile checks + owner acceptance.
- [ ] **Step 8: Commit** `feat: app skeleton, release/test builds, simulator test harness`.

### Task 2: Icons

**Files:**
- Create: `assets/icons/{lock,lock-open,check,x}.svg` (from `docs/mockups/lu-*.svg`), `assets/icons/LICENSE` (Lucide ISC text), `tools/icons.sh`, generated PNGs in `app/resources/drawables/`
- Modify: `Dockerfile` (add `librsvg2-bin`), `app/resources/drawables/drawables.xml`

**Interfaces:**
- Produces drawable ids: `OpenIcon` (lock-open, 68 px, on `#550055`), `LockIcon` (lock, 68, `#005500`), `BubbleIcon` (lock-open, 60, `#550055`), `CheckOpen`/`CheckLock` (check, 68, plum/green), `CrossOpen`/`CrossLock` (x, 52, stroke 2.5, plum/green), `LauncherIcon` (40x40: plum disc, white lock-open ~26 px, transparent corners).

- [ ] **Step 1:** `tools/icons.sh` (runs in `ciq`): replace `currentColor` with `#FFFFFF`, render with `rsvg-convert -w N -h N --background-color=<half colour>` so every icon is opaque and pre-composited on the colour it sits on (no alpha fringes on MIP). Launcher from a small wrapper SVG.
- [ ] **Step 2:** `drawables.xml` lists all ids; turn dithering off if the resource compiler accepts `dithering="none"`.
- [ ] **Step 3:** Run `docker compose build ciq && docker compose run --rm -T ciq tools/icons.sh && docker compose run --rm -T ciq tools/build.sh release`. Expected: 8 PNGs of the stated sizes (`file app/resources/drawables/*.png`), build successful.
- [ ] **Step 4: Commit** `feat: Lucide icons rasterised for the FR955 palette`.

### Task 3: Geometry

**Files:** Create `app/source/Geometry.mc`, `app/test/GeometryTest.mc`

**Interfaces:**
- Produces (module `Geometry`): constants `C = 130`, `INSET = 6`, `GAP = 8`, `FILLET = 18`, `ICON_DY = 56`, `DISC_R = 64`, `RIM = 3`, `RING_R = 78`, `RING_W = 7`, `OUTLINE_W = 3`;
  `halfPolygon(top as Boolean) as Array<Array<Number>>` (closed implicitly, ≤ 64 points, integer coords);
  `zoneAt(x as Number, y as Number) as Symbol` → `:open` if `y < C - GAP/2`, `:lock` if `y > C + GAP/2`, else `:none`;
  `inDisc(x as Number, y as Number) as Boolean` → distance from (C, C) ≤ `DISC_R + RIM`;
  `ringArc(frac as Float) as Array<Number>?` → `[startDeg, endDeg]` for `ARC_CLOCKWISE`: `[90, 90]` when `frac >= 1` (drawArc draws a full circle for equal angles), `[90, 90 - (360 * frac).toNumber()]` otherwise, `null` when `360 * frac < 1` (would otherwise collapse to equal angles = full circle).

- [ ] **Step 1: Failing tests.** Port `half_path` from `docs/mockups/gen_confirm.py` (R = C - INSET; flat cut at C ∓ GAP/2; fillet centres at (C ± dx, C ∓ (GAP/2 + FILLET)), `dx = sqrt((R-FILLET)^2 - (GAP/2+FILLET)^2)` ≈ 103.69):
  ```monkeyc
  (:test) function geoPolygonLimit(l as Logger) as Boolean {
      var p = Geometry.halfPolygon(true);
      return p.size() >= 20 && p.size() <= 64; }
  (:test) function geoTopInside(l as Logger) as Boolean   // every top point: y <= 126, (x-130)^2+(y-130)^2 <= 125^2
  (:test) function geoTopReachesBezelInset(l as Logger) as Boolean  // min y of top polygon is 6 (±1)
  (:test) function geoFlatCutEnds(l as Logger) as Boolean // points with y == 126 include x in 26..27 and x in 233..234
  (:test) function geoBottomMirrorsTop(l as Logger) as Boolean // bottom[i] == [top[i][0], 260 - top[i][1]] (±1), same size
  (:test) function geoZones(l as Logger) as Boolean {
      T.same(:open, Geometry.zoneAt(130, 125)); T.same(:none, Geometry.zoneAt(130, 126));
      T.same(:none, Geometry.zoneAt(130, 134)); T.same(:lock, Geometry.zoneAt(130, 135));
      return true; }
  (:test) function geoDisc(l as Logger) as Boolean {
      T.same(true, Geometry.inDisc(130, 130)); T.same(true, Geometry.inDisc(130, 63));
      T.same(false, Geometry.inDisc(130, 62)); return true; }
  (:test) function geoRing(l as Logger) as Boolean {
      T.same([90, 90], Geometry.ringArc(1.0)); T.same([90, -90], Geometry.ringArc(0.5));
      T.same([90, 0], Geometry.ringArc(0.25)); T.same([90, 89], Geometry.ringArc(0.003));
      T.same(null, Geometry.ringArc(0.002)); T.same(null, Geometry.ringArc(0.0)); return true; }
  ```
- [ ] **Step 2:** `docker compose run --rm -T sim tools/test.sh` → fails (Geometry undefined).
- [ ] **Step 3:** Implement `Geometry.mc` (about 6 points per fillet, the rest on the big arc, total ≤ 64).
- [ ] **Step 4:** `tools/test.sh` → `PASSED`.
- [ ] **Step 5: Commit** `feat: geometry for halves, hit zones and countdown ring`.

### Task 4: Settings and command building

**Files:** Create `app/source/Settings.mc`, `app/source/Command.mc`, `app/test/CommandTest.mc`

**Interfaces:**
- Produces: `Settings.read() as Dictionary` → `{:url, :token, :open, :lock}` (Strings, `""` for missing/null; a missing property key must not throw).
  Module `Command`: `trim(s as String) as String` (spaces, tabs, `\r`, `\n` both ends); `serviceUrl(base as String) as String`; `body(entity as String) as Dictionary` → `{"entity_id" => trim(entity)}`; `headers(token as String) as Dictionary` → `{"Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON, "Authorization" => "Bearer " + trim(token)}`; `entityFor(action as Symbol, cfg as Dictionary) as String` (`:open` → `cfg[:open]`, `:lock` → `cfg[:lock]`); `validate(cfg as Dictionary, action as Symbol) as String?` → `"cfg"` or `null`.

- [ ] **Step 1: Failing tests** (`h = "https://ha.example"`, `S = "/api/services/button/press"`):
  ```monkeyc
  (:test) function cmdUrlVariants(l as Logger) as Boolean {
      T.same(h + S, Command.serviceUrl(h));          T.same(h + S, Command.serviceUrl(h + "/"));
      T.same(h + S, Command.serviceUrl(h + "/api")); T.same(h + S, Command.serviceUrl(h + "/api/"));
      T.same(h + S, Command.serviceUrl(" " + h + "\n")); return true; }
  (:test) function cmdTrimmed(l as Logger) as Boolean {
      T.same("button.x", Command.body(" button.x\n")["entity_id"]);
      T.same("Bearer abc", Command.headers("abc \n")["Authorization"]);
      T.same("", Command.trim(" \t\r\n")); return true; }
  (:test) function cmdValidate(l as Logger) as Boolean {
      var ok = {:url => h, :token => "t", :open => "button.o", :lock => "button.l"};
      T.same(null, Command.validate(ok, :open));
      T.same("cfg", Command.validate({:url => h, :token => " ", :open => "button.o", :lock => "button.l"}, :open));
      T.same("cfg", Command.validate({:url => "http://ha.example", :token => "t", :open => "o", :lock => "l"}, :lock));
      T.same("cfg", Command.validate({:url => h, :token => "t", :open => "", :lock => "button.l"}, :open));
      T.same(null, Command.validate({:url => h, :token => "t", :open => "", :lock => "button.l"}, :lock));
      return true; }
  (:test) function settingsReadReleaseDefaults(l as Logger) as Boolean {
      var s = Settings.read();   // test build uses resources-release: all empty
      T.same("", s[:url]); T.same("", s[:token]); T.same("", s[:open]); T.same("", s[:lock]); return true; }
  ```
- [ ] **Step 2:** `tools/test.sh` → fails.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `tools/test.sh` → `PASSED`.
- [ ] **Step 5: Commit** `feat: settings and button.press request building`.

### Task 5: Outcome and path decisions

**Files:** Create `app/source/Outcome.mc`, `app/test/OutcomeTest.mc`

**Interfaces:**
- Produces (module `Outcome`): `classify(code as Number, data) as Dictionary` → `{:ok => Boolean, :label => String}`; `firstPath(phoneConnected as Boolean) as Symbol` → `:phone`/`:wifi`; `afterPhoneFailure(action as Symbol, code as Number) as Symbol` → `:wifi`/`:show` (rules in Global Constraints).

- [ ] **Step 1: Failing tests:**
  ```monkeyc
  (:test) function outClassify(l as Logger) as Boolean {
      T.same(true, Outcome.classify(200, [{"entity_id" => "button.x"}])[:ok]);
      T.same("?", Outcome.classify(200, [])[:label]);   T.same("?", Outcome.classify(200, null)[:label]);
      T.same("?", Outcome.classify(200, {"a" => 1})[:label]);
      T.same("401", Outcome.classify(401, null)[:label]); T.same("-104", Outcome.classify(-104, null)[:label]);
      T.same(false, Outcome.classify(401, null)[:ok]); return true; }
  (:test) function outPaths(l as Logger) as Boolean {
      T.same(:phone, Outcome.firstPath(true)); T.same(:wifi, Outcome.firstPath(false));
      T.same(:wifi, Outcome.afterPhoneFailure(:open, -104)); T.same(:wifi, Outcome.afterPhoneFailure(:lock, -104));
      T.same(:show, Outcome.afterPhoneFailure(:open, -2));   T.same(:wifi, Outcome.afterPhoneFailure(:lock, -2));
      T.same(:show, Outcome.afterPhoneFailure(:open, -3));   T.same(:wifi, Outcome.afterPhoneFailure(:lock, -3));
      T.same(:show, Outcome.afterPhoneFailure(:open, -300)); T.same(:wifi, Outcome.afterPhoneFailure(:lock, -300));
      T.same(:show, Outcome.afterPhoneFailure(:lock, 401));  T.same(:show, Outcome.afterPhoneFailure(:open, 500));
      return true; }
  ```
- [ ] **Step 2:** `tools/test.sh` → fails. **Step 3:** implement. **Step 4:** `PASSED`.
- [ ] **Step 5: Commit** `feat: response classification and safe fallback rules`.

### Task 6: DoorController state machine

**Files:** Create `app/source/DoorController.mc`, `app/test/FakeIo.mc`, `app/test/DoorControllerTest.mc`

**Interfaces:**
- Consumes: `Geometry.zoneAt`, `Geometry.inDisc`, `Command.validate`, `Outcome.*`.
- `io` contract (duck-typed; `RealIo` in Task 8, `FakeIo` here): `now() as Number` (ms), `phoneConnected() as Boolean`, `readSettings() as Dictionary`, `sendPhone(action as Symbol, cfg as Dictionary, done as Method) as Void`, `startWifi(action as Symbol, cfg as Dictionary, done as Method) as Void`, `vibrateOk() as Void`. `done` is `Method(code as Number, data as Object?) as Void`.
- Produces (class `DoorController`): `initialize(io)`; constants `CONFIRM_MS = 5000`, `RESULT_MS = 3000`, `WATCHDOG_MS = 60000`; events `onTap(x as Number, y as Number) as Void`, `onTick() as Void`, `onDone(code as Number, data as Object?) as Void` (the `done` callback); read-only `state() as Symbol` (`:idle`, `:confirm`, `:sending`, `:result`), `action() as Symbol?`, `path() as Symbol?`, `resultOk() as Boolean`, `resultLabel() as String`, `confirmFraction() as Float` (1.0 → 0.0 over 5 s), `needsTimer() as Boolean` (true unless `:idle`).
- Behaviour: `:idle`/`:result` + tap `:open` → `:confirm`; + tap `:lock` → send lock; tap `:none` → nothing. `:confirm` + tap in disc → send open; other tap → `:idle`; tick at ≥ 5000 ms → `:idle`. Send = validate (fail → `:result` with `cfg`, no io call) → `Outcome.firstPath(io.phoneConnected())` → `sendPhone`/`startWifi`. `onDone` outside `:sending` is ignored. Success → `:result` ok + `io.vibrateOk()`. Phone failure → `afterPhoneFailure` → one `startWifi` or `:result` with the label. Wi-Fi failure → `:result` with the label. Tick: result clears after 3000 ms; sending for ≥ 60000 ms → `:result` with `t/o`.

- [ ] **Step 1: `FakeIo`** with settable `t`, `phone`, `cfg` (valid by default), counters/last args for `sendPhone`, `startWifi`, `vibrateOk`, and the last `done` method.
- [ ] **Step 2: Failing tests** (taps: top `(130, 60)`, bottom `(130, 200)`, disc `(130, 130)`, outside disc `(30, 130)`):
  `ctlTapTopOpensBubble` (state `:confirm`, no sends) · `ctlDiscSendsOpenViaPhone` (1 `sendPhone` with `:open`) · `ctlOutsideDiscCancels` (`:idle`, no sends) · `ctlBubbleTimesOut` (tick at t+4999 → `:confirm`, at t+5000 → `:idle`) · `ctlTapBottomLocksAtOnce` · `ctlNoPhoneUsesWifi` · `ctlTapsIgnoredWhileSending` (disc tap again + bottom tap → still 1 send total) · `ctlSuccessVibratesAndClears` (`done(200, [{}])` → ok, 1 vibrate; tick +3000 → `:idle`) · `ctlOpen104FallsBackOnce` (phone `-104` → 1 `startWifi`; then `done(200, [{}])` → ok) · `ctlOpenTimeoutNoRetry` (`-2` → result `-2`, 0 `startWifi`) · `ctlLockTimeoutRetriesWifi` (`-2` → 1 `startWifi`) · `ctlWifiFailureNoSecondRetry` (Wi-Fi path `-104` → result `-104`, still 1 `startWifi`) · `ctlEmptySettingsCfg` (cfg all `""`, bottom tap → result `cfg`, 0 sends) · `ctlWatchdog` (tick at +60000 → `t/o`; later `done(200, [{}])` leaves label `t/o`) · `ctlGapTapNothing` (`(130, 130)` in `:idle` → `:idle`).
- [ ] **Step 3:** `tools/test.sh` → fails. **Step 4:** implement. **Step 5:** `PASSED` (all earlier tests too).
- [ ] **Step 6: Commit** `feat: door controller state machine`.

### Task 7: View and delegate

**Files:** Create `app/source/DoorView.mc`, `app/source/DoorDelegate.mc`, `tools/sim-shot.sh`; Modify `app/source/DoorApp.mc` (temporary wiring with a stub `io` whose `phoneConnected()` is false and `startWifi` does nothing, until Task 8)

**Interfaces:**
- Consumes: `DoorController` read-only API, `Geometry`, drawables from Task 2.
- Produces: `DoorView.initialize(controller)`, `DoorDelegate.initialize(controller)`; `tools/sim-shot.sh <prg> <out.png> [x,y ...]` (runs the prg in the simulator under Xvfb, optional taps via `xdotool`, saves a screenshot).

- [ ] **Step 1: Drawing per state** (anti-aliasing on when `dc has :setAntiAlias`):
  `:idle` filled halves (`fillPolygon`) + `OpenIcon` at (C, C-56), `LockIcon` at (C, C+56).
  `:confirm` both halves as 3 px outlines in their colours (polyline through the polygon points), ring from `Geometry.ringArc(confirmFraction())` (skip when null), disc r 64 `#550055` + 3 px white rim, `BubbleIcon` at (C, C-1).
  `:sending` filled halves; the active half shows a white spinner (`drawArc`, r 26, pen 5, 270° sweep, rotating with time) instead of its icon.
  `:result` active half: ok → `CheckOpen`/`CheckLock` at the icon position; error → `CrossOpen`/`CrossLock` (top: centre (C, C-66), label centred at y C-30; bottom: centre (C, C+46), label at y C+82), label `FONT_TINY` white.
- [ ] **Step 2: Timer.** A repeating 100 ms `Timer` runs while `controller.needsTimer()`; each tick calls `controller.onTick()` and `WatchUi.requestUpdate()`; stopped in `onHide` and when no longer needed.
- [ ] **Step 3: Delegate.** `onTap` → `controller.onTap(x, y)` + `requestUpdate`, returns true. `onSelect`, `onNextPage`, `onPreviousPage`, `onMenu` → return true, do nothing. `onBack` → false (system exits).
- [ ] **Step 4: Verify.** `tools/build.sh release && tools/test.sh` pass. `docker compose run --rm -T sim tools/sim-shot.sh bin/garmin-ha-door.prg bin/main.png` and compare with "Ekran główny (G6)" in `docs/mockups/confirm.html` (shape, inset, gap, fillets, icon placement). If `xdotool` taps reach the simulator's screen: top tap → `bin/bubble.png` (compare with V1b in `bubble.html`); bottom tap → after a moment `bin/cfg.png` shows the cross + `cfg` (release build has empty settings, so nothing is sent). Report what could be verified.
- [ ] **Step 5: Commit** `feat: main screen, confirmation bubble and result states`.

### Task 8: Network: phone request and Wi-Fi sync

**Files:** Create `app/source/RealIo.mc`, `app/source/DoorSyncDelegate.mc`; Modify `app/source/DoorApp.mc`

**Interfaces:**
- Consumes: `Command.*`, `Outcome.classify`, `Settings.read`, the `io` contract from Task 6.
- Produces: `RealIo` implementing the `io` contract; module function `Net.post(action as Symbol, cfg as Dictionary, callback as Method) as Void` (one `makeWebRequest`: POST, `Command.serviceUrl`, `Command.body(Command.entityFor(...))`, `Command.headers`, `:responseType => HTTP_RESPONSE_CONTENT_TYPE_JSON`), used by both paths; module variable `pendingSync` (`{:action, :cfg, :done}` or null) shared between `RealIo.startWifi` and `DoorSyncDelegate` (same process, as in house-of-abbey).

- [ ] **Step 1: `RealIo`.** `now` = `System.getTimer()`; `phoneConnected` = `System.getDeviceSettings().phoneConnected`; `readSettings` = `Settings.read()`; `vibrateOk` = one `Attention.VibeProfile(50, 200)` when `Attention has :vibrate`; `sendPhone` → `Net.post` → forwards `(code, data)` to `done`; `startWifi` sets `pendingSync`, then `Communications.startSync2({:message => <SyncOpen|SyncLock>})`, or `startSync()` without `startSync2`.
- [ ] **Step 2: `DoorSyncDelegate`.** `isSyncNeeded` → true. `onStartSync`: no `pendingSync` → `notifySyncComplete("?")`; else `Net.post` → on response: `notifySyncProgress(100)`, `notifySyncComplete(ok ? null : label)` (the label shows on the system screen), then `done.invoke(code, data)`, clear `pendingSync`. `onStopSync` (system abort): `cancelAllRequests()`; if `pendingSync` still set → `done.invoke(Communications.REQUEST_CANCELLED, null)` (-1003), clear, `notifySyncComplete("-1003")`.
- [ ] **Step 3: Wiring.** `DoorApp`: one `DoorController(new RealIo())`; `getInitialView` → `[new DoorView(c), new DoorDelegate(c)]`; `getSyncDelegate` → `new DoorSyncDelegate()`.
- [ ] **Step 4: Verify.** `tools/build.sh release`, `tools/build.sh iq` and `tools/test.sh` pass with no new warnings. Simulator run of the **release** build (empty settings): a bottom tap shows the cross + `cfg` and makes no request.
- [ ] **Step 5:** Update `docs/NOTES.md` (status, anything learned). **Commit** `feat: phone and Wi-Fi command paths`.

### Task 9: Owner acceptance on the watch (STOP: owner only, real door)

**Files:** Modify `docs/NOTES.md` (results)

- [ ] **Step 1 (owner):** `mkdir -p app/local && cp app/resources-release/properties.xml app/local/` and fill in URL `https://ha.example.com`, the Garmin955 token, `button.przedpokoj_dom_otworz`, `button.przedpokoj_dom_zamknij`.
- [ ] **Step 2 (owner, own terminal):** `docker compose run --rm -T ciq monkeyc -f app/dev.jungle -d fr955 -w -y /keys/developer_key.der -o bin/garmin-ha-door-dev.prg`, then copy the prg to `GARMIN/APPS` over MTP (remove `HaWifiTest.prg` there).
- [ ] **Step 3 (owner, standing at the door):** checklist, report each result:
  1. Lock, phone connected → spinner, check, vibration, door locks.
  2. Top tap → bubble; tap outside → back, nothing sent.
  3. Top tap, wait 5 s → bubble disappears, nothing sent.
  4. Open via phone → door unlocks, check.
  5. Phone Bluetooth off: lock → sync screen `Wysyłam przez Wi-Fi` → check.
  6. Phone Bluetooth off: open → sync screen `Wysyłam przez Wi-Fi` → door unlocks, check.
  7. Optional error check: rebuild with a wrong token → cross + `401`; restore.
  8. Look: compare with the mockups (colours, outlines, ring, icons).
  9. Double tap on the open icon → the bubble stays, nothing is sent.
  10. Wi-Fi path (5, 6): after the system sync screen the app shows ✓ or ✗ in the right half (the result comes
      back through storage after the system restarts the app). Note what happens if it does not.
  11. Phone Bluetooth off and away from any known Wi-Fi: lock → does the sync screen fail and the app show
      `-1003`, or does the spinner wait for `t/o` (60 s)?
  12. A phone notification arriving during a send: the result must still be visible for ~3 s afterwards.
  13. Glance: add `Drzwi` to the widgets list (DOWN from the watch face, edit the list at its end); the row
      shows the name and two padlocks; selecting it opens the main screen; BACK returns to the list.
  14. Wi-Fi path started from the glance-opened app: after the sync screen the result is shown.
- [ ] **Step 4:** Fixes from the checklist go through the normal TDD loop; record results in `docs/NOTES.md`; **commit** `docs: acceptance results`.

### Task 10: Private beta release (STOP: owner's store account)

**Files:** Modify `docs/NOTES.md`

- [ ] **Step 1:** `docker compose run --rm -T ciq tools/build.sh iq` → `bin/garmin-ha-door.iq` (release jungle, empty settings, `-e -r`).
- [ ] **Step 2 (owner):** Connect IQ developer dashboard (apps.garmin.com, his Garmin account): accept the developer agreement if asked, upload the `.iq` as a **beta** app (name `Drzwi`, any short description, the launcher icon as store image).
- [ ] **Step 3 (owner):** delete the sideloaded dev prg from `GARMIN/APPS`; install the beta from the Connect IQ store app; in Garmin Connect → the app's settings enter URL, token, both entities.
- [ ] **Step 4 (owner):** repeat checklist items 1, 4, 5, 6 on the beta build.
- [ ] **Step 5 (owner):** rotate the token: create a new long-lived token for Garmin955 in HA, put it in the beta's settings, delete the old one, delete `app/local/properties.xml`.
- [ ] **Step 6:** Record in `docs/NOTES.md`; **commit** `docs: beta release notes`.

### Task 11: README and cleanup

**Files:** Create `README.md`; Delete `spike/`; Modify `docs/NOTES.md`

- [ ] **Step 1:** `README.md` (English): what it does, screenshots from `bin/` if any were made (copy into `docs/`), toolchain and one-time Garmin login, build/test commands, dev builds with `app/local/` (warning: contains the token), release as private beta, credits (Lucide ISC, house-of-abbey Wi-Fi approach MIT).
- [ ] **Step 2:** `git rm -r spike` (its findings are in `docs/NOTES.md`); move the "Later" items in `NOTES.md` (controls menu/hotkey, gloves/physical buttons) to an open list.
- [ ] **Step 3:** `tools/build.sh release && tools/test.sh` still pass. **Commit** `docs: README, remove spike`.
