# cheremo drive

A realistic 3D open-world Android car-driving simulator built with **Godot 4.3** and **GDScript** by **Cheremo**.

## Features

- **Realistic 3D Vehicle Physics**: `VehicleBody3D` + `VehicleWheel3D` suspension, steering damping, wheel rotation, collision detection, and distinct performance profiles across 4 vehicle classes:
  - **Cheremo Solis** (Sedan)
  - **Cheremo Atlas** (SUV)
  - **Cheremo Apex R** (Sports Car)
  - **Cheremo Titan 4x4** (Pickup Truck)
- **Engine & Automatic Transmission**:
  - `START` / `STOP` ignition system (vehicle cannot move until engine is started)
  - Automatic gearbox with `P`, `R`, `N`, `D` selector
  - Dynamic RPM & speed-reactive engine audio synthesis
- **Vehicle Systems & Cockpit**:
  - Digital speedometer, RPM meter, fuel gauge, gear indicator, odometer, seatbelt & warning lights
  - Headlights (Off / Low Beam / High Beam), Left/Right indicators, Hazard lights, Brake & Reverse lights, Horn
  - Hinged driver door & on-foot exit/re-entry
  - 3 Camera views: First-Person Cockpit (with animated steering wheel), Third-Person Rear Chase, and Exterior Cinematic
- **Open-World Environment**:
  - Connected city streets, central roundabout, outer highway loop, residential neighbourhood, gas station, parking bays, streetlights, traffic signs, moving AI traffic, Day/Night cycle, and 3D rain weather
- **6 Game Modes**:
  - Free Drive, Parking Challenges, Driving School, Traffic Mode, Time Trials, and Missions
- **Vehicle Garage**:
  - 3D turntable preview, paint color customization, unlocking, and Engine/Brakes/Handling upgrades

## Android Build Instructions

1. Install **Godot 4.3-stable** and its **4.3.stable** Android export templates.
2. Install **Android SDK** (`platform-tools`, `platforms;android-34`, `build-tools;34.0.0`) and **JDK 17**.
3. Configure a debug or release keystore in Godot Editor Settings (`export/android/debug_keystore`).
4. Export using the included `Android` preset in `export_presets.cfg`:
   ```bash
   godot --headless --export-release "Android" builds/cheremo-drive.apk
   ```

## Administrator Access

To open the hidden Administrator Login screen from the Main Menu:
1. Tap the **`cheremo drive`** title in the top-left corner **5 consecutive times** (within 1.6 seconds between taps).
2. Enter the administrator credentials:
   - **Username**: `admin`
   - **Passcode**: `cheremo2026`
3. From the Administrator Dashboard you can inspect game statistics, player progression, manage vehicles and missions, publish live announcements, and view system diagnostics.

## Asset & Dependency Licensing

- **Engine**: Godot Engine 4.3 (MIT License)
- **Audio & Textures**: Original procedural WAV audio and PNG textures generated for `cheremo drive` (Cheremo, 2026).
- **3D Models**: Procedurally constructed in GDScript using Godot primitive meshes and PBR `StandardMaterial3D`.
