# Drop-In Ultra-Realistic 3D Character, Enemy & Boss Models (`.glb`)

**Tiny Dungeon (PC Forward+ Ultra Edition)** includes a zero-code drop-in skeletal model loader (`scripts/visuals/skinned_model_rig.gd`).

Whenever a `.glb` (or `.gltf`) file exists at one of the paths below, the game **automatically replaces** that character/enemy's procedural mesh with your sculpted, UV-mapped, skeleton-rigged `.glb` model—while keeping all combat hitboxes, AI, loot, spells, and audio intact!

## Directory Layout & Exact Filenames

### Playable Hero (`assets/models/characters/`)
- `hero.glb` — Default Hero model (used for all classes unless a class-specific file exists)
- Optional class overrides: `hero_knight.glb`, `hero_mage.glb`, `hero_ranger.glb`, `hero_paladin.glb`

### Dungeon Enemies (`assets/models/enemies/`)
- `rusher.glb` — Skeleton Rusher (optional variants: `rusher_ashen.glb`, `rusher_frostbone.glb`)
- `brute.glb` — Hulking Brute (optional variants: `brute_glacier.glb`, `brute_stormforged.glb`)
- `cultist.glb` — Dark Cultist (optional variants: `cultist_plague.glb`, `cultist_storm.glb`)
- `spider.glb` — Cave Spider (optional variants: `spider_venomfang.glb`, `spider_cinder.glb`)
- `ember_hound.glb` — Ember Hound
- `goblin_sapper.glb` — Goblin Sapper
- `plague_alchemist.glb` — Plague Alchemist
- `shadow_assassin.glb` — Shadow Assassin
- `void_wraith.glb` — Void Wraith
- `arcane_golem.glb` — Arcane Golem

### Dungeon Bosses (`assets/models/bosses/`)
- `boss_spider.glb` — Broodmother Arachna
- `boss_serpent.glb` — Ophidius, Abyssal Serpent
- `boss_skeleton.glb` — Lord Marrow, Bone Colossus
- `boss_warden.glb` — The Pillar Warden
- `boss_cultist_god.glb` — Azaroth, Cultist God
- `boss_forge_titan.glb` — Forge Titan
- `boss_frost_monarch.glb` — Frost Monarch
- `boss_briar_archon.glb` — Briar Archon
- `boss_storm_chimera.glb` — Storm Chimera
- `boss_void_reaper.glb` — Void Reaper

## Recommended Export Specs for PC Forward+ Ultra
- **Format:** glTF 2.0 binary (`.glb`), Y-up, facing `-Z` (or Mixamo standard).
- **Polycount:** 15k–45k triangles for Hero/Bosses; 8k–20k triangles for standard enemies.
- **Textures:** Embedded or external 2K/4K PBR (Base Color, OpenGL `+Y` Normal, ORM Roughness/Metallic/AO, optional Emission).
- **Materials auto-enhanced on load:**
  - Materials/meshes containing `skin`, `face`, or `head` automatically enable **Forward+ Subsurface Scattering**.
  - Materials/meshes containing `eye` or `cornea` automatically enable **wet corneal clearcoat**.
  - Spider/Serpent models automatically enable **iridescent chitin clearcoat**.
- **Bones (auto-detected):** Standard Mixamo / Rigify / Unreal / Godot `SkeletonProfileHumanoid` names (`RightHand` / `hand.R`, `LeftHand` / `hand.L`, `Head`).
- **Animation Clip Names (auto-detected case-insensitively):**
  - `Idle`, `Walk`, `Run`, `Attack` (optional `Attack_2`, `Attack_3`), `Cast`, `Dash`, `Jump`, `Hit`, `Death`.
