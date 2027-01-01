"""Lowlight, the first area: rooms 0 to 7 and room 9 of the generated map (area_one.json: seed 11), as one piece of ground, and the Hart's court at the end of it. x to the right, z towards the camera, in game units.
The generator decided the shape: a loop of four rooms, a fight that closes in, and a graveyard of five rooms with a loop of its own round a red rift. You walk it from the east: out of your own grave in the cheap seats, north past the rich or west among the poor, past the queue and up to the old graves, through the ring into the red leaves, and the Hart lies at the end of them.
The maker, of the graveyard when it was two rooms: "this is where most of the dead go", "cruising around more before you find these things". So a grindstone is a good four minutes from the next, and a part of the graveyard has one thing in it that makes you stronger, not three.
Drawn by hand on top: what you dash across. A way between two courts is a run of stones over the drop more often than a bridge, and more stones lie across the big hole in the middle, so that every court has more than two ways out.
Nothing here is locked. The Hart stands in sight of the first grindstone, across the drop, and the road to him is open from the first minute: it is only long. The west half makes you stronger: a stall, a coat to sew patches into, hearts.
There is no hurry in it: every kind comes alone first, among the graves, and the mixed ones wait in the leaves; between two fights there is ground with nothing on it, and what is worth having lies minutes apart.
A dash carries 4.5 and the landing forgives about 1.1 more, so a drop is under 4 (cross it) or over 6 (do not even try).
python3 art/levels/lowlight.py checks it. art/blender/build_area.py lowlight builds it."""
import functools, math, random
from shapely.geometry import Polygon, Point, LineString, box
from shapely.ops import unary_union, nearest_points
from shapely import affinity
from tiles import ROOMS, tiles, melt, chipped, parts, scatter
from viaduct import court, rect, frame
import first as _hart, yard
SIZE = (372, 178)
AT = {0: (82, 63), 1: (6, 63), 2: (2, 26), 3: (76, 4), 4: (170, 24), 5: (183, 62), 6: (265, 67), 7: (188, 112), 9: (270, 121)}      # where each room lies: door on door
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
    "south1": (127.2, 107.8, 2.0, 1.7), "south2": (121.2, 110.8, 2.0, 1.7), "south3": (113.8, 111.8, 3.1, 2.2),                                                       # behind the last grindstone
    "cause": (265.9, 147.7, 2.1, 1.8),                                                                    # over the rift, from the cheap seats to the poor. The chapel stands ahead of you
    "fork": (218.8, 50.4, 2.1, 1.7)}                                                                      # among the graves. From there nothing leads over to him: the drop is too wide
OWN = {"tree": court(19.5, 72.2, 4.3, 3.2, 32, 20, 2.4, .3), "wall": court(46.2, 26.2, 4.2, 3.1, 33, 20, 2.4, .3),
    "neck": list(LineString([(228.6, 153.0), (228.8, 157.6), (227.6, 163.0)]).buffer(1.75).exterior.coords)[:-1],                                 # into the far corner of the poor end
    "chapel": court(266.4, 131.9, 6.8, 4.9, 34, 24, 2.8, .25), "sneak": list(LineString([(281.4, 106), (280.4, 112.6), (277.0, 117.0), (276.6, 120.4)]).buffer(1.9).exterior.coords)[:-1],      # on a rock in the middle of the rift, and the path behind the leaves that leads to it
    **{k: court(x, z, a, b, 60+i, 18, 2.5, .22) for i, (k, (x, z, a, b)) in enumerate(ISLES.items())}}
# whoever lives somewhere needs room to walk about in, and you to fight in: where the generator left a strip or a ledge there is a court now
WIDER = {"south": court(59.6, 110.6, 11.4, 6.4, 71, 28, 2.6, .35), "round": court(49.0, 41.9, 10.8, 6.9, 72, 28, 2.6, .35), "yard": court(101.6, 36.0, 10.4, 6.9, 73, 28, 2.6, .35),
    "first": court(198.0, 51.0, 9.8, 7.5, 74, 28, 2.6, .35), "low": court(221.0, 35.4, 10.8, 10.2, 75, 30, 2.6, .35), "corner": court(255.6, 91.2, 8.8, 11.6, 76, 30, 2.8, .35),
    "seats": court(351.6, 148.2, 9.6, 7.6, 77, 30, 2.8, .35), "north": court(315.8, 135.4, 8.6, 9.4, 78, 30, 2.8, .35), "better": court(321.2, 100.8, 11.8, 8.6, 79, 30, 2.8, .35), "tombs": court(349.4, 82.6, 9.4, 7.6, 80, 30, 2.8, .35), "deep": court(224.6, 166.4, 11.4, 6.0, 81, 28, 2.6, .35)}
CUT = [box(75.6, 88, 88.6, 96.6), box(35, 60.4, 42.6, 67.4), box(75.4, 38, 84.6, 47), box(121, 58.2, 128.4, 72.6), box(126.6, 22.6, 128.2, 32), box(120.8, 11.8, 126.8, 18.6), box(124.4, 18.4, 127.8, 26), box(113.8, 14.6, 120.4, 19.4), box(126.4, 15.6, 133, 18.8), box(215, 61.4, 224, 68.6), box(265.0, 84, 268.0, 95), box(312, 119.4, 321, 122.0), box(203.4, 160, 206.4, 172), box(360.6, 84, 368, 96), box(361.4, 140, 368, 154)]
_melted = melt(tiles(AT)).difference(unary_union(CUT)); _melted = unary_union([p for p in parts(_melted) if p.area > 40])
_deck = unary_union([Polygon(q) for q, _ in BRIDGES.values()])
_his = [Polygon([hart(*p) for p in c]) for c in _hart.COURTS.values()]
_theirs = unary_union(_his)                                              # nothing is strewn over his ground but what always stood there
def crack(x0, z0, x1, z1, seed):
    """Across a way, and never quite straight."""
    r = random.Random(seed); long = x1-x0 > z1-z0; n = max(4, int(max(x1-x0, z1-z0)/.9)); side = lambda v, lo, hi: [((lo+(hi-lo)*i/n, v+r.uniform(-.34, .34)) if long else (v+r.uniform(-.34, .34), lo+(hi-lo)*i/n)) for i in range(n+1)]
    return Polygon(side(z0, x0, x1)+side(z1, x0, x1)[::-1] if long else side(x0, z0, z1)+side(x1, z0, z1)[::-1]).buffer(0)
