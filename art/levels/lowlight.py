"""Lowlight, the first area: rooms 0 to 5 of the generated map (area_one.json: seed 11), as one piece of ground, and the Hart's court at the end of it. x to the right, z towards the camera, in game units.
The generator decided the shape: a loop of four rooms, a save place one door from the start, a fight that closes in, and behind it two rooms that are a graveyard now.
Drawn by hand on top: what you dash across. A way between two courts is a run of stones over the drop more often than a bridge, and more stones lie across the big hole in the middle, so that every court has more than two ways out.
Nothing here is locked. The Hart stands in sight of where you wake up, and the road to him is open from the first minute. The west half makes you stronger: a trader, a coat to sew patches into, hearts.
A dash carries 4.5 and the landing forgives about 1.1 more, so a drop is under 4 (cross it) or over 6 (do not even try).
python3 art/levels/lowlight.py checks it. art/blender/build_area.py lowlight builds it."""
import math, random
from shapely.geometry import Polygon, Point, LineString, box
from shapely.ops import unary_union, nearest_points
from shapely import affinity
from tiles import ROOMS, tiles, melt, chipped, parts, scatter
from viaduct import court, rect, frame
import first as _hart
SIZE = (268, 120)
AT = {0: (82, 63), 1: (6, 63), 2: (2, 26), 3: (76, 4), 4: (170, 24), 5: (183, 62)}      # where each room lies: door on door
put = lambda room, x, z: (AT[room][0]+x, AT[room][1]+z)
HART_AT = (145.0, 75.0)                                                  # his court keeps the shape it was built for (first.py), stone for stone
hart = lambda x, z: (round(x+HART_AT[0], 3), round(z+HART_AT[1], 3))
# ---------------------------------------------------------------- the ground
WAYS = {                                                                 # built by hand: straight, on arches or piers
    "rooms12": ((36.2, 57.6, 40.6, 71.0), "z"), "up": ((115.2, 11.6, 119.2, 24.0), "z"), "wall": ((44.2, 27.0, 48.2, 40.0), "z"), "rooms45": ((216.8, 59.6, 221.2, 70.4), "z")}
BRIDGES = {k: (rect(*q), d) for k, (q, d) in WAYS.items()}
ISLES = {                                                                # stones over the drop: middle, half sizes
    "west1": (84.4, 93.4, 1.7, 1.7), "west2": (79.4, 94.2, 1.7, 1.7),                                     # from the leaf court to the trader
    "north": (80.0, 42.4, 2.0, 1.9),                                                                      # from the roost to the yard
    "home1": (123.6, 67.7, 1.9, 1.6), "home2": (125.6, 62.6, 1.9, 1.6),                                   # from the first rooms straight up to the yard
    "mid1": (88.0, 78.8, 2.2, 1.9), "mid2": (82.2, 75.2, 2.3, 1.9), "mid3": (75.0, 69.6, 4.4, 3.4), "mid4": (71.4, 61.9, 2.2, 1.8), "mid5": (69.2, 77.0, 2.1, 1.9),      # straight through the hole in the middle
    "south1": (127.2, 107.8, 2.0, 1.7), "south2": (121.2, 110.8, 2.0, 1.7), "south3": (113.8, 111.8, 3.1, 2.2),                                                       # behind your back when you start
    "fork": (218.8, 50.4, 2.1, 1.7),                                                                      # among the graves
    "hart1": (187.2, 101.9, 2.3, 1.8), "hart2": (181.6, 104.6, 2.2, 1.8), "hart3": (175.7, 107.0, 2.0, 1.7)}                                                          # to him
OWN = {"tree": court(19.5, 72.2, 4.3, 3.2, 32, 20, 2.4, .3), "wall": court(46.2, 26.2, 4.2, 3.1, 33, 20, 2.4, .3), "hollow": court(32.8, 63.2, 4.4, 3.1, 36, 20, 2.6, .25),
    **{k: court(x, z, a, b, 60+i, 18, 2.5, .22) for i, (k, (x, z, a, b)) in enumerate(ISLES.items())}}
