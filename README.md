# Emberfall

A 3/4-view action-adventure prototype that looks like an inked comic. Three places, joined both ways: the courtyard (fight two
thornbacks, push the stone onto the plate, leave through the rune door), the Broken Viaduct (about twenty courts and islets over
mist, dead lamps that remember who stood by them, five sealed fights, the Gale Leap half way, the Bell Warden at the end) and the
Hollow Harvest (farm terraces at dusk, wheat you can cut, pumpkins that get up, scarecrows that shoot, secrets under the leaves).

![The viaduct](docs/viaduct.jpg)
![The Hollow Harvest](docs/harvest.jpg)

Open the folder in **Godot 4.7** and press F5.

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move | WASD, arrows | Left stick |
| Slash (3-hit combo); in a roll, a cut out of it | J, X, left click | X |
| Hold the slash, let go: hits all around, breaks shields | the same, held | X, held |
| Block (raise it just in time to parry) | K, C, Shift, right click | RB |
| Roll; at a drop, leap (once found) | Space | A |
| Lantern: tap to raise it (lights dead lamps), hold to heal; at a lit fire, spend cinders | L, 3 | Y |
| Map | M, Tab, or tap the small one | Back |

## How the look works

- **Ink is geometry.** `art/blender/inkkit.py` builds each prop with three layers: a flat-shaded
  body, an inside-out shell for the silhouette, and camera-facing brush strokes along edges and cracks.
- **Layout comes from the reference picture.** `art/blender/view.py` holds the game camera, so props and
  ivy are placed by pixel position in a 1672x941 frame.
- **The paving is traced.** `art/paint/trace_floor.py reference.png` turns the reference's floor lines and tree
  shadow into strokes (JSON), which `paint_ground.py` flattens onto the ground and re-inks.
- **Floor and HUD are painted by script** in `art/paint/`. To repaint the floor by hand, edit
  `assets/textures/ground.png` in Krita; re-running `paint_ground.py` overwrites it.
- **Colours are sRGB in the shaders.** The Compatibility renderer converts albedo itself and crushes values
  below about 0.05 (`shaders/common.gdshaderinc`).
- **Animation is procedural** (`hero.gd`, `beast.gd`): states set joint targets, springs chase them.
  The cape is a small cloth simulation (`cape.gd`).

## Rebuilding art

```bash
pip install bpy==5.3.1 numpy scipy pillow opencv-python-headless scikit-image
python art/blender/build_courtyard.py && python art/blender/build_characters.py
python art/paint/paint_ground.py && python art/paint/paint_ui.py && python art/audio/make_sfx.py
```

## Checks

```bash
godot --fixed-fps 60 -- --bot        # plays the room start to finish
godot --fixed-fps 60 -- --bot=idle   # stands still; checks damage and death
godot --fixed-fps 60 -- --shot=/tmp/still.png,ref   # stages the reference picture
./web/build.sh                       # browser build, needs the Web export template
```

In the browser the viaduct and the harvest are files of their own (`viaduct.pck`, `harvest.pck`). The page fetches them while you play the
courtyard; a door waits if its place has not arrived yet.

## Making a big area

`art/levels/viaduct.py` and `harvest.py` are floor plans: courts, bridges, pillars, walls, ivy, exits, and marks for what happens where.
`build_area.py` dresses them: in stone like the courtyard (paving, chipped rims, cliff faces, arches, piers in the mist, ivy; `stonework.py` has the stalls, bell, hearth, walls and banners), or, with
`THEME = "field"`, in earth and timber (`field.py`: paths, tilled beds, fences, hay, a silo, a mill, drowned barns). It writes the model, the minimap and an edge map, which tells the game how far every point is from a drop.

```bash
pip install bpy==5.3.1 numpy scipy pillow shapely
python art/blender/build_area.py viaduct    # or harvest; about 20 s; ends with PROVED or a list of what is wrong
python art/blender/build_props.py           # gate, bloom, shrine, brazier, lamp, the people by the lamps, Hollow Guard, Bell Warden, pumpkins, scarecrow
python art/paint/paint_fore.py              # the black shapes nearest the camera
```

Foes, waves, lamps and finds can be changed without rebuilding the stone: edit `MARK` in the plan and run `python art/levels/mark.py`.

`art/levels/prove.py` walks the plan like the hero does: what must be reachable on foot, what must not be yet, what the
leap opens, and that nowhere is a trap. What happens in a place is in `scripts/viaduct.gd` and `scripts/harvest.gd`; what they share is in `scripts/realm.gd`.
Each place sets its own air, shadows and leaf colours in `mood()`.

