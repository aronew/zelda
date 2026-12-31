"""Lowlight, the first area: rooms 0 to 3 of the generated map (area_one.json: seed 11), as one piece of ground. x to the right, z towards the camera, in game units.
The generator decided the shape: a loop of four rooms, a save place one door from the start, enemies that thicken with every door, a fight that closes in before the ability, a way out that needs it.
Drawn by hand on top: the ways, everything with a name, the thorn walls. They lock the short way from room 0 to room 3 (burned from the far side it is the way home), the way out, and three pockets with something in them that you pass before you can have it.
A dash carries 4.5 and the landing forgives about 1.1 more, so a drop is under 4 (cross it) or over 6 (do not even try).
python3 art/levels/lowlight.py checks it. art/blender/build_area.py lowlight builds it."""
import math, random
from shapely.geometry import Polygon, Point, LineString, box
from shapely.ops import unary_union
from shapely import affinity
from tiles import ROOMS, tiles, melt, chipped, parts, scatter
from viaduct import court, rect, frame
SIZE = (206, 118)
AT = {0: (82, 63), 1: (6, 63), 2: (2, 26), 3: (76, 4)}                    # where each room lies: door on door
put = lambda room, x, z: (AT[room][0]+x, AT[room][1]+z)
# ---------------------------------------------------------------- the ground
WAYS = {                                                                 # the ways are built by hand: straight, on arches or piers
    "rooms01": ((75.6, 91.8, 89.0, 95.6), "x"), "rooms12": ((36.2, 57.6, 40.6, 71.0), "z"), "rooms23": ((74.6, 40.6, 85.0, 44.4), "x"), "home": ((122.6, 56.6, 126.8, 75.6), "z"),
    "up": ((115.2, 11.6, 119.2, 24.0), "z"), "down": ((127.6, 11.6, 131.8, 22.6), "z"), "yard": ((149.6, 33.0, 160.4, 37.2), "x"), "out": ((168.6, 38.6, 181.4, 42.8), "x"),
    "pocket0": ((143.4, 89.4, 156.6, 93.2), "x"), "pocket1": ((17.6, 73.4, 21.4, 85.0), "z"), "pocket2": ((44.2, 27.0, 48.2, 40.0), "z")}
BRIDGES = {k: (rect(*q), d) for k, (q, d) in WAYS.items()}
OWN = {"pocket0": court(157.6, 91.3, 4.2, 3.4, 31, 20, 2.4, .3), "pocket1": court(19.5, 72.2, 4.3, 3.2, 32, 20, 2.4, .3), "pocket2": court(46.2, 26.2, 4.2, 3.1, 33, 20, 2.4, .3),
    "nook": court(164.6, 36.4, 8.2, 8.0, 34, 34, 2.6, .4), "graves": court(189.4, 40.4, 9.6, 8.4, 35, 38, 2.4, .5), "hollow": court(32.8, 63.2, 4.4, 3.1, 36, 20, 2.6, .25)}      # behind thorns, and the first ground of the graveyard
CUT = [box(152.4, 30, 180, 50), box(126.6, 22.6, 128.2, 32), box(120.8, 11.8, 126.8, 18.6), box(124.4, 18, 127.8, 26), box(35, 60.4, 42.6, 67.4), box(121, 60.4, 128.4, 69.4), box(77.2, 38, 81.4, 47), box(77.4, 88, 85.4, 99), box(113.8, 14.6, 120.4, 19.4), box(126.4, 14.2, 133, 19.4)]
_melted = melt(tiles(AT)).difference(unary_union(CUT)); _melted = unary_union([p for p in parts(_melted) if p.area > 24])
_deck = unary_union([Polygon(q) for q, _ in BRIDGES.values()])
FLOOR = unary_union([chipped(_melted, 3, calm=_deck.buffer(1.4))]+[Polygon(q).buffer(0) for q in OWN.values()]); WHOLE = unary_union([FLOOR, _deck]).buffer(0)
WHOLE = max(parts(WHOLE), key=lambda g: g.area); FLOOR = FLOOR.intersection(WHOLE)
COURTS, EXITS = {}, {}
PARTS = [(0, 58, 80, 118), (80, 58, 206, 118), (0, 0, 88, 58), (88, 0, 206, 58)]          # four files: what each builds
# ---------------------------------------------------------------- thorns, and what they keep
WALLS_OF_THORNS = [{"id": "home", "at": (124.7, 66.4), "way": "z"}, {"id": "first", "at": (129.7, 17.0), "way": "z"}, {"id": "yard", "at": (155.4, 35.1), "way": "x"}, {"id": "out", "at": (174.8, 40.7), "way": "x"},
    {"id": "pocket0", "at": (150.8, 91.3), "way": "x"}, {"id": "pocket1", "at": (19.5, 79.2), "way": "z"}, {"id": "pocket2", "at": (46.2, 33.4), "way": "z"}]