CRACKS = unary_union([crack(*q, 300+i) for i, q in enumerate([(334.6, 138, 337.4, 153), (295.0, 140, 297.8, 155), (334.6, 77, 337.4, 88), (318, 85.6, 325.5, 88.2), (288, 92.8, 297, 95.4), (216, 105.4, 226.6, 108.2), (216, 123.2, 227, 126.0), (210.6, 133, 213.4, 143), (240.2, 131, 243.0, 144), (192, 147.6, 206, 150.2), (209.0, 52, 211.8, 61), (215, 79.4, 226, 82.0)])])          # across the long ways of the graveyard: the maker loves to dash over them
FLOOR = unary_union([chipped(_melted, 3, calm=_deck.buffer(1.4))]+[Polygon(q).buffer(0) for q in [*OWN.values(), *WIDER.values()]]+_his).difference(CRACKS); WHOLE = unary_union([FLOOR, _deck]).buffer(0)
COURTS, EXITS = {}, {}
PARTS = [(0, 58, 80, 126), (80, 58, 190, 126), (0, 0, 88, 58), (88, 0, 172, 58)]      # four files: what each builds. The graveyard in the east is build_yard.py's
# ---------------------------------------------------------------- what is worth a detour
# in: what a chest has in it, or what lies on a stone. teeth are money, a patch is sewn into the coat and does something, lining is room for two squares more
# thin on purpose. The maker, of the first version: "I got too much too quick". What makes you stronger is two minutes apart at the least, and most jaws have nothing but teeth in them
CHESTS = [
    {"id": "corner", "at": (350.4, 143.4), "in": {"teeth": 5}}, {"id": "rows", "at": (322.0, 73.4), "in": {"teeth": 8}}, {"id": "far", "at": (353.4, 79.6), "in": {"patch": "long"}}, {"id": "under", "at": (210.4, 75.0), "in": {"teeth": 8}}, {"id": "deep", "at": (231.4, 165.4), "in": {"teeth": 10}},
    {"id": "low", "at": (242.6, 37.2), "in": {"teeth": 10}}, {"id": "shut", "at": (228.6, 57.6), "in": {"lining": 1, "teeth": 8}},
    {"id": "upper", "at": (110.4, 76.8), "in": {"teeth": 8}}, {"id": "middle", "at": (75.0, 68.6), "in": {"patch": "spurs"}},
    {"id": "south", "at": (59.4, 114.6), "in": {"patch": "wrist"}}, {"id": "tree", "at": (19.4, 71.6), "in": {"lining": 1}}, {"id": "nest", "at": (29.4, 31.4), "in": {"patch": "edge"}}, {"id": "yard", "at": (97.4, 31.4), "in": {"teeth": 12}}]
FINDS = [
    {"id": "wall", "kind": "heart", "at": (46.2, 25.8)}, {"id": "hour", "kind": "hour", "at": (123.6, 9.4)}, {"id": "pocket", "kind": "patch", "what": "spite", "at": (253.0, 156.4)}, {"id": "behind", "kind": "heart", "at": (113.8, 111.4)}, {"id": "chapel", "kind": "patch", "what": "after", "at": (266.6, 130.4)}]
RAVEN = {"id": "raven", "at": (65.4, 84.0)}                              # in a cage, in the open, and it can be heard
# the shop: he stands at "at", behind a counter ten and a half wide, and his goods stand on it. He lives in Hell (hell.py); up here he has a stall in the west as well
TRADER = {"at": (25.4, 85.8), "goods": [
    {"id": "map", "kind": "map", "price": 8}, {"id": "thirst", "kind": "patch", "what": "thirst", "price": 15}, {"id": "heart", "kind": "heart", "price": 35}, {"id": "lining", "kind": "lining", "price": 20}, {"id": "burst", "kind": "patch", "what": "burst", "price": 30}],
    "then": {"map": {"id": "greed", "kind": "patch", "what": "greed", "price": 12}, "thirst": {"id": "last", "kind": "patch", "what": "last", "price": 25}, "lining": {"id": "lining2", "kind": "lining", "price": 30}}}      # what he lays out when a place is free
