# Verification Report

## Test environment

Verification ran on 27 November 2026 in Linux with Godot 4.7.2 stable (official build `ed1daf0bf`). Graphical tests used the Compatibility renderer with Mesa llvmpipe (OpenGL 4.5) on a private X11 display. Audio routing and recording loads were checked with Godot’s Dummy driver. Runtime settings were isolated from the host account.

## Checks performed

| Check | Result | Coverage |
| --- | --- | --- |
| Godot editor import | Passed | Imported scenes, GDScript class registrations, shaders, fonts, textures and sounds. |
| Engineering model suite | 135 passed | Stage gates, equipment order and persistence, the pressure relationship, interval boundaries, direct water, gradual coning and breakthrough, water cut, sand control, packer isolation, hydraulics, ESD, oil accumulation, rank and retry behavior. |
| Normal-scene integration | 184 passed | Menu, both play modes through all 11 stages, wrong-answer recovery, model sliders, safety-valve closure and reopening, first oil, final results, restart, pause, language switch during play, all four audio buses, encyclopedia and attract screen. |
| Graphical integration | 225 passed | Playthrough coverage from the integration suite plus rendered checkpoints, window resizing at 960×540, 1280×720 and 1920×1080, and accessible widths for the menu’s presentation controls. |

The visual review included the English and Arabic menus, mirrored Arabic mission, settings, direct water and coning, safety-valve cutaway, first oil, emergency and secured-well displays, final ranking and engineering report. The equipment browser selected all eleven entries and exercised rotation, zoom, replay and cutaway controls. Escape resumed a paused mission, and a keyboard action dismissed the attract screen. Mission buttons were exercised through their Godot signals. The X11 software driver reported that it could not change VSync mode.

## Defects corrected during verification

- The engineering report now converts simulated seconds to hours before formatting the value.
- Explicit types and a supported environment configuration resolved scene compilation errors.
- The front menu fits the tested viewport sizes with compact text, responsive placement and visible language and fullscreen controls.
- The audio manager retires completed crossfades, processes pause changes once, and releases looped streams during shutdown. Headless mode checks the audio resources without starting playback.
- The integration test reacquires the interval slider after a failed perforation test rebuilds the panel, so the retry uses the live input control.

## Windows export

The Windows Desktop x86-64 preset uses the Godot 4.7.2 stable release template and embeds its resource pack in the executable. The export template was obtained from the official archive, and its ZIP CRC, length and PE header were checked. The delivered `WELL-GUARDIAN.exe` is a PE32+ GUI executable. Godot on Linux loaded the executable with `--main-pack` from outside the source directory and passed all 184 integration checks using its embedded resources. [Godot 4.7.2 release](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable)

## Remaining checks

A native Windows launch, frame-rate measurements on exhibition hardware and speaker playback levels remain to be verified. The engineering tests cover the game’s documented assumptions and equations. See `ENGINEERING_MODEL.md` for the model’s scope.

## Reproduce the tests

Run these commands from the source project directory on Linux with Godot 4.7.2. The integration suite changes game settings while it runs. Use isolated paths for both XDG directories.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
export XDG_CONFIG_HOME="$(mktemp -d)"
godot --headless --editor --path . --import
godot --headless --path . --script res://tests/engineering_test.gd
godot --headless --path . --script res://tests/integration_test.gd
```

On a system with a graphical display, omit `--headless` from the integration command to include window size checks. To save screenshots during that run, set `WELL_GUARDIAN_CAPTURE_DIR` to an existing writable directory.
