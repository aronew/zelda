"""Hell: where the game begins and where you come home to. After the maker's picture: dark plateaus over a river of fire, an X of four round a middle, and at the top the throne. Nobody here is an enemy.
x right, z towards the camera, in units. art/blender/build_hell.py makes assets/models/hell.glb, hell.json, assets/hell/floor.png and the chart of it out of this.

        the way up     the throne     the skull that is a gate
               \\ gate court   |   deep court /
                          the middle
               / the stall         a place to rest \\
"""
SIZE = (88, 80)
AT = (90, 160)                                  # where its corner lies in the world, far out of sight of Lowlight
# ---- the ground: middle and half widths. Broad plates inside, columns at the edge and on the ways across
COURTS = {"throne": (44, 37.9, 7.8, 4.5), "mid": (44, 51.0, 5.5, 4.0), "gate": (34.2, 46.2, 5.5, 3.9), "deep": (53.9, 46.0, 5.7, 3.9), "shop": (32.4, 59.6, 7.4, 4.9), "rest": (55.2, 58.8, 6.0, 4.3), "ledge": (37.3, 56.6, 2.3, 1.9), "ledge2": (50.7, 56.3, 2.3, 1.9)}
NECKS = [((44, 41.4), (44, 48.4), 2.4), ((37.2, 47.8), (40.4, 49.7), 2.6), ((50.8, 47.7), (47.7, 49.5), 2.6), ((38.4, 58.6), (41.8, 54.2), 2.6), ((49.6, 58.4), (46.2, 54.2), 2.6)]
# the way up, in pieces: a dash carries you from one to the next. Its light goes from the red of down here to the blue of up there
WAY = [[(33.8, 43.4), (31.6, 38.2), (27.8, 34.4)], [(23.6, 30.4), (20.4, 26.8), (19.6, 22.6)], [(22.4, 17.6), (25.4, 14.6)]]
WIDE = 3.3
HOLLOW = (27.2, 12.6, 4.6, 3.7)                 # where it ends: under the roots, with earth over your head
THRONE = (44, 34.6)
GATE = (33.8, 43.2)
DEEP = (54.8, 42.3)
# ---- walls of black rock: along a line, how high, how deep
CRAGS = [((34.0, 32.4), (38.0, 30.2), 6.2, 2.6), ((49.8, 30.2), (54.0, 32.4), 6.6, 2.6), ((57.6, 40.0), (62.4, 44.0), 5.4, 2.8), ((51.0, 39.4), (58.4, 38.8), 7.4, 2.4), ((25.0, 45.6), (28.4, 41.6), 2.6, 2.0), ((61.4, 47.0), (62.2, 51.0), 2.4, 1.7),
         ((22.8, 57.4), (22.4, 63.6), 2.4, 1.8), ((63.4, 56.6), (63.2, 63.0), 2.6, 1.8), ((24.4, 66.4), (31.6, 67.4), 1.3, 1.5), ((54.4, 65.6), (61.6, 65.0), 1.3, 1.5),
         ((36.0, 36.0), (33.8, 31.0), 4.2, 2.0), ((25.2, 37.4), (22.0, 33.8), 4.0, 2.0), ((27.8, 27.0), (26.0, 21.4), 4.6, 2.2), ((15.6, 29.2), (15.0, 20.0), 4.2, 2.2), ((16.6, 14.8), (20.2, 9.8), 4.8, 2.2), ((21.4, 8.6), (32.4, 8.2), 5.0, 2.0), ((33.0, 10.0), (33.2, 17.0), 4.4, 2.2)]