CUT = [box(75.6, 88, 88.6, 96.6), box(35, 60.4, 42.6, 67.4), box(75.4, 38, 84.6, 47), box(121, 58.2, 128.4, 72.6), box(126.6, 22.6, 128.2, 32), box(120.8, 11.8, 126.8, 18.6), box(124.4, 18.4, 127.8, 26), box(113.8, 14.6, 120.4, 19.4), box(126.4, 15.6, 133, 18.8), box(215, 61.4, 224, 68.6), box(258, 84, 268, 95)]
_melted = melt(tiles(AT)).difference(unary_union(CUT)); _melted = unary_union([p for p in parts(_melted) if p.area > 24])
_deck = unary_union([Polygon(q) for q, _ in BRIDGES.values()])
_his = [Polygon([hart(*p) for p in c]) for c in _hart.COURTS.values()]
_theirs = unary_union(_his)                                              # nothing is strewn over his ground but what always stood there
FLOOR = unary_union([chipped(_melted, 3, calm=_deck.buffer(1.4))]+[Polygon(q).buffer(0) for q in OWN.values()]+_his); WHOLE = unary_union([FLOOR, _deck]).buffer(0)
COURTS, EXITS = {}, {}
PARTS = [(0, 58, 80, 120), (80, 58, 184, 120), (0, 0, 88, 58), (88, 0, 172, 58), (172, 0, 268, 58), (184, 58, 268, 120)]      # six files: what each builds
# ---------------------------------------------------------------- what is worth a detour
# in: what a chest has in it, or what lies on a stone. teeth are money, a patch is sewn into the coat and does something, lining is room for one square more
CHESTS = [
    {"id": "upper", "at": (110.4, 76.8), "in": {"patch": "wrist", "teeth": 8}}, {"id": "middle", "at": (75.0, 68.6), "in": {"patch": "long", "teeth": 10}},
    {"id": "stall", "at": (31.6, 104.6), "in": {"lining": 1, "teeth": 12}}, {"id": "south", "at": (57.4, 111.6), "in": {"patch": "throw", "teeth": 12}}, {"id": "tree", "at": (19.4, 71.6), "in": {"lining": 1, "teeth": 18}},
    {"id": "nest", "at": (29.4, 31.4), "in": {"patch": "edge", "teeth": 15}}, {"id": "yard", "at": (97.4, 31.4), "in": {"teeth": 22}},
    {"id": "stone", "at": (180.8, 39.4), "in": {"lining": 1, "teeth": 12}}, {"id": "far", "at": (242.6, 37.2), "in": {"patch": "after", "teeth": 18}}, {"id": "shut", "at": (228.6, 57.6), "in": {"lining": 1, "teeth": 30}},
    {"id": "field", "at": (238.6, 97.8), "in": {"patch": "draught", "teeth": 20}}, {"id": "corner", "at": (253.0, 82.4), "in": {"patch": "spurs", "teeth": 20}}]
FINDS = [
    {"id": "leaves", "kind": "lining", "at": (90.4, 99.4)}, {"id": "hollow", "kind": "patch", "what": "split", "at": (31.4, 63.0)}, {"id": "raven", "kind": "raven", "what": "raven", "at": (65.4, 84.2)},
    {"id": "behind", "kind": "heart", "at": (113.8, 111.4)}, {"id": "wall", "kind": "heart", "at": (46.2, 25.8)}, {"id": "hour", "kind": "hour", "at": (123.6, 9.4)},
    {"id": "pocket", "kind": "patch", "what": "spite", "at": (210.6, 75.2)}, {"id": "under", "kind": "lining", "at": (220.8, 107.8)}]
TRADER = {"at": (25.4, 85.6), "goods": [
    {"id": "heart", "kind": "heart", "price": 70, "at": (20.6, 88.2)}, {"id": "thirst", "kind": "patch", "what": "thirst", "price": 40, "at": (23.4, 89.6)}, {"id": "lining", "kind": "lining", "price": 45, "at": (26.4, 90.0)},
    {"id": "burst", "kind": "patch", "what": "burst", "price": 90, "at": (29.4, 89.6)}, {"id": "map", "kind": "map", "price": 25, "at": (32.2, 88.2)}],
    "later": {"at": (206.4, 87.8), "goods": [(201.8, 90.2), (204.0, 91.4), (206.6, 91.8), (209.2, 91.4), (211.4, 90.2)]},      # and the same goods once more, on the last ground before the Hart: teeth from the graves want spending too
    "then": {"lining": {"id": "lining2", "kind": "lining", "price": 75}, "thirst": {"id": "greed", "kind": "patch", "what": "greed", "price": 35}, "map": {"id": "last", "kind": "patch", "what": "last", "price": 60}}}      # what he lays out when a place is free
RESTS = [{"id": "start", "at": (134.4, 102.8)}, {"id": "stall", "at": (23.4, 99.0)}, {"id": "yard", "at": (120.4, 51.2)}, {"id": "graves", "at": (185.4, 32.4)}, {"id": "hart", "at": (194.2, 91.6)}]      # a grindstone, and a frame to sew at
SNAGS = [{"id": "tree", "at": (19.6, 82.8), "to": (19.6, 74.0)}, {"id": "hart", "at": (157.2, 94.6), "to": (146.6, 93.2), "after": "hart"}]      # dead trees that lean over a drop. Bring one down and it is a bridge for good
WEAK = [{"id": "wall", "at": (46.2, 31.0), "way": "z"}, {"id": "shut", "at": (225.0, 56.9), "way": "x"}]                              # walls that are only just standing: a body thrown into one is enough
HART = {"at": hart(23.6, 13.4), "watch": (158.6, 91.4), "mid": hart(20.6, 16.2), "islet": hart(22.4, 31.4), "zone": (156.0, 84.0, 180.4, 101.6)}
# ---------------------------------------------------------------- who is where
GROUPS = [
    {"id": "landing", "who": [("wick", 138.8, 90.4)]},                                                            # the first one, alone
    {"id": "upper", "who": [("burr", 102.6, 79.2), ("wick", 119.4, 78.4)]},
    {"id": "ravens", "who": [("mock", 55.6, 94.6), ("wick", 63.4, 93.4)]},
    {"id": "south", "who": [("burr", 55.0, 106.8), ("wick", 61.8, 110.2), ("wick", 51.4, 110.8)]},
    {"id": "east", "who": [("burr", 61.8, 51.6), ("mock", 67.0, 50.0), ("wick", 71.6, 53.4)]},
    {"id": "round", "who": [("mock", 50.4, 41.2), ("burr", 42.8, 41.4)]},
    {"id": "nest", "who": [("wick", 18.4, 31.4), ("mock", 22.8, 37.4), ("wick", 31.4, 37.0), ("burr", 25.6, 30.6)]},
    {"id": "gate", "who": [("wick", 94.6, 38.6), ("burr", 99.8, 36.0)]},
    {"id": "yard", "who": [("burr", 113.8, 31.6), ("mock", 112.8, 37.6), ("burr", 117.4, 39.2)]},
    {"id": "first", "who": [("wick", 197.4, 47.6), ("mock", 190.6, 45.0), ("burr", 198.6, 51.0)]},
    {"id": "road", "who": [("wick", 206.4, 56.0), ("burr", 212.6, 56.8)]},
    {"id": "stones", "who": [("wick", 211.4, 32.0), ("burr", 218.0, 29.2), ("mock", 216.6, 33.6)]},
    {"id": "low", "who": [("burr", 219.0, 41.6), ("wick", 225.8, 40.0), ("mock", 222.4, 43.4)]},
    {"id": "far", "who": [("mock", 238.4, 36.0), ("wick", 243.0, 39.4)]},
    {"id": "field", "who": [("hermit", 235.6, 90.2), ("burr", 228.8, 96.6), ("mock", 229.6, 85.8), ("wick", 236.8, 85.0)]},
    {"id": "corner", "who": [("wick", 247.4, 82.0), ("burr", 252.4, 86.6), ("mock", 252.6, 91.0), ("wick", 251.6, 98.4)]}]
