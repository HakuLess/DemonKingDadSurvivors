# Demon King Dad Survivors

A Windows-focused survivors-like action game in Godot 4.7.2 based on Pangu Chaos's novel *Demon King Dad* (《魔王奶爸》).

## Project planning

- Version 1.0 scope: `docs/V1.0_SCOPE.md`
- Active gameplay slice (Slice 05): `docs/V1.0_SLICE_05.md`
- Completed historical slices: `docs/V1.0_SLICE_04.md`, `docs/V1.0_SLICE_03.md`, `docs/V1.0_SLICE_02.md`, `docs/V1.0_SLICE_01.md`
- Current prototype assumptions: `docs/PROTOTYPE_DESIGN.md`
- Project direction and background: `docs/PROJECT_BACKGROUND.md`

## Run

Double-click `open_godot_editor.cmd` or open this folder in Godot 4.7.2 (`E:\DevTools\Godot\4.7.2\godot.exe`) and run the project.

## Verification and remote showcase recording

- Headless Slice 05 verification: `E:\DevTools\Godot\4.7.2\godot_console.exe --headless --path . --script res://tools/verify_slice_05.gd`
- Rasterize code-authored Boss SVGs via Godot ThorVG: `E:\DevTools\Godot\4.7.2\godot_console.exe --headless --path . --script res://tools/rasterize_boss_svgs.gd`
- Record MP4 showcase and publish to `gh-pages`: `powershell -ExecutionPolicy Bypass -File .\tools\publish_media.ps1 -SliceId slice-05 -Frames 990 -PublishGhPages`
- Sync review column to local `BLOG` repo and deploy: `powershell -ExecutionPolicy Bypass -File .\tools\sync_blog.ps1`

## Current gameplay features (Slice 05)

- **High-Res《风色幻想》Character Portraits & Code-Rendered SVG Bosses**: 10-character transparent `480×640` portrait roster (`res://assets/portraits/`) combining 6《风色幻想》painter portraits (with Baichi Nebula Right Eye & battle-damaged variants) and 4 code-authored multi-layer SVG + ThorVG + painterly shader Boss portraits (`assets/portraits/svg/*.svg`).
- **4-Beat Frameless Tachie Story Stage & Live Battle Banter**: Large `296×395` frameless standing portraits across `intro / mid / pre_boss / victory` story beats, plus non-pausing mid-combat tactical banter toasts on Elite arrival, Boss Phase 2 enrage, and Terrain Resonance.
- **Dynamic Full-Body Protagonist &Combat Hit-Feel**: Animated `46×54px` Baichi combat character with year-aware Little Bread companion (Years 1–4 baby swaddle vs. Years 5–18 Creation-Staff emerald spirit ward), alternating Anmie crescent slash arcs, projectile ribbon trails, directional sword-cut gashes, micro hit-stop, shatter shards, ground scars, and a dynamic Combo Slash Counter.
- **Thematic Battlefields & Sword-Terrain Resonance**: Environmental ground landmarks and redesigned 3D-styled tactical pillars (`TerrainPillar`) that unleash themed elemental shockwaves (*寒霜剑鸣 / 熔脉震爆 / 断碑怨鸣 / 剑冢齐鸣 / 神坛裂震*) when struck by player sword skills.
- **Bespoke Enemy/Boss Silhouettes & Distinct Physical Colliders**: Separate `CapsuleShape2D`, oriented horizontal `CapsuleShape2D`, `RectangleShape2D`, and `CircleShape2D` hitboxes across all 5 regular/elite archetypes and 5 Stage Bosses.
- **4-Tier Adjustable Difficulty & Defeat Retreat Flow**: Persistent difficulty tiers (*轻松护崽 / 标准历练 / 残酷宿命 / 魔帝绝境*), world-space under-foot player health bar, crimson hurt vignette feedback, and a full defeat retreat result screen with consolation essence and instant difficulty switching.
- **Dual-Track Progression (Six Swords × Anmie Six Hells)**: Persistent meta-progression hall (`user://demon_king_dad_save.json`) plus horizontal 3-card in-run upgrades covering all six human sword forms (*殇、虫鸣、夏岚、恋、落叶、月之扉*) and Anmie's six hells.
