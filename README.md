# Demon King Dad Survivors

A Windows-focused survivors-like action game in Godot 4.7.2 based on Pangu Chaos's novel *Demon King Dad* (《魔王奶爸》).

## Project planning

- Version 1.0 scope: `docs/V1.0_SCOPE.md`
- Active gameplay slice (Slice 06): `docs/V1.0_SLICE_06.md`
- Completed historical slices: `docs/V1.0_SLICE_05.md`, `docs/V1.0_SLICE_04.md`, `docs/V1.0_SLICE_03.md`, `docs/V1.0_SLICE_02.md`, `docs/V1.0_SLICE_01.md`
- Current prototype assumptions: `docs/PROTOTYPE_DESIGN.md`
- Project direction and background: `docs/PROJECT_BACKGROUND.md`

## Run

Double-click `open_godot_editor.cmd` or open this folder in Godot 4.7.2 (`E:\DevTools\Godot\4.7.2\godot.exe`) and run the project.
- Move: `WASD` / Arrow Keys
- Active Snow-Step Dash & Perfect-Dodge Counter (`刹那见切`): `Space` / `Shift` / `Right Mouse Button`
- Upgrade Card Selection & Reroll: `[1]` `[2]` `[3]` to pick, `[R]` to reroll
- Toggle Procedural SFX & BGM Mute: `[M]`

## Verification and remote showcase recording

- Headless Slice 06 verification: `E:\DevTools\Godot\4.7.2\godot_console.exe --headless --path . --script res://tools/verify_slice_06.gd`
- Rasterize code-authored Boss SVGs via Godot ThorVG: `E:\DevTools\Godot\4.7.2\godot_console.exe --headless --path . --script res://tools/rasterize_boss_svgs.gd`
- Record MP4 showcase (with frame-accurate procedural audio) and publish to `gh-pages`: `powershell -ExecutionPolicy Bypass -File .\tools\publish_media.ps1 -SliceId slice-06 -Frames 1050 -PublishGhPages`
- Sync review column to local `BLOG` repo and deploy: `powershell -ExecutionPolicy Bypass -File .\tools\sync_blog.ps1`

## Current gameplay features (Slice 06)

- **Active Snow-Step Dash & Perfect-Dodge Counter (`踏雪瞬步 · 刹那见切`)**: High-skill `Space / Shift / Right-Click` dash with afterimage trails and i-frames; dashing through incoming enemy lunges or projectiles slices nearby bullets, unleashes a radial counter-slash, refunds ~50% dash cooldown, and drops bonus XP.
- **3 Dual-Track Synergy Evolutions (`六剑 × 暗灭 双途共鸣奥义`) & Upgrade Rerolls**: Combine Six-Swords and Anmie-Hells skills (`Lv.2+`) to awaken weapon-transforming evolutions (*虚无噬月*, *血狱剑网*, *黑岚断界*), complete with live synergy recipe hints on upgrade cards, `[R]` Reroll charges, and a bottom-left Equipped Build Dock.
- **Battlefield Risk-Reward Objectives & Climax Wave Surges**: Elite Wardens drop glowing **Relic Chests (`暗灭遗匣`)** with full-map XP gem vacuuming; periodic **Chain Trial Shrines (`锁链试炼阵`)** reward holding dangerous ground with free upgrades & bonus essence; synchronized **Wave Surge Events (`群狼合围 / 猎杀突袭队`)** and crisp crimson charger telegraph corridors drive moment-to-moment combat peaks.
- **Zero-Dependency Procedural Synth Audio Engine (`SoundManager`)**: Pure GDScript 16-bit PCM synthesis for rising-pitch XP gem chimes, sword slashes, katana perfect-dodge clangs, evolution fanfares, war-horns, and a looping dark-fantasy D-minor synth battle pulse (`[M]` to mute).
- **High-Res《风色幻想》Character Portraits (8/10 Painter Originals + 2 SVG Bosses)**: Transparent `480×640` portrait roster (`res://assets/portraits/`) featuring 8《风色幻想》painter originals (Baichi + 2 state variants, Baby Bread, Teen Bread, Hallelujah, Principal Kanpa, King's Warrior, Frost Warden, and Black Drake) plus 2 code-authored SVG Bosses (`assets/portraits/svg/*.svg`).
- **4-Beat Frameless Tachie Story Stage, Thematic Terrain Resonance & Dual-Track Meta Hall**: `296×395` visual-novel story cutscenes (`intro / mid / pre_boss / victory`), live battle banter toasts, sword-triggered Terrain Pillar elemental shockwaves, 4 adjustable difficulty tiers, and persistent `user://demon_king_dad_save.json` progression.
