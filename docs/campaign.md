# Campaign design — *The Ruins of Gorlan*

How to turn the 32 chapters of book one into levels for Greencloak.

## The principle: adapt beats, not chapter numbers

A chapter is written to be read. A level is built to be played. They do not map one-to-one.

Every Greencloak level needs four things a chapter does not:

1. **A verb** — the thing the player does over and over (sneak, track, shoot, ride, rescue).
2. **A constraint** — what makes that verb hard (patrols, snow, darkness, a gaze, a timer).
3. **A change** — the new toy, threat, or rule that appears halfway through.
4. **A payoff** — the moment the chapter is remembered for (the boar charge, the flaming arrow).

So the book becomes **one hub, one training yard, and six missions**, not 32 levels. Chapters are grouped around a shared verb, and the quiet chapters become the hub.

## The chapter → level map

| # | Level | Chapters | Story beat | Core verb | New mechanic | Reuses |
|---|-------|----------|------------|-----------|--------------|--------|
| 0 | **Castle Redmont** (hub) | 1–6, 15–16, 21–23, 31–32 | Choosing Day, the wardmates, the festival, the ceremony | Walk, talk, choose | Dialogue triggers, crowd, reputation | HUD, pause menu, save |
| 1 | **Halt's Training Yard** | 7–14 | The apprenticeship: unseen movement, bow, knives, Tug | Sneak + shoot | Sentry watchers, matched weapons, score ranks | Already built |
| 2 | **The Boar Hunt** | 17–20 | Tracking the giant boar; the second boar charges Horace | Track + survive | Trail following, charge telegraph, protect an ally | Enemy AI, cover, projectiles |
| 3 | **The Gathering** | 23–24 | The scare-game against Gilan; the Kalkara are loosed | Out-stealth a rival | Rival stalker AI, hide-and-seek scoring | Perception, grass, takedown |
| 4 | **The Solitary Plain** | 25–27 | The Stone Flutes, the plainsmen, the first sight of the Kalkara | Night infiltration | Sound detection, terror/gaze, fog of war | Sentries, light, cover |
| 5 | **Ride for Redmont** | 28 | Will rides Tug through the night to raise the Baron | Ride + escape | Mounted handling, stamina, checkpoints | Camera, HUD, world streaming |
| 6 | **The Ruins of Gorlan** | 29–30 | Halt wounded; the last Kalkara; the flaming arrow | Boss + rescue | Fire as a resource, gaze freeze, eye weak point, phases | Targets, boss waves, takedown |
| 7 | **Epilogue — Greencloak** | 31–32 | The ceremony; Will refuses Battleschool and stays a Ranger | Resolve | Rank, New Game+, chapter select | Score save, hub |

## Chapter coverage

Every chapter has a home, even the quiet ones:

- **1–6** — hub prologue: wardmates, Choosing Day, the paper, Halt's claim.
- **7–14** — Training Yard: the cabin, Ranger lore, weapons, Tug.
- **15–16** — hub: Harvest Day, Jenny's pies, the fist fight with Horace.
- **17–20** — The Boar Hunt.
- **21–23** — hub: the bullies resolved; The Gathering opens.
- **24–27** — The Gathering briefing → The Solitary Plain.
- **28** — Ride for Redmont.
- **29–30** — The Ruins of Gorlan.
- **31–32** — Epilogue.

The hub is not filler: it is where the book's relationships live, and where the player chooses which mission to replay.

## Book themes → mechanics

| Book theme | Greencloak mechanic |
|------------|---------------------|
| Patience | Patrol windows; the score rewards waiting for the right opening |
| Concealment | Tall grass, cover, shadow, the mottled cloak |
| Precision | Matched weapon targets; the Kalkara's eye is a weak point |
| Loyalty | Escort/protect allies (Horace, Halt); a death is a mission failure |
| Fear | The Kalkara gaze: looking at its eyes freezes you |
| Fire | Torches and braziers as a limited resource against the Kalkara |
| Growth | Ranks, best scores, and harder modifiers on replay |

## Level blueprints

### 0. Castle Redmont (hub)
A walkable courtyard and Halt's cabin. No combat. Choosing Day is a short interactive scene: talk to the Baron, Sir Rodney, and Halt; the "paper" reveal; the walk to the cabin. The hub hosts the mission table, the training-yard door, and the wardmates. After each mission, the hub changes: the festival appears, the bullies are gone, the ceremony is prepared.

### 1. Halt's Training Yard
Already implemented. Stealth gate plus three matched-weapon targets, passive watchers, score and best-score persistence. This is the permanent practice space and the tutorial for every verb in the campaign.

### 2. The Boar Hunt
Implemented in `scenes/boar_hunt.tscn`. A snow-tracking level. Follow the prints; the trail is the "map", and each print is discovered by proximity rather than a marker. The first boar is a set-piece kill at the wallow. Then the twist: a second boar charges Horace, who follows the ranger and flees the charge. The player has seconds to break the charge with cover or put an arrow in the boar. Horace must survive. Built as a dedicated `boar.gd` beast (graze, alert, telegraphed charge, recover) plus `horace.gd` and `track_trail.gd`; the ally is a fail state rather than a generic enemy archetype.

