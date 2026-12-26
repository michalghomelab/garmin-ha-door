# garmin-ha-door: design

Status: draft for the owner's approval (2026-12-26), builder check done. Working log of how we got here: `docs/NOTES.md`.

## Intent

The owner wants to open and lock the front door from his Garmin Forerunner 955 with as little fuss as
possible, including when the phone is not with him (e.g. back from a run, standing at the door at home).
Ready-made Home Assistant watch apps either annoyed him (Home Control: a message floating on top;
house-of-abbey: too complicated to set up) or cannot work without the phone (HA Remote). So: a tiny,
single-purpose app that looks the way he wants.

## Goals

- One screen, two actions: open (top half) and lock (bottom half).
- Opening needs a deliberate second tap on a confirmation bubble; locking is one tap.
- Works through the phone (Bluetooth, Garmin Connect) and, when the phone is not connected, over the
  watch's own Wi-Fi.
- Clear feedback: the owner always knows whether the command reached Home Assistant.
- Settings (HA URL, token, the two entities) editable in the Garmin Connect phone app.

## Non-goals

- No lock state display. The Danalock's reported state is unreliable (it loses calibration), so the app
  never shows "locked/unlocked", it only sends commands.
- No other devices (lights, climate...). HA Remote already covers those on the owner's watch.
- No public store release, no other watch models, no translations. FR955 only, private beta.
- No PIN on the watch (the confirmation bubble is the safety step).

## Anti-goals (would make it a failure even if it technically works)

- The door opening from an accidental touch (sleeve, wrist bump, a stray tap on the bubble's area while
  dismissing it).
- A silent failure: tapping and not knowing whether anything happened.
- Text clutter on the main screen. Icons only.

## Constraints

- Device: Forerunner 955, round 260x260 px MIP display, 64-colour palette (each channel 00/55/AA/FF),
  touchscreen + 5 buttons. Connect IQ SDK 9.3.1 (already installed in the Docker toolchain).
- Observed on the real FR955: a screen tap also fires `onSelect` even when `onTap` returns true
  (`NOTES.md`, "Watch quirks"). Never bind different actions to `onTap` and `onSelect`.