FINDS = [                                                                # one of each kind of thing that is worth a detour; a raven fights for you, three small flames make one of your own
    {"id": "raven0", "kind": "raven", "at": put(0, 28.5, 14.3)}, {"id": "raven1", "kind": "raven", "at": put(1, 59.5, 21.7)}, {"id": "raven2", "kind": "raven", "at": put(2, 31.0, 7.6)},
    {"id": "glove", "kind": "glove", "at": put(1, 50.5, 49.2)}, {"id": "candle", "kind": "candle", "at": (31.4, 63.0)}, {"id": "mirror", "kind": "mirror", "at": (158.4, 91.0)}, {"id": "cup", "kind": "cup", "at": (19.6, 71.8)},
    {"id": "flame0", "kind": "flame", "at": put(0, 8.5, 36.5)}, {"id": "flame1", "kind": "flame", "at": put(1, 24.5, 41.5)}, {"id": "flame2", "kind": "flame", "at": (46.2, 25.8)}]
FIRE = put(3, 47.7, 5.7)                                                 # the great fire they carried off
# ---------------------------------------------------------------- who is where
GROUPS = [
    {"id": "landing", "place": "landing", "who": [("wick", 139.4, 89.6)]},                                       # the first one, alone
    {"id": "ravens", "place": "home", "who": [("mock", 57.0, 95.4)]},                                            # the first raven that is none, alone
    {"id": "glove", "place": "home", "who": [("burr", 60.6, 108.6), ("wick", 52.2, 107.2)]},
    {"id": "east", "place": "roost", "who": [("burr", 60.4, 52.6), ("mock", 66.6, 49.6), ("wick", 71.6, 53.6)]},
    {"id": "nest", "place": "roost", "who": [("wick", 19.6, 34.2), ("mock", 26.4, 38.0), ("wick", 28.6, 31.0)]},
    {"id": "yard", "place": "yard", "who": [("burr", 114.6, 32.6), ("burr", 118.0, 37.6)]},
    {"id": "nook", "place": "nook", "who": [("wick", 163.4, 32.6), ("wick", 166.6, 38.2), ("burr", 162.0, 41.0)]}]       # behind the second wall: you come with fire
ARENAS = [                                                               # the ground closes round you, they come in waves, and it never closes again
    {"id": "leaf", "place": "leaf", "at": put(0, 29.0, 30.2), "r": (11.6, 7.6), "waves": [[("wick", 105.4, 91.2), ("wick", 116.6, 95.0)], [("burr", 111.0, 88.6)]]},
    {"id": "fire", "place": "ring", "at": put(3, 66.5, 30.4), "r": (11.2, 9.2), "opens": "branches", "waves": [[("wick", 136.8, 31.4), ("burr", 143.0, 27.8), ("wick", 148.4, 36.6)], [("mock", 137.0, 37.0), ("burr", 147.6, 30.4), ("mock", 143.6, 40.2)], [("wick", 136.4, 34.0), ("burr", 142.4, 27.4), ("wick", 149.0, 33.0), ("mock", 141.0, 41.0)]]}]
BRANCHES = {"at": (117.2, 18.4), "way": "z"}                             # what shuts the way to the fire until the ring is won
PLACES = [{"id": "landing", "name": "Lowlight", "zone": (124, 84, 164, 114)}, {"id": "leaf", "name": "The Leaf Court", "zone": (94, 84, 124, 106)}, {"id": "upper", "name": "", "zone": (88, 70, 134, 84)}, {"id": "home", "name": "The Cold Hearth", "zone": (8, 70, 82, 116)},
    {"id": "roost", "name": "The Roost", "zone": (10, 22, 79, 66)}, {"id": "yard", "name": "The Thorn Yard", "zone": (82, 24, 131, 62)}, {"id": "ring", "name": "", "zone": (131, 17, 153, 56)}, {"id": "fire", "name": "", "zone": (112, 4, 134, 16)}, {"id": "nook", "name": "", "zone": (155, 26, 174, 48)}, {"id": "graves", "name": "The Edge of the Graves", "zone": (178, 28, 204, 52)}]
