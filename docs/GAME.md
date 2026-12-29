# Emberfall (working title)

**In one line:** a hand-inked, top-down adventure through one connected ruin, where fire opens the way and the wind decides where fire can go.

![The world](world.png)

## The idea
Red ivy has swallowed the ruin and stilled its wind. You carry a lantern. **Fire burns the ivy, and wind carries fire.** Sword, shield and roll stay as they are; the lantern and the wind are what make the game its own.

## What comes from where
| From the bullet-hell metroidvania kit | From the tiered dungeon kit | Our own |
|---|---|---|
| One connected world of five areas | One screen per room, like the courtyard | Wind you can turn, for the whole world at once |
| Gifts that open old gates | One lock per room, answer in the room or close by | Fire that spreads downwind |
| Loops, and one-way ledges that lead home | A new trick is shown alone first, then with enemies | Ivy as wall, and as enemy territory |
| Rests near everything; opened ways stay open | Spike clocks, hidden buttons, keys, reach puzzles | The lantern as your second pair of hands |

**Left out:** guns and bullet patterns, four-player floors, gear stars and crafting. They pull towards other games.

## Four gifts, each with more than one use
| Gift | Opens | Also |
|---|---|---|
| **Ember**, the lantern burns | ivy walls | lights braziers, frightens beasts |
| **Gale leap**, the roll carries you | 3-tile drops | dodges over low attacks |
| **Wind vane**, turn the wind | 5-tile drops, but only downwind | fire spreads that way, and so do leaves and flames in a fight |
| **Tether**, throw the lantern and pull | 7-tile drops with a hook | leave the lantern on one plate while you stand on the other |

You always walk past a gate *before* you find what opens it.

## Room locks
Push the stone · find the hidden button · clear the room · bring the key · light all three braziers · cross two spike clocks · hit a rune across a drop · carry fire round corners by turning the wind · hold two plates at once.

![Six locks](rooms.png)

## The generator
`tools/world/world.js` makes a world, `prove.js` plays it on paper, `draw.py` draws it, and `test.js` checks many. The proof covers every order of gifts and keys under every wind:
- every room can be reached, and none before its gift;
- there is always a way back to the courtyard, whatever the wind;
- each block can be pushed to its plate, each spike lane crossed, and each fire puzzle needs more than one wind.

It plans rooms; it does not draw them. `emberfall.json` (seed 6, 31 rooms) is the current pick. Good rooms should then be reshaped by hand.

## Not decided or not tested
- Nothing here has been played yet. Jump lengths of 3, 5 and 7 tiles are plans until the leap exists.
- Guardians, enemy types, upgrades and the story are only placeholders.
- The courtyard was built by hand from one picture. New rooms need a builder that dresses any floor plan in the same style. That is the biggest piece of work.

## First playable piece: Emberfall, five rooms
Courtyard > stone room in the west > **Ember** > back past the ivy you could not pass, and burn it. It tests the whole loop at the smallest size.