The lamps are lines in the plan (`LAMPS`: where, who, what they say); `scripts/waylamp.gd` does the rest. `scripts/chart.gd` draws the map and
keeps what has been walked past.

```bash
godot --fixed-fps 60 -- --area=viaduct --bot=first                                       # gate to the bell yard
godot --fixed-fps 60 -- --area=viaduct --bot=second --at=99,45 --done=toll,bells         # to the shrine, and the leap
godot --fixed-fps 60 -- --area=viaduct --bot=third --gifts=leap --at=79,26               # over the islets to the Bell Warden and out
# what lies off the road (fourth, old, cairn, loft, secret, west): see the top of scripts/dev_bot_area.gd
godot --fixed-fps 60 -- --area=harvest --bot=east         # both fields, both leaf secrets
godot --fixed-fps 60 -- --area=harvest --bot=north --at=43,37   # the mill yard and the road on
godot --fixed-fps 60 -- --life        # every door there and back, what is remembered, leaves that open and close
godot --fixed-fps 60 -- --life --edges   # falls, braziers, death
godot --fixed-fps 60 -- --life --blows   # the rules of the fight, one by one
godot --fixed-fps 60 -- --area=viaduct --duel=bells,mash   # one sealed fight (toll, bells, wind, garden, ring; harvest: yard) played by a rule (mash, fair, flair, still), and what it was like
godot --fixed-fps 60 -- --area=viaduct "--view=/tmp/v,81,46;18,18,26" --sheet   # stills: x,z[,distance], and the whole map
```

## The fight

- `scripts/hero.gd`: `BLOWS` is the table of every swing. Nothing holds the hero: roll and shield get out of any swing, a press is remembered for 0.3 s, the combo for a second.
- `scripts/fray.gd`: who may strike when (one alone, two from a few, three from a crowd, never from off screen), and bodies that knock others over.
- `scripts/fx.gd`: only heavy blows stop the world for a moment. Light ones hold the hero and the one struck for three frames. `warn()` is the red spark every foe shows before it strikes.
- `scripts/feed.gd`: what fires sell. Each foe is one file: `beast.gd`, `raven.gd`, `guard.gd`, `bloom.gd`, `straw.gd`, `gourd.gd`, `warden.gd`.

## The foreground

`scripts/fore.gd` holds a layer between the camera and the world: boughs, wheat, claws and brambles as near-black, slightly blurred paintings
at a real height, so they slide past faster than the ground. A plan composes them with `frame(x, z, ...)`: where each piece sits on screen when
you stand at a spot. They always leave a clearing around the hero and fade back in a fight.

Leaves over a secret are the same layer, lower down (`COVERS` in the plan). They open in a circle from where you stand and close behind you; a raven
calls from inside until you have found it.

## Wind, life and blood