LAMPS = [
    # a lamp with someone beside it remembers. What they say is always a warning, and always before you need it
    {"id": "first", "at": (134.4, 104.0), "who": "Girl", "by": (132.9, 103.6), "face": 14, "say": "One of the leaf heaps was looking at me. Nobody believed me."},
    {"id": "thorns", "at": (121.0, 77.4), "who": "Reaper", "by": (119.6, 77.6), "face": 16, "say": "We cut them back every evening. Only the great fire ever stopped them."},
    {"id": "count", "at": (72.4, 91.3), "who": "Scribe", "by": (73.8, 91.5), "face": -14, "say": "Count the ravens. Then count them again."},
    {"id": "hearth", "at": (27.2, 90.8), "who": "Keeper", "by": (28.7, 90.9), "face": -18, "say": "The great fire stood here. They came one night, all at once, and carried it off.",
     "after": ["hearth_home", "There. That is the sound I missed. Now sit a while."]},
    {"id": "cold", "at": (23.2, 47.6), "who": "Lighter", "by": (24.7, 47.4), "face": -10, "say": "They were cold, and we had so much light. We never asked."},
    {"id": "saw", "at": (89.6, 36.4), "who": "Lookout", "by": (91.0, 36.2), "face": 24, "say": "They took it past the yard and shut the way behind them. You can see it burn from here."},
    {"id": "graves", "at": (186.0, 36.2), "who": "Mourner", "by": (187.5, 36.0), "face": 20, "say": "When the fire was gone, we buried the lamps as well."},
    # these catch by themselves when what sat round them is gone
    {"id": "landing_a", "at": (133.2, 87.4), "group": "landing"}, {"id": "landing_b", "at": (145.2, 95.6), "group": "landing"},
    {"id": "leaf_a", "at": (100.6, 87.0), "arena": "leaf"}, {"id": "leaf_b", "at": (122.2, 99.4), "arena": "leaf"}, {"id": "leaf_c", "at": (103.0, 100.4), "arena": "leaf"},
    {"id": "home_a", "at": (52.4, 97.6), "group": "ravens"}, {"id": "home_b", "at": (64.6, 111.4), "group": "glove"},
    {"id": "roost_a", "at": (56.6, 56.0), "group": "east"}, {"id": "roost_b", "at": (72.6, 47.0), "group": "east"}, {"id": "roost_c", "at": (15.6, 38.6), "group": "nest"}, {"id": "roost_d", "at": (31.8, 28.6), "group": "nest"},
    {"id": "yard_a", "at": (118.6, 41.4), "group": "yard"}, {"id": "ring_a", "at": (133.0, 28.0), "arena": "fire"}, {"id": "ring_b", "at": (150.4, 40.6), "arena": "fire"}, {"id": "nook_a", "at": (169.4, 31.6), "group": "nook"},
    # and these stand where nobody waits
    {"id": "way_a", "at": (91.0, 91.2)}, {"id": "way_b", "at": (42.6, 86.4)}, {"id": "way_c", "at": (35.6, 53.6)}, {"id": "way_d", "at": (113.4, 50.4)}, {"id": "way_e", "at": (139.6, 47.0)}]
def _snap(p, m):
    from shapely.ops import nearest_points
    g = WHOLE.buffer(-m); q = Point(p); return tuple(p) if g.contains(q) else tuple(round(v, 2) for v in nearest_points(g, q)[0].coords[0])
for l in LAMPS:
    at = _snap(l["at"], .85)
    if "by" in l: l["by"] = _snap((l["by"][0]+at[0]-l["at"][0], l["by"][1]+at[1]-l["at"][1]), .8)
    l["at"] = at