SHOP = lambda p: box(p[0]-5.6, p[1]-2.5, p[0]+5.6, p[1]+1.75)            # stall and counter: nobody walks there
FRONT = lambda p: box(p[0]-5.2, p[1]+1.75, p[0]+5.2, p[1]+5.2)           # the rug before it: nothing stands there
GRAVE = {"at": (353.4, 146.6)}                                            # yours, in the cheap seats at the far end. Here you come up, the first time through the earth
RESTS = [{"id": "first", "at": (308.8, 156.0)}, {"id": "graves", "at": (185.4, 32.4)}, {"id": "stall", "at": (23.4, 99.0)}, {"id": "hart", "at": (134.2, 103.0), "side": -1}]      # a grindstone, a frame to sew at, and on its other side the crack that goes down to Hell. Few, and far apart
SNAGS = [{"id": "tree", "at": (19.6, 82.8), "to": (19.6, 74.0)}, {"id": "hart", "at": (146.6, 93.2), "to": (157.2, 94.6)}, {"id": "back", "at": (178.4, 96.0), "to": (188.9, 95.2), "after": "hart"}, {"id": "chapel", "at": (276.4, 120.6), "to": (270.6, 128.6)}]      # dead trees that lean over a drop. Bring one down and it is a bridge for good: over to him, and once he is dead from him to the graves, and one to the chapel
WEAK = [{"id": "wall", "at": (46.2, 31.0), "way": "z"}, {"id": "shut", "at": (225.0, 56.9), "way": "x"}]                              # walls that are only just standing: a body thrown into one is enough
HART = {"at": hart(23.6, 13.4), "watch": (175.6, 88.8), "mid": hart(20.6, 16.2), "islet": hart(22.4, 31.4), "zone": (156.0, 84.0, 180.4, 101.6)}
# ---------------------------------------------------------------- who is where
# eleven, and each has its own ground: a new kind comes alone, then two of what you know, then a mixture. What lies between them is empty, and meant to be
# where they stand: seen a good ten steps off from every way in, never at a door or where you land, never at an edge, on open floor, and there is a reason for them to be there
GROUPS = [
    {"id": "field", "who": [("wick", 316.0, 133.2)]},                                                             # the first Wick, alone, on the road north. Before it there is nobody at all: you climb out, you look about you, you walk
    {"id": "wait", "who": [("burr", 321.4, 99.6)]},                                                               # the first Burr, alone, among the big crosses of the rich
    {"id": "first", "who": [("mock", 292.4, 82.6)]},                                                              # the first Mock, alone
    {"id": "rows", "who": [("wick", 317.6, 77.2), ("burr", 325.4, 77.0)]},                                        # two of what you know, before the tombs
    {"id": "dig", "who": [("sow", 227.6, 149.6)]},                                                                # the first Sow, alone, in the middle of what it has dug
    {"id": "poor", "who": [("burr", 195.8, 137.4), ("mock", 201.0, 134.8)]},
    {"id": "deep", "who": [("wick", 219.4, 165.2), ("mock", 226.4, 167.4)]},
    {"id": "mid", "who": [("wick", 234.6, 92.6), ("mock", 229.4, 89.6)]},                                         # past the queue
    {"id": "old", "who": [("sow", 199.6, 51.0), ("wick", 194.2, 49.6)]},                                          # and up among the old graves the second one, with company
    {"id": "low", "who": [("burr", 223.0, 32.0), ("wick", 226.6, 34.6)]},                                         # two of what you know, off the road, and a jaw behind them
    {"id": "yard", "who": [("burr", 101.6, 34.2), ("wick", 96.4, 37.4), ("mock", 106.2, 37.6)]},                  # from here on they are mixed
    {"id": "round", "who": [("mock", 53.6, 41.0), ("burr", 44.4, 42.6)]},
    {"id": "nest", "who": [("wick", 17.6, 31.2), ("mock", 18.6, 37.0), ("burr", 23.2, 31.4)]},
    {"id": "ravens", "who": [("mock", 60.6, 94.2)]},                                                              # below the cage with the raven in it
    {"id": "south", "who": [("burr", 54.4, 110.6), ("wick", 64.6, 112.0)]},
    {"id": "upper", "who": [("burr", 102.2, 79.0), ("mock", 114.4, 79.6)]},
    {"id": "leaf", "who": [("hermit", 111.4, 93.6)]}]                                                             # the one Hermit, alone, in the big court before the last grindstone
ARENAS = [                                                               # the ground closes round you, they come in waves, and it never closes again. One of these is enough
    {"id": "ring", "at": put(3, 66.5, 30.4), "r": (11.2, 9.2), "pays": 12, "waves": [[("wick", 137.4, 31.4), ("burr", 147.6, 34.0)], [("mock", 137.0, 37.0), ("wick", 148.4, 30.6), ("mock", 143.6, 40.2)], [("burr", 136.8, 33.6), ("wick", 142.4, 27.6), ("burr", 148.6, 36.4)]]}]
PLACES = [{"id": "seats", "name": "The Cheap Seats", "zone": (268, 121, 372, 174)}, {"id": "better", "name": "The Better End", "zone": (268, 58, 372, 121)}, {"id": "poor", "name": "Standing Room Only", "zone": (184, 111, 268, 176)}, {"id": "low", "name": "The Queue", "zone": (217, 62, 268, 111)}, {"id": "wait", "name": "", "zone": (183, 62, 217, 111)}, {"id": "graves", "name": "The Upper Graves", "zone": (167, 20, 262, 62)}, {"id": "ring", "name": "", "zone": (131, 17, 167, 56)}, {"id": "yard", "name": "Lowlight", "zone": (82, 20, 131, 66)}, {"id": "top", "name": "", "zone": (112, 4, 134, 20)},
    {"id": "roost", "name": "The Roost", "zone": (10, 20, 79, 67)}, {"id": "home", "name": "The Last Stall", "zone": (8, 67, 82, 118)}, {"id": "middle", "name": "", "zone": (66, 58, 90, 81)}, {"id": "upper", "name": "", "zone": (90, 70, 134, 84)}, {"id": "leaf", "name": "The Leaf Court", "zone": (94, 84, 124, 106)}, {"id": "south", "name": "", "zone": (106, 106, 124, 120)}, {"id": "landing", "name": "", "zone": (124, 84, 152, 120)},
    {"id": "hart", "name": "The Hart's Court", "zone": (152, 82, 183, 114)}]
# ---------------------------------------------------------------- who is dead and has something to say, and what is written on the stones
# Nobody up here gets into Hell: they wait. Each of them stands where you come by, and nothing points at them.
GATE = {"at": (254.6, 80.0)}                                              # the back door of Hell. Shut
DEAD = [{"id": "q1", "at": (254.9, 84.0)}, {"id": "q2", "at": (255.6, 85.9)}, {"id": "q3", "at": (256.6, 92.2)}, {"id": "q4", "at": (256.2, 94.1)}, {"id": "q5", "at": (255.0, 95.8)}, {"id": "q6", "at": (253.6, 97.3)}, {"id": "q7", "at": (251.8, 98.4)},      # the queue. It leaves the road free, somebody once insisted
    {"id": "head", "at": (301.8, 100.2)}, {"id": "body", "at": (198.6, 156.6), "rounds": [(198.4, 152.6), (201.4, 156.6), (196.8, 158.6), (199.4, 162.6)]}, {"id": "widow", "at": (191.6, 92.4)}, {"id": "priest", "at": (263.4, 130.8)}]
