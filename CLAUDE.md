# Emberfall: what the game's maker wants

Wishes they have stated. They hold for anything made in this repository, including a fresh start.

## What the game is about

The maker's verdict after playing Lowlight with the lantern and the burning dash (December 2026):

- **Loved, keep it:** the art direction, how the world looks, the enemies, jumping across gaps the way you do, the movement, how you get around.
- **Hated, never again in any disguise:** the big candle (the caged great fire, the hearth), the whole lantern thing (sparks, lights flying home, lighting lamps), burning the vines away, and a first level built around finding flames for an ability that only gets you past a barrier. In their words: lame, stupid, cheesy, pointless.
- **Gaining abilities to open ability gates is not the goal of a metroidvania.** AI keeps thinking it is and builds the game around it, "which is just fundamentally wrong". What is fun: running around, the combat, exploring, progressing. Judge every place by that. Nothing on the road is locked by an ability.
- The two skills (a bullet-hell metroidvania kit and a hammer-launch kit, both from Bloody Hell, "really fun to run around in, do the combat, explore, and progress") are to be followed closely. The maker said the old Lowlight did not, and that was right: no money, no shop, no builds, hardly any gap to dash, few enemies, nothing left to do on a second visit. **Never commit the skills themselves.**

## Wishes that hold everywhere

- **No bells.** Not as places, bosses, props, sounds, names or story. The first version still has them (the Bell Warden, the bell yard, the fallen bell, `bell.wav`); do not carry any of it over.
- The inked comic look stays as it is. It is the best thing here.
- Ravens and crows are black, not grey, with tattered wings. No pigeons.
- Places feel alive: wind, moving leaves, birds.
- Secrets are hidden under leaves, behind dark shapes in the layer nearest the camera.
- More world to explore before the first boss. Do not hand out abilities too early.
- Not too many puzzles. Never let anyone search for something that is not there. No collecting lights to open a gate.
- Fights must be fun, not a chore. Get one room with one enemy right before adding anything else.
- Groups need room: 20 or more units of open floor, one group awake at a time, two attackers at once at most. Mix kinds in every group; each kind asks for a different answer from the player.
- **The Hart is the first boss.** The maker fought him, needed several tries, and likes him as he is: do not change that fight unless asked. He belongs late, after plenty of exploring.
- **Weird dark creatures, unique to this game.** They pass for ordinary things (a dead tree, a heap of leaves). The small ones: Wick (heap of leaves, spits), Burr (thorn bush, rolls), Mock (raven, drops from above), Hermit (statue, turns with arms of shots). The maker says they look good and "we have a little roster". On the fence about the Hermit: the first arena was too small to judge him in.
- **More dark places wanted, a graveyard first of all.** They showed five pictures from Dead Cells for ideas: a gallows wood in teal light, a red ember pit with chains, a blue graveyard with cold flames, hanging cages in violet, a green bone hall with tall windows. Take the ideas, never copy the pictures. What they share: one colour of light per place, everything near the camera black, something hanging.
- **No hard cuts between places.** The next environment is seen slowly while walking towards it, so that one blends into the other. It goes by how far you have walked, never by crossing a line, and it works the same on the way back (`colour()` in `lowlight.gd`).
- **The layout comes from the skill's generator** (`world.js`, then `check.js`, then rooms redrawn by hand). Drawing it from the rules instead fell flat: "it doesnt feel like a top down metroidvania it feels really lame". "Rebuild from this map" is what the maker said to seed 11, `--rooms 36`, rooms 0 to 12 (`art/levels/area_one.json`, picture `docs/world_seed11.png`).
- Built a stretch at a time; the maker plays each one before the next starts.

## Where it stands

The fresh start lives in `scripts/first/` (place name "first" is the practice ground, "lowlight" the world). "Put Out the Light" (`scripts/dark/`) was a side experiment and is not continued.

Lowlight was rebuilt after that verdict. **Claude's design, not judged by the maker yet:**

- A hunt, not a collection. "Hunt the Hart." He stands in sight across the drop from where you wake, the road to him is open from the first minute, nothing is locked. Everything beside that road makes you stronger.
- One weapon, the sword (`hunter.gd`): a blow puts a small one on its back, the next sends it flying into the others; held back, the swing goes all the way round; shots can be struck back; dashing through an attack gives the long cut; blood fills a flask that mends you, or is spilled all at once in the red hour (the broken blade, behind the second ring).
- Progress (`lowlight.gd`): teeth are money, chests with teeth open with a blow, a grindstone is rest and save, a hide frame beside it opens the coat (`board.gd`, `coat.gd`: patches of one to five squares, about 14 squares of room for 49, so a build is a choice). The Tailor sells, near the start and again before the Hart. What you put down gets up when you rest or fall; half your teeth stay where you fell. Dead trees fell into bridges for good, cracked walls break when something is thrown into them. No patch is ever a key.
- The ground (`art/levels/lowlight.py`): rooms 0 to 5 of the map (5 is the graveyard) and the Hart's court; sixteen groups, two rings, about twenty things to find.
- Left out of the hammer kit: its weapons, sliding-block puzzles.
- Next, only after the maker has played it: a fork that meets again, a gap too wide to dash (room 8), more dark places.
