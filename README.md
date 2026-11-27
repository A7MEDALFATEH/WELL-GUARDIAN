# WELL GUARDIAN

**Gamified Well Completion Simulation**

Complete the well. Protect the environment. Deliver the oil.

A bilingual, offline Godot game in which you complete a drilled oil well, manage formation water and sand, verify the production flow path, bring the well online, and respond to an emergency. An animated 3D cutaway follows the same well through all 11 stages.

- **Exhibition Mode** is a guided visit with narration, simple decisions, and automatic progression through successful animations.
- **Engineering Mode** adds operating parameters, preview and production telemetry, equipment inspection, and manually paced challenges.
- **Equipment Encyclopedia** allows independent 3D inspection of 11 completion components in English and Arabic.

## Play on Windows

Download the Windows x86-64 ZIP from [GitHub Releases](https://github.com/A7MEDALFATEH/WELL-GUARDIAN/releases), extract it, and launch `WELL-GUARDIAN.exe`. The project runs offline. For editing, use the source ZIP or clone this repository.

## Open the editable project

1. Install the standard edition of [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/).
2. Import `project.godot` with Godot Project Manager and select **Edit**.
3. Press **F6** with the main scene open, or **F5** from anywhere. Open `scenes/main/main.tscn` to find the entry point.

The game uses GDScript and the Compatibility renderer. No Godot add-ons or runtime network services are required.

## Run checks

From the project folder, import assets once, then run the verification scripts.

```sh
godot --headless --editor --import --quit
godot --headless --script res://tests/engineering_test.gd
godot --headless --script res://tests/integration_test.gd
```

See [Verification report](VERIFICATION_REPORT.md) for the end-to-end checks and export status.

## Export a Windows build

Install the export templates for the editor version you use. Choose **Project → Export → Windows Desktop** to produce an x86-64 executable with its game pack embedded.

```sh
mkdir -p build
godot --headless --export-release "Windows Desktop" build/WELL-GUARDIAN.exe
```

For redistribution, include the engine and bundled font notices listed in [Asset credits](ASSET_CREDITS.md).

## Exhibition setup

Use **Settings** to switch language, toggle fullscreen and subtitles, tune audio, or select a graphics preset. Edit `resources/branding.cfg` to provide institutional and team details. An authorized logo can be imported into `assets/branding/` and referenced by its `res://` path in the configuration.

## Documentation

| File | Contents |
| --- | --- |
| [User guide](USER_GUIDE.md) | Controls, modes, bilingual UI, exhibition setup |
| [Engineering model](ENGINEERING_MODEL.md) | Equations, units, assumptions, barriers, scoring |
| [Game design document](GAME_DESIGN_DOCUMENT.md) | Sequence, decisions, visuals, project structure |
| [Verification report](VERIFICATION_REPORT.md) | Executed checks and export status |
| [Asset credits](ASSET_CREDITS.md) | Tools, fonts, procedural assets and required notices |
| [Known limitations](KNOWN_LIMITATIONS.md) | Simulation, platform, graphics, accessibility scope |

The engineering model represents a teaching scenario. Follow approved engineering and operating procedures for real wells.