ARENAS = [                                                               # the ground closes round you, they come in waves, and it never closes again
    {"id": "leaf", "at": put(0, 29.0, 30.2), "r": (11.6, 7.6), "pays": 15, "waves": [[("wick", 105.4, 91.2), ("wick", 116.6, 95.0)], [("burr", 111.0, 88.6), ("wick", 117.0, 92.0)]]},
    {"id": "ring", "at": put(3, 66.5, 30.4), "r": (11.2, 9.2), "pays": 30, "waves": [[("wick", 136.8, 31.4), ("burr", 143.0, 27.8), ("wick", 148.4, 36.6)], [("mock", 137.0, 37.0), ("burr", 147.6, 30.4), ("mock", 143.6, 40.2)], [("wick", 136.4, 34.0), ("burr", 142.4, 27.4), ("wick", 149.0, 33.0), ("mock", 141.0, 41.0)]]}]
PLACES = [{"id": "landing", "name": "Lowlight", "zone": (124, 84, 152, 120)}, {"id": "leaf", "name": "The Leaf Court", "zone": (94, 84, 124, 106)}, {"id": "upper", "name": "", "zone": (90, 70, 134, 84)}, {"id": "south", "name": "", "zone": (106, 106, 124, 120)},
    {"id": "middle", "name": "", "zone": (66, 58, 90, 81)}, {"id": "home", "name": "The Last Stall", "zone": (8, 67, 82, 118)}, {"id": "roost", "name": "The Roost", "zone": (10, 20, 79, 67)}, {"id": "top", "name": "", "zone": (112, 4, 134, 20)}, {"id": "yard", "name": "The Broken Yard", "zone": (82, 20, 131, 66)}, {"id": "ring", "name": "", "zone": (131, 17, 167, 56)},
    {"id": "hart", "name": "The Hart's Court", "zone": (152, 82, 183, 114)}, {"id": "wait", "name": "", "zone": (183, 82, 217, 108)}, {"id": "graves", "name": "The Graves", "zone": (167, 20, 262, 62)}, {"id": "low", "name": "The Low Graves", "zone": (204, 62, 264, 116)}]
LAMPS = [{"id": k, "at": p} for k, p in {"start": (140.2, 104.6), "way": (91.4, 91.0), "stall1": (20.0, 84.0), "stall2": (31.4, 84.0), "home": (42.8, 87.4), "roost": (35.4, 53.4), "yard": (127.4, 49.0), "graves": (189.6, 30.4), "hart": (190.4, 96.4), "wait": (203.0, 87.0)}.items()]      # they burn, so that you can see where people still are
def _snap(p, m):
    g = WHOLE.buffer(-m); q = Point(p); return tuple(p) if g.contains(q) else tuple(round(v, 2) for v in nearest_points(g, q)[0].coords[0])
