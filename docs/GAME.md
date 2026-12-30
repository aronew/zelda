# Emberfall (working title)

**In one line:** a hand-inked, top-down adventure through one connected ruin over a misty drop, where the wind carries you and fire opens the way.

![The Broken Viaduct](viaduct.jpg)

## What it should feel like
Fighting and moving come first. Puzzles are a change of pace, not the point.

- **Big places.** About 18 to 20 rooms, each two or three screens wide. Stone courts joined by bridges; drops instead of walls.
- **Fights that close behind you.** Thorns rise, enemies land on marked spots in waves, and the court opens for good when it is over.
- **Few puzzles.** About one room in five, never two in a row. Only three kinds: push the stone, burn the ivy, send fire along the wind. No keys, spike timers, hidden buttons or double plates.
- **Something to find** in most rooms: a hidden court, a shortcut, a heart.
- **Fair drops.** Walking and rolling stop at an edge. Only a hard hit throws you off, and that costs half a heart. Enemies can be knocked off too.

## Gifts, in order
| Gift | Where (doors from the start, furthest about 12) | How it is earned | Opens | In a fight |
|---|---|---|---|---|
| **Gale Leap** (built, comes too early today) | about 5 | the Bell Warden | drops up to about 4 units | crosses to another court; nothing hits you in the air |
| **Ember** (built, for one ivy wall) | about 7 | sealed waves, then an ambush you burn your way out of | ivy walls | planned: burns enemies |
| **Wind vane** (planned) | about 9 | the second boss | longer drops, downwind | planned: turns fire |
| **Tether** (planned) | about 11 | sealed waves | the longest drops, by a hook | planned: pulls enemies |

You start with roll, three-hit slash, shield and lantern, so the first five doors carry themselves.

### How a gift is given
1. **Earn** it in a fight. Never lying in a corridor.
2. **Take** it: the hero lifts it, cannot be hurt, and a card shows its picture, name and one line.
3. **Use** it at once. The button hint appears at the first obstacle, not at the pickup. No enemies there.
4. **Test** it: a stretch that needs it several times, then a brazier.
5. **Look back:** at least one earlier place that was closed is now open.

The ambush after a pickup is used once in the whole game, for the Ember.

## Secrets
In about half the rooms, none in the last area. Nobody needs one to finish.
- **Under the leaves** (two in three): a red ivy canopy over real floor. Walk in and it opens in a circle around the hero, then closes behind.
- **False wall** (one in three): cracked stone with dust drifting from it. Better rewards.
- Some hold hearts or other finds, some hide a door or a shortcut, and a few early ones hold almost nothing: they teach you to walk into the leaves.
- Kept away from entrances. The clue is sound: a raven calls from inside every few seconds when you are near.

## Enemies
| Enemy | Job | From |
|---|---|---|
| **Thornback** (built) | circles, then lunges | start |
| **Bloom** (built) | fires from where you cannot reach | start |
| **Cinderpod** | walks at you and bursts; hurts its own side more | area 1 |
| **Hollow Archer** | threatens from range; its arrow can be sent back | area 1 |
| **Shieldbearer** | holds ground; get behind it or break its guard | area 2 |
| **Bellhopper** | rings of force on landing | area 2 |
| **Mistcrawler, Millstone, Ravenmonger, Gravewarden** | ambush, charge, blink, one big one per fight | after the leap |

A wave mixes one that pins you, one that moves you and one that threatens from range. Harder means new mixes, not more health.

## Next to build
1. Two areas between the courtyard and the viaduct, five or six rooms, with Cinderpod, Hollow Archer and Shieldbearer, leaf secrets, and gaps you can see but not cross.
2. In the viaduct, the Bell Warden moves to the sealed court in front of the shrine and guards the leap. The ring in the west gets another fight, and the Ember moves to a later area.

## First big area: the Broken Viaduct (built)
As it plays today, before the changes above.

1. The courtyard's rune door opens onto a terrace over the mist.
2. Cross the first court and the long bridge, under fire from blooms you cannot reach yet.
3. A court seals: two waves.
4. The shrine: the Gale Leap. The bridge behind you falls.
5. Leap back by the broken isle and the gallery (a heart), and drop into the first court again.
6. Leap west to the ring and the Bell Warden, who leaves the Ember.
7. Burn the ivy wall. The way on is not built yet.

Also there: a hidden court with a heart, and the two bloom perches.

## Where the older plan stands
`tools/world/` still generates the earlier world of 31 small, one-screen rooms with nine kinds of lock ([map](world.png), [locks](rooms.png)). Its proof that gifts and gates always work out is worth keeping; its rooms and most of its locks are not. It has not been changed yet.

## Not decided or not tested
- The viaduct has only been checked by a bot from start to end. Difficulty, jump feel and camera need more hands on them.
- Frame rate on a real graphics card or phone is not measured.
- Nothing is saved between sittings.
- Two enemy types and one guardian so far. The story is a placeholder.
