# Light Dungeon Crawler (Godot 4)

A lightweight, modular 3D dungeon crawler designed for solo play first and clean co-op expansion later.

## How to Open & Run
1. Copy the `dungeon_crawler/` folder to your computer.
2. Open **Godot 4.2+** -> click **Import** -> select `dungeon_crawler/project.godot`.
3. Press **F5** (Play) to launch (`scenes/main_menu.tscn`).

## Play on iPhone (PWA & Native iOS)
- Includes full landscape dual-thumb touch controls, safe-area HUD, touch-friendly Inventory/Merchant menus, custom iPhone Home Screen PWA shell, and Godot `Web (iPhone PWA)` + `iOS (iPhone Native)` export presets.
- See [`docs/IPHONE_LAUNCH_GUIDE.md`](docs/IPHONE_LAUNCH_GUIDE.md) for step-by-step instructions to launch on your iPhone via Safari **Add to Home Screen** (Local Wi-Fi, Netlify, or GitHub Pages) or **Xcode**.

## Controls
| Action | Input |
| :--- | :--- |
| Move | `W A S D` or Arrow Keys |
| Aim | Mouse Cursor (falls back to movement direction) |
| 3-Hit Sword Combo | `Left Click` or `J` |
| Cast Elemental Spell | `Right Click` or `K` |
| Cycle Unlocked Spells | `Q` |
| Dash (brief invulnerability) | `Space` or `Shift` |
| Drink Health Potion | `H` |
| Toggle Inventory & Gear | `I` or `Tab` |
| Open Boss Reward Chest | `E` (or walk up to chest) |
| Toggle First-Person / Isometric Camera | `V` |
| Pause Game | `Esc` or `P` |
| Pick Level-Up Upgrade | Click or `1` / `2` / `3` |
| Restart Run | `R` |

## Folder Layout
```text
dungeon_crawler/
├── project.godot
├── ROADMAP.md                # 4-week milestone plan
├── scenes/
│   ├── main.tscn             # Week 1 playable test arena
│   ├── player/player.tscn
│   ├── combat/projectile.tscn
│   ├── enemies/
│   │   ├── training_dummy.tscn
│   │   └── hazard_orb.tscn
│   └── ui/hud.tscn
└── scripts/
    ├── autoload/game_state.gd
    ├── components/           # Health, Hitbox, Hurtbox (reused by all actors)
    ├── player/               # Input, Player controller, FollowCamera
    ├── combat/               # Projectile
    ├── enemies/              # TrainingDummy, HazardOrb
    ├── ui/                   # HUD
    └── main.gd               # Arena setup & restart handling
```

## Swapping in Free 3D Art Later
All gameplay visuals live inside dedicated `Visual` child nodes (e.g., `Player/Visual`, `TrainingDummy/Visual`). When you download a free CC0 pack like **KayKit: Dungeon Remastered** or **Kenney 3D Dungeon Kit**, drop the `.glb` model under `Visual` and hide or delete the placeholder mesh—no gameplay scripts need to change.
