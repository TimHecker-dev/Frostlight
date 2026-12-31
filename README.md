
# Frostlight – Cozy Snow Adventure (Prototype)

A small top-down 2D game built with Godot 4. Explore a snowy forest at dusk, fight five different types of frost enemies, and upgrade your **health, attack, and defense** through the skill tree. The campfire is your safe haven. Far to the north lies the **Frost Cave**, home to a boss known as the **Winter Sleeper**.

## Getting Started

1. Download **Godot 4.7** (standard version, not .NET) from godotengine.org. Tested with version 4.7.2.
2. Open Godot → **Import** → select the `project.godot` file.
3. Press **F5** (or click the ▶ button in the top-right corner). On the first launch, Godot will briefly import images and audio files.

## Controls

| Action | Key |
|---|---|
| Move | WASD or Arrow Keys (controller support is implemented but not yet tested) |
| **Sprint** | Hold **Shift** (Controller: Right Shoulder Button / Stick Click) |
| **Dash / Dodge** | **Ctrl**, **Q**, or **Right Mouse Button** (Controller: Left Shoulder Button) |
| Attack | Space, J, or Left Mouse Button (aim with the mouse) |
| Interact (enter caves, open chests) | **E** (Controller: B) |
| **Inventory** | **I** (Controller: Select) |
| Skill Tree | K |
| Pause (with volume controls) | Esc or P |
| Fullscreen | F11 |
| Test: Instantly level up | F9 |
| Test: Teleport directly to the Frost Cave | F10 |

## Gameplay

- Defeated enemies grant experience. Every new **level** awards 1 **skill point** and fully restores your health.
- The skill tree (K) has four upgrade levels for each branch: Vitality, Attack Power, and Toughness. The **Reset** option refunds all skill points for free. **Defense** reduces incoming damage by a flat amount.
- **Sprint and Stamina:** Sprinting makes you 65% faster but consumes stamina (the turquoise bar below your health, lasting approximately 3 seconds of continuous sprinting). Stamina regenerates automatically. If you run completely out of stamina, you cannot sprint again until at least one-third has regenerated (the bar turns orange). Attacking cancels your sprint.
  - The character uses a proper running animation while sprinting: leaning forward, arms bent, and the scarf flowing backwards. Walking has a calmer animation cycle.
  - Animation frames change based on the distance traveled, preventing foot sliding. Footprints and footstep sounds are synchronized with each foot landing.
- **Dash / Dodge:** A short, quick movement (approximately 68 pixels) in your current movement direction. This also works sideways. If no direction is held, the character briefly dashes backwards.
  - You are invulnerable during the dash, allowing you to avoid incoming attacks ("Dodged!").
  - You can pass through enemies and cancel an ongoing attack.
  - Dashing does not consume stamina but has a 0.65-second cooldown.
  - The small blue bar below the stamina bar indicates when the dash is ready again. Pressing the dash button shortly before the cooldown ends queues the next dash.
- The **campfire** restores your health, and enemies will not enter its light.
- If you are exhausted, you respawn at the campfire without losing any progress.

### The Map: Locations, Paths and the Village

The world measures **3600 x 2520 pixels** (more than five times the area of the original map) and contains several different regions. Paths are marked by packed snow, lanterns illuminate the main routes, and signposts indicate destinations. All locations are accessible on foot.

| Location | Direction | Features |
|---|---|---|
| **Campfire** (Starting Area) | Center | Healing, enemies avoid the area, signposts in all directions, paths leading in four directions |
| **Frost Cave** | North, along the long cave path | Boss encounter; the path leads through the **Frost Zone**, featuring glowing ice crystals and dead trees |
| **Birkenfeld Village** | East, along the village path | Six wooden houses (including the **Merchant House** with an awning and coin sign, as well as a barn), paved village square with a **Village Campfire** (healing), well, market stall, benches, snowmen, lanterns, and three **fields** (cabbage, pumpkin, carrots) with fences and a scarecrow |
| **Frozen Lake** | Northeast, along the lake path from the village | Walk across the ice; fishing hut, ice fishing holes, reeds, bench |
| **Hunter's Camp** | West, along the camp path | Tents, campfire (healing), drying rack, chest |
| **Ancient Ruins** | Southwest, along the ruins path | Circle of glowing standing stones, rune stone, crumbling arch at the entrance, chest |
| **Pond** | Northwest | Small frozen pond with a bench |
| **Birch Grove** | Southeast, along the grove path | Birch forest, berry bushes, chest |
| **Snowfield** | South, along the field path | Open area with few trees and several snowmen |