### 3. The Gathering
A short, tense stealth duel. Gilan is a rival stalker who uses the same perception rules as the player. First to touch the other from cover wins the scare-game. Then the briefing: the Kalkara have killed Rangers. New: a rival AI that hides, flanks, and reacts to noise. This level teaches the player to read another person's cover, not just an NPC's cone.

### 4. The Solitary Plain
Night, wind, and the keening Stone Flutes. Plainsmen patrols are hostile only if provoked; the Kalkara is a presence you must not look at. New: sound-based detection (running, firing, and breaking cover make noise), a terror meter that rises when the gaze is on you, and a fog-of-war that hides the horizon. The mission ends with the discovery that the Kalkara cannot be killed by the three of them — Will rides for help.

### 5. Ride for Redmont
A change of pace and a score chase. Mount Tug: faster, wider turns, stamina, and checkpoints. Ride through the night, avoid the Kalkara's path, and reach the castle in time. Failure does not kill Will; it costs time and the Baron's readiness, which changes the finale's starting state. New: horse handling and a time-trial scoring layer.

### 6. The Ruins of Gorlan
The climax, in three phases:

1. **Rescue** — find Halt in the tumbled walls; avoid the last Kalkara's gaze.
2. **Blind** — use fire and arrows to take one eye; the gaze weakens.
3. **Final shot** — while Arald and Rodney hold the line, loose the flaming arrow into the remaining eye.

New: braziers as a finite fire resource, ally NPCs, phase triggers, and a scripted final shot that still requires the player's aim. This is where the training yard's weapon-matching and the plain's gaze mechanic pay off.

### 7. Epilogue — Greencloak
The ceremony at Redmont. The game shows the campaign score, rank, and the choices made. Unlocks chapter select, score attack, and harder modifiers. Will refuses Battleschool — the player's answer is the character's answer.

## Campaign shell

- **Mission table** in the hub: locked/unlocked missions, best score, rank, and a replay button.
- **Chapter cards** between levels: a painted still, a short original paragraph, and the mission's three score goals.
- **Score triad** on every level: **Silence** (never spotted), **Precision** (no wasted shots / weak-point hits), **Swiftness** (time). The training yard already models this.
- **One save file**: `user://greencloak_save.cfg` with unlocked missions, per-level bests, and story flags. Migrate the current `user://greencloak_training.cfg` best score into it.
- **Modifiers** after the first clear: *Halt's Discipline* (any detection fails the mission), *Morgarath's Shadow* (Kalkara gaze is faster), *No Second Chances* (one life).
- **Training yard is never gated.** It is always reachable from the pause menu and the hub.

## Implementation in the current codebase

- **Generalize the mission controller.** `arena.gd` hardcodes `STAGE_ONE`/`STAGE_TWO`. Extract a `mission.gd` base with exported intro text, spawn tables, objective type, and score hooks. Keep the forest road as one mission; `training.gd` already shows the pattern of a specialised controller.
- **Grow `enemy.gd` archetypes** for humanoid bandits rather than making new AI per level: add `KALKARA` and `PLAINSMAN` there, and keep an `ALLY` flag for escorts. The Boar Hunt instead proves the pattern for non-humanoid set-piece threats: a dedicated `boar.gd` with its own state machine, while still joining the `enemies` group so the existing projectiles work.
- **Turn `training_target.gd` into a general weak point.** The Kalkara's eye is the same idea with a smaller radius and a required weapon.
- **Extend `pause_menu.gd`'s scene links** into a full mission chain: `back_scene` and `extra_scene` now let each level reach the learning area and a neighbouring mission. The hub will replace these with "Continue" and "Back to the hub".
- **Extend `hud.gd`'s score line** into a chapter card and a three-part score breakdown.
- **New files for the first two missions:**
  - Boar Hunt (built): `scenes/boar_hunt.tscn`, `scripts/boar_hunt.gd`, `scripts/boar.gd`, `scenes/boar.tscn`, `scripts/boar_sprite.gd`, `scripts/horace.gd`, `scenes/horace.tscn`, `scripts/horace_sprite.gd`, `scripts/track_trail.gd`, `scenes/track_trail.tscn`
  - Ruins (next): `scenes/ruins.tscn`, `scripts/ruins.gd`, `scripts/kalkara.gd`, `scenes/kalkara.tscn`, `scripts/fire_source.gd`
  - Hub (after the finale): `scenes/castle_redmont.tscn`, `scripts/castle_redmont.gd`, `scripts/campaign.gd` (autoload), `scenes/mission_select.tscn`

## Build order

Do not build all eight at once. Build a vertical slice that proves the loop:

1. **Training Yard** — done.
2. **The Boar Hunt** — done: the first mission with an ally to protect and a beast set-piece.
3. **The Ruins of Gorlan** — the finale, using fire, gaze, and the weak-point shot.
4. **The hub and mission select** — the connective tissue that makes it a campaign.
5. **The Gathering / Solitary Plain / Ride for Redmont** — the middle, built on the systems above.

That order gives a playable beginning, middle, and end early, and each later level reuses an archetype or mechanic already proven.

## What not to do

- Do not make Choosing Day a combat level. It is a choice, and the choice is the point.
- Do not turn every chapter into a wave fight. The book's tension is often silence, weather, and waiting.
- Do not include all 32 chapters in v1. Cut the middle before you cut the ending.
- Do not copy passages from the book. Write original briefing prose in the same voice.
- Do not gate the training yard behind story progress. It is the place players return to.