HEARTH = put(1, 16.4, 27.0)
MARK = {"spawn": (137.0, 104.8), "groups": GROUPS, "arenas": ARENAS, "lamps": LAMPS, "places": PLACES, "hearth": HEARTH, "rest": [HEARTH], "home": (HEARTH[0]+.2, HEARTH[1]+4.0), "thorns": WALLS_OF_THORNS, "finds": FINDS, "fire": FIRE, "branches": BRANCHES, "end": (190.6, 41.4)}
# ---------------------------------------------------------------- what stands about. Set pieces by hand, the rest strewn along the rims
_in = lambda m: WHOLE.buffer(-m)
_big = WHOLE.buffer(-2.7).buffer(2.75)                                    # courts, not ways
_ways = _deck.buffer(1.5)
_taken = [(*l["at"], 1.5) for l in LAMPS]+[(*l["by"], 1.3) for l in LAMPS if "by" in l]+[(*f["at"], 1.7) for f in FINDS]+[(w[1], w[2], 1.8) for g in GROUPS for w in g["who"]]+[(w[1], w[2], 1.8) for a in ARENAS for q in a["waves"] for w in q]+[(*HEARTH, 4.4), (*MARK["home"], 1.6), (*FIRE, 2.6), (*MARK["spawn"], 2.0), (*MARK["end"], 2.2)]
_ring = unary_union([affinity.scale(Point(a["at"]).buffer(1, 40), a["r"][0], a["r"][1]).boundary.buffer(1.0) for a in ARENAS]); _inside = unary_union([affinity.scale(Point(a["at"]).buffer(1, 40), a["r"][0], a["r"][1]) for a in ARENAS])
band = lambda a, b: _in(a).difference(_in(b)).intersection(_big).difference(_ways).difference(_ring)
SETS = [("hearth", *HEARTH), ("statue", 131.6, 94.8), ("candles", 130.0, 95.6, 5), ("banner", 141.2, 105.0, 2.4, 0), ("cairn", 133.4, 107.6, 0), ("banner", 120.6, 75.8, 2.6, 2), ("banner", 128.8, 76.4, 2.6, 0),
    ("bench", 17.6, 94.6), ("bench", 30.2, 86.2), ("candles", 19.0, 86.0, 7), ("statue", 34.0, 84.6), ("candles", 35.6, 85.4, 5), ("crate", 19.2, 98.6, .8), ("crate", 20.1, 99.0, .6), ("barrel", 17.8, 99.8), ("barrel", 46.0, 84.0), ("crate", 46.2, 85.4, .7), ("stall", 40.4, 103.0, 0), ("crate", 44.0, 104.0, .7), ("barrel", 36.0, 106.4),
    ("candles", 31.6, 103.4, 7), ("candles", 21.4, 71.4, 5), ("candles", 90.2, 98.6, 6), ("candles", 30.6, 62.6, 6), ("cairn", 80.0, 91.9, 1), ("banner", 53.4, 91.2, 2.3, 1),
    ("cage", 17.0, 30.6), ("cage", 32.4, 39.0), ("cage", 52.8, 37.6), ("cage", 41.8, 42.6), ("banner", 25.6, 44.0, 2.6, 1), ("statue", 26.0, 53.4), ("candles", 27.6, 54.0, 5), ("cage", 73.6, 41.4), ("barrel", 69.8, 41.0), ("crate", 70.6, 40.4, .7), ("candles", 47.4, 24.6, 5),
    ("banner", 87.4, 38.0, 2.5, 1), ("cairn", 98.0, 29.8, 0), ("cage", 103.6, 40.6), ("statue", 112.2, 46.0), ("candles", 113.8, 46.6, 4), ("banner", 115.0, 24.8, 2.6, 2), ("banner", 119.4, 24.6, 2.6, 0), ("candles", 117.0, 8.4, 7), ("candles", 131.0, 9.2, 7), ("statue", 119.0, 8.0), ("statue", 128.2, 7.8),
    # the graves begin with one, long before the graveyard
    ("grave", 108.6, 54.6, 0, .10), ("grave", 134.4, 52.6, 1, -.12), ("grave", 146.4, 24.2, 0, .08), ("grave", 151.6, 30.0, 2, -.05), ("grave", 158.4, 32.2, 0, -.14), ("grave", 160.4, 43.0, 1, .1), ("grave", 168.0, 42.6, 3, .06), ("grave", 170.8, 34.0, 0, .12), ("grave", 166.0, 29.6, 2, .04), ("candles", 159.6, 32.6, 5),
    ("grave", 182.6, 36.4, 0, -.1), ("grave", 184.6, 45.8, 1, .12), ("grave", 188.2, 46.8, 3, -.06), ("grave", 190.8, 33.6, 2, .05), ("grave", 193.6, 35.2, 0, .13), ("grave", 196.4, 38.2, 0, -.08), ("grave", 196.6, 43.4, 1, .1), ("grave", 193.4, 46.2, 0, -.13), ("grave", 191.6, 37.0, 3, .1), ("grave", 187.2, 42.8, 0, .06), ("candles", 189.0, 37.2, 6), ("candles", 194.8, 42.0, 6), ("candles", 186.0, 44.6, 4)]