The areas between these locations contain forests of varying density: open spaces, sparse woodland, and dense thickets. The environment also features pine trees, birch trees, dead trees, bushes (including berry bushes), rocks, boulders, logs, tree stumps, mushrooms, and flowers. The world layout remains the same every time you start the game.

- **Safe Zones:** Enemies will not attack inside the village (including all fields) or the Hunter's Camp. They are also pushed out of these areas, and no new enemies will spawn there.
- **Fields and Future Food System:** Every crop plant belongs to the `crops` group (with the `crop` metadata identifying cabbage, pumpkin, or carrot). This provides a foundation for a future harvesting system.
- **Chests:** Five chests are placed throughout the world: near the starting area, in the Hunter's Camp, in the Ancient Ruins, at the Frozen Lake, and in the Birch Grove.
- **Editing or Adding Locations:** Everything is defined in tables inside `scripts/world_layout.gd` (locations, paths, village houses, props and their positions, fields, signposts, and chests).

### Items, Weapons and Armor

Press **I** to open the **Inventory**. On the left, you can see your equipped items and character stats. The center displays all available items as a collection (undiscovered items appear as silhouettes), while the right side shows item details. Click or press Enter to equip an item. Armor can be unequipped by clicking it again.

Each item can only be obtained once. You can equip **one weapon** and **one armor piece** at a time. Weapons provide additional damage on top of your attack skill upgrades, while armor adds defense on top of your skill tree bonuses.

When attacking, you can see your weapon swing. Each weapon determines its own attack range, angle, and speed.

There are three weapon types, each with a distinct playstyle:

- The **Sword** is the fastest weapon but deals slightly less damage.
- The **Axe** is somewhat slower, but has a particularly wide swing arc and deals more damage.
- The **Hammer** is the slowest weapon but deals the most damage per hit and has the greatest impact (screen shake, a brief hit-stop effect, and dust particles on the ground).

All three weapons have similar damage output over time, meaning heavier weapons are not simply better — they just play differently. The Axe and Hammer also have a slight delay before their attacks connect.

| Item | Tier | Damage / Defense | Speed | Source |
|---|---|---|---|---|
| Rusty Sword | Basic | +0 (starting weapon) | Fast | Available from the beginning |
| Iron Sword | Iron | +4 | Fast | Forest chest, enemy drops from level 3 |
| Frost Sword | Frost | +8, range 28, ice sparks | Fast | Frost Cave |
| Iron Axe | Iron | +8, 170-degree arc | Medium | Forest chest, enemy drops from level 3 |
| Frost Axe | Frost | +14, 180-degree arc | Medium | Frost Cave |
| Iron Hammer | Iron | +20, 120-degree arc | Slow | Forest chest, enemy drops from level 5 |
| Frost Hammer | Frost | +28, 130-degree arc | Slow | Frost Cave |
| Fur Armor | Basic | Defense +1 | | Forest chest, enemy drops |
| Iron Armor | Iron | Defense +2 | | Forest chest, enemy drops from level 4 |
| Frost Armor | Frost | Defense +4 | | Frost Cave |

**The avatar visually wears the equipped armor:** There are four different character appearances. Without armor, you see the default look (red hat, orange scarf, blue coat). Fur Armor changes the appearance to a fur coat and fur hat. Iron Armor gives the character steel armor with a helmet and red plume. Frost Armor features an icy appearance with crystals.

The appearance changes immediately when equipping armor. Standing, walking, sprinting, and dashing animations all adapt to the equipped armor.

