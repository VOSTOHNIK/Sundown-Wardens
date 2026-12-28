# Sundown Wardens — Prototype 1.4

Godot 4.8 • Isometric 3D • Original strategy / tower-defense prototype.

## New in 1.4 — Tactical Army, Enemy Support & Battle Relics
- Added Crossbow units: longer range and bonus damage against armored raiders, brutes and siege titans.
- Added Guardian units: a high-health frontline recruit with strong staying power.
- Increased the garrison cap from 24 to 32 troops.
- Soldiers can now be selected by clicking them. Hold Shift while clicking additional soldiers to form a group.
- Right-click the battlefield to issue move or attack-move orders. Group members receive simple formation offsets and automatically engage enemies in weapon range.
- Added five global tower target priorities: Closest, Strongest, Weakest, Fastest and Siege threats.
- Added Banner enemies from wave 3. Banners support nearby monsters by gradually regenerating their health, making them valuable targets.
- Added a battle-relic choice after clearing a wave: Ember Runes (+15% tower damage), Warden Oath (+20% army damage), or Supply Charter (+10% gold income). Claim a reward before starting the next wave.
- Wave progress, tower priority and collected relic bonuses are now stored in save files; older saves use safe defaults.
- These are prototype implementations: army pathfinding is currently direct movement rather than obstacle-aware navigation, and the battle reward pool currently contains three relics.

## New in 1.3 — Strategy HUD & Context Menus
- Replaced the large always-visible construction button grid with a categorized construction dropdown: Defenses & Towers, Economy & Industry, Military, and Traps & Obstacles.
- Added a contextual structure dropdown that displays the selected building's wood and stone cost; choosing an entry activates placement mode.
- Replaced the stacked resource text with a compact top-center resource strip for Wood, Stone, Gold, Food and Iron, plus building, army and enemy counts.
- Reworked the command panel into a scrollable strategy dock with separate construction, selected-structure, recruitment and siege sections.
- Added a unit dropdown showing recruitment costs and a dedicated Recruit button. Kept upgrade, sell, save/load, repair and simulation speed controls in the command dock.

## New in 1.2 — Kingdom & War
- Added Food and Iron resources alongside Wood, Stone and Gold. Existing saves receive 45 Food and 0 Iron when these fields are absent.
- Added Farm (+3 Food per level every 5 seconds), Iron Mine (+1 Iron per level every 5 seconds), and Market (+1 Gold per level every 5 seconds).
- Added Barracks. A Barracks is required to recruit troops.
- Added recruitable Swordsmen, Archers, Spearmen and Knights, each with different health, damage, attack range, attack interval and recruitment costs.
- Soldiers automatically attack nearby monsters within their weapon range and are saved/loaded with the settlement. The garrison is currently capped at 24 troops.
- Army upkeep consumes Food every production cycle; recruit carefully and expand food production to support a larger force.

## New in 1.1 — Castle Assault & Outer Defenses
- Enemy routes now pass through the selected breach point and continue into the settlement toward the Castle Keep, rather than ending at the inner edge of the map. Some assaults target the main gate directly; others choose a wall segment.
- The Castle Keep health is displayed separately and included in save files.
- Outer Barricades, Spike Traps and Tar Pits can be built in the wilderness outside the wall. Defensive obstacles are no longer restricted to the settlement side.
- Outer Barricades slow enemies that pass close to them; Tar Pits damage and heavily slow each enemy that crosses them once; Spike Traps deal a large one-time burst of damage to each enemy that triggers them.
- Placement rules separate inner settlement construction from outer defensive construction.

## New in 1.0 — Expanded Enemy Roster
- Armored raiders appear from wave 4: they have substantially more health and move more slowly.
- Saboteurs appear from wave 3: they move quickly and deal 2.5× damage to the targeted wall segment.
- A Siege Titan appears as the first enemy of every fifth wave from wave 5 onward. It has a large health pool, moves slowly and deals 4× wall damage.
- Existing raiders, runners and brutes remain in the roster.

## New in 0.9 — Wall Repairs
- The HUD now includes a wall repair action. Each repair costs 8 wood and 12 stone and restores up to 120 HP to the most damaged wall segment, including rebuilding a destroyed segment.

## New in 0.8 — Destructible Siege Wall
- Every central wall segment is now an independent object with 240 HP.
- The seeded siege route selects a breach target along the wall; raiders attack that segment until it is destroyed, then continue through the opening.
- Damaged wall segments visibly change color as their health falls.
- Total wall health and the current breach target are shown in the HUD.
- Wall segment health is saved and restored; saves from 0.7 and earlier restore intact wall segments by default.

## Foundation from 0.7 — World & Siege
- The battlefield is divided visually into the settlement, central fortification line and monster wilderness.
- The settlement core is positioned behind the defensive line.
- A continuous central stone wall is built into the map, with a main gate opening.
- Enemy routes originate in the wilderness and use AStarGrid2D to find a route through the selected wall breach point toward the settlement.
- The main gate remains a separate destructible objective with 450 HP and a repair option.
- The gate can be repaired from the HUD for 30 wood and 25 stone, restoring up to 180 HP per repair.
- Gate health is included in save data. Older 0.6 saves default to a fully repaired gate.
- Towers and economic buildings are restricted to the settlement side; outer barricades and traps are restricted to the wilderness side.

## Existing prototype systems
- Isometric 3D construction with watchtowers, archer towers, ballista towers, lumber camps, quarries and player-placed wall pieces.
- Wood, stone and gold resources, production, upgrades, selling and refunds.
- Enemy waves with raiders, runners and brutes; towers fire visible projectiles.
- Main menu, settings, pause, simulation speed controls and save/load.

## Current siege limitations
- Wall segments can now be destroyed at the selected breach point. Manual wall repair, independently chosen enemy targets, multiple simultaneous breaches and wall garrisons are not implemented yet.
- Multiple simultaneous breach targets, garrisons, patrols and attacks on economic buildings are not implemented yet.
- Outer barricades and traps currently apply proximity effects; they do not dynamically reroute AStarGrid2D paths or have their own health.
- This remains a prototype rather than a complete campaign or production-ready game.

## Validation
- The GitHub project structure has been repaired on the `development` branch: the configured main scene and its script now exist at the paths referenced by `project.godot` and `main.tscn`.
- Prototype 0.7, 0.8, 1.0 and 1.1 were confirmed running by the user in Godot 4.8. Prototype 1.2 added kingdom economy and recruitable troops. Prototype 1.3 redesigned the HUD. Prototype 1.4 adds tactical orders, new unit/enemy roles and battle relics and requires a fresh runtime check in Godot 4.8. Army movement currently uses direct movement and does not yet path around walls or buildings.

## Controls
WASD/arrows move camera; mouse wheel zoom; click build button then ground to place; click structure or soldier to select; Shift-click soldiers to group; right-click ground to issue army orders; Upgrade selected; Sell selected; Esc pause/cancel. Speed x1–x5 controls simulation.