- `scripts/air.gd` is the one wind. A gust crosses the room from left to right every 6 to 11 seconds, and ivy, grass, trees, the tree's shadow, fallen leaves, flames, embers, the cape and the sound all read it. Shaders read the same values through `shaders/air.gdshaderinc`.
- Plants are redrawn 12 times a second and stop during hit-stop. Wheat rolls with the gust, parts around anyone who wades in, and can be cut (`scripts/wheat.gd`). Both rules come from [Twins](https://github.com/aronew/twins).
- `scripts/crow.gd`: ragged ravens peck, shed feathers and fly off when you come close or something dies, and return later.
- `scripts/blood.gd`: a splash along the blade, drops that fly, and stains where they land. `Fx.blood.amount` sets how much; 0 turns it off.
- `--shot=out.png,alive` saves four moments of one gust and one kill.

## World and design

The plan for the game is in [docs/GAME.md](docs/GAME.md). The generator still makes the earlier world of small rooms. `node tools/world/test.js 30` generates and checks 30 worlds; `python tools/world/draw.py tools/world/emberfall.json map.png` draws one (needs Pillow).

Fonts: Grenze Gotisch and Alegreya Sans, both SIL Open Font License (`assets/fonts/`).

## The fresh start: two fights

The original game begins again here. Nothing is added until what is here is worth doing twice. The rest of this file describes the first version, which stays as it was.

- Play it: `godot -- --area=first` for the small ones, `godot -- --area=first --fight=hart` for the Hart, who is the **first boss** and will stand late in the world, after a lot of exploring. For the browser: `web/build_first.sh` builds both to `build/first`, with their own page (`web/first.html`). H changes from one to the other at the end of a fight.
- Two floors (`First` picks one when it opens). The Hart has the court with the crack, `art/levels/first.py`. The small ones have `art/levels/wide.py`: a yard with about 20 units of open floor and, over a causeway, the Hermit's round court with about 19. The old court has 8, too little for a group.
- The world's rule: dark creatures that pass for something ordinary, each living on stolen light. Warm light is yours, cold light is theirs. **One cut of the sword, one light.** A small one has one, the Hermit three, the Hart eight.
- The idea of the fight: hold to throw sparks from the lantern; dash *into* what is thrown at you and the world holds its breath, and the next press (or the held fire) is one great cut.
- **Two beats against the small ones: put it down, then the sword.** One goes down at half its health from sparks (once), when you dash through it, or by its own mistake. Within about two units of it the same press is the sword: its light goes home and the body flies where you aim, or at whoever stands about there (`First.way_on`). Whoever it meets takes 5 and goes down too. A Wick or Mock flies 11 units and stone turns it once; a Burr curls up, flies 19, and goes on from one to the next. The Hermit is too heavy to throw, but a body thrown at him makes him sit.
- Four lights brought home mend one flame (`Kindler.share`; three with the tin cup), only against the small ones.
- The small ones. Each passes for something ordinary, has **one** attack, and asks one question that the others do not. All of them wake in groups, never more than two attack at once, and after a loss the groups already beaten stay beaten.

  | Who | Looks like | Attack | What to do | Then |
  |---|---|---|---|---|
  | Wick (`wick.gd`), 1 light | a heap of leaves; a live one shows a beak | swallows its light, spits one shot at you and two where you are going | turn, or dash into it (it falls over) | spent: double damage |
  | Burr (`burr.gd`), 1 light | a thorn bush that now and then opens its eyes | curls up, spins, and rolls along the road it shows; stone turns it twice | step aside, or dash through it; it bowls over its friends, sparks bend its course, it rolls off an edge behind you | dizzy on its back: double damage |
  | Mock (`mock.gd`), 1 light | a raven; when the others fly up it stays | hangs above you and drops where you were | keep moving; the round shadow is the place | its beak is stuck: double damage |
  | Hermit (`hermit.gd`), 3 lights | a hooded statue | turns, with an arm of shots for every light it still has; fewer arms turn faster | walk round with the arms, or dash through one; a Burr that rolls into it knocks a light loose | sits down: double damage |

  The first time through is fixed (`First.COURSE`: each new kind alone or with one you know, then mixed; fourteen lights). One group is awake at a time, and you choose the order by where you walk. After a win `First.deal()` deals a different and fuller mix. What they share is `small.gd`; to add one, extend `Small`, and enter it in `First.kinds`.
- The Hart (`scripts/first/hart.gd`): cast (against walking on without looking), leap (against standing still), charge (against thinking distance is safety). Never the same one twice running, the cast always first. A charge ends in a pillar (stuck, double damage) or at an edge (it teeters: a cut or five sparks push it over). Below half it does more of each. While you fight the small ones it stands out in the mist and watches, and is gone when the last one falls.
- Every number is in `TUNE` at the top of each file. `creature.gd` is what all creatures share, the Hart too.
- You (`scripts/first/kindler.gd`): 6 units a second with no run-up, a dash of 4.5 units with a kept press and a forgiving landing, three hearts, 2.4 s of safety after a hit. A fall costs a moment, never health.
- **Lowlight, the first four rooms** (`godot -- --area=lowlight`, and the big button on the page). The layout comes from the kit's world generator, seed 11 with 36 rooms (`docs/world_seed11.png`); `art/levels/area_one.json` holds rooms 0 to 12, up to the first boss. Rooms 0 to 3 are built, as one piece of ground: a loop round a drop (`docs/lowlight_map.png`, which gives every secret away).
  - The way through: wake up, a ring that closes in the leaf court, the cold hearth, the roost, a second ring round the great fire. The fire is the ability: **the burning dash**, no new button, and thorns you dash through burn away for good. Then the short way home opens, three pockets you walked past earlier, and the road to the graveyard, which turns blue as you walk.
  - Two changes to what the generator drew: the short link between rooms 0 and 3 is shut by thorns, because otherwise the ability is a minute away, and its hidden door between rooms 1 and 2 is open, because it is then the only way on.
  - Eleven things to find: three caged ravens that fly with you and knock one creature down per fight, three thirds of a flame, the glove, the candle, the mirror, the cup, and the fire. `find.gd` has them, `lowlight.gd` (`CARDS`, `equip`) what they do.
  - The ground: `python art/levels/lowlight.py` checks the plan (`tiles.py` turns the generator's tiles into ground), `art/blender/build_parts.sh lowlight python` builds it in four parts and proves it, `python art/levels/draw.py lowlight` draws the map. `art/blender/build_lowlight.py` makes the thorns, the black branches, the cages, the jars and the keepsakes.
  - `field.gd` is the ground every fight stands on (who is up, whose turn it is, lights flying home, the camera). `lowlight.gd` is the world. `ring.gd` is a fight that closes: branches rise, waves drop in, and after a loss it opens again. `thorns.gd` the walls, `blaze.gd` the line of fire behind the dash, `jars.gd`, `friend.gd` the ravens, `postlamp.gd` the lamps, `low_hud.gd` the map, names, cards and one line of help for as long as it is true.
  - It is saved by itself (`Game.save`, `user://lowlight.json`); `--fresh` starts over.
  - Tests: `godot --headless --fixed-fps 60 -- --area=lowlight --play=whole --as=fair --seed=1 --limit=500` plays all of it (`walk`, `fair`, `sharp`; `--from=N --at=x,z --done=a,b` starts further along, `--frail` loses once in every fight). `--play=locks` with `--rings` or `--walls` tries every dash from every edge and says what can be reached too early. `--play=tour "--spots=x,z,dist;..." --pics=prefix` takes pictures, `--count` and `--cpu` say what costs what.
- The rest: `bolts.gd` every shot in the air, `first.gd` the room, the course of both fights and the camera, `first_hud.gd` what is drawn over the picture. The creatures are `art/blender/build_hart.py`, `build_wick.py` and `build_strays.py [burr|mock|hermit]` (what they share is `darkkit.py`), the sounds `art/audio/make_first.py` (no bells or chimes).
- Tests: `godot --headless --fixed-fps 60 -- --area=first --fight=small --play=fair --fights=4 --seed=1`, or `--fight=hart`. Players: `still`, `walk` (never dashes), `fair` (sees late, aims badly), `sharp`. Each fight prints its length and the hits taken. Against the Hart `fair` should win most of the time in 15 to 27 s and `walk` should lose close; against the small ones `fair` and `sharp` should nearly always win, in 22 to 45 s, and `walk` about half the time. With `--fight=small` also `--play=edge` (one is shot off the stone), `--play=throw` (one body into another, one over the edge, a Burr from one to the next), `--play=swap` (from one fight to the other and back), `--play=look` (the watcher in the mist), `--play=line` (all the models side by side). `--pics=prefix` saves pictures (needs a window), `--only=dead1,card` just some of them.

## On the side: Put Out the Light

A separate small game in the same ink, with no fighting. It shares the big game's look, wind, leaves and hero model, and changes nothing in it. A few minutes long, without a word.

One button, the lantern. **Your light shows you the way, and shows you to it.** Light burns dry leaves, and fire runs with the wind. Something very tall wades in the mist and strikes whatever shines. Put the light out, get under leaves, or make use of it.

- Play it: `godot -- --area=dark`. For the browser: `web/build_dark.sh` builds it to `build/dark`, with its own page (`web/dark.html`).
- Where things are: the floor plan is `art/levels/dark.py`, the creature and the door `art/blender/build_stalker.py`, the sounds `art/audio/make_dark.py`, the scene `scenes/dark.tscn`, everything else `scripts/dark/`.
  - `dark.gd` runs the five parts, what a death gives back, the camera and the dawn. `stalker.gd` is the creature: what it senses, what it does, and its legs and neck. `dry.gd` is leaves and fire. `post.gd` lamps, `door.gd` the door, `bearer.gd` you, `dark_hud.gd` the few things drawn over the picture.
- Nothing can be lost for good: burning only ever opens the way, and a death puts back the leaves, lamps and door as they stood when that part began.
- Tests, each a few seconds: `godot --headless --fixed-fps 60 -- --area=dark --play=solve` walks all of it through the real buttons. `--play=solve --touch` does it with fingers, `--play=solve --again` also walks again after the end, `--play=blind` never lights the lantern and must get nowhere, `--play=blunder --beat=2 --seed=3` keeps the light up and checks that every death gives everything back, `--play=lag --beat=4` is caught on the bridge. `--beat=0..4` starts at a part, `--pics=prefix` saves pictures (needs a window), `--loud` prints every strike, `--cost` the time per frame.
