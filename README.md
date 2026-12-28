# Sundown Wardens — Prototype 0.7

Godot 4.8 • Isometric 3D • Original strategy / tower-defense prototype.

## New in 0.7 — World & Siege Foundation
- The battlefield is divided visually into the settlement, central fortification line and monster wilderness.
- The settlement core is positioned behind the defensive line.
- A continuous central stone wall is built into the map, with a main gate opening.
- Enemy routes now originate in the wilderness and use AStarGrid2D to find a route through the gate corridor toward the settlement.
- Enemies stop at the main gate and damage it over time. When its 450 HP reaches zero, the gate visual is removed and the breach becomes passable.
- The gate can be repaired from the HUD for 30 wood and 25 stone, restoring up to 180 HP per repair.
- Gate health is included in save data. Older 0.6 saves default to a fully repaired gate.
- Normal building placement is restricted to the settlement side of the defensive line.

## Existing prototype systems
- Isometric 3D construction with watchtowers, archer towers, ballista towers, lumber camps, quarries and player-placed wall pieces.
- Wood, stone and gold resources, production, upgrades, selling and refunds.
- Enemy waves with raiders, runners and brutes; towers fire visible projectiles.
- Main menu, settings, pause, simulation speed controls and save/load.

## Current siege limitations
- The central wall segments are currently static map geometry; only the main gate has health and a repair/breach cycle.
- Individual wall-segment damage, multiple gates, alternate breach points, garrisons, patrols and attacks on economic buildings are not implemented yet.
- Player-placed wall pieces are still construction objects and do not yet alter AStarGrid2D navigation.
- This remains a prototype rather than a complete campaign or production-ready game.

## Validation
- The GitHub project structure has been repaired on the `development` branch: the configured main scene and its script now exist at the paths referenced by `project.godot` and `main.tscn`.
- Changes have not been runtime-tested in Godot in this environment. Open the project in Godot 4.8 and report parser/runtime errors before treating this milestone as verified.

## Controls
WASD/arrows move camera; mouse wheel zoom; click build button then ground to place; click structure to select; Upgrade selected; Sell selected; Esc pause/cancel. Speed x1–x5 controls simulation.
