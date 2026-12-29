# garmin-ha-door

A tiny Connect IQ watch app for round Garmin touchscreen watches that opens and
locks the front door through Home Assistant, over the phone or, without it, over the
watch's own Wi-Fi.

| Glance | Main screen | Confirm opening | Sending | Done | Error | No answer |
|---|---|---|---|---|---|---|
| ![](docs/screenshots/glance.png) | ![](docs/screenshots/main.png) | ![](docs/screenshots/confirm.png) | ![](docs/screenshots/sending.png) | ![](docs/screenshots/done.png) | ![](docs/screenshots/error.png) | ![](docs/screenshots/unsure.png) |

## Supported watches

The 63 round watches with a touchscreen, glances and Connect IQ sync (listed in
`app/manifest.xml`), among them the fēnix 7, 8 and 9, epix (Gen 2), Forerunner 165,
265, 570, 955, 965 and 970, Venu 2, 3 and 4, and vívoactive 5 and 6.

Only the Forerunner 955 is tested on a real watch. The other screen sizes
(240-466 px) are checked in the simulator, one watch per size. Watches without
Wi-Fi or LTE work over the phone only.

Not supported: round watches without a touchscreen (e.g. fēnix 6, Forerunner 245 and
255), because the app has no button controls, and older touch models without glances
(e.g. the first Venu, vívoactive 4).

## How it works

- It lives in the glance loop (the widgets list under DOWN on the watch face) as
  a row with its name and the two padlocks; selecting the row opens the main
  screen. It is also in the apps list.
- Top half opens, bottom half locks. Opening asks for confirmation: tap the disc
  within 5 seconds (taps in its first half second are ignored, so a double tap
  cannot open); a tap anywhere else, or the countdown running out, cancels.
  Locking is one tap. Touch only; BACK exits.
- A command is `POST {url}/api/services/button/press` with
  `{"entity_id": "<button>"}` and the configured token. It counts as done only
  when Home Assistant answers 200 with the list of changed states, which happens
  after the button's press action (here: the lock command) has finished.
- The phone (Bluetooth, Garmin Connect) is used when connected. Otherwise the app
  starts a Connect IQ "sync" (system screen `Sending over Wi-Fi`), the watch
  brings up its own Wi-Fi and sends the same request; since the system restarts the app for that, the command and its
  result are handed over through the app's storage. If the phone path fails
  because Bluetooth is unavailable, the Wi-Fi path is tried once. After a timeout only the lock command is retried over
  Wi-Fi; opening is never sent twice. A watch without Wi-Fi shows `No phone` at once.
- Result: a check and a short vibration, or a cross with a code: an HTTP status
  (e.g. `401`), a Connect IQ error (e.g. `-1003` sync cancelled), `No phone` (the
  phone is not connected and there is no Wi-Fi to use instead) or `cfg` (settings missing, the URL is not `https://`, or HA answered
  200 but nothing changed, e.g. a wrong entity id).
- A question mark instead of the cross means that no answer came back (`-2`, `-3`,
  `-300`, `-1004`, or `t/o`: nothing within 60 s per attempt; the Wi-Fi fallback gets
  its own 60 s). The command may have reached the door: check it. A `500` means
  Home Assistant ran the button and the lock command failed; with the Danalock
  this happens when the lock does not confirm within its integration's 10 s
  (it may still finish moving).
- The app never shows the lock's state: it only sends commands.

Design and decisions: `docs/superpowers/specs/2026-12-26-garmin-ha-door-design.md`,
working log: `docs/NOTES.md`, mockups: `docs/mockups/`.

## Home Assistant side

- Two template buttons, one pressing `lock.unlock` and one pressing `lock.lock`
  on the lock entity. Keep them out of Assist.
- A dedicated non-admin user with a long-lived access token for the watch. Home
  Assistant has no per-entity permissions, so the token can control anything a
  non-admin user can; it can be revoked on its own.

## Settings (Garmin Connect)

Home Assistant URL (e.g. `https://homeassistant.example`; a trailing `/` or `/api`
is fine), the token, the button entity for opening and the one for locking.
Values are trimmed, so a pasted trailing space does no harm.

## Development

Everything runs in Docker (OrbStack on Apple silicon); nothing Java or SDK
related is installed on the host.