for l in LAMPS: l["at"] = _snap(l["at"], .85)
MARK = {"spawn": (137.0, 104.8), "groups": GROUPS, "arenas": ARENAS, "lamps": LAMPS, "places": PLACES, "rests": RESTS, "rest": [r["at"] for r in RESTS], "finds": FINDS, "chests": CHESTS, "trader": TRADER, "snags": SNAGS, "weak": WEAK, "hart": HART}
# ---------------------------------------------------------------- what stands about. Set pieces by hand, the rest strewn along the rims
_in = lambda m: WHOLE.buffer(-m)
_big = WHOLE.buffer(-2.7).buffer(2.75).difference(_theirs.buffer(.5))    # courts, not ways
_ways = _deck.buffer(1.5)
_graves = box(168, 0, 268, 120)
_taken = [(*l["at"], 1.5) for l in LAMPS]+[(*f["at"], 1.7) for f in FINDS]+[(*c["at"], 1.9) for c in CHESTS]+[(*g["at"], 1.5) for g in TRADER["goods"]]+[(*g, 1.5) for g in TRADER["later"]["goods"]]+[(*TRADER["at"], 3.0), (*TRADER["later"]["at"], 2.4)]+[(*r["at"], 3.0) for r in RESTS]+[(*s["at"], 2.0) for s in SNAGS]+[(*w["at"], 2.8) for w in WEAK]+[(w[1], w[2], 1.8) for g in GROUPS for w in g["who"]]+[(w[1], w[2], 1.8) for a in ARENAS for q in a["waves"] for w in q]+[(*MARK["spawn"], 2.0)]
_ring = unary_union([affinity.scale(Point(a["at"]).buffer(1, 40), a["r"][0], a["r"][1]).boundary.buffer(1.0) for a in ARENAS])
band = lambda a, b: _in(a).difference(_in(b)).intersection(_big).difference(_ways).difference(_ring)
SETS = [("statue", 131.6, 94.8), ("candles", 130.0, 95.6, 5), ("banner", 141.2, 87.6, 2.4, 0), ("cairn", 133.4, 107.6, 0), ("banner", 120.6, 75.8, 2.6, 2),
    ("stall", *TRADER["at"], 0), ("bench", 38.6, 103.4), ("candles", 17.8, 87.0, 7), ("statue", 40.6, 84.6), ("candles", 42.2, 85.4, 5), ("crate", 21.0, 84.4, .8), ("crate", 21.9, 85.0, .6), ("barrel", 29.6, 84.2), ("barrel", 30.4, 85.0), ("barrel", 46.0, 84.0), ("crate", 46.2, 85.4, .7), ("crate", 44.0, 104.0, .7), ("barrel", 36.0, 106.4), ("banner", 18.2, 92.6, 2.5, 0),
    ("candles", 31.6, 106.8, 7), ("candles", 21.4, 71.4, 5), ("candles", 90.2, 98.6, 6), ("candles", 30.6, 62.6, 6), ("cairn", 74.2, 91.9, 1), ("banner", 53.4, 91.2, 2.3, 1),
    ("cage", 16.4, 34.6), ("cage", 32.4, 39.0), ("cage", 52.8, 37.6), ("cage", 39.8, 42.6), ("banner", 25.6, 44.0, 2.6, 1), ("statue", 26.0, 53.4), ("candles", 27.6, 54.0, 5), ("cage", 73.6, 41.4), ("barrel", 69.8, 41.0), ("crate", 70.6, 40.4, .7), ("candles", 47.4, 24.6, 5),
    ("banner", 87.4, 38.0, 2.5, 1), ("cairn", 101.4, 31.8, 0), ("cage", 103.6, 40.6), ("statue", 112.2, 46.0), ("candles", 113.8, 46.6, 4), ("banner", 115.0, 24.8, 2.6, 2), ("banner", 119.4, 24.6, 2.6, 0), ("candles", 117.0, 8.4, 7), ("candles", 130.0, 9.2, 7), ("statue", 119.4, 8.0), ("statue", 127.8, 7.8),
    # the graves begin with one, long before the graveyard
    ("grave", 108.6, 54.6, 0, .10), ("grave", 134.4, 52.6, 1, -.12), ("grave", 146.4, 24.2, 0, .08), ("grave", 154.6, 32.6, 2, -.05), ("grave", 158.4, 36.4, 0, -.14), ("grave", 160.4, 42.6, 1, .1), ("grave", 162.4, 33.0, 3, .06), ("candles", 157.6, 33.4, 5),
    # what hangs there. The first one is empty and stands before the graves begin
    ("gibbet", 163.0, 36.0, -1, 0), ("gibbet", 178.8, 34.4, 1, 1), ("gibbet", 200.8, 31.6, -1, 0), ("gibbet", 222.6, 28.6, -1, 1), ("gibbet", 199.6, 57.4, 1, 1), ("gibbet", 222.0, 74.6, -1, 2), ("gibbet", 229.4, 84.4, 1, 0), ("gibbet", 250.6, 102.0, -1, 1), ("gibbet", 190.0, 87.0, 1, 1), ("gibbet", 214.6, 98.4, -1, 2),
    ("crate", 208.6, 86.6, .8), ("crate", 209.5, 87.2, .6), ("barrel", 204.2, 86.4)]
_set_sz = {"statue": 1.15, "bench": 1.3, "stall": 1.7, "candles": .55, "banner": .5, "gibbet": .95}
def _set_in(q):
    n, x, z, *k = q; r = _set_sz.get(n, .7); g = _in(r).difference(_deck.buffer(r+.1)); p = Point(x, z)
    if not g.contains(p): p = nearest_points(g, p)[0]
    return (n, round(p.x, 2), round(p.y, 2), *k)