def _set_in(q):
    n, x, z, *k = q
    if n == "hearth": return q
    r = {"statue": 1.15, "bench": 1.3, "stall": 1.7, "candles": .55, "banner": .5}.get(n, .7); g = _in(r).difference(_deck.buffer(r+.1)); p = Point(x, z)
    if not g.contains(p): from shapely.ops import nearest_points; p = nearest_points(g, p)[0]
    return (n, round(p.x, 2), round(p.y, 2), *k)
SETS = [_set_in(q) for q in SETS]; _taken += [(q[1], q[2], {"hearth": 4.4, "statue": 2.1, "bench": 2.2, "stall": 2.9, "candles": 1.1}.get(q[0], 1.3)) for q in SETS]
r_ = random.Random(11)
_p = scatter(band(.62, 1.35), 58, 6.4, 1, _taken); PILLARS = [(x, z, round(r_.choice((.7, 1.1, 1.5, 1.9, 2.3, 2.6)), 2), round(r_.uniform(.78, .98), 2)) for x, z in _p if x < 176]; _taken += [(x, z, 1.8) for x, z, *_ in PILLARS]
_p = scatter(band(.58, 1.2), 44, 7.6, 2, _taken); TREES = [(x, z, round(r_.uniform(2.8, 3.9), 2), round(r_.uniform(.26, .36), 2)) for x, z in _p]; _taken += [(x, z, 1.6) for x, z, *_ in TREES]
_p = scatter(band(.5, 1.1), 34, 7.0, 3, _taken); ROCKS = [(x, z, round(r_.uniform(.7, 1.3), 2), round(r_.uniform(.6, 1.0), 2), round(r_.uniform(.45, .95), 2)) for x, z in _p]; _taken += [(x, z, 1.4) for x, z, *_ in ROCKS]
ROCKS += [(107.2, 95.8, 1.5, 1.2, 1.0), (115.0, 90.0, 1.2, 1.1, .8), (138.6, 29.8, 1.4, 1.2, 1.0), (146.2, 37.4, 1.5, 1.2, .9)]; _taken += [(x, z, 1.8) for x, z, *_ in ROCKS[-4:]]         # something to stand behind, in the ring too
def _low_walls(n):
    """Low walls that follow the rim, a little inside it."""
    out = []; line = _in(.55); mids = scatter(band(.5, .75), n, 8.5, 4, _taken)
    for x, z in mids:
        ring = min([q for p in parts(line) for q in (p.exterior, *p.interiors)], key=lambda q: q.distance(Point(x, z))); s = ring.project(Point(x, z)); L = r_.uniform(1.3, 2.4); a, b = ring.interpolate((s-L) % ring.length), ring.interpolate((s+L) % ring.length); w = LineString([a, b])
        if w.length < 1.8 or not WHOLE.contains(w.buffer(.2)) or w.buffer(.7).intersects(_ways) or any(w.distance(Point(q[:2])) < q[2]*.62 for q in _taken): continue
        out.append(([(round(a.x, 2), round(a.y, 2)), (round(b.x, 2), round(b.y, 2))], round(r_.uniform(.45, .8), 2)))
    return out
