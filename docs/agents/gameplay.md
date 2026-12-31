# Gameplay contract

Read when changing player movement, hero abilities, zombie AI, waves, or any new mechanic. These are mode invariants, not preferences.

## Planted players

Once planted, a player must not regain ordinary free movement unless a mechanic explicitly and temporarily permits it. Check every path that could move them: ability interactions, knockback, respawn, hero change, state reset, round transitions, teleport or position correction.

Mechanics that need sustained movement must be adapted to stationary play or rejected. Do not assume every hero ability works while immobilized.

## Zombies

Zombies are script-managed AI. Lifecycle: spawn, init, target acquisition, movement/path progression, attack, death/despawn/round cleanup.

- Standard zombies are melee-only unless the zombie type, mechanic, or difficulty rule explicitly enables ranged behavior. Never make them ranged to work around pathfinding, targeting, or balance.
- Do not assume pathfinding always reaches a planted player.
- When changing AI, check: target selection and loss, unreachable targets, path progression, melee range, attack cooldown, line of sight, crowding, player death/removal, zombie death mid-action, round termination, difficulty overrides.
- Special zombies and difficulty modifiers declare only their differences from the base AI; do not duplicate the full AI loop unless unavoidable.

## Waves

Wave progression is bounded by `waveProgressionLimit()` (in `src/env/vars.opy`): `Total_Wave_Count` normally, or `ENDLESS_WAVE_LIMIT` (45) when `Endless_Enabled` is on. At 20 s prep + 60 s attack per wave, 45 waves take about one hour; the cap exists so the lobby is not closed by an overly long match. `Total_Wave_Count` also drives the difficulty ramp and the endless milestone for `endlessGoalReached()`. Any new rule that gates on "the mode is over" must use `waveProgressionLimit()`.

The configured maximum wave is a normal wave in endless mode. The real final wave is `waveProgressionLimit()`: when its attack timer ends, `Players - Final Wave Stop Respawn` disables zombie respawn, and `Barrier - Win` waits for the remaining zombies to be cleared (30 s safety cap), then destroys leftovers and declares Team 2 victory 1.5 s later. On any wave with a living boss (`hasLivingBoss()`), the attack timer reaching 0 does not end the wave or trigger final-wave victory: normal zombies keep respawning/refilling until the boss dies, after which the normal timer-end cleanup or victory runs. In endless mode, once `Finished_Wave_Count >= Total_Wave_Count`, other endings (zombie reaches the brain, all players dead) also declare Team 2 victory through `endlessGoalReached()` — the win already earned is not overturned by the bonus waves.

Past `Total_Wave_Count` in endless mode, zombie health and damage receive additive percentage bonuses that grow quadratically with the overflow wave count, and zombie damage received is reduced by a small linear bonus capped at 25% (`endlessOverflowWaves`, `endlessZombieHealthBonusPercent`, `endlessZombieDamageBonusPercent`, `endlessZombieMitigationPercent` in `src/env/vars.opy`). The health bonus is added to `Zombie_Health_Percent` after the player-total-health scale in `src/ai/health.opy`. The damage bonus and mitigation are applied in `src/mode/difficulty.opy`. All are zero unless `Endless_Enabled` is on and the wave exceeds `Total_Wave_Count`.

## Overwatch adaptation

Borrow PvZ structure and pacing, but design around Overwatch heroes, real ability and weapon behavior, Workshop-supported actions, map geometry, and Workshop performance limits. Establish how a PvZ mechanic works in Overwatch before introducing it. A mechanic possible in the game is not necessarily exposed to Workshop.
