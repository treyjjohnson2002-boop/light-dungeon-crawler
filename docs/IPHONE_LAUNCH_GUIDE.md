# Launching Light Dungeon Crawler on iPhone

Light Dungeon Crawler supports two iPhone launch paths using the same dual-thumb touch controls, safe-area HUD, and landscape scaling:

1. **iPhone Web App (PWA)** — Launch full-screen from your iPhone Home Screen via Safari (**no Mac or Xcode needed**).
2. **Native iOS App (Xcode)** — Export an Xcode project from Godot and install directly onto your iPhone via Mac + Xcode.

---

## iPhone Controls Overview

Touch controls turn on automatically on iPhone (and can also be toggled via **`Touch: Auto / On / Off`** in the Main Menu or Pause Menu so you can preview them on desktop).

| Control | Action |
| :--- | :--- |
| **Left Thumb (Floating Stick)** | Move in 360° (camera-relative in 1st-Person, arena-relative in Isometric) |
| **ATK / BOW Button** | Tap/Hold primary weapon; **hold to draw Bow** and **drag while holding** for twin-stick aim |
| **SPELL / VOLLEY / HEAVY** | Cast elemental spell, Bow Volley, or Heavy Special (supports drag-to-aim) |
| **Right Screen Drag** | Drag anywhere on the right open area to **look around (1st-Person)** or **aim (Isometric)** |
| **Soft Auto-Aim (Isometric)** | Automatically locks onto the nearest enemy in 3D when you aren't dragging to aim |
| **DASH / JUMP** | Stamina dash (with i-frames) and jump |
| **POT / SWAP** | Drink Health Potion / Cycle unlocked elemental spells |
| **OPEN / SHOP / CHEST** | Pulsing golden button appears automatically when near a sealed door, merchant, or boss chest |
| **Top-Right Pill Bar** | `BAG` (Inventory & Armory), `ISO / 1ST` (Camera toggle), `||` (Pause) |
| **Inventory & Merchant** | Tap any item slot to inspect stats & reveal **Equip / Use / Unequip / Drop**; tap again for quick action |

---

## Option 1: iPhone Web App (PWA — Add to Home Screen)

> **Important:** Use **Godot 4.3+** when exporting `Web (iPhone PWA)`. Godot 4.3 supports single-threaded WebGL2 export (`variant/thread_support=false`), which runs smoothly in iPhone Safari without requiring HTTPS Cross-Origin Isolation headers.

### Step 1: Export the Web PWA
- **Via CLI (macOS / Linux):**
  ```bash
  ./tools/build_iphone_web.sh
  ```
- **Via Godot Editor:**
  1. Open `project.godot` in **Godot 4.3+**.
  2. Go to **Project → Export → `Web (iPhone PWA)` → Export Project** into `builds/web/index.html`.
  3. Copy `export/web/manifest.webmanifest` and the icons from `assets/mobile/` (`apple-touch-icon-180.png`, `icon-192.png`, `icon-512.png`, `icon-144.png`) into `builds/web/` (or simply run `./tools/build_iphone_web.sh` which does this automatically).
- **Via GitHub Actions (no local Godot required):**
  - Every push to `main` (or manual trigger under **Actions → Build & Deploy iPhone PWA**) builds the full `builds/web/` bundle and uploads it as the `light-dungeon-crawler-iphone-pwa` artifact (and deploys to GitHub Pages if Pages is enabled on your repo).

### Step 2: Open & Install on iPhone
Pick whichever hosting option fits best:

- **A. Local Wi-Fi (instant testing on your home network):**
  ```bash
  python3 tools/serve_iphone_lan.py
  ```
  Open the printed `http://<your-lan-ip>:8080/` URL in **Safari** on your iPhone (same Wi-Fi).

- **B. Netlify (free HTTPS URL in 10 seconds):**
  - Drag and drop the exported `builds/web/` folder onto [app.netlify.com/drop](https://app.netlify.com/drop) — `netlify.toml` is already configured with WASM/PCK MIME types.

- **C. GitHub Pages:**
  - If your repo is public (or you have GitHub Pro), enable **Settings → Pages → Source: GitHub Actions**. The workflow in `.github/workflows/deploy-iphone-pwa.yml` automatically deploys the playable iPhone PWA URL.

### Step 3: Add to iPhone Home Screen
1. Open the hosted URL in **Safari** on your iPhone.
2. Tap the **Share** button (square with up arrow).
3. Tap **Add to Home Screen** → **Add**.
4. Launch **Dungeon Crawler** from your Home Screen — it opens full-screen without Safari toolbars with its custom icon!

---

## Option 2: Native iOS App (Godot + Xcode on Mac)

1. Open `project.godot` in **Godot 4.2+ / 4.3+** on a Mac with **Xcode** installed.
2. Ensure Godot's iOS export templates are installed (**Editor → Manage Export Templates**).
3. Go to **Project → Export → `iOS (iPhone Native)`**:
   - Fill in your **App Store Team ID** (free personal Apple ID works for sideloading to your own iPhone).
   - Optionally customize **Bundle Identifier** (default: `com.treyjjohnson.lightdungeoncrawler`).
4. Click **Export Project** to generate `builds/ios/LightDungeonCrawler.xcodeproj`.
5. Double-click `LightDungeonCrawler.xcodeproj` in **Xcode**:
   - Under **Signing & Capabilities**, verify your Team is selected.
   - Connect your iPhone via USB (with Developer Mode enabled in iOS Settings → Privacy & Security).
   - Select your iPhone as the run destination and press **Run (`Cmd + R`)**.
