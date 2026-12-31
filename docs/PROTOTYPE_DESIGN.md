# Playable prototype assumptions

This first implementation turns the broad loop in `PROJECT_BACKGROUND.md` into a short playable test. These choices are temporary and exist to make the core loop testable; they are not final design decisions.

## Current prototype

- 2D top-down arena with keyboard movement.
- The player automatically fires at the nearest enemy in range.
- Enemies approach the player and deal contact damage.
- Defeated enemies drop experience; collecting enough pauses the run for a choice of three upgrades.
- A three-minute survival timer provides a clear win condition; losing all health is the failure condition.
- Shapes and colors stand in for characters, effects, and the arena.

## Questions to revisit after playtesting

- Does top-down movement fit the intended character and tone?
- Is nearest-target auto-fire satisfying, and should attacks have more player input?
- Is three minutes long enough to judge the loop?
- Do the enemy pressure curve, contact damage, and upgrade pace feel fair?
- Which original visual and audio assets should replace the placeholders?
