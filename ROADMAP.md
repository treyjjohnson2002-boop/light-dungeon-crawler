# Light 3D Dungeon Crawler — Development Roadmap

A lightweight, co-op-ready 3D dungeon crawler built in **Godot 4** (GDScript), paced to fit cleanly within a weekly basic AI quota.

> **Quota-Saving Workflow:** Start a fresh chat for each milestone or sub-task below and say:
> *"Read `ROADMAP.md` and implement [specific task]."*

---

## Architecture Guardrails (Co-op Ready + Low Token Usage)

1. **No single-player global assumptions:** Players register in `GameState.players` keyed by `peer_id` (`1` in solo). Camera and enemies query `GameState.get_all_players()` / `GameState.get_nearest_player(pos)`.
2. **Separated input:** `PlayerInput` gathers controls independently from movement/combat so `MultiplayerSynchronizer` or local gamepad input can be plugged in later.
3. **Reusable combat components:** `HealthComponent`, `HitboxComponent`, and `HurtboxComponent` handle all damage, knockback, teams (`"player"` vs `"enemy"`), and i-frames.
4. **Data-driven levels:** Levels 1–15 will live in compact `.json` / grid text files under `data/levels/` so adding new floors needs minimal code.
5. **Small files:** Keep every script focused on one responsibility (~50–180 lines).

---

## Timeline & Milestones

### Week 1 — Core Controller & Combat Arena *(Completed)*
- [x] Godot 4 project setup (input map, physics layers, `GameState` autoload)
- [x] Reusable `HealthComponent`, `HitboxComponent`, `HurtboxComponent`
- [x] 3D top-down/isometric `Player` controller (WASD move, mouse aim, dash + i-frames)
- [x] Melee sword swing arc + ranged arcane bolt projectile
- [x] Multi-player-aware smooth `FollowCamera`
- [x] Playable test arena with training dummies, patrolling hazard orb, and HUD

### Week 2 — Data-Driven Dungeon Loader & Core Enemies
- [ ] Grid-based level loader (`data/levels/level_01.json` .. `level_03.json`) spawning modular floor, walls, torches, spawn points, and exit stairs
- [ ] 3 reusable enemy archetypes using `HealthComponent` / `HitboxComponent`:
  - **Goblin / Skeleton Rusher** (melee chaser)
  - **Cultist / Archer** (keeps distance, shoots enemy projectile)
  - **Brute / Golem** (slow, telegraphed heavy slam)
- [ ] Room-clear or exit-portal transition to next floor
- [ ] Basic title screen + pause / game-over overlay

### Week 3 — Loot, Progression, Bosses & Polish
- [ ] Interactables: locked doors + keys, treasure chests, health potions
- [ ] Light RPG upgrades between floors (e.g., +Damage, +Max HP, Faster Dash/Cooldown)
- [ ] Boss framework (multi-phase enemy for floors 5, 10, 15)
- [ ] Sound effects + dungeon ambient audio (placeholder synth/free CC0 SFX)
- [ ] JSON save/load system (unlocked floor, stats, settings)

### Week 4+ — 12–15 Levels, 3D Assets & Release Packaging
- [ ] Drop in free CC0 3D dungeon assets (e.g., **KayKit: Dungeon Remastered** or **Kenney 3D Dungeon Kit**)
- [ ] Author 12–15 distinct levels across 3 visual themes (Crypts 1–5, Catacombs 6–10, Obsidian Keep 11–15)
- [ ] Balance pass, gamepad support, settings menu (volume, fullscreen, sensitivity)
- [ ] Export builds (Windows/Linux/macOS) for **itch.io** first, then **Steam** (GodotSteam for achievements & future co-op lobby)

### Post-Launch — Co-op Update
- [ ] Add `MultiplayerSpawner` + `MultiplayerSynchronizer` on `Player`, `Enemy`, and `Projectile`
- [ ] Host/Join lobby menu (LAN / Steam P2P via GodotSteam)
- [ ] Player revive mechanic when downed
