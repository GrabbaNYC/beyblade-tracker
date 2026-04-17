# Beyblade X Tracker

A Flutter app for tracking Beyblade X launch stats via the BX-09 BeyBattle Pass, logging match performance, and surfacing tournament meta data.

---

## Features

- **BLE Launch Tracking** — connects to the BX-09 BeyBattle Pass, reads launch power per launch, auto-starts a spin timer on each launch event
- **Spin Time** — tap "Bey Stopped" to record how long your bey spun
- **Combo Manager** — build and track your blade/disc/driver combos
- **Match Log** — log win/loss/draw results with opponent combo info
- **Stats Dashboard** — per-combo averages, charts, and trends over time
- **Meta Feed** — tournament results scraped from WBO, showing top performing combos in the current meta
- **Multi-user** — full auth, each user has their own data; combos can be shared publicly

---

## Project Structure

```
beyblade-tracker/
├── lib/
│   ├── main.dart                    # App entry point
│   ├── app.dart                     # Router + theme
│   ├── core/
│   │   ├── ble_service.dart         # BLE connection + BX-09 protocol
│   │   ├── supabase_service.dart    # All database operations
│   │   └── constants.dart           # BLE command bytes, Supabase keys
│   ├── models/                      # Combo, Launch, Match, Tournament
│   ├── features/
│   │   ├── auth/                    # Login + register screens
│   │   ├── combos/                  # Combo list, form, detail screens
│   │   ├── launch/                  # BLE launch screen + spin timer
│   │   ├── matches/                 # Match log screens
│   │   ├── meta/                    # Tournament meta + tier list
│   │   └── profile/                 # User profile + sign out
│   └── widgets/
│       ├── bottom_nav.dart          # Bottom navigation shell
│       └── launch_power_gauge.dart  # Power bar widget
├── supabase/
│   └── schema.sql                   # Full database schema + RLS policies
└── scraper/
    ├── scraper.py                   # WBO tournament scraper
    ├── requirements.txt
    └── .env.example
```

---

## Setup

### 1. Create a Supabase project

1. Go to [supabase.com](https://supabase.com) and create a new project
2. In the SQL editor, paste and run the contents of `supabase/schema.sql`
3. Copy your project URL and anon key from Project Settings → API

### 2. Configure the app

Edit `lib/core/constants.dart`:

```dart
static const String supabaseUrl = 'https://your-project.supabase.co';
static const String supabaseAnonKey = 'your-anon-key';
```

### 3. Platform permissions

**Android** — add to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.BLUETOOTH_SCAN" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
```

**iOS** — add to `ios/Runner/Info.plist`:

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Used to connect to your BeyBattle Pass</string>
<key>NSBluetoothPeripheralUsageDescription</key>
<string>Used to connect to your BeyBattle Pass</string>
```

### 4. Install and run

```bash
flutter pub get
flutter run
```

---

## Scraper Setup

The scraper runs separately and populates the `tournaments` and `tournament_results` tables.

```bash
cd scraper
cp .env.example .env
# Edit .env with your Supabase URL and SERVICE ROLE key (not anon key)

pip install -r requirements.txt
python scraper.py
```

To run on a schedule (e.g. weekly), add to cron:

```
0 3 * * 0   cd /path/to/scraper && python scraper.py >> scraper.log 2>&1
```

Or deploy on Railway / Render as a cron job.

---

## BX-09 Protocol Reference

The BeyBattle Pass communicates via BLE. BLE advertisement name: `BEYBATTLE_TOOL01`

| Command | Byte | Purpose |
|---------|------|---------|
| Header request | `0x51` | Returns max speed, launch count, page count |
| Get launch data | `0x74` | Streams all recorded launches |
| Clear data | `0x75` | Wipes stored launch history |

Data format: little-endian 2-byte integers, delivered as BLE notifications.

Credit to [BeyStats by Daniel Byomujuni](https://github.com/danielbyomujuni/BeyStats) for the reverse engineering.

---

## Dependencies

| Package | Purpose |
|---------|---------|
| `supabase_flutter` | Auth + database |
| `flutter_blue_plus` | BLE communication |
| `flutter_riverpod` | State management |
| `go_router` | Navigation |
| `fl_chart` | Stats charts |
| `google_fonts` | Typography |