- **Enemy Drops:** Defeated enemies have a chance to drop an item (Foxes, Hedgehogs, and Snowmen have slightly higher drop rates than Blobs).
  - A small pity system increases the drop chance if you have been unlucky for a long time.
  - Items you already own cannot drop again. Frost-tier items never drop from enemies.
  - Simply walk over an item to pick it up.
  - Dropped items disappear when you leave the area.
- **Forest Chests:** Five chests are scattered throughout the world. Press **E** to open them. Once opened, they remain open. If you already own the item inside, you receive a small amount of experience instead.
- **Frost Cave:** Once the Winter Sleeper is defeated, four ice chests appear shortly afterwards (containing the Frost Sword, Frost Axe, Frost Hammer, and Frost Armor).

### Enemies

All enemies prepare their attacks before striking (indicated by a yellow "!"). They also become stronger as your character levels up. New enemy types appear as you progress:

| Enemy | Available From Level | Behavior | Tip |
|---|---|---|---|
| Frost Blob | 1 | Slow, jumps towards you | Straightforward attacks, easy to hit |
| Snow Spirit | 1 | Fast and fragile | Take it out first |
| Frost Fox | 2 | Circles around you, quickly lunges forward, then retreats | Attack while it retreats |
| Ice Hedgehog | 3 | Curls up and charges at you | Dodge its charge. When stunned, it takes 60% more damage; while curled up, it only takes 40% damage |
| Snowman | 3 | Throws slow snowballs and keeps its distance | **Deflect** snowballs with your attacks or dodge them |

### Frost Cave and Boss

To the north, a long cave path leads to the **cave entrance** (indicated by a signpost near the campfire, with an additional hint available from level 3 onwards). Press **E** to enter.

Inside sleeps **The Winter Sleeper**, a giant bear. It awakens when you get too close or attack it.

- **Claw Swipe:** A red cone appears in front of the boss. Dash or move sideways out of the area before it strikes.
- **Jump Attack:** A red circle appears on the ground, marking the landing area. The boss is invulnerable while airborne but becomes tired and vulnerable after landing. Dash out of the marked area while it is in the air.
- **Ice Shards:** A ring of ice shards appears. Stand in the gaps, dash through them, or take cover behind a crystal pillar.
- **Enraged Phase:** Below 50% health, the boss becomes enraged. It attacks faster, has shorter breaks between attacks, launches larger waves of ice shards, and summons two Frost Blobs.
- While the boss is alive, the exit is frozen shut. If you die, you respawn at the campfire, and the boss is fully restored for your next attempt.
- **Reward:** Experience, full health restoration, and **2 skill points**. After being defeated, the boss peacefully falls asleep again.

## Sound and Music

All audio is procedurally synthesized (no third-party samples or licensing concerns) and stored in `audio/`.

- **Forest Music** (`music_calm.ogg`, 1:56): F major, 66 BPM, soft chords, plucked harp, atmospheric sound layers, a music-box melody in the second loop, and subtle sparkling snow effects.
  - An additional **Danger Layer** (`music_alert.ogg`) fades in quietly when enemies are chasing you.
- **Boss Music** (`music_boss.ogg`, 1:23): D minor (the minor equivalent of F major), 92 BPM, driven by marimba and soft drums.
  - When the boss becomes enraged, an additional **Rage Layer** (`music_boss_rage.ogg`) is added.
  - The music fades in when entering the fight and transitions back after victory.
- **Ambient Sounds:** Wind (quieter near the campfire) and spatially positioned fire crackling.
- **Sound Effects:** Footsteps, sprinting, dashing, attacks, item pickups, chests, equipping items, all enemy sounds, boss sounds (roaring, attacks, impacts, ice shards), level-ups, skills, healing, death, victory, portals, and all menu sounds.
  - Enemy sound effects are spatially positioned (left/right) and become quieter with distance.
- **Menus:** Music and wind are muted when opening the pause menu or skill tree.
- **Volume Controls:** Sliders in the pause menu (Esc). Settings are saved in `user://settings.cfg`. Fine-tuning values can be found at the top of `scripts/audio.gd`.

To generate or modify audio files, run:

`python3 tools/make_audio.py`

Requires `pip install numpy soundfile`. Individual options are also available: `music`, `boss`, `ambience`, and `sfx`.

Musical keys, tempos, chords, and melodies are defined in the script. If a melody note does not fit its chord, the script will stop and display an error message.

## Where to Change Things

| File | Description |
|---|---|
| `scripts/game_state.gd` | Base stats, **skill tree**, experience curve, key bindings |
| `scripts/player.gd` | Movement and **sprint speed, stamina, dash** (distance, duration, invulnerability, cooldown), attack range/angle/duration, **animation timing** (`WALK_CYCLE`, `RUN_CYCLE`: pixels per cycle; lower values mean faster leg movement) |
| `scripts/enemy.gd` | Enemy types (`KINDS`: health, damage, speed, aggro range, behavior, etc.) |
| `scripts/world_layout.gd` | **All locations, paths, village, camps, ruins, lake, signposts, and chests** as tables, map size (`MAP_SIZE`) |
| `scripts/world.gd` | Builds the world from the tables, number of trees, rocks, and bushes (`TREE_TARGET`, etc.), forest distribution, **enemy types available at each level** (`KIND_TABLE`), enemy respawning |
| `scripts/boss.gd` | **Boss:** health, damage, warning times, number of ice shards, enraged phase (constants at the top) |
| `scripts/arena.gd` | Frost Cave: size, crystal pillars, fight sequence, and rewards |
| `scripts/portal.gd`, `scripts/scenes.gd` | Portals and area transitions with fade effects |
| `scripts/projectile.gd` | Snowballs and ice shards |
| `scripts/campfire.gd` | Flames, healing, crackling sounds |
| `scripts/audio.gd` | **Audio manager:** volume levels, music layers, boss music, menu audio ducking |
| `scripts/snowfall.gd`, `shaders/*.gdshader` | Snow, vignette/fog, aurora |
| `scripts/ui.gd` | Interface: HUD, stamina, boss health bar, skill tree, pause menu, death screen |
| `scripts/items.gd` | **All items** (stats, names, descriptions, prices; weapon speed, arc, and impact), drop chances (`DROP_CHANCE`, `DROP_POOL`) |
| `scripts/inventory_ui.gd` | Inventory menu (I key) |
| `scripts/pickup.gd`, `scripts/chest.gd` | Ground loot and chests |
| `scenes/*.tscn` | Player, enemies, boss, campfire, portal, projectile, forest (`main`), and cave (`arena`) |

Adding a new enemy type: Add an entry to `KINDS` in `scripts/enemy.gd`, place an image in `art/`, and include it in `KIND_TABLE` in `scripts/world.gd`.

Adding a new item: Add an entry to `DEFS` in `scripts/items.gd`, create a 16 x 16 icon in `art/items/<id>.png`, and, for weapons, add an image in `art/weapons/` (blade pointing upwards, handle at the bottom).

Adding new armor requires three sprite sheets in `art/skins/`: `<id>_idle.png`, `_walk.png`, and `_run.png` (using the same layout as the default appearance). The avatar will automatically wear the new armor.

Weapon behavior can be adjusted using `time`, `hit_at`, `arc`, `reach`, `dmg`, and `impact`.

Use `ROWS` to determine where an item appears in the inventory, and `DROP_POOL` to define whether and from which level onwards it can drop. Chests are configured in `CHESTS` (`world.gd`) and `REWARD_CHESTS` (`arena.gd`).

Available enemy behaviors: `lunge`, `pounce`, `ranged`, and `roller`.

## Automated Tests

The `tests/` folder contains tests that run the game without opening a window. They cover the core game, sprinting, dashing, all enemy types, boss fights, area transitions, audio, walking/running animations, and items.

Example command:

```bash
godot --headless --fixed-fps 60 --path . res://tests/all_test.tscn
```

Other available tests:

- `map_test` (map, village, accessibility)
- `items_test`
- `skin_test`
- `anim_test`
- `soak_test` (one minute of random inputs)
- `dash_test`
- `dash_boss_test`
- `boss_test`
- `area_test`

