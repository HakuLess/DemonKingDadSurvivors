# Demon King Dad Survivors

A small Godot prototype for the Windows-focused survivors-like game described in `docs/PROJECT_BACKGROUND.md`.

## Project planning

- Version 1.0 scope: `docs/V1.0_SCOPE.md`
- Active gameplay slice: `docs/V1.0_SLICE_01.md`
- Current prototype assumptions: `docs/PROTOTYPE_DESIGN.md`
- Project direction and background: `docs/PROJECT_BACKGROUND.md`

## Run

Double-click `open_godot_editor.cmd` or open this folder in Godot 4.7.2 and run the project. The current local editor is at `E:\DevTools\Godot\4.7.2\godot.exe`. The project uses GDScript and the standard Godot build.

Godot runs in self-contained mode. Its editor data, settings, cache, and Windows x64 export templates are stored under `E:\DevTools\Godot\4.7.2\editor_data`.

## Verification and remote showcase recording

- Headless Slice 01 verification: `E:\DevTools\Godot\4.7.2\godot_console.exe --headless --path . --script res://tools/verify_slice_01.gd`
- Record MP4 showcase (and optionally publish to `gh-pages`): `powershell -ExecutionPolicy Bypass -File .\tools\publish_media.ps1 -SliceId slice-01 -PublishGhPages`

## Prototype controls and loop

- Move with WASD or the arrow keys.
- The basic projectile automatically targets the nearest enemy in range.
- The automatic “夏岚” sword skill hits nearby enemies; its cooldown is shown in the HUD.
- Orange charger enemies telegraph their dash direction before charging.
- Collect dropped experience, then choose one of three upgrades.
- Survive for three minutes to win; health reaching zero ends the run.
- Press Escape to pause or resume.

The top-down view, projectile attack, three-minute run, and primitive artwork are temporary prototype assumptions. They are collected in `docs/PROTOTYPE_DESIGN.md` so they can be changed after playtesting.