# a stone with a candle on it can be read. at: about there, build_yard.py finds the place beside the way
READS = [
    {"id": "row40", "at": (343.6, 143.4), "says": ["Row 40, seat 12. Restricted view."]}, {"id": "fine", "at": (331.0, 143.6), "says": ["His last words: It is probably fine."]}, {"id": "word", "at": (305.4, 146.0), "says": ["She always had the last word.", "So we carved this instead."]}, {"id": "bear", "at": (288.0, 145.0), "says": ["He died doing what he loved.", "The bear did not love it."]}, {"id": "leap", "at": (312.0, 128.0), "says": ["He looked before he leapt.", "It was the leaping he was bad at."]},
    {"id": "modest", "at": (313.4, 93.4), "says": ["Lord Ambrose the Modest.", "See also the statue, the obelisk, and the other obelisk."]}, {"id": "took", "at": (343.4, 77.6), "says": ["He took it with him.", "Kindly stop digging."]}, {"id": "ruth", "at": (302.0, 96.0), "says": ["Beloved husband of Mary, of Anne, of Kate,", "and, as it turned out at the funeral, of Ruth."]}, {"id": "leaves", "at": (285.4, 98.2), "says": ["I hid it behind the leaves and never told a soul.", "I am telling you."]}, {"id": "rich", "at": (297.0, 75.6), "says": ["You cannot take it with you.", "We have asked."]},
    {"id": "first", "at": (238.6, 84.6), "says": ["He always let others go first.", "Look where they are now."]}, {"id": "gentle", "at": (200.6, 87.0), "says": ["The tall one with the antlers carried me here.", "Gentle hands. No conversation."]}, {"id": "bridge", "at": (223.6, 73.0), "says": ["Here lies the man who tested the bridge."]},
    {"id": "six", "at": (215.8, 133.6), "says": ["Here lie forty-one.", "The hole was meant for six."]}, {"id": "sow", "at": (226.4, 134.4), "says": ["She digs faster than we die.", "When the spade goes up, do not run from her. Run through."]}, {"id": "noname", "at": (198.0, 130.6), "says": ["No name. No flowers.", "No complaints so far."]}, {"id": "face", "at": (222.0, 161.6), "says": ["We buried him face down.", "He knows why."]},
    {"id": "wall", "at": (221.8, 55.0), "says": ["My son-in-law built this wall.", "Do not lean on it."]}, {"id": "three", "at": (203.6, 45.6), "says": ["He fought three at once.", "One after the other was also available."]}, {"id": "gerald", "at": (196.0, 32.0), "says": ["Sleeping. Do not disturb.", "This means you, Gerald."]}, {"id": "dash", "at": (208.6, 32.4), "says": ["Mind the gap.", "He did not."]}]
# ---------------------------------------------------------------- the graveyard is not bare: the graves come in from all sides, and what they leave open is the way (yard.py)
_must = [(*f["at"], 1.8) for f in FINDS]+[(*c["at"], 2.1) for c in CHESTS]+[(*r["at"], 3.2) for r in RESTS]+[(*s[k], 2.2) for s in SNAGS for k in ("at", "to")]+[(*w["at"], 2.6) for w in WEAK]+[(w[1], w[2], 4.6) for g in GROUPS for w in g["who"]]+[(GRAVE["at"][0], GRAVE["at"][1]+z, 2.9) for z in (-1.4, 0, 2.0)]+[(*q["at"], 1.7) for q in DEAD]+[(*p, 1.5) for q in DEAD for p in q.get("rounds", [])]+[(GATE["at"][0], GATE["at"][1]+2.8, 2.0)]
YARD = yard.cut(WHOLE, _deck, [m for m in _must if yard.ZONE.contains(Point(m[:2]))], cracks=list(CRACKS.geoms)); FLOOR = FLOOR.difference(yard.ZONE).union(YARD["way"].difference(_deck)).buffer(0); WHOLE = unary_union([FLOOR, _deck]).buffer(0)
LAMPS = [{"id": k, "at": p} for k, p in {"start": (140.2, 104.6), "way": (91.4, 91.0), "home": (42.8, 87.4), "roost": (35.4, 53.4), "yard": (127.4, 49.0), "graves": (189.6, 30.4), "hart": (190.4, 96.4), "seats": (314.6, 153.4)}.items()]      # they burn, so that you can see where people still are
def _snap(p, m):
    g = WHOLE.buffer(-m); q = Point(p); return tuple(p) if g.contains(q) else tuple(round(v, 2) for v in nearest_points(g, q)[0].coords[0])