WALLS = _low_walls(60); _taken += [(x, z, 1.1) for w, _ in WALLS for x, z in (w[0], ((w[0][0]+w[1][0])/2, (w[0][1]+w[1][1])/2), w[1])]
# ---------------------------------------------------------------- jars: where the generator put its breakables, in little crowds against the rims
JARS = []
for i, (ox, oz) in AT.items():
    for x, z in ROOMS[i]["breakables"]:
        q = Point(ox+x+r_.uniform(-.25, .25), oz+z+r_.uniform(-.25, .25)); g = _in(.5).difference(_deck.buffer(.6)).difference(_ring)
        if not g.contains(q):
            from shapely.ops import nearest_points; q = nearest_points(g, q)[0]
            if q.distance(Point(ox+x, oz+z)) > 2.5: continue
        p = (round(q.x, 2), round(q.y, 2))
        if all(math.dist(p, j) > .62 for j in JARS) and all(math.dist(p, t[:2]) > min(t[2], 1.7)-.35 for t in _taken) and not any(math.dist(p, w["at"]) < 2.4 for w in WALLS_OF_THORNS): JARS.append(p)
MARK["jars"] = JARS; _taken += [(x, z, .8) for x, z in JARS]
LEAVES = [(x, z) for x, z in scatter(band(1.0, 3.4), 30, 6.5, 5, _taken) if x < 178]; _taken += [(x, z, 1.4) for x, z in LEAVES]             # heaps that are only heaps
_thorny = lambda x, z: 1 if x > 84 and z < 60 else .16
THORNS = [(x, z) for x, z in scatter(band(1.0, 3.2), 26, 5.6, 6, _taken, _thorny) if x < 178]; MARK["leaves"] = LEAVES; MARK["bushes"] = THORNS       # and bushes that are only bushes
IVY = []
for part in parts(WHOLE):
    for ring in (part.exterior, *part.interiors):
        s = 0
        while s < ring.length:
            q = ring.interpolate(s); s += r_.uniform(2.4, 5.6)
            if q.x < 172 and not _deck.buffer(.7).contains(q): IVY.append((round(q.x, 2), round(q.y, 2), round(r_.uniform(1.0, 1.9), 2), r_.randint(34, 62)))
IVY += [(x, round(z+.1, 2), .8, 34) for x, z, h, _ in PILLARS if h > 1.4 and x < 165]+[(round((a[0]+b[0])/2, 2), round((a[1]+b[1])/2+.2, 2), 1.5, 52) for (a, b), _ in WALLS]
GRASS = scatter(_in(.8), 120, 3.2, 7, [(x, z, .8) for x, z, _ in _taken]); PERCHES = scatter(_in(1.2).intersection(_big), 62, 5.0, 8, [(x, z, min(r, 1.6)) for x, z, r in _taken])
# ---------------------------------------------------------------- the layer nearest the camera, composed for where you will stand
_F = [(("bramble", -10.6, -6.0, 8.6, 3.6, 0, 0), ("ivy", 10.8, 5.0, 7.6, 3.6, 4, 1)), (("claw", 10.8, 4.8, 7.6, 3.8, 0, 1), ("bramble", -9.8, -6.4, 8.8, 3.6, 0, 0)), (("claw", -10.4, 4.6, 7.6, 3.8, 0, 0), ("bramble", 9.8, -5.8, 8.4, 3.6, 0, 1)), (("ivy", 9.0, 4.6, 7.4, 3.6, 4, 1), ("bramble", -8.4, -5.0, 8.6, 3.6, 0, 0)), (("bramble", 7.6, -6.6, 8.4, 3.6, 0, 1), ("claw", -10.8, 4.6, 7.8, 3.8, 0, 0))]
FORE = []
for k, p in enumerate([(137, 104), (138, 91), (111, 94), (99, 80), (118, 79), (91, 93), (66, 95), (57, 109), (44, 88), (23, 91), (24, 102), (38, 103), (38.4, 70), (39, 52), (27, 50), (24, 34), (46, 40), (66, 52), (72, 44), (94, 35), (112, 34), (120, 50), (138, 47), (142, 32), (123, 9), (164, 36), (189, 41)]): FORE += frame(*p, *_F[k % 5])
COVERS = [{"name": "west", "zone": (90.6, 98.6, 5.2, 3.6), "blobs": [(88.4, 97.6, 8.6), (93.2, 99.4, 8.6), (90.4, 101.4, 7.2)]}, {"name": "caller", "zone": (65.2, 85.4, 5.2, 4.6), "blobs": [(62.6, 83.8, 8.6), (67.6, 84.6, 8.6), (65.0, 88.2, 7.0)]}, {"name": "hollow", "zone": (32.4, 63.0, 4.0, 3.4), "blobs": [(30.6, 62.0, 8.0), (33.8, 64.0, 6.6)]}]
# ---------------------------------------------------------------- what must be true
SOLIDS = [(*l["at"], .22, .22) for l in LAMPS]+[(*FIRE, 1.0, .9)]+[(*f["at"], .3, .3) for f in FINDS if f["kind"] == "raven"]
IVY_GATES = {w["id"]: w["at"] for w in WALLS_OF_THORNS}; GATE_WAY = {w["id"]: w["way"] for w in WALLS_OF_THORNS}; GATE_WIDE = 4.9
SPOTS = {"start": MARK["spawn"], "gift": (125.4, 10.0), "leaf": (111, 93), "upper": (118, 79), "hearth": MARK["home"], "glove": (52.0, 111.0), "roost": (42, 50), "nest": (24, 34), "yard": (96, 35), "ring": (142, 34), "fire": (121.0, 10.6), "secret0": (90.6, 98.4), "secret1": (65.4, 86.4), "secret2": (34.4, 63.4), "sw": (30.4, 103.0),
    "pocket0": (157.4, 92.2), "pocket1": (19.6, 73.2), "pocket2": (46.2, 27.2), "nook": (164.6, 36.4), "graves": (189.6, 40.4), "homeward": (124.7, 62.6)}
