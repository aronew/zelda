# Emberfall

A 3/4-view action-adventure prototype that looks like an inked comic. Three places, joined both ways: the courtyard (fight two
thornbacks, push the stone onto the plate, leave through the rune door), the Hollow Harvest (farm terraces at dusk, wheat you can
cut, pumpkins that get up, scarecrows that shoot, secrets under the leaves) and the Broken Viaduct (bridges over mist, the Gale
Leap, a sealed fight, two hidden hearts, the Bell Warden).

![The Hollow Harvest](docs/harvest.jpg)
![The viaduct](docs/viaduct.jpg)

Open the folder in **Godot 4.7** and press F5.

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move | WASD, arrows | Left stick |
| Slash (3-hit combo) | J, X, left click | X |
| Block (raise it just in time to parry) | K, C, Shift, right click | RB |
| Roll; at a drop, leap (once found) | Space | A |
| Lantern | L, 3 | Y |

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

## Making a big area

`art/levels/viaduct.py` and `harvest.py` are floor plans: courts, bridges, pillars, walls, ivy, exits, and marks for what happens where.
`build_area.py` dresses them: in stone like the courtyard (paving, chipped rims, cliff faces, arches, piers in the mist, ivy), or, with
`THEME = "field"`, in earth and timber (`field.py`: paths, tilled beds, fences, hay, a silo, a mill, drowned barns). It writes the model, the minimap and an edge map, which tells the game how far every point is from a drop.

```bash
pip install bpy==5.3.1 numpy scipy pillow shapely
python art/blender/build_area.py viaduct    # or harvest; about 15 s; ends with PROVED or a list of what is wrong
python art/blender/build_props.py           # gate, bloom, shrine, brazier, heart, Bell Warden, pumpkins, scarecrow, sails
python art/paint/paint_fore.py              # the black shapes nearest the camera
```

`art/levels/prove.py` walks the plan like the hero does: what must be reachable on foot, what must not be yet, what the
leap opens, and that nowhere is a trap. What happens in a place is in `scripts/viaduct.gd` and `scripts/harvest.gd`; what they share is in `scripts/realm.gd`.
Each place sets its own air, shadows and leaf colours in `mood()`.

```bash
godot --fixed-fps 60 -- --area=viaduct --bot=first        # gate to gallery
godot --fixed-fps 60 -- --area=viaduct --bot=second --gifts=leap --done=bridge,sealed,heart2 --at=34,9   # to the end
godot --fixed-fps 60 -- --area=viaduct --bot=third --gifts=leap        # the secret court
godot --fixed-fps 60 -- --area=harvest --bot=east         # both fields, both leaf secrets
godot --fixed-fps 60 -- --area=harvest --bot=north --at=41.4,46.4   # the mill yard and the way out
godot --fixed-fps 60 -- --life        # every door there and back, what is remembered, leaves that open and close
godot --fixed-fps 60 -- --life --edges   # falls, braziers, death
godot --fixed-fps 60 -- --area=viaduct "--view=/tmp/v,34,24;10,24,26"        # stills: x,z[,distance]
```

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
