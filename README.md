# Wakelist

**Wake up to your own YouTube playlist on the TV.**
Two Flutter apps that share one codebase:

| App | Folder | Runs on | Role |
| --- | --- | --- | --- |
| **Wakelist TV** | `apps/tv_app` | Android TV / Google TV | Ambient clock, rings alarms, plays the playlist full screen, hosts the LAN API |
| **Wakelist Remote** | `apps/remote_app` | Android phone | Pairs with the TV via a 5-digit code; manages alarms (time + days of week) and the playlist |

> Working name: **Wakelist** (wake + playlist). Other options considered: *RiseReel*, *Dawnplay*, *MorningQueue*.
> The name only appears in labels and UI strings; package names are neutral (`tv_app`, `remote_app`, `shared`)
> so renaming later is cheap. Application ids are `app.wakelist.tv` and `app.wakelist.remote`
> (`android/app/build.gradle.kts`); change them before the first Play Store upload if you pick another name.

---

## Repository layout

```
tv_alarm/                       Dart pub workspace (one lockfile for everything)
├── pubspec.yaml                workspace root
├── packages/shared/            pure Dart, used by both apps
│   └── lib/src/
│       ├── core/               Result<T>, Failure types, IdGenerator
│       ├── entities/           Alarm, Weekday, PlaylistItem, UpcomingAlarm, TvInfo, TvStatus
│       ├── protocol/           ports, HTTP routes, discovery + pairing payloads, error codes
│       └── utils/              YouTube link parser, next-alarm computation
├── apps/tv_app/
│   ├── lib/
│   │   ├── core/               DI, SQLite database, platform channel, theme, D-pad widgets
│   │   └── features/
│   │       ├── alarms/         alarm storage (data + domain)
│   │       ├── playlist/       playlist storage (data + domain)
│   │       ├── pairing/        OTP + paired phones (data + domain + screens)
│   │       ├── alarm_engine/   scheduling + ringing (domain service, native scheduler, ringing screen)
│   │       ├── remote_api/     LAN HTTP API + UDP discovery (delivery layer)
│   │       └── home/           ambient clock dashboard
│   └── android/.../kotlin/app/wakelist/tv/
│       ├── MainActivity.kt     method channel, wake screen, multicast lock
│       ├── AlarmScheduler.kt   AlarmManager.setAlarmClock
│       ├── AlarmReceiver.kt    wakes the screen and opens the app when an alarm is due
│       └── BootReceiver.kt     re-arms the alarm after a reboot
└── apps/remote_app/
    ├── lib/
    │   ├── core/               DI, API client, theme, shared widgets
    │   └── features/
    │       ├── connection/     discovery, OTP pairing, saved session
    │       ├── alarms/         list, toggle, editor
    │       ├── playlist/       add (paste or Share from YouTube), reorder, remove
    │       ├── tv_control/     live status, test / stop / snooze
    │       └── home/           bottom navigation shell
    └── android/.../MainActivity.kt   device name + "Share → Wakelist" intent
```

### Architecture

Each feature follows **Clean Architecture**:

```
presentation (Cubit + pages/widgets)  →  domain (entities, repository interfaces, use cases)  ←  data (data sources, repository impls)
```

- **State management:** `flutter_bloc` Cubits only. Cubits talk to use cases, never to data sources.
- **Errors:** repositories return `Result<T>` (`Ok` / `Err(Failure)`) from `packages/shared`; nothing throws across layers.
- **DI:** `get_it` in each app's `core/di/injection.dart`.
- **The TV's HTTP API is a delivery layer**, like a UI: `ApiServer` parses requests and calls the same use cases the TV screens use.

### Storage

| App | Storage | Why |
| --- | --- | --- |
| TV | **sqflite** (`wakelist_tv.db`) | The TV is the source of truth. Alarms, an *ordered* playlist and paired phones looked up by token hash fit SQL well, with transactional reordering. Works the same on Android TV and phones. |
| Phone | **shared_preferences** | It only stores the paired TV (address + token) and its own device id; everything else is read live from the TV. |

---

## How it works

### Pairing (5-digit OTP)

1. On the TV choose **Pair phone**. A 5-digit code appears, valid for 2 minutes and refreshed automatically.
2. The phone finds the TV with a UDP broadcast (port `47801`), or you type the IP shown on the TV.
3. The phone sends the code to `POST /api/v1/pair` (port `47800`). The TV returns a random 256-bit token.

Security rules (`PairingRepositoryImpl`):

- Codes are accepted **only while the pairing screen is open on the TV**, so someone has to see the TV to pair.
- Codes are **single use** and rotate every 2 minutes.
- **5 wrong guesses** replace the code and lock pairing for 30 seconds.
- The TV stores only the **SHA-256 hash** of each token. Removing a phone on the TV (**Paired phones**) revokes it immediately.
- Every other request needs `Authorization: Bearer <token>`.

