# Demon King Dad Survivors

A Windows-focused survivors-like action game in Godot 4.7.2 based on Pangu Chaos's novel *Demon King Dad* (《魔王奶爸》).

## Project planning

- Version 1.0 scope: `docs/V1.0_SCOPE.md`
- Active gameplay slice (Slice 04): `docs/V1.0_SLICE_04.md`
- Completed historical slices: `docs/V1.0_SLICE_03.md`, `docs/V1.0_SLICE_02.md`, `docs/V1.0_SLICE_01.md`
- Current prototype assumptions: `docs/PROTOTYPE_DESIGN.md`
- Project direction and background: `docs/PROJECT_BACKGROUND.md`

## Run

Double-click `open_godot_editor.cmd` or open this folder in Godot 4.7.2 (`E:\DevTools\Godot\4.7.2\godot.exe`) and run the project.

## Verification and remote showcase recording

- Headless Slice 04 verification: `E:\DevTools\Godot\4.7.2\godot_console.exe --headless --path . --script res://tools/verify_slice_04.gd`
- Record MP4 showcase and publish to `gh-pages`: `powershell -ExecutionPolicy Bypass -File .\tools\publish_media.ps1 -SliceId slice-04 -Frames 960 -PublishGhPages`
- Sync review column to local `BLOG` repo and deploy: `powershell -ExecutionPolicy Bypass -File .\tools\sync_blog.ps1`

## Current gameplay features (Slice 04)

- **Year 1–18 Independent Stages & Boss Battles**: Graduated stage durations (`02:30` in Year 1 up to `20:00` in Year 18), featured tactical terrain pillars and ground hazard/buff zones, and unique Year Boss battles with Phase 2 enrage at 50% HP.
- **3-Beat Visual-Novel Story Dialogues & Character Gallery**: Start-of-stage, 50% mid-stage, and pre-Boss cutscenes with left/right character bust portraits, typewriter lines, and a 10-character novel portrait gallery (`scripts/character_catalog.gd`) structured for per-character visual tuning.
- **Bespoke Enemy/Boss Silhouettes & Distinct Physical Colliders**: Separate `CapsuleShape2D`, oriented horizontal `CapsuleShape2D`, `RectangleShape2D`, and `CircleShape2D` hitboxes across all 5 regular/elite archetypes and 5 Stage Bosses.
- **4-Tier Adjustable Difficulty & Defeat Retreat Flow**: Persistent difficulty tiers (*轻松护崽 / 标准历练 / 残酷宿命 / 魔帝绝境*), world-space under-foot player health bar, crimson hurt vignette feedback, and a full defeat retreat result screen with consolation essence and instant difficulty switching.
- **Dual-Track Progression (Six Swords × Anmie Six Hells)**: Persistent meta-progression hall (`user://demon_king_dad_save.json`) plus horizontal 3-card in-run upgrades covering all six human sword forms (*殇、虫鸣、夏岚、恋、落叶、月之扉*) and Anmie's six hells.
