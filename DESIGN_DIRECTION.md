# Sundown Wardens — Original Design Direction

## Reference research

The project studies the publicly described genre systems of Dawn of Defense (6side Studio): tower defense, real-time tactics, roguelite progression, terrain elevation, constrained building capacity, enemy support units, boss rewards and territory expansion.

This document translates those broad design ideas into original systems for Sundown Wardens. It is not a reproduction of Dawn of Defense's maps, characters, art, interface, names, writing or proprietary content.

## Our identity

Sundown Wardens remains an isometric 3D fantasy siege strategy game about defending a fortified settlement and reclaiming a monster-haunted frontier. The castle keep, outer defensive belt, destructible wall, settlement economy and enemy siege behavior remain the core fantasy.

## Target gameplay pillars

1. **Multi-front siege defense**
   - Several approach lanes can become active during a wave.
   - Enemies choose targets based on wall integrity, gates, traps and route pressure.
   - The player can set tower target priorities: closest, strongest, weakest, fastest, siege threat and support unit.
   - Support units grant nearby enemies armor, haste or regeneration and should become high-priority targets.

2. **Tactical terrain and build capacity**
   - Procedurally varied districts with elevation, chokepoints, resource deposits and limited building plots.
   - High ground grants carefully balanced tower range or accuracy bonuses.
   - Each reclaimed district expands the settlement's available construction capacity.
   - Existing continuous castle-and-frontier map remains the main battle space; campaign regions can add new maps later.

3. **Commandable army**
   - Select one soldier or a group, move to a ground position, hold, defend a point, escort, or attack a target.
   - Distinct roles: frontline, ranged, anti-armor, support and shield units.
   - Heroes lead squads and provide cooldown abilities.
   - Troops can take casualties, retreat, gain experience and receive upgrades.

4. **Roguelite battle choices**
   - Between major waves, choose one of several original relic or tactical doctrine rewards.
   - Examples: reinforced masonry, burning ammunition, field medicine, supply caravans and beast-slayer training.
   - Choices create synergies and meaningful tradeoffs rather than simple universal stat increases.
   - A separate campaign layer unlocks permanent doctrines and cosmetic rewards without invalidating the tactical challenge.

5. **Campaign and strongholds**
   - Reclaim frontier districts, mines, forests and ruined keeps.
   - Each region introduces new enemy compositions, environmental modifiers and a named warlord encounter.
   - Stronghold assaults combine a defensive preparation phase with a tactical attack phase.
   - Victories unlock new starting options and campaign routes.

6. **Production-quality presentation**
   - Contextual panels for selected buildings, units and enemies.
   - Tooltips explain cost, upkeep, damage, range, status effects and synergies.
   - Clear wave warnings, enemy route indicators, target markers, combat text and readable health bars.
   - Original models, icons, sound and UI identity for Sundown Wardens.

## Implementation order

### Phase A — Tactical combat foundation
- Per-tower target priority.
- Enemy support/banner unit with visible aura and readable buff indicators.
- Multiple attack lanes and robust route selection.
- Damage/status effect framework: burn, slow, stun, armor break and regeneration.

### Phase B — Army command
- Click/drag selection and group selection.
- Move, hold, defend, attack and retreat orders.
- Formation spacing and basic obstacle avoidance.
- Soldier health, casualties, experience and squad status.

### Phase C — Terrain and settlement expansion
- Height map and elevation bonuses.
- Build plots and district capacity.
- Resource nodes and reclaimable frontier districts.
- Additional enemy entrances and siege objectives.

### Phase D — Roguelite and campaign
- Reward-choice screen between waves.
- Relic synergies and permanent doctrine unlocks.
- Warlord bosses and fortress missions.
- Campaign save data and progression.

## Compatibility and validation

- Continue development on the `development` branch; do not modify `main`.
- Preserve existing save compatibility where practical and version the save schema before introducing campaign progression.
- Implement features in small, testable slices. The developer must verify each slice in Godot 4.8 before it is treated as runtime-confirmed.
- Avoid replacing the current prototype wholesale. Refactor the large gameplay script gradually as systems are extracted.