SETS = [_set_in(q) for q in SETS]
TOMB = [([(225.0, 54.7), (231.3, 54.7), (231.3, 60.6)], 1.25), ([(231.3, 60.8), (225.0, 60.8), (225.0, 59.2)], .8)]                       # somebody walled this one up; the weak side looks down the road
SETS += [("masonry", p, h) for p, h in TOMB]; _taken += [(225+k*1.2, z, 1.2) for k in range(6) for z in (54.7, 60.8)]+[(231.2, 55+k*1.2, 1.2) for k in range(6)]; _taken += [(q[1], q[2], {"statue": 2.1, "bench": 2.2, "stall": 2.9, "candles": 1.1, "gibbet": 2.0}.get(q[0], 1.3)) for q in SETS if q[0] != "masonry"]
r_ = random.Random(11)
_g = scatter(_in(.7).difference(_in(4.4)).intersection(_big).intersection(_graves).difference(_ways), 96, 2.5, 21, _taken)            # rows of stones, the middle left free
SETS += [("grave", x, z, r_.choice((0, 0, 0, 1, 1, 2, 3)), round(r_.uniform(-.15, .15), 2)) for x, z in _g]; _taken += [(x, z, 1.3) for x, z in _g]
COLD = scatter(_in(.6).difference(_in(5)).intersection(_big).intersection(_graves).difference(_ways), 30, 5.4, 22, _taken); SETS += [("candles", x, z, r_.randint(3, 6)) for x, z in COLD]; _taken += [(x, z, 1.0) for x, z in COLD]; MARK["cold"] = COLD       # cold flames
_p = scatter(band(.62, 1.35), 74, 6.4, 1, _taken); PILLARS = [(x, z, round(r_.choice((.7, 1.1, 1.5, 1.9, 2.3, 2.6)), 2), round(r_.uniform(.78, .98), 2)) for x, z in _p if x < 168 or r_.random() < .35]; _taken += [(x, z, 1.8) for x, z, *_ in PILLARS]
_p = scatter(band(.58, 1.2), 64, 7.2, 2, _taken); TREES = [(x, z, round(r_.uniform(2.8, 3.9), 2), round(r_.uniform(.26, .36), 2)) for x, z in _p]; _taken += [(x, z, 1.6) for x, z, *_ in TREES]
_p = scatter(band(.5, 1.1), 44, 7.0, 3, _taken); ROCKS = [(x, z, round(r_.uniform(.7, 1.3), 2), round(r_.uniform(.6, 1.0), 2), round(r_.uniform(.45, .95), 2)) for x, z in _p]; _taken += [(x, z, 1.4) for x, z, *_ in ROCKS]
_mid = [(107.2, 95.8, 1.5, 1.2, 1.0), (115.0, 90.0, 1.2, 1.1, .8), (138.6, 29.8, 1.4, 1.2, 1.0), (146.2, 37.4, 1.5, 1.2, .9), (24.6, 34.6, 1.5, 1.3, 1.1), (232.2, 91.8, 1.4, 1.2, 1.0), (240.0, 88.0, 1.2, 1.1, .9), (66.4, 53.8, 1.2, 1.0, .8), (221.6, 40.2, 1.3, 1.1, .9)]      # something to stand behind, in the fights too
ROCKS += _mid; _taken += [(x, z, 1.8) for x, z, *_ in _mid]
def _low_walls(n):
    """Low walls that follow the rim, a little inside it."""
    out = []; line = _in(.55); mids = scatter(band(.5, .75), n, 8.5, 4, _taken)
    for x, z in mids:
        ring = min([q for p in parts(line) for q in (p.exterior, *p.interiors)], key=lambda q: q.distance(Point(x, z))); s = ring.project(Point(x, z)); L = r_.uniform(1.3, 2.4); a, b = ring.interpolate((s-L) % ring.length), ring.interpolate((s+L) % ring.length); w = LineString([a, b])
        if w.length < 1.8 or not WHOLE.contains(w.buffer(.2)) or w.buffer(.7).intersects(_ways) or any(w.distance(Point(q[:2])) < q[2]*.62 for q in _taken): continue
        out.append(([(round(a.x, 2), round(a.y, 2)), (round(b.x, 2), round(b.y, 2))], round(r_.uniform(.45, .8), 2)))
    return out
# a low wall by a gap would stop a dash dead, so none stands where you leave or land
_gaps = unary_union([LineString(nearest_points(a, b)).buffer(2.4) for i, a in enumerate(parts(WHOLE)) for b in parts(WHOLE)[i+1:] if a.distance(b) < 4.2])
def _off_gaps(l, n=0.0): return [q for q in l if not _gaps.contains(Point(q[:2]))]
PILLARS, TREES, ROCKS = _off_gaps(PILLARS), _off_gaps(TREES), _off_gaps(ROCKS); SETS = [q for q in SETS if q[0] not in ("grave", "candles", "cairn", "cage", "gibbet", "banner", "crate", "barrel") or not _gaps.contains(Point(q[1:3]))]; MARK["cold"] = COLD = _off_gaps(COLD)
WALLS = [w for w in _low_walls(84) if not LineString(w[0]).intersects(_gaps)]; _taken += [(x, z, 1.1) for w, _ in WALLS for x, z in (w[0], ((w[0][0]+w[1][0])/2, (w[0][1]+w[1][1])/2), w[1])]
# his court, as it always was, without the one tree that can fall now
PILLARS += [(*hart(x, z), h, w) for x, z, h, w in _hart.PILLARS]; WALLS += [([hart(*p) for p in l], h) for l, h in _hart.WALLS]; ROCKS += [(*hart(x, z), *k) for x, z, *k in _hart.ROCKS]
TREES += [(*hart(x, z), *k) for x, z, *k in _hart.TREES if (x, z) != (12.2, 19.6)]; SETS += [(n, *hart(x, z), *k) for n, x, z, *k in _hart.SETS]
_taken += [(*hart(q[0], q[1]), 1.4) for q in _hart.PILLARS+_hart.ROCKS+_hart.TREES]
# ---------------------------------------------------------------- jars: where the generator put its breakables, in little crowds against the rims
JARS = []
for i, (ox, oz) in AT.items():
    for x, z in ROOMS[i]["breakables"]:
        q = Point(ox+x+r_.uniform(-.25, .25), oz+z+r_.uniform(-.25, .25)); g = _in(.5).difference(_deck.buffer(.6)).difference(_ring).difference(_gaps).difference(_theirs.buffer(1))
        if not g.contains(q):
            q = nearest_points(g, q)[0]
            if q.distance(Point(ox+x, oz+z)) > 2.5: continue
        p = (round(q.x, 2), round(q.y, 2))
        if all(math.dist(p, j) > .62 for j in JARS) and all(math.dist(p, t[:2]) > min(t[2], 1.7)-.35 for t in _taken): JARS.append(p)