for l in LAMPS: l["at"] = _snap(l["at"], .85)
MARK = {"spawn": (GRAVE["at"][0], GRAVE["at"][1]+2.6), "grave": GRAVE, "groups": GROUPS, "arenas": ARENAS, "lamps": LAMPS, "places": PLACES, "rests": RESTS, "rest": [r["at"] for r in RESTS], "finds": FINDS, "raven": RAVEN, "chests": CHESTS, "trader": TRADER, "snags": SNAGS, "weak": WEAK, "hart": HART, "dead": DEAD, "gate": GATE}
# ---------------------------------------------------------------- what stands about. Set pieces by hand, the rest strewn along the rims
_in = functools.lru_cache(None)(lambda m: WHOLE.buffer(-m))
_big = WHOLE.buffer(-2.7).buffer(2.75).difference(_theirs.buffer(.5)).difference(yard.ZONE)    # courts, not ways. What stands in the graveyard is build_yard.py's
_ways = _deck.buffer(1.5)
_shops = unary_union([g(TRADER["at"]) for g in (SHOP, FRONT)]).buffer(.4)
_taken = [(*l["at"], 1.5) for l in LAMPS]+[(*f["at"], 1.7) for f in FINDS]+[(*c["at"], 1.9) for c in CHESTS]+[(*RAVEN["at"], 2.0)]+[(TRADER["at"][0]+k*1.2, TRADER["at"][1]+z, 1.5) for k in range(-5, 6) for z in (-2.4, -1.2, 0, 1.2, 2.4, 3.6, 4.8)]+[(*r["at"], 3.0) for r in RESTS]+[(*s["at"], 2.0) for s in SNAGS]+[(*w["at"], 2.8) for w in WEAK]+[(w[1], w[2], 3.4) for g in GROUPS for w in g["who"]]+[(w[1], w[2], 1.8) for a in ARENAS for q in a["waves"] for w in q]+[(*MARK["spawn"], 2.4), (GRAVE["at"][0], GRAVE["at"][1]-2.2, 2.4), (*GRAVE["at"], 3.0)]
_ring = unary_union([affinity.scale(Point(a["at"]).buffer(1, 40), a["r"][0], a["r"][1]).boundary.buffer(1.0) for a in ARENAS])
band = lambda a, b: _in(a).difference(_in(b)).intersection(_big).difference(_ways).difference(_ring).difference(_shops)
SETS = [("statue", 131.6, 94.8), ("candles", 130.0, 95.6, 5), ("banner", 141.2, 87.6, 2.4, 0), ("cairn", 133.4, 107.6, 0), ("banner", 120.6, 75.8, 2.6, 2),
    ("bench", 38.6, 103.4), ("statue", 40.6, 84.6), ("candles", 42.2, 85.4, 5), ("barrel", 46.0, 84.0), ("crate", 46.2, 85.4, .7), ("crate", 44.0, 104.0, .7), ("barrel", 36.0, 106.4), ("banner", 18.2, 92.6, 2.5, 0),
    ("candles", 31.6, 106.8, 7), ("candles", 21.4, 71.4, 5), ("bench", 90.4, 98.4), ("candles", 92.6, 98.2, 5), ("cairn", 74.2, 91.9, 1), ("banner", 53.4, 91.2, 2.3, 1),
    ("cage", 16.4, 34.6), ("cage", 32.4, 39.0), ("cage", 52.8, 37.6), ("cage", 39.8, 42.6), ("banner", 25.6, 44.0, 2.6, 1), ("statue", 26.0, 53.4), ("candles", 27.6, 54.0, 5), ("cage", 73.6, 41.4), ("barrel", 69.8, 41.0), ("crate", 70.6, 40.4, .7), ("candles", 47.4, 24.6, 5),
    ("banner", 87.4, 38.0, 2.5, 1), ("cairn", 101.4, 31.8, 0), ("cage", 103.6, 40.6), ("statue", 112.2, 46.0), ("candles", 113.8, 46.6, 4), ("banner", 115.0, 24.8, 2.6, 2), ("banner", 119.4, 24.6, 2.6, 0), ("candles", 117.0, 8.4, 7), ("candles", 130.0, 9.2, 7), ("statue", 119.4, 8.0), ("statue", 127.8, 7.8),
    # the graves begin with one, long before the graveyard
    ("grave", 108.6, 54.6, 0, .10), ("grave", 134.4, 52.6, 1, -.12), ("grave", 146.4, 24.2, 0, .08), ("grave", 154.6, 32.6, 2, -.05), ("grave", 158.4, 36.4, 0, -.14), ("grave", 160.4, 42.6, 1, .1), ("grave", 162.4, 33.0, 3, .06), ("candles", 157.6, 33.4, 5),
    # what hangs there. The first one is empty and stands before the graves begin
    ("gibbet", 163.0, 36.0, -1, 0)]
_set_sz = {"statue": 1.15, "bench": 1.3, "stall": 1.7, "candles": .55, "banner": .5, "gibbet": .95}
def _set_in(q):
    n, x, z, *k = q; r = _set_sz.get(n, .7); g = _in(r).difference(_deck.buffer(r+.1)); p = Point(x, z)
    if not g.contains(p): p = nearest_points(g, p)[0]
    return (n, round(p.x, 2), round(p.y, 2), *k)
