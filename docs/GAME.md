# Emberfall (working title)

**In one line:** a hand-inked, top-down adventure through one connected ruin over a misty drop, where the wind carries you and fire opens the way.

![The Hollow Harvest](harvest.jpg)
![The Broken Viaduct](viaduct.jpg)

## What it should feel like
Fighting and moving come first. Puzzles are a change of pace, not the point.

- **Big places.** About 18 to 20 rooms, each two or three screens wide. Stone courts joined by bridges; drops instead of walls.
- **Fights that close behind you.** Thorns rise, enemies land on marked spots in waves, and the court opens for good when it is over.
- **Few puzzles.** About one room in five, never two in a row. Only three kinds: push the stone, burn the ivy, send fire along the wind. No keys, spike timers, hidden buttons or double plates.
- **Something to find** in most rooms: a hidden court, a shortcut, a heart.
- **Fair drops.** Walking and rolling stop at an edge. Only a hard hit throws you off, and that costs half a heart. Enemies can be knocked off too.

## Different places, one hand
The ink, the light and the hero stay the same. Each place changes the ground, the air, what grows there and what stands nearest the camera.

| Place | Ground | Air | Nearest the camera |
|---|---|---|---|
| **Courtyard, Broken Viaduct** (built) | pale stone, red ivy | cold blue mist | brambles, ivy |
| **Hollow Harvest** (built) | earth, wheat, pumpkins, timber | mauve dusk | wheat, bare claws, boughs |
| Ideas for later: drowned fen, ashen ossuary, moonlit hamlet | water and roots; ash and bone; roofs and snow | green; grey with embers; blue night | reeds; ribs and chains; gables |

**The foreground** is a black layer between you and the world. It slides past faster than the ground, always leaves a clearing around the hero, and fades back in a fight. Secrets hide under it.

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
- **Under the leaves** (two in three; built): the foreground lies over real floor. Walk in and it opens in a circle around the hero, then closes behind.
- **False wall** (one in three): cracked stone with dust drifting from it. Better rewards.
- Some hold hearts or other finds, some hide a door or a shortcut, and a few early ones hold almost nothing: they teach you to walk into the leaves.
- Kept away from entrances. The clue is sound: a raven calls from inside every few seconds when you are near.

## Enemies
| Enemy | Job | From |
|---|---|---|
| **Thornback** (built) | circles, then lunges | start |
| **Bloom** (built) | fires from where you cannot reach | start |
| **Cinder Gourd** (built) | a pumpkin until you are near; waddles up and bursts. Hit it and it rolls away lit: aim it at the others, it hurts them more than you | harvest |
| **Hollow Archer** (built) | a scarecrow until you are near; a thin line shows where the arrow goes. Block it, or slash it back | harvest |
| **Shieldbearer** | holds ground; get behind it or break its guard | area 2 |
| **Bellhopper** | rings of force on landing | area 2 |
| **Mistcrawler, Millstone, Ravenmonger, Gravewarden** | ambush, charge, blink, one big one per fight | after the leap |

A wave mixes one that pins you, one that moves you and one that threatens from range. Harder means new mixes, not more health.

## Next to build
1. A second area between the harvest and the viaduct, with its own look and the Shieldbearer.
2. In the viaduct, the Bell Warden moves to the sealed court in front of the shrine and guards the leap. The ring in the west gets another fight, and the Ember moves to a later area.

## The Hollow Harvest (built)
1. The courtyard's rune door opens onto a farm lane at dusk. A secret under the leaves right beside it teaches you to walk in.
2. The pumpkin patch: two of them get up.
3. The wheat field: beasts give themselves away by the furrow they leave, and one scarecrow is not empty. A silo with a brazier to the south.
4. East, a path runs into a wall of leaves: a hidden orchard with a heart.
5. The mill yard seals: three waves under the turning sails.
6. The hill and the way north to the viaduct.

A heart stands on an island you can see from the patch and only reach with the leap. All doors work both ways.

## The Broken Viaduct (built)
As it plays today, before the changes above.

1. The way north from the harvest opens onto a terrace over the mist.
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
- The harvest and the viaduct have only been checked by a bot. Difficulty, jump feel and camera need more hands on them.
- Frame rate on a real graphics card or phone is not measured.
- Nothing is saved between sittings.
- The browser download is about 36 MB. The host allows 32 MB in one file, so the next area has to load as its own file.
- Four enemy types and one guardian so far. The story is a placeholder.