# ---- what stands about: (name, x, z, ...), see build_hell.py
SETS = [
 ("brazier", 37.2, 37.2, 1.0), ("brazier", 50.8, 37.2, 1.0), ("brazier", 37.2, 56.0, 1.0), ("brazier", 50.8, 55.8, 1.0),
 ("bowl", 50.5, 44.9, 1.0), ("bowl", 58.0, 46.3, 1.1), ("bowl", 37.8, 44.6, .9), ("bowl", 26.4, 61.6, 1.0), ("bowl", 59.8, 59.8, 1.0),
 ("skull", 29.3, 46.4, 1.10, .60, 1), ("skull", 30.6, 44.2, .85, .35, 1), ("skull", 58.9, 48.0, .90, -.65, 0), ("skull", 28.2, 63.2, .65, .5, 0), ("skull", 59.8, 56.2, .75, -.5, 1), ("skull", 38.6, 41.2, .50, .5, 0),
 ("ribs", 49.7, 42.9, .80, .35), ("ribs", 59.4, 43.8, 1.05, -.55), ("ribs", 25.4, 55.8, .8, .6),
 ("fang", 35.0, 56.0, 1.7, .5), ("fang", 31.0, 41.6, 2.5, .25), ("fang", 36.6, 41.9, 2.4, -.4), ("fang", 30.4, 48.6, .9, .4), ("fang", 32.0, 45.4, 1.1, .3), ("fang", 57.6, 49.0, 1.0, -.5), ("fang", 53.0, 55.4, 1.3, .4), ("fang", 36.2, 35.4, 2.2, .4), ("fang", 51.8, 35.4, 2.2, -.4), ("fang", 25.4, 59.2, 1.3, .5), ("fang", 60.6, 61.4, 1.4, -.5),
 ("chain", 39.3, 44.8, 41.2, 41.8, .8), ("chain", 46.8, 41.8, 48.6, 44.6, .8), ("chain", 28.4, 48.6, 32.6, 50.5, .9), ("chain", 59.0, 49.6, 62.0, 52.6, .7), ("chain", 49.2, 52.4, 53.6, 53.4, .6),
 ("spire", 41.6, 45.2, .3), ("spire", 47.4, 44.7, .1), ("spire", 35.6, 53.2, .0), ("spire", 55.4, 52.4, .1), ("spire", 43.0, 59.0, .1), ("spire", 45.4, 61.6, .5), ("spire", 38.0, 25.4, 3.8), ("spire", 47.0, 24.4, 4.4), ("spire", 55.4, 25.4, 4.0), ("spire", 62.0, 29.4, 4.4), ("spire", 68.6, 35.4, 4.0), ("spire", 42.6, 19.0, 5.0), ("spire", 51.0, 17.6, 5.0), ("spire", 60.0, 19.0, 5.0), ("spire", 57.6, 33.0, 3.0), ("spire", 69.6, 45.0, 3.0), ("spire", 19.4, 45.0, 3.0), ("spire", 20.4, 51.4, 1.2), ("spire", 67.0, 53.6, 1.4),
 ("root", 23.2, 10.8, 1), ("root", 30.6, 11.0, -1), ("root", 21.6, 14.6, 1), ("root", 32.0, 15.6, -1), ("root", 17.4, 21.6, 1), ("root", 22.8, 25.0, -1),
]
MARK = {"spawn": [44, 40.8], "land": [44, 47.6], "face": -1, "devil": [44, 34.6], "clerk": [38.9, 38.6], "imp": [54.2, 46.6], "pole": [57.0, 44.6], "stall": [31.0, 57.7], "stone": {"id": "hell", "at": [55.2, 57.2], "side": 1}, "gate": [33.8, 43.2], "hollow": [27.6, 12.0], "way": [[33.8, 43.4], [27.8, 34.4], [19.6, 22.6], [27.2, 12.6]], "deep": [54.8, 42.3], "guest": [57.6, 61.0],
        "places": [{"id": "throne", "name": "", "zone": [34, 28, 54, 43]}, {"id": "gate", "name": "The Way Up", "zone": [24, 38, 38.6, 51]}, {"id": "deep", "name": "The Deep Gate", "zone": [49.2, 38, 64, 51]}]}