SETS = [_set_in(q) for q in SETS]
TOMB = [([(225.0, 54.7), (231.3, 54.7), (231.3, 60.6)], 1.25), ([(231.3, 60.8), (225.0, 60.8), (225.0, 59.2)], .8)]                       # somebody walled this one up; the weak side looks down the road. build_yard.py lays the stones
_taken += [(225+k*1.2, z, 1.2) for k in range(6) for z in (54.7, 60.8)]+[(231.2, 55+k*1.2, 1.2) for k in range(6)]; _taken += [(q[1], q[2], {"statue": 2.1, "bench": 2.2, "stall": 2.9, "candles": 1.1, "gibbet": 2.0}.get(q[0], 1.3)) for q in SETS if q[0] != "masonry"]
r_ = random.Random(11)
_p = scatter(band(.62, 1.35), 74, 6.4, 1, _taken); PILLARS = [(x, z, round(r_.choice((.7, 1.1, 1.5, 1.9, 2.3, 2.6)), 2), round(r_.uniform(.78, .98), 2)) for x, z in _p]; _taken += [(x, z, 1.8) for x, z, *_ in PILLARS]
_p = scatter(band(.58, 1.2), 64, 7.2, 2, _taken); TREES = [(x, z, round(r_.uniform(2.8, 3.9), 2), round(r_.uniform(.26, .36), 2)) for x, z in _p]; _taken += [(x, z, 1.6) for x, z, *_ in TREES]
_p = scatter(band(.5, 1.1), 44, 7.0, 3, _taken); ROCKS = [(x, z, round(r_.uniform(.7, 1.3), 2), round(r_.uniform(.6, 1.0), 2), round(r_.uniform(.45, .95), 2)) for x, z in _p]; _taken += [(x, z, 1.4) for x, z, *_ in ROCKS]
_mid = [(107.2, 95.8, 1.5, 1.2, 1.0), (115.0, 90.0, 1.2, 1.1, .8), (138.6, 29.8, 1.4, 1.2, 1.0), (146.2, 37.4, 1.5, 1.2, .9), (24.6, 34.6, 1.5, 1.3, 1.1), (66.4, 53.8, 1.2, 1.0, .8)]      # something to stand behind, in the fights too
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
_gaps = unary_union([LineString(nearest_points(a, b)).buffer(2.4) for i, a in enumerate(parts(WHOLE)) for b in parts(WHOLE)[i+1:] if a.distance(b) < 4.2]+[LineString([s["at"], s["to"]]).buffer(1.7) for s in SNAGS])          # nor where a tree comes down
def _off_gaps(l, n=0.0): return [q for q in l if not _gaps.contains(Point(q[:2]))]
PILLARS, TREES, ROCKS = _off_gaps(PILLARS), _off_gaps(TREES), _off_gaps(ROCKS); SETS = [q for q in SETS if q[0] not in ("grave", "candles", "cairn", "cage", "gibbet", "banner", "crate", "barrel") or not _gaps.contains(Point(q[1:3]))]
WALLS = [w for w in _low_walls(84) if not LineString(w[0]).intersects(_gaps)]; _taken += [(x, z, 1.1) for w, _ in WALLS for x, z in (w[0], ((w[0][0]+w[1][0])/2, (w[0][1]+w[1][1])/2), w[1])]
# his court, as it always was, without the tree that would lie under the bridge and the one that can fall now
PILLARS += [(*hart(x, z), h, w) for x, z, h, w in _hart.PILLARS]; WALLS += [([hart(*p) for p in l], h) for l, h in _hart.WALLS]; ROCKS += [(*hart(x, z), *k) for x, z, *k in _hart.ROCKS]
TREES += [(*hart(x, z), *k) for x, z, *k in _hart.TREES if (x, z) not in ((12.2, 19.6), (33.4, 21.0))]; SETS += [(n, *hart(x, z), *k) for n, x, z, *k in _hart.SETS]
_taken += [(*hart(q[0], q[1]), 1.4) for q in _hart.PILLARS+_hart.ROCKS+_hart.TREES]
# ---------------------------------------------------------------- jars: where the generator put its breakables, in little crowds against the rims
JARS = []; _lairs = unary_union([Point(w[1:3]).buffer(3.2) for g in GROUPS for w in g["who"]])          # a dark thing among dark jars is hard to make out
_room = _in(.5).difference(_deck.buffer(.6)).difference(_ring).difference(_gaps).difference(_theirs.buffer(1)).difference(_shops).difference(_lairs)
for i, (ox, oz) in AT.items():
    for x, z in ROOMS[i]["breakables"]:
        q = Point(ox+x+r_.uniform(-.25, .25), oz+z+r_.uniform(-.25, .25)); g = _room
        if not g.contains(q):
            q = nearest_points(g, q)[0]
            if q.distance(Point(ox+x, oz+z)) > 2.5: continue
        p = (round(q.x, 2), round(q.y, 2))
        if all(math.dist(p, j) > .62 for j in JARS) and all(math.dist(p, t[:2]) > min(t[2], 1.7)-.35 for t in _taken): JARS.append(p)
JARS = [q for i, q in enumerate(JARS) if i % 3 == 0 or not yard.ZONE.contains(Point(q))]          # among the graves only a few
MARK["jars"] = JARS; _taken += [(x, z, .8) for x, z in JARS]
IVY = []
for part in parts(WHOLE.difference(yard.ZONE)):
    for ring in (part.exterior, *part.interiors):
        s = 0
        while s < ring.length:
            q = ring.interpolate(s); s += r_.uniform(2.4, 5.6)
            if not _deck.buffer(.7).contains(q) and not _theirs.buffer(.4).contains(q): IVY.append((round(q.x, 2), round(q.y, 2), round(r_.uniform(1.0, 1.9), 2), r_.randint(34, 62)))