At the end, the test output displays either "ALL OK" or a list of errors.

Running these tests after changing values or scripts is a quick way to check that everything still works.

## Custom Artwork

All images in `art/` are placeholders generated programmatically by `tools/make_art.py` (requires `pip install pillow`).

You can replace any image with your own pixel art by using the same filename.

For characters and trees, the ground contact point is at the bottom edge of the image.

- `player.png` is a sprite strip containing three idle poses (front, back, side).
- Movement animations use two sprite sheets, each with three rows (front, back, side facing right; left is mirrored):
  - `player_walk.png`: 4 frames per row (walking).
  - `player_run.png`: 6 frames per row (sprinting).
- All character frames are 24 x 32 pixels and share the same baseline.
- Items are stored in `art/items/` (icons) and `art/weapons/` (attack animations).
- `art/skins/` contains the avatar appearances for the three armor types.
- `art/world/` contains houses, village props, nature, camps, ruins, frozen lake assets, and ground textures (generated by `tools/make_world_art.py`).
- `chest.png` and `chest_frost.png` each contain two frames (closed and open).
- `boss.png` contains three poses (idle, raised paw, roaring).
- `enemy_hedgehog.png` contains two poses (normal and curled up).

# ❄️ Frostlicht – Development Roadmap

## Completed
- [x] Character
- [x] Sprinting
- [x] Enemies
- [x] Combat System
- [x] Skill System
- [x] Boss Fight
- [x] Music and Sound Effects
- [x] Main Menu with Settings

## New Update (The Map Update) – v0.2

- [x] Dash Ability
- [x] Improved Sprint Animation (including Footprints)
- [x] **Items and Equipment**
  - **Weapons:**
    - Swords: Blunt Blade / Rusty Sword, Iron Sword, Frost Sword
    - Axes: Blunt Axe / Rusty Axe, Iron Axe, Frost Axe
    - Spears: Wooden Spear, Iron Spear, Frost Spear
  - **Armor:**
    - Fur Armor
    - Iron Armor
    - Frost Armor
- [x] **Expanded and More Diverse Map**
  - Larger world with more environmental variety
  - Small Village with 5–6 Houses, including a dedicated Merchant Area

## In Development
- [ ] **NPCs**
  - Merchants, Companions, Quest Givers, and more
  - Helpful interactions to make the world feel more alive

## Ideas for Future Development

### World and Atmosphere
- [ ] **Peaceful Wildlife**
  - Cats, Dogs, Rabbits, Deer, and more
- [ ] **Time of Day**
  - Morning, Noon, and Evening
  - No nighttime to preserve the cozy atmosphere
- [ ] **Dynamic Weather**
  - No Snowfall
  - Light Snowfall
  - Heavy Snowfall
  - Possibly Blizzards
- [ ] Minimap (Maybe?)

### Gameplay and Content
- [ ] **Additional Enemy Types**
  - More monsters, especially for late-game content
  - Ideas: Trolls, Gnomes, and more
- [ ] **Enemy Loot**
  - Enemies can drop items such as meat
  - Food can be consumed to restore health
- [ ] **Food and Healing System**
  - Additional food sources, such as crops from fields
  - Food will become an important source of healing
  - Remove the current campfire-based healing system
- [ ] **Official Game Ending**
  - Establish a clear main objective for the player
  - Expand the game beyond the current boss fight to provide a longer experience

### Audio and Extras
- [ ] **More Atmospheric Music**
  - More musical variety and different tracks for different areas and situations
- [ ] Easter Eggs

### Technical and Quality of Life
- [ ] **English Translation**
  - Full English localization
  - Language can be changed in the game settings
- [ ] **Full Title Screen**
  - New Game
  - Continue / Load Game
  - Settings
  - Credits
  - Quit Game
- [ ] Mod Support

---

*This roadmap is subject to change as development progresses.*

## Licenses

Font: Nunito, SIL Open Font License 1.1 (`fonts/OFL.txt`). All graphics, music, and sound effects were generated programmatically for this project using the tools in `tools/`.
