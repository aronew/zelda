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
- No further rooms or abilities until the maker says the fights are good.
- A second skill, the hammer-launch kit, was read for ideas (never commit it either). Claude's reading, not yet confirmed by the maker: useful for the world later: half the rooms without enemies, new enemies introduced in easier rooms, every lock seen before its key, quiet places that teach an ability, secrets you can see but not reach yet. Left out: its weapons, sliding-block puzzles, coins and upgrade shops.
"Put Out the Light" (`scripts/dark/`) was a side experiment and is not being continued.