IVY += [(x, round(z+.1, 2), .8, 34) for x, z, h, _ in PILLARS if h > 1.4 and x < 156]+[(round((a[0]+b[0])/2, 2), round((a[1]+b[1])/2+.2, 2), 1.5, 52) for (a, b), _ in WALLS if a[0] < 156]+[(*hart(x, z), s, n) for x, z, s, n in _hart.IVY]
GRASS = scatter(_in(.8).difference(_shops).difference(yard.ZONE), 110, 3.2, 7, [(x, z, .8) for x, z, _ in _taken])+[hart(*g) for g in _hart.GRASS]; PERCHES = scatter(_in(1.2).intersection(_big), 74, 5.0, 8, [(x, z, min(r, 1.6)) for x, z, r in _taken]+[(w[1], w[2], 7.5) for g in GROUPS for w in g["who"]])+[hart(*g) for g in _hart.PERCHES]
# ---------------------------------------------------------------- the layer nearest the camera, composed for where you will stand
_F = [(("bramble", -10.6, -6.0, 8.6, 3.6, 0, 0), ("ivy", 10.8, 5.0, 7.6, 3.6, 4, 1)), (("claw", 10.8, 4.8, 7.6, 3.8, 0, 1), ("bramble", -9.8, -6.4, 8.8, 3.6, 0, 0)), (("claw", -10.4, 4.6, 7.6, 3.8, 0, 0), ("bramble", 9.8, -5.8, 8.4, 3.6, 0, 1)), (("ivy", 9.0, 4.6, 7.4, 3.6, 4, 1), ("bramble", -8.4, -5.0, 8.6, 3.6, 0, 0)), (("bramble", 7.6, -6.6, 8.4, 3.6, 0, 1), ("claw", -10.8, 4.6, 7.8, 3.8, 0, 0))]
_H = [(-6.8, 3.5, 2.5), (7.2, 3.7, 2.6), (-7.8, 3.3, 2.7), (6.2, 3.9, 2.3)]                          # and cages on their chains, hung out right in front of you
FORE = []                                                                # and nothing dark in front of the shop, here or later
for k, p in enumerate([(137, 104), (138, 91), (111, 94), (99, 80), (118, 79), (91, 93), (66, 95), (57, 109), (44, 88), None, None, (38, 103), (38.4, 70), (39, 52), (27, 50), (24, 34), (46, 40), (66, 52), (72, 44), (75, 70), (94, 35), (112, 34), (120, 50), (138, 47), (142, 32), (123, 9), (160, 37), (115, 111)]): FORE += frame(*p, *_F[k % 5]) if p else []
x, y, w = _H[0]; FORE += frame(160, 38, ("cage", x, y, w, 4.0, 0, 0))
FORE += [(k, *hart(x, z), *q) for k, x, z, *q in _hart.FORE]
COVERS = [{"name": "under", "zone": (211.0, 75.2, 5.6, 4.4), "blobs": [(208.4, 74.0, 9.0), (213.6, 75.4, 8.8), (210.4, 78.2, 7.6)]}, {"name": "pocket", "zone": (252.8, 154.6, 4.6, 5.4), "blobs": [(251.0, 152.4, 8.2), (254.6, 154.6, 8.4), (252.2, 157.6, 7.6)]}, {"name": "sneak", "zone": (279.4, 114.6, 4.8, 5.8), "blobs": [(281.4, 111.4, 8.2), (278.6, 114.4, 8.6), (277.4, 118.0, 7.8)]}]
# ---------------------------------------------------------------- what must be true
SOLIDS = [(*l["at"], .22, .22) for l in LAMPS]+[(*f["at"], .4, .4) for f in FINDS]+[(*RAVEN["at"], .6, .6)]+[(*c["at"], .6, .45) for c in CHESTS]+[(*r["at"], .8, .5) for r in RESTS]+[(GRAVE["at"][0], GRAVE["at"][1]-.4, 1.0, 2.2)]+[(*q["at"], .4, .4) for q in DEAD if "rounds" not in q]
SPOTS = {"start": MARK["spawn"], **{"chest "+c["id"]: (c["at"][0], c["at"][1]+1.2) for c in CHESTS}, **{"find "+f["id"]: (f["at"][0], f["at"][1]+1.1) for f in FINDS}, **{"rest "+r["id"]: (r["at"][0], r["at"][1]+1.3) for r in RESTS}, "raven": (RAVEN["at"][0], RAVEN["at"][1]+1.4), "shop": (TRADER["at"][0], TRADER["at"][1]+2.6), "hart": HART["mid"], "islet": HART["islet"], **{"dead "+q["id"]: (q["at"][0]-1.4, q["at"][1]+.4) for q in DEAD}}
WAIT = {"chest tree": "a tree to fell", "find chapel": "a tree to fell", "dead priest": "a tree to fell", "hart": "a tree to fell", "islet": "a tree to fell"}                                  # what needs something else first
PROMISE = {"walk": ["start"], "not_yet": [], "leap": [k for k in SPOTS if k not in WAIT]}