MARK["jars"] = JARS; _taken += [(x, z, .8) for x, z in JARS]
LEAVES = [(x, z) for x, z in scatter(band(1.0, 3.4), 38, 6.5, 5, _taken)]; _taken += [(x, z, 1.4) for x, z in LEAVES]             # heaps that are only heaps
THORNS = [(x, z) for x, z in scatter(band(1.0, 3.2), 30, 5.6, 6, _taken, lambda x, z: 1 if x > 84 and z < 60 else .16)]; MARK["leaves"] = LEAVES; MARK["bushes"] = THORNS       # and bushes that are only bushes
IVY = []
for part in parts(WHOLE):
    for ring in (part.exterior, *part.interiors):
        s = 0
        while s < ring.length:
            q = ring.interpolate(s); s += r_.uniform(2.4, 5.6)*(1 if q.x < 168 else 1.9)
            if not _deck.buffer(.7).contains(q) and not _theirs.buffer(.4).contains(q): IVY.append((round(q.x, 2), round(q.y, 2), round(r_.uniform(1.0, 1.9), 2), r_.randint(34, 62)))
IVY += [(x, round(z+.1, 2), .8, 34) for x, z, h, _ in PILLARS if h > 1.4 and x < 156]+[(round((a[0]+b[0])/2, 2), round((a[1]+b[1])/2+.2, 2), 1.5, 52) for (a, b), _ in WALLS if a[0] < 156]+[(*hart(x, z), s, n) for x, z, s, n in _hart.IVY]
GRASS = scatter(_in(.8), 160, 3.2, 7, [(x, z, .8) for x, z, _ in _taken])+[hart(*g) for g in _hart.GRASS]; PERCHES = scatter(_in(1.2).intersection(_big), 74, 5.0, 8, [(x, z, min(r, 1.6)) for x, z, r in _taken])+[hart(*g) for g in _hart.PERCHES]
# ---------------------------------------------------------------- the layer nearest the camera, composed for where you will stand
_F = [(("bramble", -10.6, -6.0, 8.6, 3.6, 0, 0), ("ivy", 10.8, 5.0, 7.6, 3.6, 4, 1)), (("claw", 10.8, 4.8, 7.6, 3.8, 0, 1), ("bramble", -9.8, -6.4, 8.8, 3.6, 0, 0)), (("claw", -10.4, 4.6, 7.6, 3.8, 0, 0), ("bramble", 9.8, -5.8, 8.4, 3.6, 0, 1)), (("ivy", 9.0, 4.6, 7.4, 3.6, 4, 1), ("bramble", -8.4, -5.0, 8.6, 3.6, 0, 0)), (("bramble", 7.6, -6.6, 8.4, 3.6, 0, 1), ("claw", -10.8, 4.6, 7.8, 3.8, 0, 0))]
_C = [(("claw", 10.6, 4.8, 7.8, 3.8, 0, 1), ("claw", -10.8, 5.0, 7.4, 3.8, 0, 0)), (("bramble", -9.8, -6.4, 8.8, 3.6, 0, 0), ("claw", 10.8, 4.6, 7.6, 3.8, 0, 1)), (("claw", -10.4, 4.6, 7.6, 3.8, 0, 0), ("bramble", 9.8, -6.2, 8.4, 3.6, 0, 1))]       # among the graves: branches like hands, no leaves
_H = [(-6.8, 3.5, 2.5), (7.2, 3.7, 2.6), (-7.8, 3.3, 2.7), (6.2, 3.9, 2.3)]                          # and cages on their chains, hung out right in front of you
FORE = []
for k, p in enumerate([(137, 104), (138, 91), (111, 94), (99, 80), (118, 79), (91, 93), (66, 95), (57, 109), (44, 88), (23, 91), (24, 102), (38, 103), (38.4, 70), (39, 52), (27, 50), (24, 34), (46, 40), (66, 52), (72, 44), (75, 70), (94, 35), (112, 34), (120, 50), (138, 47), (142, 32), (123, 9), (160, 37), (115, 111)]): FORE += frame(*p, *_F[k % 5])
for k, p in enumerate([(178, 40), (188, 31), (196, 49), (209, 57), (212, 31), (222, 41), (241, 37), (219, 74), (212, 92), (194, 93), (221, 104), (236, 90), (250, 96)]): FORE += frame(*p, *_C[k % 3])
for k, p in enumerate([(160, 38), (188, 33), (209, 57), (222, 41), (219, 74), (240, 90), (200, 93)]): x, y, w = _H[k % 4]; FORE += frame(*p, ("cage", x, y, w, 4.0, 0, k % 2))
FORE += [(k, *hart(x, z), *q) for k, x, z, *q in _hart.FORE]
COVERS = [{"name": "west", "zone": (90.6, 98.8, 5.2, 3.4), "blobs": [(88.4, 98.0, 8.6), (93.2, 99.6, 8.6), (90.4, 101.6, 7.2)]}, {"name": "caller", "zone": (65.2, 84.6, 5.2, 3.6), "blobs": [(62.6, 83.4, 8.6), (67.6, 84.2, 8.6), (65.0, 87.2, 7.0)]}, {"name": "hollow", "zone": (32.4, 63.0, 4.0, 3.4), "blobs": [(30.6, 62.0, 8.0), (33.8, 64.0, 6.6)]},
    {"name": "pocket", "zone": (211.0, 75.2, 5.6, 4.4), "blobs": [(208.4, 74.0, 9.0), (213.6, 75.4, 8.8), (210.4, 78.2, 7.6)]}, {"name": "under", "zone": (220.8, 107.0, 4.6, 5.2), "blobs": [(219.0, 105.0, 8.2), (222.6, 107.8, 8.4), (220.0, 110.4, 7.4)]}]
