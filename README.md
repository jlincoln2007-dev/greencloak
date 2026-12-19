# Greencloak

Top-down ranger combat inspired by **Killzone: Liberation**, set in a **Ranger’s Apprentice**-like fantasy world.

You are a greencloak apprentice on a forest road. Take cover behind oaks, rocks, and ruined walls. Choose bow, knives, or atlatl. Clear the bandits.

## Story: The Ruins of Gorlan

The first slice follows **The Ruins of Gorlan** (book one of *Ranger's Apprentice*). Before the boar hunt and the ruins beyond, Will is sent to **Halt's training yard** to prove the two things every ranger lives by: staying unseen, and making every shot count.

The first trials are:

1. **The Training Yard** — cross the yard to the far gate without being spotted, then clear the bow, knife, and atlatl targets. Implemented in `scenes/training.tscn` and always reachable from the pause menu.
2. **The Boar Hunt** — follow a trail through the snow, kill the rogue boar, and keep Horace alive when a second boar charges him. Implemented in `scenes/boar_hunt.tscn`.
3. **The Ruins of Gorlan** — the night of the Kalkara (next scene).

The forest-road ambush remains a separate skirmish in the same slice, and links to both training and the hunt from its pause menu.

## Training Yard

Press **Esc** in the learning area and choose **Training Yard**. From the yard, **Esc → Back to Learning** returns you to the forest road so you can replay the training whenever you like.

- **Trial I — Stealth:** reach the glowing gate without being seen. Sentries are watchers, not fighters: they raise the alarm but cannot hurt you (and cannot be killed). Tall grass and cover hide you. The trial awards 300 points plus a time bonus, minus 75 for each sentry that spots you.
- **Trial II — Weapons:** hit each target three times with its matching weapon. The longbow target is far, the knife target close, the atlatl target mid-range. Each hit is worth 100 / 75 / 150 respectively; a wrong weapon is only feedback and never scores.
- **Ranks:** Novice, Apprentice, Ranger, Greencloak. The best score is saved in `user://greencloak_training.cfg`, so the yard is a permanent place to practise and improve.

## The Boar Hunt

Press **Esc** in either the learning area or the training yard and choose **Boar Hunt**. From the hunt, **Esc → Back to Learning** returns to the forest road, and **Esc → Training Yard** goes back to Halt.

- **The trail:** follow the prints in the snow to the wallow. Each print found is worth 10 points and completing the trail adds 150; the next print pulses faintly so the path is readable without a marker.
- **The first boar:** a beast that grazes, notices a threat, paws the ground as a warning, then charges in a straight line. It has no ranged attack. Cover breaks a charge — use it. The kill is worth 300.
- **Horace:** the Battleschool trainee follows you and carries a boar spear. A second boar breaks from the thicket and goes straight for him. Keep Horace alive: if he goes down, the hunt fails. Rescuing him and finishing quickly add a protection bonus and a time bonus; the second boar is worth 400.
- **Ranks:** Novice, Hunter, Ranger, Greencloak. The best score is saved in `user://greencloak_boar_hunt.cfg`.

## Build, install, and run

### Requirements

- [Godot Engine](https://godotengine.org/) 4.x (the project targets Godot 4.8; Godot 4.7+ is sufficient as noted below)
- On Omarchy / Arch Linux: `sudo pacman -S godot`

No external assets or build steps are required beyond Godot itself — all art is generated at runtime.

### Get the source

```bash
git clone https://github.com/jlincoln2007-dev/greencloak.git
cd greencloak
```

### Run from source

Run directly with the helper script:

```bash
./run.sh
```

Or launch with Godot explicitly:

```bash
godot --path .
```

Both commands start the game at the main scene (`scenes/main.tscn`).

### Build / export

This repository does not include Godot export presets (`export_presets.cfg`). To produce a standalone build, open the project in the Godot editor and configure an export preset for your target platform, or create one and export from the command line. Export templates matching your Godot version must be installed first.

**macOS (example):** once a `macOS` export preset exists and Godot 4.7.2 export templates are installed, you can export a universal binary (Intel + Apple Silicon) from Linux:

```bash
godot --headless --path . --export-release "macOS" build/macos/Greencloak.zip
```

The zip contains an unsigned `Greencloak.app`. Because it is not signed or notarized, macOS Gatekeeper will refuse it on first launch: right-click the app and choose **Open**, or run `xattr -dr com.apple.quarantine Greencloak.app`. Signing and notarization require a Mac with an Apple developer certificate.

**Web:** a prebuilt web export is included in `build/web/`. Serve that directory with a local static web server (required for WebAssembly/module loading), then open the served `index.html` in a browser. For example:

```bash
python -m http.server -d build/web 8080
# then open http://localhost:8080
```

To rebuild the web export yourself, add a `Web` export preset in Godot and export to `build/web/`.

## Controls

| Input | Action |
|-------|--------|
| WASD / arrows | Move |
| Mouse | Aim |
| LMB / Space | Fire current weapon |
| **1** | Longbow |
| **2** | Throwing knives |
| **3** | Atlatl |
| Q / mouse wheel | Cycle weapons |
| Shift or RMB | Take cover (near rocks/logs/trees/walls) |
| R | Reload current weapon |
| **F** | Silent takedown from behind |
| Space / click | Dismiss mission intro |
| **F11** | Toggle fullscreen |
| Esc | Pause menu (movement, camera view, window mode, training yard, boar hunt, learning area) |
| Enter | Restart mission |

## Camera view

Killzone: Liberation is not a straight top-down game — it uses an angled, isometric-style camera over a 3D world. Greencloak can approximate that presentation: in the pause menu, switch **View** between `Top-down` and `Tilted`. The tilted view foreshortens the ground plane while characters, trees and light stay upright, and aiming is un-projected so the cursor still points where you expect.

## Display & window

Greencloak draws its 2D canvas at the actual window resolution (`canvas_items` stretch), so a larger window is free extra detail — there is no separate supersampling pass to pay for. The game starts fullscreen and remembers the choice in `user://greencloak_settings.cfg`; press **F11** or use **Window** in the pause menu to switch. Windowed play is floored at 960×540 so the canvas cannot collapse into an unreadable sliver.

On a 1366×768 display this matters: a half-tiled window renders at ~664×718, while fullscreen renders at 1366×768 — roughly twice the linear resolution, and the difference is visible in every close-up.

## Weapons

| Weapon | Role |
|--------|------|
| Longbow | Longest reach, balanced damage, solid quiver — looses in a high arc that clears logs and rocks |
| Throwing Knives | Fast close-range pressure, shortest flight |
| Atlatl | Slow, heavy dart — mid range, hard hit; clears logs but not rocks |

## v1 slice

- Mission intro briefing
- Zoomed-in forest arena with cover props
- Twin-stick move/aim + three weapons
- Drawn ranger & bandit sprites
- Bandit AI (chase, shoot, melee)
- Clear-hostiles objective + win/lose banner

## Stealth

The ranger's greatest weapon is going unseen.

- **Vision cones** — bandits only spot you inside their field of view, within range, with a clear line of sight. Trees, rocks and walls block their sight. Faint cones are drawn on the ground, and a "?" (suspicious) or "!" (alerted) appears over their heads.
- **Awareness** builds while they can see you and drains when they cannot. Once fully alerted they hunt you; lose them for a few seconds and they turn to searching instead.
- **Tall grass** patches conceal you: inside them, bandits cannot see you at all beyond a few paces. Crouching in cover helps too.
- **Silent takedowns** (F) drop an unaware bandit from behind in one move, with no noise.
- **Noise** matters: every shot rings out (knives are quietest, the atlatl loudest) and running in the open can be heard. Fired shots and footfalls draw bandits to investigate.
- **Mission rating** at the end of the road: clear the first ambush without ever being spotted and your master hears of a true greencloak.

## v1.1 update

- **Three bandit archetypes** — raiders press and shoot, archers keep their distance, and an armored brute closes in for heavy melee
- **Two-stage ambush** — after the road crew falls, the bandit captain sounds the horn and hunts you down with reinforcements
- **Loot drops** — fallen bandits leave vitality herbs and ammo bundles; they drift toward you and top up what you need
- **Pause menu** (Esc) with resume, restart, and quit
- **Combat feel** — camera shake on damage, impact sparks for every projectile hit, and a fade-out on bandit deaths

## v1.2 visual overhaul

All art is still generated at runtime, so it stays crisp at any resolution and the project needs no imported assets.

- **Painted forest floor** — a seamless procedural grass texture with individual blades, a layered dirt trail with wheel ruts, roots and pebbles, and scattered tufts, ferns, flowers, mushrooms, leaves and stones
- **2.5D cover props** — trees with layered canopies and bark, faceted rocks with lit tops and cracks, logs with growth rings, and ruined walls with brick courses, all shaded from a consistent key light with contact shadows
- **Y-sorted world** — the ranger, bandits and props share one depth-sorted layer, so characters pass behind tree canopies and in front of rocks
- **Detailed hero and bandits** — layered cloaks with rim light and folds, hoods, quivers, belts and pouches, per-archetype gear (bandana raider, green-hooded archer, bare-chested brute), plus walk cycles and cloak sway driven by movement
- **Atmosphere** — warm light pools, a cool ambient wash, drifting fireflies, and a restyled HUD health bar

## v1.3 update — The Boar Hunt

- **Winter biome** — the shared ground generator takes a `snowy` flag: packed snow, dry stalks, ice crystals, pale ruts, blue-white ambient light, and no fireflies
- **Beasts** — `scripts/boar.gd` is a dedicated graze → alert → telegraph → charge → recover loop, drawn with a bristled procedural boar in both camera views
- **Tracking** — `scripts/track_trail.gd` hides the next print until the ranger comes near, pulses a direction cue, and reports progress to the level
- **An ally you can lose** — Horace follows, flees charging boars, carries his own health bar, and a downed Horace fails the hunt
- **Two-stage hunt** — the first kill brings a second boar out of the thicket and straight at Horace
- **Mission links** — every pause menu now carries a second scene link, so training, the hunt, and the learning area are always one step from each other

## v1.4 rendering pass

- **Sharpened ground** — the painted floor is generated at 512² per 256-unit tile, mipmapped, and filtered linearly instead of nearest, so it holds up at the default 1.9× camera zoom and in close-ups
- **Cleaner edges** — 4× MSAA 2D and debanding are enabled for procedural lines, prop silhouettes, and the light washes
- **True tilted ground** — ground tiles are squashed by the same 0.55 foreshortening as the path and props, so the floor no longer overlaps or drifts in tilted view
- **Darts that read** — atlatl darts now draw a long shaft, steel point, and cream flights instead of an invalid silhouette
- **Native-resolution display** — fullscreen by default with an F11 / pause-menu toggle, persisted in `user://greencloak_settings.cfg`, and a 960×540 windowed floor

## Tests

Headless smoke tests drive the mission, the training yard, and the boar hunt end to end:

```bash
# Forest-road mission: intro, pause, AI, both stages, victory, loot.
godot --headless --path . res://test/smoke_test.tscn

# Training yard: stealth goal, sentries, matching-weapon scoring, best score.
godot --headless --path . res://test/training_smoke_test.tscn

# Boar hunt: tracking trail, both boars, Horace rescue, victory and failure.
godot --headless --path . res://test/boar_hunt_smoke_test.tscn
```

## License / IP

Original fiction inspired by the *feel* of Ranger’s Apprentice (quiet rangers, longbows, forest craft). Not affiliated with John Flanagan or that series.