- `ciq` image (`Dockerfile`): JDK, [connect-iq-sdk-manager-cli][cli], `rsvg-convert`.
- `sim` image (`docker/sim.Dockerfile`): the SDK's Linux simulator, linux/amd64
  under Rosetta, with Xvfb.
- The SDK, device files and the Garmin login live in `~/.Garmin` (bind mounted).
  The developer key lives in `~/.config/garmin-ha-door/developer_key.der`; keep
  it, the store rejects updates signed with another key.

One-time setup: log in natively on the host (the OAuth callback listens on
localhost, which a container cannot receive), without `GARMIN_USERNAME` or
`GARMIN_PASSWORD` set, then pick the SDK and device in the container:

```sh
connect-iq-sdk-manager login
docker compose run --rm ciq connect-iq-sdk-manager sdk set 9.3.1
docker compose run --rm ciq connect-iq-sdk-manager device download -m app/manifest.xml
docker compose run --rm ciq connect-iq-sdk-manager device download --include-fonts \
  -d fr955,fenix7s,fenix7x,fr265s,fr165,epix2,fr965,fenix9pro51mm   # one per screen size
```

Everyday commands:

```sh
docker compose run --rm -T ciq tools/build.sh release   # bin/garmin-ha-door.prg (empty settings)
docker compose run --rm -T ciq tools/build.sh test && \
  docker compose run --rm -T sim tools/test.sh          # unit tests in the simulator
docker compose run --rm -T sim tools/sim-shot.sh bin/garmin-ha-door.prg bin/main.png
docker compose run --rm -T ciq tools/icons.sh           # re-render icons for all screen sizes

# another watch: build for it, then pass it to the screenshot script
docker compose run --rm -T ciq tools/build.sh release fr965
docker compose run --rm -T -e DEVICE=fr965 sim tools/sim-shot.sh bin/garmin-ha-door-fr965.prg bin/fr965.png
```

The layout is designed on 260x260 and scaled by `Geometry.px()`; icons are rendered
per screen size into `app/resources-round-*`. Compile in the `ciq` container only: the
compiler takes minutes in the emulated `sim` one.

The simulator needs the device fonts (`--include-fonts`, or any text drawing crashes
it). Clicks on the watch screen reach the app (top half `130,60`, bottom `130,200`
for `sim-shot.sh`, on every screen size); see `docs/NOTES.md`, "Simulator limits".

### Dev build on the watch

A sideloaded app has no phone settings, so a dev build bakes them in:

```sh
mkdir -p app/local && cp app/resources-release/properties.xml app/local/
# fill in the four values in app/local/properties.xml
docker compose run --rm -T ciq monkeyc -f app/dev.jungle -d fr955 -w \
  -y /keys/developer_key.der -o bin/garmin-ha-door-dev.prg
```

Copy `bin/garmin-ha-door-dev.prg` to `GARMIN/APPS` on the watch (MTP).
`app/local/` and the dev prg contain the token: they are gitignored, never share
them, and never run the dev build in the simulator (its taps would act on the
real door).

## Release

```sh
docker compose run --rm -T ciq tools/build.sh iq        # bin/garmin-ha-door.iq
```

Upload the `.iq` in the Connect IQ developer dashboard. Store texts and images
are in `docs/store/`.

- Public app: settings are edited in Garmin Connect or the Connect IQ app.
- Beta app: visible only to the developer's account. It does not show up in the
  Connect IQ phone app; open its `apps.garmin.com` link on the phone to install
  it. A beta keeps its app ID for good, so a public release needs a new `id` in
  `app/manifest.xml`.

## Languages

English is the base language; Polish strings are in `app/resources-pol`. The
watch picks the language from its own system setting.

## Credits

- Icons: [Lucide](https://lucide.dev) (ISC, see `assets/icons/LICENSE`).
- The Wi-Fi path follows the approach of
  [house-of-abbey/GarminHomeAssistant](https://github.com/house-of-abbey/GarminHomeAssistant)
  (MIT): `Communications.startSync2` plus a `SyncDelegate` that makes the request.

## License

MIT, see `LICENSE`. The Lucide icons keep their own ISC license.

[cli]: https://github.com/lindell/connect-iq-sdk-manager-cli