if __name__ == "__main__":
    import sys, multiprocessing, numpy as np, shapely
    from scipy import ndimage
    bad = 0; say = lambda *a: print("!!", *a); P = sorted(parts(WHOLE), key=lambda g: -g.area)
    print("floor %.0f square units in %d pieces, %d drops inside; pillars %d trees %d rocks %d walls %d sets %d (graves %d) jars %d (in the graveyard %d) ivy %d perches %d fore %d; creatures %d" % (WHOLE.area, len(P), sum(len(p.interiors) for p in P), len(PILLARS), len(TREES), len(ROCKS), len(WALLS), len(SETS), sum(q[0] == "grave" for q in SETS), len(JARS), sum(yard.ZONE.contains(Point(q)) for q in JARS), len(IVY), len(PERCHES), len(FORE), sum(len(g["who"]) for g in GROUPS)))
    # ---- every pair of pieces: a drop is under 4 or over 6
    name = lambda g: next((k for k, q in {**OWN, "HART": [hart(*p) for p in _hart.COURTS["court"]], "ISLET": [hart(*p) for p in _hart.COURTS["islet"]]}.items() if g.distance(Polygon(q).buffer(0).representative_point()) < .1), "court at %d,%d" % (g.representative_point().x, g.representative_point().y))
    for i, a in enumerate(P):
        near = sorted((round(a.distance(b), 1), name(b)) for b in P if b is not a and a.distance(b) < 6.4); print("  %-18s %5.0f  %s" % (name(a), a.area, ", ".join("%s %.1f%s" % (n, d, " ??" if 4.0 < d < 6.0 else "") for d, n in near)))
    # ---- the dash, by the rules of hunter.gd: 4.5 far, and set on the stone when it lands less than 1.15 beside it
    Q = 4; w, h = SIZE[0]*Q, SIZE[1]*Q; X, Z = np.meshgrid((np.arange(w)+.5)/Q, (np.arange(h)+.5)/Q); d = shapely.distance(WHOLE.boundary, shapely.points(X, Z))*np.where(shapely.contains(WHOLE, shapely.points(X, Z)), 1, -1)
    solid = [(x, z, .75) for x, z, *_ in PILLARS]+[(x, z, .5) for x, z, *_ in TREES]+[(x, z, .65) for x, z, *_ in ROCKS]+[(x, z, {"statue": .95, "bench": 1.2, "stall": 1.5, "crate": .5, "cage": .55, "gibbet": .55, "grave": .5}.get(n, .4)) for n, x, z, *_ in SETS if n not in ("candles", "masonry")]+[(TRADER["at"][0]+k, TRADER["at"][1]+1.15, .6) for k in range(-5, 6)]+[(GRAVE["at"][0], GRAVE["at"][1]+z, 1.0) for z in (-2.2, -.8, .6)]
    shapely.prepare(YARD["rest"]); shapely.prepare(WHOLE); crowd = shapely.contains(YARD["rest"], shapely.points(X, Z))          # among the graves nobody walks, and nobody dashes through
    def flood(start, fallen=(), shut=()):
        def by(x0, z0, x1, z1, m): return np.s_[max(0, int((z0-m)*Q)):max(0, int((z1+m)*Q)+2), max(0, int((x0-m)*Q)):max(0, int((x1+m)*Q)+2)]
        g = d.copy()
        for s in fallen: (x0, z0), (x1, z1) = s["at"], s["to"]; a = LineString([(x0, z0), (x1, z1)]); b = by(*a.bounds, 1.5); g[b] = np.maximum(g[b], .95-shapely.distance(a, shapely.points(X[b], Z[b])))
        free = np.ones(g.shape, bool)
        for x, z, r in solid: s = by(x, z, x, z, r+.5); free[s] &= (X[s]-x)**2+(Z[s]-z)**2 > (r+.05)**2
        free &= ~crowd
        for wd, _ in WALLS+TOMB: l = LineString(wd); s = by(*l.bounds, 1); free[s] &= shapely.distance(l, shapely.points(X[s], Z[s])) > .55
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
    def out_of(how): to, back = flood(MARK["spawn"], **how); return sorted(k for k, p in SPOTS.items() if not to(p)), [k for k, p in SPOTS.items() if not back(p)]
    with multiprocessing.get_context("fork").Pool(2) as pool: (no, _), (never, trapped) = pool.map(out_of, [{"shut": WEAK}, {"fallen": [SNAGS[0], SNAGS[1], SNAGS[3]]}])
    print("from the start, walls standing, no tree felled: out of reach", no); bad += no != sorted([*WAIT, "chest shut", "find wall"])
    print("walls broken, two trees felled: out of reach", never); bad += bool(never); print("no way back from", trapped); bad += len(trapped)
    # ---- nothing stands in anything else
    who = [(l["id"], l["at"]) for l in LAMPS]+[("chest "+c["id"], c["at"]) for c in CHESTS]+[("find "+f["id"], f["at"]) for f in FINDS]+[("raven", RAVEN["at"])]+[("before the counter", (TRADER["at"][0]+k*2.0, TRADER["at"][1]+2.6)) for k in range(-2, 3)]+[("tree "+s["id"], s["at"]) for s in SNAGS]+[("crack "+r["id"], (r["at"][0]-1.7*r.get("side", 1), r["at"][1]+.55)) for r in RESTS]+[("rest "+q["id"], q["at"]) for q in RESTS]+[(g["id"], w_[1:]) for g in GROUPS for w_ in g["who"]]+[(a["id"], w_[1:]) for a in ARENAS for q in a["waves"] for w_ in q]+[("spawn", MARK["spawn"])]
    for n, (x, z) in who:
        for a, b, r0 in solid:
            if math.dist((x, z), (a, b)) < r0+.42: bad += 1; say("in each other's way:", n, (x, z), (a, b))
        for wd, _ in WALLS+TOMB:
            if LineString(wd).distance(Point(x, z)) < .7: bad += 1; say("in a wall:", n, (x, z))
        if not _in(.7).contains(Point(x, z)): bad += 1; say("off the floor or on its edge:", n, (x, z), "%.1f" % WHOLE.boundary.distance(Point(x, z)))
    dark = [q[:3] for q in SETS if q[0] in ("cage", "gibbet", "grave", "barrel", "crate", "banner")]+[("tree", *q[:2]) for q in TREES]+[("rock", *q[:2]) for q in ROCKS]+[("jar", *q) for q in JARS]
    for g_ in GROUPS:                              # a dark thing beside a dark thing: nobody sees which of them is alive
        for n, x, z in g_["who"]:
            for q in dark:
                if math.dist((x, z), q[1:3]) < 3.0: bad += 1; say("hard to make out:", g_["id"], n, (x, z), "beside", q)
    for p in (TRADER["at"],):
        g = SHOP(p).union(FRONT(p)); off = g.difference(WHOLE.buffer(-.25)).area
        if off > .05: bad += 1; say("the shop hangs over the edge:", p, "%.1f" % off)
        for q in [("lamp", *l["at"]) for l in LAMPS]+[q[:3] for q in SETS if q[0] != "masonry"]+[("pillar", *q[:2]) for q in PILLARS]+[("tree", *q[:2]) for q in TREES]+[("rock", *q[:2]) for q in ROCKS]+[("jar", *q) for q in JARS]+[("rest", *r["at"]) for r in RESTS]:
            if g.buffer(.35).contains(Point(q[1:3])): bad += 1; say("in the shop:", q)
        for w, _ in WALLS:
            if g.buffer(.3).intersects(LineString(w)): bad += 1; say("a wall in the shop:", w)
    for a in ARENAS:
        e = affinity.scale(Point(a["at"]).buffer(1, 40), *a["r"]); print("ring %s: %.0f units of floor inside" % (a["id"], WHOLE.intersection(e).area))
        for q in a["waves"]:
            for w_ in q:
                if not e.buffer(-1.2).contains(Point(w_[1:])): bad += 1; say("outside its ring:", w_)
    # ---- what there is to earn, by how far you have come. The first visit to the shop has to leave most of it on the counter
    per = {"wick": 1, "burr": 2, "mock": 1, "sow": 3, "hermit": 8}; of = lambda l: sum(per[w_[0]] for w_ in l); kills = sum(of(g["who"]) for g in GROUPS); rings = sum(a["pays"]+sum(of(q) for q in a["waves"]) for a in ARENAS); jaws = sum(c["in"].get("teeth", 0) for c in CHESTS); goods = [g["price"] for g in TRADER["goods"]]; late = [g["price"] for g in TRADER["then"].values()]
    first = sum(of(g["who"]) for g in GROUPS if g["id"] in ("field", "wait", "first", "rows", "mid"))+sum(c["in"].get("teeth", 0) for c in CHESTS if c["id"] in ("corner", "rows")); print("money: before the second grindstone at most %d; in all: jaws %d, every group once %d, the ring %d, jars %d; his goods cost %d at first and %d after that" % (first, jaws, kills, rings, len(JARS)//8, sum(goods), sum(late)))
    if first > sum(sorted(goods)[:2])+4: bad += 1; say("too much money too early")
    print("creatures %d in %d groups, and %d in the ring; things to find %d" % (sum(len(g["who"]) for g in GROUPS), len(GROUPS), sum(len(q) for a in ARENAS for q in a["waves"]), len(CHESTS)+len(FINDS)+1))
    print("PLAN HOLDS" if not bad else "%d WRONG" % bad)
