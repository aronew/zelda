# Emberfall: what the game's maker wants

Wishes they have stated. They hold for anything made in this repository, including a fresh start.

- **No bells.** Not as places, bosses, props, sounds, names or story. The first version still has them (the Bell Warden, the bell yard, the fallen bell, `bell.wav`); do not carry any of it over.
- The inked comic look stays as it is. It is the best thing here.
- Ravens and crows are black, not grey, with tattered wings. No pigeons.
- Places feel alive: wind, moving leaves, birds.
- Secrets are hidden under leaves, behind dark shapes in the layer nearest the camera.
- More world to explore before the first boss. Do not hand out abilities too early.
- Not too many puzzles.
- Fights must be fun, not a chore. The first version's felt stiff and like a task. Get one room with one enemy right before adding anything else.

The plan: the original game starts over from scratch, using the maker's bullet-hell-metroidvania skill (never commit the skill itself).
The fresh start lives in `scripts/first/` (place name "first"): two fights, each on ground of its own.
- **The Hart is the first boss.** The maker fought him, needed several tries, and likes him as he is: do not change that fight unless asked. He belongs late, after plenty of exploring.
- **Weird dark creatures, unique to this game.** That is the look of everything that lives here. They pass for ordinary things (a dead tree, a heap of leaves) and live on stolen cold light; one cut of the sword puts out one light.
- The small ones: Wick (heap of leaves, spits), Burr (thorn bush, rolls), Mock (raven, drops from above), Hermit (statue, turns with arms of shots). The maker says they look good and "we have a little roster". On the fence about the Hermit: the first arena was too small to judge him in. Mix kinds in every group; each kind asks for a different answer from the player.
- The maker found the small arena "really difficult to fight all of them at once". Groups need room: 20 or more units of open floor, one group awake at a time, two attackers at once at most.
- Being tried, not judged yet: a creature that is down can be struck with the sword and flies into the others; lights brought home mend you; the wider ground (`art/levels/wide.py`).
- **The first area is being built** ("Start the first area"). The map of all of it is `art/levels/area_one.py` (picture: `docs/area_one.png`), drawn before any room. It is built a few places at a time, and the maker plays each stretch before the next one starts. Built: "Lowlight" (`art/levels/lowlight.py`, `scripts/first/lowlight.gd`): landing, leaf court, hearth, thorn yard, roost, lookout. Not built: everything behind the thorn wall and the gate.
- **The maker has played Lowlight and it fell flat:** "it doesnt feel like a top down metroidvania it feels really lame". Keep the look; the layout and the goal are the problem. They looked for a third great light that was not built (never let anyone search for something that is not there) and are not sold on collecting lights to open a gate.
- What went wrong: Lowlight was drawn by hand from the skill's rules. The skill's own world generator was never run, and the gate of lights was Claude's idea, not the skill's. Lowlight is under two of the skill's rooms in size, gives no ability and has one thing to find. **The layout has to come from the skill's generator** (`world.js`, then `check.js`, then redraw rooms by hand): about 13 rooms up to the first boss, abilities as the keys, locks seen before their key, two ways round that meet again, drops that lead back, fights that close in waves, something to find in nearly every room.
- Proposed to the maker, not yet confirmed: seed 11, `--rooms 36`, rooms 0 to 12. Burning thorns is learned in room 3, the Hart waits in room 11 and gives the leap, and Lowlight turns into the graveyard in rooms 4 and 5.
- The idea of the area so far (in doubt, see above): the dark creatures stole the light, you bring it home. A place that is dealt with stays lit and quiet for good. One new ability about halfway (burning thorns), one from the Hart when he is beaten (the leap).
- **More dark places wanted.** The maker loves the look of this first dark place and asked for others like it, **a graveyard first of all**. They showed five pictures from Dead Cells for ideas: a gallows wood in teal light, a red ember pit with chains, a blue graveyard with cold flames, hanging cages in violet, a green bone hall with tall windows. Take the ideas, never copy the pictures. What they share: one colour of light per place, everything near the camera black, something hanging.
- **No hard cuts between places.** The maker wants to start seeing the next environment slowly while walking towards it, so that one blends into the other. It goes by how far you have walked, never by crossing a line, and it works the same on the way back. (In Lowlight the colours still change at a line, over about a second.)
- A second skill, the hammer-launch kit, was read for ideas (never commit it either). Claude's reading, not yet confirmed by the maker: useful for the world later: half the rooms without enemies, new enemies introduced in easier rooms, every lock seen before its key, quiet places that teach an ability, secrets you can see but not reach yet. Left out: its weapons, sliding-block puzzles, coins and upgrade shops.
"Put Out the Light" (`scripts/dark/`) was a side experiment and is not being continued.