Traffic stays on your LAN over plain HTTP, so someone on the same Wi-Fi could read it. That is acceptable for alarms and a playlist, but use a network you trust.

### Ringing

- The `AlarmEngine` keeps exactly one OS alarm armed: `AlarmManager.setAlarmClock` (exact, Doze-proof). A one-second in-app clock check runs as a backup. Both paths are de-duplicated.
- When the alarm fires, `AlarmReceiver` wakes the screen and brings the app to the front. The playlist plays **in order and loops** until you stop it.
- **Stop / Snooze (10 min) / Next video** are on the TV (the first remote press reveals them, so a stray press can't dismiss the alarm) and in the phone app.
- One-time alarms (no days selected) turn themselves off after ringing. A ring auto-stops after 60 minutes.
- Videos that can't be embedded or played are skipped automatically. If the playlist is empty, the TV plays a chime.

---

## Running

Prerequisites: Flutter **3.38+** (Dart 3.10). The repo uses a pub workspace, so one `flutter pub get` at the root resolves everything.

```bash
flutter pub get

# TV: enable Developer options + Network/USB debugging on the TV first
adb connect <tv-ip>:5555
cd apps/tv_app && flutter run

# Phone
cd apps/remote_app && flutter run
```

VS Code: use the **Wakelist TV** / **Wakelist Remote** launch configurations.

For development without a TV, the Android Studio **Android TV emulator** works. For pairing from a phone emulator, use the emulator's address instead of discovery (broadcasts don't cross emulator NAT).

Tests:

```bash
(cd packages/shared && dart test)
(cd apps/tv_app && flutter test)       # alarm engine, OTP rules, end-to-end HTTP API
(cd apps/remote_app && flutter test)   # cubits, error mapping, address parsing
```

### One-time TV setup: waking up from standby

Open **Wake-up check** on the TV home screen. It shows what this TV allows and has a
**2-minute test**: start it, turn the TV off with the remote, and the TV should turn back on and play.
The phone has the same test under **TV → Wake-up test**.

The alarm reaches the screen two ways, and one is enough:

1. **Display over other apps** (opens the app directly). Many Android TV builds hide this setting:
   ```bash
   adb shell appops set app.wakelist.tv SYSTEM_ALERT_WINDOW allow
   ```
2. **Full-screen alarm notification** (the standard Android alarm-clock path). The TV asks for the
   notification permission on first launch, or:
   ```bash
   adb shell pm grant app.wakelist.tv android.permission.POST_NOTIFICATIONS
   ```

If the check is all green and the TV still does not wake up, the TV's power mode is cutting it off:

| Symptom / setup | Fix |
| --- | --- |
| "Low Power Standby" reported | Settings › System › Power & energy: turn off low-power / eco standby (name varies by brand) |
| TV turned off at the wall or with "Energy mode: Low" | Use the remote's power button; set Quick start / Instant on / Network standby on |
| Streaming box (Chromecast, Mi Box, Shield…) on a separate TV | Enable HDMI-CEC on both the box and the TV so the box can switch the TV on |
| TV wakes but shows "Can't reach YouTube" | Wi-Fi did not reconnect within 60 s of waking; the alarm falls back to a chime. Enable network standby / "Wake on Wi-Fi" |

---

## Known limitations / next steps

- **The phone only reaches the TV while the TV app process is alive.** It keeps running in the background, but Android may kill it eventually. Alarms still fire because they're armed in `AlarmManager` and survive reboots. To make the remote always reachable, move the API into a foreground service.
- **Waking from deep standby depends on the TV's power mode** (see the table above). No app can wake a TV that is fully powered off.
- **Only individual video links are supported, not whole YouTube playlist links.** Expanding a playlist link needs the YouTube Data API (API key).
- **Phone app is Android only.** Add iOS with `flutter create --platforms ios .` inside `apps/remote_app` and add `NSLocalNetworkUsageDescription` and `NSBonjourServices` to `Info.plist`.

### Before publishing to Play Store

- [ ] Final name, application ids, icons (`swift` script used to render the current icons/banner is easy to rerun)
- [ ] Release signing configs (`android/app/build.gradle.kts` currently signs release with debug keys)
- [ ] Privacy policy (the remote app sends nothing off the LAN except YouTube oEmbed lookups for titles)
- [ ] TV app: Play Console *Android TV* form factor, screenshots at 1920×1080, the 320×180 banner (already included)
- [ ] `USE_EXACT_ALARM` declaration: allowed because the app's core function is an alarm clock
- [ ] Use of YouTube is through the official embedded player (IFrame API); keep YouTube branding/ToS in mind for store listing text
