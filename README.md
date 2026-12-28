# Sundown Wardens — Prototype 0.6

Godot 4.8 • Isometric 3D • Original strategy / tower-defense prototype.

## New in 0.6
- Fixed Credits/Settings menu null-node error: the Credits Back button is stored by reference rather than looked up through an unstable generated node path.
- Random maze-like enemy route generated from a saved seed for each new settlement. Route uses AStarGrid2D with randomized blocked cells and orthogonal movement; decorative wooden fence posts/rails line the route.
- Each spawned enemy follows the route snapshot assigned at spawn.
- Simulation speed controls: x1, x2, x3, x4, x5. The selected speed affects waves, enemy movement, tower cooldowns, projectile motion and resource production.
- Sell selected building: refunds 70% of base construction costs, plus 70% of level-up wood/stone investment.
- Route seed is stored in save data so the same settlement can regenerate its route when loaded.

## Gameplay design direction
The prototype is borrowing broad genre conventions—colony economy, defensive perimeters, waves, upgrades, sell/refund, speed controls and pathfinding—from strategy and tower-defense games. It is not a copy of any one commercial game's maps, UI, art, names or proprietary content.

## Important limits
- The random path is generated from a grid and visually lined with stylized fence sections; the fence visuals are currently decorative, not physics barriers.
- Built walls do not yet dynamically alter the generated route.
- This is a prototype: no full campaign, research tree, army control, hero system, tech tree, weather, or multiplayer yet.
- Not runtime-tested in Godot in this environment. Please run in Godot 4.8 and send any parser/runtime errors.

## Controls
WASD/arrows move camera; mouse wheel zoom; click build button then ground to place; click structure to select; Upgrade selected; Sell selected; Esc pause/cancel. Speed x1–x5 controls simulation.
