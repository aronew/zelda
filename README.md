# Emberfall

**New here? Read [GDD.md](GDD.md) first**: what the game is, its angle, what is built and what comes next. What the maker wants is in [CLAUDE.md](CLAUDE.md). The game that is being worked on is [the fresh start](#the-fresh-start-lowlight), further down; everything before it describes the first version, which is not continued.

The first version: a 3/4-view action-adventure prototype that looks like an inked comic. Three places, joined both ways: the courtyard (fight two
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

## The fresh start: Lowlight

The original game begins again here. What it is about is written down in `CLAUDE.md`: running around, fighting, exploring and getting stronger, without any hurry. No ability is ever a key. The rest of this file describes the first version, which stays as it was.

- Play it: `godot -- --area=lowlight`. Two practice fights: `godot -- --area=first` (the small ones) and `godot -- --area=first --fight=hart`. For the browser, `web/build_first.sh` builds all of it to `build/first`, with its own page (`web/first.html`).
- **It begins in Hell**, before the Devil on his throne. You are not in the book, so he cannot keep you: the way up ends in your own grave, and you dig yourself out into the graveyard. From there it goes west and round to the Hart.
- **No errand.** The Hart can be seen across the drop near the start, but nothing sends you to him, and nothing is locked. Everything beside the road makes you stronger.
- **One thing at a time.** `lessons.gd` holds every sentence the game says about itself: each comes up where it is first needed, with its key, stays until you have done it, and never comes back. `talk.gd` draws the balloons.

### The fight

- You (`scripts/first/hunter.gd`): 6 units a second with no run-up, a dash of 4.5 units with a kept press and a forgiving landing, three hearts at first, 1.7 s of safety after a hit. A fall costs a moment, never health.
- One sword. **Three blows are as much as a small one takes at once: then it springs back out of your reach and strikes, whatever you do.** After its attack it is worn out, and that is your time. Held back for half a second, the swing goes all the way round and puts whoever it finds on their backs. The blow that ends one throws it, and whoever it meets is hurt too. A blow turns shots back to whoever you aim at. A dash gets you out of any swing.
- Dash *into* what is thrown at you and the world holds its breath: the next press is the long cut. Every blow draws blood into a flask; a third of it mends a heart (hold the key), all of it at once is the red hour, once you have the broken blade.
- The small ones. As long as one has not seen you it has a life of its own: it walks about its ground and does what its kind does (`deeds()`). It sees you from about the edge of the picture, stops, looks at you with three strokes of ink over its head, and comes for you; lose it and it goes home. It has **one** attack with a long breath before it, and asks one question that the others do not. The first of each kind is alone. Later there are groups, never more than two attack at once, and while one group is at you the next only watches.

  | Who | Looks like | Attack | What to do | Then |
  |---|---|---|---|---|
  | Wick (`wick.gd`), 1 light | a beaked thing that stalks about on thin legs and pecks | swallows its light, spits one shot at you and two where you are going | strike them back, turn, or dash into it | spent |
  | Burr (`burr.gd`), 1 light | a thorn bush with a skull; digs, and rolls on its back | curls up and rolls along the road it shows; stone turns it once | step aside, or dash through it; it bowls over its friends and rolls off an edge behind you | dizzy on its back |
  | Mock (`mock.gd`), 1 light | a raven that is too big; preens, spreads its wings, flies a round | hangs above you and drops where you were | keep moving; the round shadow is the place | its beak is stuck |
  | Sow (`sow.gd`), 1 light, twice as tough | a fat gravedigger pig in a bonnet with a spade; digs, leans on it, sniffs | heaves the spade up and brings it down on a fan of ground that is marked before | step out of the fan to her side, or dash through her | the spade is stuck |
  | Hermit (`hermit.gd`), 3 lights | a hooded statue on six thin legs, out for a walk; when it sees you it pulls them in | turns, with an arm of shots for every light it still has | walk round with the arms, or dash through one; throw somebody into it | sits down |

  Their tempo: a move is over in about a third of a second, then they hold still, trembling, for the rest of the warning. Twice as slow they waded through water, without the pauses they ran on fast forward. What they share is `small.gd`; to add one, extend `Small` and enter it in `Field.kinds`. `field.gd` is the ground every fight stands on (who is up, whose turn it is, the camera).
- They are black on dark ground, so they stand out by light: each throws a patch of cold light on the stone (`pool.gdshader`), has a hard edge of light along its back (`rim` in `toon.gdshader`), and nothing dark stands within three steps of where it belongs. The camera leans towards whoever has not seen you yet (`view()` in `field.gd`).
- **A hit** (`HITS` in `hunter.gd`, `WHITE` in `small.gd`, `Fx.jolt`): the world stands still for a twentieth of a second, whoever was struck turns white as paper with only its ink left, its body is thrown back, and the screen jumps along the blow and swings back, four times in a fifth of a second. The third blow of a row does more of all of it, the last one and the great swing the most, a Hermit's stone and the Hart's hide less. The strongest shake counts, they never add up. Dashing through an attack slows the world for a third of a second, against the Hart for twice that.
- **The Hart** (`hart.gd`), the first boss: cast (against walking on without looking), leap (against standing still), charge (against thinking distance is safety). Never the same one twice running. A charge ends in a pillar (stuck) or at an edge (it teeters, and a few blows push it over). Below half it does more of each. He fights as he always did; only what hurts him has changed, and his hide is thick enough that he lasts as long as before.
- Every number is in `TUNE` at the top of each file, and at the top of `hunter.gd`.

### Lowlight (`lowlight.gd`)

- **Hell** (`hell.gd`, plan `art/levels/hell.py`, `art/blender/build_hell.py` and `build_hellfolk.py`): one small round island in the lava, no enemies. Four people (`folk.gd`, and one file each): the Devil (`devil.gd`), the clerk with the book (`clerk.gd`), a doorman on a barrel who wants to be hit and so teaches you to fight (`imp.gd`), and the Tailor at his stall. What they say depends on what has happened, each thing is said once, and none of it has to be heard. Whoever you beat sits there afterwards (`guest.gd`). Beside every grindstone up in the world is a crack (`crack.gd`) that takes you down and back up again. Your first death lands you there once. It stands at (90, 0, 160) in the same scene, with its own light, smoke and a flatter camera.
- **The way up** ends in your grave (`grave.gd`, `art/blender/build_grave.py`): five dates on the stone, four of them struck out.
- **The graveyard** (`yard.gd`) is rooms 4, 5, 6, 7 and 9, five parts with a name each. `art/levels/yard.py` cuts an open way out of the rooms, the rest of the ground is graves. `art/blender/build_stones.py` makes 41 single stones, `build_yard.py` places about 4400 of them, paints the ground (`assets/yard/floor.png`) and the map of the fog (`fog.png`: how thick, and what light is in it; `--fog` paints only that) and writes `yard.json`: where every stone, flame, patch of mist and pair of eyes is, every figure in the fog (`watcher.gdshader`) and every hand out of the ground (`alive` in `stone.gdshader`). The fog is four sheets over each other (`Yard.sheets`, `fog.gdshader`); Hell has three, painted by `art/blender/fogmap.py`. The game draws them as crowds (`stone.gdshader`), so all of it costs no more than a court full of leaves. You can walk only on the open way; a low fence of air stands round it, and what falls still finds the ground behind it (`Stage.under`). The camera looks flatter here and gets steeper as you walk west (`Yard.dusk`).
- The layout comes from the kit's world generator, seed 11 with 36 rooms (`docs/world_seed11.png`); `art/levels/area_one.json` holds rooms 0 to 12. Built are rooms 0 to 7, 9 and the Hart's court, walked from the graveyard in the east to the Hart (`docs/lowlight_map.png`, which gives every secret away).
- **Things to do in the graveyard.** Nobody up there gets into Hell, so they wait: seven of them in a queue before its back door (`waiting.gd`, also the widow and the priest), a head without a body that walks with you and talks (`loaf.gd`) and the body that feels about for it at the other end (`lost.gd`). Twenty stones can be read (`reads` in `yard.json`, the words in `art/levels/lowlight.py`). A chapel stands in the middle of the widest rift. Nothing points at any of it and none of it has to be done.
- **Drops instead of walls.** In the leaves a road asks for a dash every 20 units or so, in the graveyard every 40 (`--play=reach` counts them, `CRACKS` in `lowlight.py`). A drop is under 4 units or over 6: you can cross it or you need not try.
- **Teeth** are money (`teeth.gd`): one or two from everything you beat, a few from chests with teeth of their own that open with a blow (`chest.gd`), now and then one from a jar. They are small, white wherever they lie, each on a spot of ink with a glint now and then, and they come to you when you are near. About 30 by the first visit to the stall, about 100 before the Hart. The Tailor (`trader.gd`) keeps his stall in Hell, and another one in the west: every one of his things has a price tag, he says a word about whatever you stop at, and he has something new to tell each time.
- **The coat** (`board.gd`, `coat.gd`): patches of one to five squares; nine of them lie in Lowlight, 29 squares in all, and there is room for six at first and fourteen in the end. What is sewn on works. Two linings are found, two are bought.
- **The grindstone** (`whetstone.gd`): strike it and you are whole, it is saved, and everything you put down gets up again. Falling takes you back to the last one and leaves half your teeth where you fell.
- Seventeen groups of one to three, a ring that closes until three waves are down (`ring.gd`; once won it stays open), dead trees to fell into bridges (`snag.gd`), cracked walls that break when something is thrown into them (`weak.gd`), a raven in a cage of bone (`cage.gd`), eighteen things to find.
- One colour of light per place, and no hard cuts: `colour()` goes by where you stand, so the next place is already a little here.
- The ground: `python art/levels/lowlight.py` checks the plan (room for groups, gaps, no traps, what things cost and what there is to earn), `art/blender/build_parts.sh lowlight python` builds it in four parts and proves it, `python art/levels/draw.py lowlight` draws the map. The graveyard is separate: `python art/blender/build_stones.py && python art/blender/build_yard.py`. `art/blender/build_lowlight.py` makes the things in it, `art/paint/paint_coat.py` the coat, `art/audio/make_first.py` the sounds (no bells or chimes).
- It is saved by itself (`Game.save`, `user://lowlight.json`); `--fresh` starts over.

### Tests

- `godot --headless --fixed-fps 60 -- --area=lowlight --play=whole --as=fair --seed=1 --limit=500` plays all of it. Players: `walk` (never dashes), `fair` (sees late, aims badly), `sharp`. `--play=straight` goes for the Hart and nothing else. `--from=N --at=x,z --done=a,b --have=long,wrist --teeth=60` starts further along.
- `--play=hell [--part=opening,talks,imp,stall,stone,up,out,guest] [--intro]` plays the beginning: the first words, everybody's stories, the lessons, the stall, the way up and out of the grave. `--part=guest --done=hart` visits the Hart down there.
- `--play=reach` says what can be got to at the start and with everything open, and whether there is a way back from everywhere. `--play=coat --have=thirst,long,wrist,throw` sews with real clicks and keys, with `--touch` too with a finger. `--play=fall --teeth=20` falls and fetches the teeth again. `--play=shop [--spots=1]` talks, looks and buys at either stall, `--play=opening` and `--play=show --show=cage,teeth,rest` photograph single moments, `--trace` prints what every creature does. `--play=wild --seed=1 --limit=150 --have=wrist,long [--touch]` presses anything at the wrong moment and prints `NEVER` when something is so that must not be: frozen for good, a fight with nobody, standing on nothing.
- On the practice ground `--area=first --fight=small --play=track [--who=wick,burr]` writes down where a creature's root and head are, sixty times a second: how long each move takes and how long it holds still. `--play=hit [--who=burr] [--pics=prefix]` strikes one three times and once with the great swing and prints for every frame how white it is and how far the screen has jumped. `--play=poses` photographs every pose, `--play=deeds [--who=mock] --pics=prefix` everything they do on their own, and `--area=lowlight --play=teeth` teeth lying about.
- `--area=lowlight --play=meet [--who=leaf,upper]` walks every way in to every group and prints how far off it is seen, when it sees you, when it comes and what it was doing until then; with `--pics=prefix` it takes pictures of that, each a second time without the creatures, to measure how much they stand out.
- `--play=tour "--spots=x,z,dist;..." --pics=prefix` takes pictures (needs a window or xvfb), any of the others does too with `--pics=prefix --only=coat,gift`. `--film=32 --only=film` takes a strip of the first fight, eight pictures a second.
- `godot --headless --fixed-fps 60 -- --area=first --fight=small --play=fair --fights=4 --seed=1`, or `--fight=hart`. Each fight prints its length and what hit whom. They prove that it works. Whether it is fun, only somebody who plays it can say.

## On the side: Put Out the Light

A separate small game in the same ink, with no fighting. It shares the big game's look, wind, leaves and hero model, and changes nothing in it. A few minutes long, without a word.

One button, the lantern. **Your light shows you the way, and shows you to it.** Light burns dry leaves, and fire runs with the wind. Something very tall wades in the mist and strikes whatever shines. Put the light out, get under leaves, or make use of it.

- Play it: `godot -- --area=dark`. For the browser: `web/build_dark.sh` builds it to `build/dark`, with its own page (`web/dark.html`).
- Where things are: the floor plan is `art/levels/dark.py`, the creature and the door `art/blender/build_stalker.py`, the sounds `art/audio/make_dark.py`, the scene `scenes/dark.tscn`, everything else `scripts/dark/`.
  - `dark.gd` runs the five parts, what a death gives back, the camera and the dawn. `stalker.gd` is the creature: what it senses, what it does, and its legs and neck. `dry.gd` is leaves and fire. `post.gd` lamps, `door.gd` the door, `bearer.gd` you, `dark_hud.gd` the few things drawn over the picture.
- Nothing can be lost for good: burning only ever opens the way, and a death puts back the leaves, lamps and door as they stood when that part began.
- Tests, each a few seconds: `godot --headless --fixed-fps 60 -- --area=dark --play=solve` walks all of it through the real buttons. `--play=solve --touch` does it with fingers, `--play=solve --again` also walks again after the end, `--play=blind` never lights the lantern and must get nowhere, `--play=blunder --beat=2 --seed=3` keeps the light up and checks that every death gives everything back, `--play=lag --beat=4` is caught on the bridge. `--beat=0..4` starts at a part, `--pics=prefix` saves pictures (needs a window), `--loud` prints every strike, `--cost` the time per frame.