_late = ["pocket0", "pocket1", "pocket2", "nook", "graves"]
PROMISE = {"walk": [k for k in SPOTS if k not in _late], "not_yet": _late, "leap": [k for k in SPOTS if k not in _late], "fire": _late, "feet": []}

if __name__ == "__main__":
    bad = 0; def_ = lambda *a: print("!!", *a)
    print("floor %.0f square units in %d piece(s), %d drops inside it; pillars %d trees %d rocks %d walls %d sets %d jars %d heaps %d bushes %d ivy %d perches %d fore %d" % (WHOLE.area, len(parts(WHOLE)), sum(len(p.interiors) for p in parts(WHOLE)), len(PILLARS), len(TREES), len(ROCKS), len(WALLS), len(SETS), len(JARS), len(LEAVES), len(THORNS), len(IVY), len(PERCHES), len(FORE)))
    solid = [(x, z, .75) for x, z, *_ in PILLARS]+[(x, z, .5) for x, z, *_ in TREES]+[(x, z, .65) for x, z, *_ in ROCKS]+[(x, z, {"hearth": 2.6, "statue": .95, "bench": 1.2, "stall": 1.5, "crate": .5, "cage": .55, "grave": .5}.get(n, .4)) for n, x, z, *_ in SETS if n != "candles"]
    who = [(l["id"], l["at"]) for l in LAMPS]+[(l["id"]+" (who)", l["by"]) for l in LAMPS if "by" in l]+[(f["id"], f["at"]) for f in FINDS]+[(g["id"], w[1:]) for g in GROUPS for w in g["who"]]+[(a["id"], w[1:]) for a in ARENAS for q in a["waves"] for w in q]+[("home", MARK["home"]), ("spawn", MARK["spawn"]), ("end", MARK["end"])]+[("spot "+k, v) for k, v in SPOTS.items()]
    for n, (x, z) in who:
        for a, b, r in solid:
            if math.dist((x, z), (a, b)) < r+.42: bad += 1; def_("in each other's way:", n, (x, z), (a, b))
        for w, _ in WALLS:
            if LineString(w).distance(Point(x, z)) < .7: bad += 1; def_("in a wall:", n, (x, z))
        if not _in(.5).contains(Point(x, z)): bad += 1; def_("off the floor or on its edge:", n, (x, z))
    for a in ARENAS:
        e = affinity.scale(Point(a["at"]).buffer(1, 40), *a["r"]); print("ring %s: %.0f units of floor inside, %.0f x %.0f" % (a["id"], WHOLE.intersection(e).area, 2*a["r"][0], 2*a["r"][1]))
        for q in a["waves"]:
            for w in q:
                if not e.buffer(-1.2).contains(Point(w[1:])): bad += 1; def_("outside its ring:", w)
    print("PLAN HOLDS" if not bad else "%d WRONG" % bad)