- Home Assistant: `https://ha.example.com` (valid Let's Encrypt cert, ECDSA, Caddy). Proven by the
  spike: both the phone path and the Wi-Fi sync path complete TLS and get HTTP responses.
- Token: a long-lived token of the dedicated non-admin HA user `Garmin955`. HA has no per-entity
  permissions; this token can control anything a non-admin can. Never commit it; it only ever lives in
  the watch app settings.
- Repo text, code and commits in English. UI has no text except error codes; the sync-screen message is
  Polish ("Otwieram drzwi" / "Zamykam drzwi").
- Toolchain only through Docker (`docker compose run --rm -T ciq ...`); nothing Java/SDK installed on the
  Mac. Garmin login runs natively (2FA, OAuth on localhost), already done; token in `~/.Garmin`.
- Developer key `~/.config/garmin-ha-door/developer_key.der` must be kept: the store rejects uploads
  signed with a different key.

## Approaches considered

**Distribution**
1. Sideload `.prg` over USB/MTP: no store account steps, but no phone settings at all (URL, token,
   entities would be baked into the build; changing the token = rebuild + copy).
2. **Private beta in the Connect IQ store (chosen):** visible only on the owner's account, installs like a
   normal app, settings editable in Garmin Connect (Garmin's docs: beta apps exist exactly to test app
   settings in production). Costs a one-time developer-account step and an upload per release.
3. Public store release: review, support burden, nothing gained. Rejected.

**Network path**
1. Phone only: simplest, but fails exactly in the "no phone" case the owner asked for.
2. Wi-Fi only (sync mode every time): works at home, but slower and power hungry, and useless away from
   known Wi-Fi.
3. **Phone first, automatic Wi-Fi fallback (chosen, owner accepted as default):** use the phone when it is
   connected; when it is not (or the request fails with a Bluetooth-unavailable error), start the Wi-Fi
   sync without asking.

**Drawing**
1. Pre-rendered full-screen bitmaps: pixel-exact, but heavy on memory and every state is a separate image.
2. **Shapes with `Dc` primitives, icons as small PNG bitmaps (chosen):** the half shapes, outlines, rings
   and spinner are computed from the same geometry as the mockups (`docs/mockups/gen_confirm.py`
   `half_path`), icons are Lucide SVGs rasterised to PNG at build time. Light and flexible for the
   countdown/spinner animation.

## The design the owner decided

All visuals: `docs/mockups/` (open the HTML files).

- **Main screen** (`colors.html` → G6, `confirm.html` → "Ekran główny"): black background, two inner
  semicircles inset 6 px from the bezel, 8 px gap between them, both ends of each flat cut rounded with
  radius 18 px. Top half `#550055` (plum) with a white Lucide `lock-open` outline icon; bottom half
  `#005500` (bottle green) with a white Lucide `lock` icon. Icons ~68 px, centred ~56 px above/below the
  centre line. No text.
- **Confirmation bubble** (`bubble.html` → V1b): the halves fade to 3 px outlines in their colours; a
  plum (`#550055`) disc of radius ~64 px with a 3 px white rim sits in the centre with a white
  `lock-open` icon; a lilac (`#AA55FF`) 7 px countdown ring of radius ~78 px shrinks clockwise from
  12 o'clock. Tap on the disc = open. Tap anywhere else = cancel. Ring runs out = cancel.
- **Lock**: tap on the bottom half sends the lock command at once (no bubble).
- **Result states**, shown in the half that was used (`confirm.html`): sending = spinner in place of the
  icon (phone path); done = check icon + a short vibration; error = cross icon + the error code underneath
  (e.g. `-104`, `401`). After ~3 s the half returns to its normal icon.
- **Wi-Fi path**: the system sync screen replaces the "sending" state (only its message text can be set);
  when the app regains control it shows done/error in the right half.

## Behaviour decided

- Command = `POST {url}/api/services/button/press` with JSON `{"entity_id": "<entity>"}` and header
  `Authorization: Bearer <token>`. Success = HTTP 200.
- Settings (Garmin Connect): HA URL (e.g. `https://ha.example.com`), token, open entity, lock entity.
- Home Assistant side (done 2026-12-26): template **buttons** (button entities, not locks) on the Danalock
  device: `button.przedpokoj_dom_otworz` ("Otwórz", press → `lock.unlock`) and
  `button.przedpokoj_dom_zamknij` ("Zamknij", press → `lock.lock`), both targeting
  `lock.danalock_ble_3976b77a46cc_lock`, not exposed to Assist. The template locks made for HA Remote
  stay. Any further HA change needs the owner's go-ahead at the moment it is made.
- **No dummy test button** (owner's decision): development tests use the real buttons, so every "open"
  test really unlocks the door. Tests on the watch are run by the owner.
- **Development builds** (owner's decision): sideloaded dev builds take URL, token and the two entity ids
  as property defaults from a local, gitignored file the owner fills in himself (Claude never reads it).
  The release/beta build ships with empty defaults and is configured in Garmin Connect. The owner rotates
  the Garmin955 token after development.

## Calls I made (owner can overrule)

- Bubble timeout 5 s; result shown ~3 s.
- Touch only in v1; physical buttons do nothing in the main screen except BACK (exit). Revisit for
  gloves in winter.
- An HTTP 200 whose body is an empty list counts as an error (`?` code). Verified in the HA 2026.12.3
  source: `api/__init__.py` (`APIDomainServicesView`) calls the service with `blocking=True` and returns
  the states changed under the call's context; `button/entity.py` `_async_press_action` writes the
  button's new state (press timestamp) under that context before running the press action. So a real
  button always appears in the list; an unknown entity gives `[]` (or a 400).
- The REST call blocks until the button's press action finishes, i.e. until `lock.unlock`/`lock.lock` on
  the Danalock returns (history: ~1-6 s over the BLE proxy). "Done" therefore means the lock command
  completed, not just "HA received it". The spinner covers the wait.
- Fallback trigger (safety first): `phoneConnected == false` → Wi-Fi directly. Phone request failing
  with `BLE_CONNECTION_UNAVAILABLE` (-104, the request never left the watch) → Wi-Fi once, for both
  actions. `BLE_HOST_TIMEOUT` (-2) or any timeout → for **lock** retry once over Wi-Fi (harmless); for
  **open** show the error and do NOT retry, because the first command may already have reached HA and a
  second unlock nobody asked for is exactly the anti-goal. Any other error is shown, no retry.
- One command at a time: taps while a command is in flight are ignored.
- App type stays `watch-app` for v1 (it lives in the activities list). Getting it into the controls menu
  or a hotkey is a later step (`NOTES.md`, "Later").

## Left to the builder

- Module/file layout, class names, how geometry is ported to Monkey C (polygon approximation, point
  count, anti-aliasing if the device supports it).
- Spinner and ring animation mechanics (timer rate, redraw strategy) within MIP limits.
- Icon rasterisation tooling inside the Docker image.
- Test approach: pure logic (geometry, request building, error mapping, fallback decision) as Monkey C
  unit tests; whether the simulator runs in Docker (Linux simulator is x86_64, the Mac is arm64) or the
  owner's Mac. Final acceptance is always on the real watch.
- Settings field types (e.g. whether the token field can be a password-type field).
