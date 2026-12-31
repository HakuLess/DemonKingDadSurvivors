# Demon King Dad Survivors

A Windows-focused survivors-like game in Godot 4.7.2 based on Pangu Chaos's novel *Demon King Dad* (《魔王奶爸》).

## Project planning

- Version 1.0 scope: `docs/V1.0_SCOPE.md`
- Active gameplay slice (Slice 03): `docs/V1.0_SLICE_03.md`
- Historical slices: `docs/V1.0_SLICE_02.md`, `docs/V1.0_SLICE_01.md`
- Current prototype assumptions: `docs/PROTOTYPE_DESIGN.md`
- Project direction and background: `docs/PROJECT_BACKGROUND.md`

## Run

Double-click `open_godot_editor.cmd` or open this folder in Godot 4.7.2 (`E:\DevTools\Godot\4.7.2\godot.exe`) and run the project.

## Verification and remote showcase recording

- Headless Slice 02 verification: `E:\DevTools\Godot\4.7.2\godot_console.exe --headless --path . --script res://tools/verify_slice_02.gd`
- Record MP4 showcase and publish to `gh-pages`: `powershell -ExecutionPolicy Bypass -File .\tools\publish_media.ps1 -SliceId slice-02 -PublishGhPages`
- Sync review column to local `BLOG` repo and deploy: `powershell -ExecutionPolicy Bypass -File .\tools\sync_blog.ps1`

## Current gameplay features (Slice 02)

- **Year 1–18 Chronicle Stage Selector**: Choose among open chronicle stages (*Year 1: Frozen Prelude*, *Year 2: Wind-Blown Sand*, *Year 18: Doomsday Countdown* preview), with pending lore years clearly marked.
- **Novel Protagonist & Skills**: Play as **白痴** (carrying baby **小面包** and wielding the blood-eyed dark sword **暗灭**), using dark-crimson crescent waves, **第一剑·殇** (speed & pierce), **第二剑·虫鸣** (orbiting phantom rapiers), and **第三剑·夏岚** (cyclone AoE slash with radial knockback).
- **Horizontal Card Level-Up UI**: Classic 3-card horizontal selection with bespoke vector `SkillIcon` artwork and `[1] [2] [3]` hotkeys.
- **5 Enemy Archetypes & Hit-Feel**: Shadow Assassins, Feral Beast Chargers, Shielded Heavy Guards, Arcane Spellcasters (ranged orbs), and Elite Wardens, backed by knockback physics, floating damage numbers, hit sparks, and camera shake.