# ---------------------------------------------------------------- what must be true
SOLIDS = [(*l["at"], .22, .22) for l in LAMPS]+[(*f["at"], .4, .4) for f in FINDS]+[(*c["at"], .6, .45) for c in CHESTS]+[(*r["at"], .8, .5) for r in RESTS]
SPOTS = {"start": MARK["spawn"], **{"chest "+c["id"]: (c["at"][0], c["at"][1]+1.2) for c in CHESTS}, **{"find "+f["id"]: (f["at"][0], f["at"][1]+1.1) for f in FINDS}, **{"rest "+r["id"]: (r["at"][0], r["at"][1]+1.3) for r in RESTS}, "hart": HART["mid"], "islet": HART["islet"]}
WAIT = {"chest tree": "a tree to fell"}                                  # what needs something else first
PROMISE = {"walk": ["start"], "not_yet": [], "leap": [k for k in SPOTS if k not in WAIT]}

if __name__ == "__main__":
    import sys, numpy as np, shapely
    from scipy import ndimage
    bad = 0; say = lambda *a: print("!!", *a); P = sorted(parts(WHOLE), key=lambda g: -g.area)
    print("floor %.0f square units in %d pieces, %d drops inside; pillars %d trees %d rocks %d walls %d sets %d (graves %d) cold %d jars %d heaps %d bushes %d ivy %d perches %d fore %d; creatures %d" % (WHOLE.area, len(P), sum(len(p.interiors) for p in P), len(PILLARS), len(TREES), len(ROCKS), len(WALLS), len(SETS), sum(q[0] == "grave" for q in SETS), len(COLD), len(JARS), len(LEAVES), len(THORNS), len(IVY), len(PERCHES), len(FORE), sum(len(g["who"]) for g in GROUPS)))
    # ---- every pair of pieces: a drop is under 4 or over 6
    name = lambda g: next((k for k, q in {**OWN, "HART": [hart(*p) for p in _hart.COURTS["court"]], "ISLET": [hart(*p) for p in _hart.COURTS["islet"]]}.items() if g.distance(Polygon(q).buffer(0).representative_point()) < .1), "court at %d,%d" % (g.representative_point().x, g.representative_point().y))
    for i, a in enumerate(P):
        near = sorted((round(a.distance(b), 1), name(b)) for b in P if b is not a and a.distance(b) < 6.4); print("  %-18s %5.0f  %s" % (name(a), a.area, ", ".join("%s %.1f%s" % (n, d, " ??" if 4.0 < d < 6.0 else "") for d, n in near)))
    # ---- the dash, by the rules of hunter.gd: 4.5 far, and set on the stone when it lands less than 1.15 beside it
    Q = 4; w, h = SIZE[0]*Q, SIZE[1]*Q; X, Z = np.meshgrid((np.arange(w)+.5)/Q, (np.arange(h)+.5)/Q); d = shapely.distance(WHOLE.boundary, shapely.points(X, Z))*np.where(shapely.contains(WHOLE, shapely.points(X, Z)), 1, -1)
    solid = [(x, z, .75) for x, z, *_ in PILLARS]+[(x, z, .5) for x, z, *_ in TREES]+[(x, z, .65) for x, z, *_ in ROCKS]+[(x, z, {"statue": .95, "bench": 1.2, "stall": 1.5, "crate": .5, "cage": .55, "gibbet": .55, "grave": .5}.get(n, .4)) for n, x, z, *_ in SETS if n not in ("candles", "masonry")]
    def flood(start, fallen=(), shut=()):
        g = d.copy()
        for s in fallen: (x0, z0), (x1, z1) = s["at"], s["to"]; a = LineString([(x0, z0), (x1, z1)]); m = .95-shapely.distance(a, shapely.points(X, Z)); g = np.maximum(g, m)
        free = np.ones(g.shape, bool)
        for x, z, r in solid: free &= (X-x)**2+(Z-z)**2 > (r+.05)**2
        for wd, _ in WALLS+TOMB: free &= shapely.distance(LineString(wd), shapely.points(X, Z)) > .55
        for k in shut: x, z = k["at"]; free &= ~((abs(X-x) < (.7 if k["way"] == "x" else 3)) & (abs(Z-z) < (2.6 if k["way"] == "x" else .7)))
        lab, n = ndimage.label((g > .16) & free); far, idx = ndimage.distance_transform_edt(lab == 0, return_indices=True); link = np.zeros((n+1, n+1), bool); J, I = np.nonzero((lab > 0) & (g < 1.0))
        for k in range(40):
            c, s = math.cos(k*math.tau/40), math.sin(k*math.tau/40); a = (J+.5+s*4.5*Q).astype(int); b = (I+.5+c*4.5*Q).astype(int); ok = (a >= 0) & (a < h) & (b >= 0) & (b < w); a, b = a.clip(0, h-1), b.clip(0, w-1); ok &= g[a, b] > -1.15
            for m in range(1, 18): ok &= free[(J+.5+s*m*.25*Q).astype(int).clip(0, h-1), (I+.5+c*m*.25*Q).astype(int).clip(0, w-1)]
            na, nb = idx[0][a, b], idx[1][a, b]; to = lab[na, nb]; ok &= (far[a, b] < 1.7*Q) & free[a, b] & free[(a+na)//2, (b+nb)//2]; link[lab[J[ok], I[ok]], to[ok]] = True
        cell = lambda p: (min(h-1, int(p[1]*Q)), min(w-1, int(p[0]*Q))); at = lambda p: lab[idx[0][cell(p)], idx[1][cell(p)]]
        def from_(l):
            seen = np.zeros(n+1, bool); seen[at(start)] = True; old = 0
            while seen.sum() != old: old = seen.sum(); seen |= l[seen].any(0); seen[0] = False
            return lambda p: bool(seen[at(p)])
        return from_(link), from_(link.T)                                # where you can get to from here, and from where you can get here
    r, _ = flood(MARK["spawn"], shut=WEAK); no = [k for k, p in SPOTS.items() if not r(p)]; want = sorted(["chest tree", "chest shut", "find wall"]); print("from the start, walls standing, no tree felled: out of reach", sorted(no)); bad += sorted(no) != want
    r, back = flood(MARK["spawn"], fallen=SNAGS[:1]); no = [k for k, p in SPOTS.items() if not r(p)]; print("walls broken, one tree felled: out of reach", no); bad += bool(no)
    trapped = [k for k, p in SPOTS.items() if not back(p)]; print("no way back from", trapped); bad += len(trapped)
    # ---- nothing stands in anything else
    who = [(l["id"], l["at"]) for l in LAMPS]+[("chest "+c["id"], c["at"]) for c in CHESTS]+[("find "+f["id"], f["at"]) for f in FINDS]+[("goods "+g["id"], g["at"]) for g in TRADER["goods"]]+[("goods there %d" % i, g) for i, g in enumerate(TRADER["later"]["goods"])]+[("trader there", TRADER["later"]["at"])]+[("rest "+q["id"], q["at"]) for q in RESTS]+[(g["id"], w_[1:]) for g in GROUPS for w_ in g["who"]]+[(a["id"], w_[1:]) for a in ARENAS for q in a["waves"] for w_ in q]+[("spawn", MARK["spawn"])]
    for n, (x, z) in who:
        for a, b, r0 in solid:
            if math.dist((x, z), (a, b)) < r0+.42: bad += 1; say("in each other's way:", n, (x, z), (a, b))
        for wd, _ in WALLS+TOMB:
            if LineString(wd).distance(Point(x, z)) < .7: bad += 1; say("in a wall:", n, (x, z))
        if not _in(.7).contains(Point(x, z)): bad += 1; say("off the floor or on its edge:", n, (x, z), "%.1f" % WHOLE.boundary.distance(Point(x, z)))
    for a in ARENAS:
        e = affinity.scale(Point(a["at"]).buffer(1, 40), *a["r"]); print("ring %s: %.0f units of floor inside" % (a["id"], WHOLE.intersection(e).area))
        for q in a["waves"]:
            for w_ in q:
                if not e.buffer(-1.2).contains(Point(w_[1:])): bad += 1; say("outside its ring:", w_)
    teeth = sum(c["in"].get("teeth", 0) for c in CHESTS)+sum(a["pays"] for a in ARENAS); per = {"wick": 3, "burr": 4, "mock": 3, "hermit": 12}; kills = sum(per[w_[0]] for g in GROUPS for w_ in g["who"]); rings = sum(per[w_[0]] for a in ARENAS for q in a["waves"] for w_ in q); shop = sum(g["price"] for g in TRADER["goods"])+sum(g["price"] for g in TRADER["then"].values())
    print("money: chests and rings %d, their creatures %d, every pack once %d, jars about %d; the trader's goods cost %d" % (teeth, rings, kills, len(JARS)*.35, shop))
    print("PLAN HOLDS" if not bad else "%d WRONG" % bad)
