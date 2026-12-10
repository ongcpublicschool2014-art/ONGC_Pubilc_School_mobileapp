# FIT Transport Crew

The Android app for FIT School's bus drivers, attenders and conductors: sign in with a mobile number and password (or an SMS OTP), see the day's trips with their stops and crew, and work with no signal. It belongs to the school ERP's Transport module.

- Design: `docs/DRIVER_APP_DESIGN.md` in the school app's repo (`ONGC_Pubilc_School`).
- Server: the `public.tr_crew_*` functions of `migrations/desktop/transport_33_driver_app.sql` (sign-in, trips), `transport_35_crew_trip_flow.sql` (the driver's trip), `transport_36_crew_riders.sql` (the roster), `transport_37_crew_requests.sql` (leave, fuel, service, alternate vehicle, my month) and `transport_39_crew_tracking.sql` (the phone as the bus's GPS), and the Edge Functions `supabase/functions/crew-otp` and `crew-upload` (photos), in the same repo.
- It follows the parent app (`ONGC_Pubilc_School_mobileapp`): Riverpod, go_router, `supabase_flutter`, the Peacock colours and fonts, the maintenance gate.

## Phase 1

Sign-in (password or OTP, the phone registered with the office), the office's starting password changed on first sign-in, the app lock (PIN or fingerprint), today's trips with their stops and crew, the phone's copy of the day with no signal, and the outbox and sync engine every later write uses.

## Phase 2: the driver's trip

On a trip (`lib/presentation/screens/trip/`):

- **Check in.**
- **Pre-trip checklist:** the school's list from Transport Setup, each item OK, Not OK (what is wrong) or N/A. A must-check item Not OK stops the start.
- **Start:** the odometer, not below the bus's last reading less the school's tolerance, and a photo of the meter.
- **End:**
  - who is still marked on the bus, by name, when there is signal;
  - the odometer, with this trip's km as you type, and a meter photo;
  - the post-trip checks ("no child is left in the bus").
- **Cancel** a trip not started, or **stop** a running one: a reason from the list and what happened.
- **Expenses:** toll, parking, puncture, ... with the bill photo.
- **SOS** (red button while a trip runs): SOS, breakdown or accident to the office, and a call to the transport in-charge.

Everything is saved on the phone first and shows at once (`TripOverlay` lays the waiting writes over the trips). It goes to the server in order when there is signal. Photos are made 200 KB or smaller, kept in the `Photos` table, and uploaded just before the write that needs them (`crew-upload`, then a signed upload). The phone checks the server's rules first (`TripRules`). A write the server refuses shows on the trip with its reason, and Fix or Remove.

## Phase 3: the attender's roster

Riders on a trip (`lib/presentation/screens/trip/roster_screen.dart`, for any role; on a small van the driver is the attender too):

- The trip's students and staff (two tabs), stop by stop in the order the bus calls. They come with the day's trips, so the roster works with no signal.
- **One tap** boards a rider; on a drop a second tap is "got off at their stop". **Holding** one (or tapping one already marked) offers the rest: absent, no-show, parent pickup, returned to school (nobody at the stop), and at the drop who took the child (name and relation, both optional).
- **All boarded at school** (a drop): everyone not marked yet, ticked; untick who did not come. **All got off at school** (a running pickup).
- **Arrived** at a stop while the trip runs (shown on every bus until GPS detects stops).
- **Add a rider** (`extra_rider_screen.dart`): a student enrolled for another bus, or one not enrolled for the bus, as the school allows (Transport Setup). Search by name or admission number (it needs signal), then their stop and why; "On the bus now" marks them boarded too. The phone names the new rider by the write's uuid until the server gives their place.
- The **end** is refused while anyone is marked on the bus, by name, from the phone's own roster (and the server's check when there is signal).

Marks keep the phone's time: the server skips a mark older than the rider's last one, so a mark sent late does not undo a newer one from another phone or the office.

## Phase 4: my work

The **My work** tab (`lib/presentation/screens/records/`), answered by the office in the desktop's Transport → Crew Requests:

- **Leave:** the days (a half day is one day), the kind, why. It waits for the office; withdraw it while it waits. Approved or rejected, it says so with the office's words.
- **Fuel:** the bus (theirs first), the day, litres and rate (the amount follows; a different amount is said, not refused), the reading (not below the bus's last one), payment, full tank, bill and meter photos. The office checks it.
- **Vehicle service:** report a problem (what is wrong, a photo), then follow it up: in the workshop (ready by when), done (the cost, the bill) or cancelled. Or record a service done (when, the reading, the workshop, the cost, the next one due, days off the road, the bill).
- **Alternate vehicle:** the bus off the road, the days (31 at most), which of its trips (none: all), why. Approved, it says which bus runs instead and how many trips changed; the trip card then shows "Alternate vehicle today".
- **My month:** km driven and trips done, km by month, the trips, expenses and what the office decided, documents and their expiry dates (red at 30 days or less). It needs signal the first time; the phone keeps each month it showed.

All of it is written as the trips are: kept on the phone, shown at once (`RecordsOverlay`), sent in order when there is signal, and what the server refuses shows with Remove or Send again.

## Phase 5 (this version): the phone as the bus's GPS, notifications, Tamil, release

- **The bus's position** (`lib/core/services/gps_service.dart`, `lib/presentation/providers/tracking_providers.dart`): on a bus Vehicles says the driver's phone follows (MOBILE_GPS), while a trip runs and this crew member drives it, the phone keeps a position every Transport Setup's GPS interval (with the battery level), through Android's foreground service and its notification, the screen locked too. They wait on the phone (`GpsPings`) and go in batches of 50 (`tr_crew_gps_pings`), after the trip's start has gone. It stops by itself at the end and follows nothing at any other time; a tracker's bus or a bus nobody follows is never followed by the phone. The trip says "Sharing the bus's position", or that the location is off or not allowed, with the way to fix it. The server marks the stops the bus reaches, so "Arrived" shows only on a bus nobody follows.
- **What the office decided** (`lib/data/repositories/decision_watcher.dart`): leave approved or not (or an approved one taken back, from the desktop's Daily Trips, Staff Leave; the leave then says "Taken back by the office"), an expense approved, rejected or paid, a fuel or service entry not accepted, an alternate vehicle approved or not, one of today's trips on another bus or cancelled: a notification on the phone (awesome_notifications, no Firebase), within 10 minutes while the app is open, and from the background task every 15 minutes.
- **Tamil** (`lib/l10n/app_ta.arb`): every text. Settings, Language: English or தமிழ்; the phone keeps the choice.
- **Updates** (`lib/core/services/update_service.dart`): the app reads `app-updates/latest-crew-android.json` of its project and offers a newer version once per start (Settings, Check for updates, at once), downloads it and opens Android's installer.
- **Hardening**: no cloud backup or device transfer of the app's data, https only, the release APK shrunk and obfuscated (R8, `--obfuscate`), signed with the school's own key; the session, trips and positions are cleared on signing out.

## Run it

```
flutter run                    # on an Android phone with USB debugging on
```

The app talks to the school's live Supabase project (`lib/config/supabase_config.dart`). Another project: `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...`.

## Release build

```
flutter build apk --release --obfuscate --split-debug-info=build/symbols
# -> build/app/outputs/flutter-apk/app-release.apk; keep build/symbols to read a crash's stack
```

It is signed with the release key named in `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`; never committed). The key on this PC is `E:\Android\keys\fit_transport_crew_release.jks`: keep a copy of it and of `key.properties` somewhere safe, as an APK signed with another key cannot update the phones. Without `key.properties` the release APK is signed with the debug key.

To put a version on the phones: raise `version:` in `pubspec.yaml` (e.g. `1.0.1+2`), build, then

```
.\tool\publish_release.ps1 -ProjectUrl https://<project>.supabase.co -Notes "What changed"   # service-role key in $env:SUPABASE_SERVICE_KEY
```

It uploads the APK to the public bucket `app-updates` and writes `latest-crew-android.json` (`-Mandatory`: the phones cannot put it off; `-CreateBucket` the first time). On GitHub, `.github/workflows/android.yml` builds the signed APK on a version tag (`v1.0.1`) with the key as repository secrets.

A crew member signs in once the office sets their app password (desktop app: Transport, Transport Staff, the phone button on their row).

## After a change

| Changed | Run |
|---|---|
| `lib/data/local/app_database.dart` (Drift tables) | `dart run build_runner build --delete-conflicting-outputs --force-jit` |
| `lib/l10n/app_en.arb` (texts; the same key in `app_ta.arb`, in Tamil) | `flutter gen-l10n` |
| A transport status list on the server | `dart run tool/gen_enums.dart` (rewrites `lib/core/enums/transport_enums.g.dart`) |

`--force-jit`: build_runner cannot precompile its script while a dependency (SQLite) has a build hook.

## Tests

```
flutter test
```

They use a fake server, camera and location, and an in-memory database:

- **Unit tests:**
  - the sync engine: order, back-off, refusals, photos uploaded before their write, and the client uuid in the row;
  - the error mapping, the stores and the trip repository;
  - the trip rules (odometer, checklist, start time), photo shrinking, and the overlay of waiting writes;
  - the roster: riders and their marks, "Arrived", a rider added on the phone, a newer mark kept;
  - my work: leave applied and withdrawn, fuel, a problem followed up by its uuid or id, a vehicle change, refused writes;
  - the bus's positions: one per interval with the battery, sent oldest first 50 at a time and a trip at a time, kept with no signal, dropped when refused for the trip or over 7 days old, held while the trip's start waits;
  - the office's decisions as notifications: the first look only remembers, then each decision once (records, expenses, a trip on another bus or cancelled), in Tamil too; the open app looking again;
  - the update: newer by version then build, the note read, https only.
- **Widget tests:**
  - sign-in, choosing a password, the router's rules and the home screen;
  - the trip: checklist before the start, start, end (who is on board, km, post-trip check), cancel, SOS, expense;
  - the roster: all boarded at school with an untick, tap and hold, "Arrived", all got off at school, the handover, the staff tab, adding a rider from the search, the end refused while a child is on the bus;
  - my work: what waits for the office, leave (needed fields, applied, withdrawn), fuel (the amount from the rate, a different amount, the reading), service (reported, to the workshop), an alternate vehicle, the month (and no signal), the alternate-vehicle banner;
  - following the bus: only a running trip of a phone-followed bus that I drive; positions kept, the end stops it and sends them; location not allowed said and tried again; no "Arrived" on a GPS bus;
  - Tamil: every text translated with the same fields; Settings switches it and the phone keeps it.
- **Flow test:** `test/flow/offline_drop_trip_test.dart`, a whole DROP trip with no signal (boarded at school, "Arrived" and the drops at each stop) that is sent in order once the signal comes back.

On Windows they need the Visual Studio Build Tools' C++ compiler (SQLite is built by a build hook); the first run takes a few minutes longer. A widget test ends with `disposeApp(t)` (test/helpers/fakes.dart), so Drift's live queries close before the test ends.

## Layout

```
lib/
  config/        routes (go_router), theme (Peacock), Supabase project
  core/          constants, enums (generated), services (crew API, session, app lock, sync engine, background sync, maintenance,
                 photos, location, GPS, notifications, update), utils (errors, formatters, trip rules)
  data/          Drift database (trips, outbox, photos, key-values, GPS positions), models (trip, checklist, rider, records),
                 repositories (trips, trip actions, overlay; records, record actions, records overlay; decisions)
  presentation/  providers (auth, trips, sync, trip, records, tracking, language, notices),
                 screens (auth, home, trip, records, settings), widgets (incl. the update dialog)
  l10n/          texts (English and Tamil)
android/         in.fitschool.crew; release signing from key.properties; R8 rules; the battery call (MainActivity)
tool/            gen_enums.dart, publish_release.ps1
.github/workflows/android.yml   the signed release APK on a version tag
test/
```
