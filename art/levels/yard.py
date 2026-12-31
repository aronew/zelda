"""The graveyard, rooms 4 and 5 of the map, after the maker's first picture: a way of broad flat stones, and on both sides of it more graves than anybody could count, blue fire in urns, rifts with red light in them, and violet mist behind everything.
The generator's rooms stay as they are. What is new is how little of them is bare: the graves come in from the rim, and what is left open in the middle is the way. All ground, the open part and the crowded part, lies at one height; only the rifts are drops.
cut() is called by lowlight.py with its floor. art/blender/build_yard.py builds what you see."""
import math, random
import numpy as np, shapely, shapely.affinity
from shapely.geometry import Polygon, Point, LineString, box
from shapely.ops import unary_union, nearest_points
ZONE = unary_union([box(167.4, -20, 330, 78), box(184, 77.9, 330, 160)])           # whose ground is built here. The Hart's court is not
SEES = box(180, 84, 189.4, 106)                                          # from here you see him: nothing stands on this rim
CANYON = LineString([(170, 69.5), (188, 67.6), (204, 65.6), (214, 64.8), (224, 64.6), (238, 66.2), (252, 69.4), (268, 70.6), (290, 72)])          # under the bridge
LANES = [                                                                # where people have walked: half width, and the line
    (2.3, [(254.4, 94.6), (250.2, 97.6), (244.4, 98.9), (238, 96.4), (232, 92.4), (221.6, 91.0), (213, 91.6), (204, 90.6), (194.4, 93.4)]), (1.9, [(253.2, 86.0), (249.4, 84.4), (244.6, 84.2), (239.4, 86.6), (236, 91)]), (1.9, [(221.2, 91), (221.0, 82), (219.2, 74), (219, 60), (218.4, 57.2), (208.4, 57.0), (200, 52)]),
    (1.8, [(219.4, 75.2), (210.8, 75.6)]), (1.7, [(221.6, 95), (221.4, 101), (220.8, 108)]), (1.8, [(219, 57.4), (228.6, 57.8)]), (1.8, [(194.6, 49), (191.0, 44.2), (189.4, 39.4), (188.0, 33.8), (185.4, 34.4)]),
    (1.8, [(185.4, 34.2), (178.8, 32.4), (177.8, 37.6), (178.2, 41.0), (170.4, 40.8)]), (1.8, [(187, 34.4), (194, 33.6), (202.4, 35.2)]), (1.8, [(206.0, 35.6), (213, 35)]), (1.9, [(229, 36.8), (242.6, 38)])]
BEDS = [                                                                 # and where the graves have come right in
    [(258.6, 78), (260.4, 83.6), (258.7, 87.4), (257.9, 92.4), (258.9, 96.6), (257.4, 100.4), (251.4, 101.2), (249.0, 104), (252, 110), (272, 110), (272, 78)], [(231.6, 80), (236.6, 80), (237.4, 83.4), (234.4, 84.9), (231.4, 83.6)], [(233.0, 99.4), (239.6, 98.9), (242, 104), (230, 104)],
    [(198.2, 85.0), (202.6, 85.0), (203.8, 87.0), (200.8, 87.9), (197.8, 87.2)], [(198.6, 98.6), (203.0, 96.9), (207.8, 97.6), (209.4, 102), (196, 102)], [(210.6, 84), (216.6, 86.2), (217.4, 88.2), (212.0, 87.4)], [(191.4, 54.4), (196.6, 56.4), (199, 61), (186, 61)], [(211.0, 41.4), (214.6, 40.6), (217.2, 44.8), (210, 47)], [(222.6, 24), (231, 26), (233, 31.4), (229.0, 30.2), (225.6, 27.4)]]
pieces = lambda g: [p for p in getattr(g, "geoms", [g]) if p.geom_type == "Polygon" and p.area > .05]
def wave(seed, n=7):
    """A line that wanders between 0 and 1."""
    r = random.Random(seed); a = [(r.uniform(.08, .55), r.uniform(0, 6.3), r.uniform(.4, 1)) for _ in range(n)]; t = sum(q[2] for q in a); return lambda s: .5+.5*sum(k*math.sin(f*s+p) for f, p, k in a)/t*1.6
def strip(ring, lo, hi, seed, step=.9):
    """What lies within a wandering distance of this line."""
    w = wave(seed); n = max(8, int(ring.length/step)); return unary_union([ring.interpolate(i*ring.length/n).buffer(max(.05, lo+(hi-lo)*min(1, max(0, w(i*step))))) for i in range(n)])
def rough(g, seed, by=.16, step=.7):
    """The same shape, broken by hand."""
    r = random.Random(seed); out = []
    for p in pieces(g):
        def go(ring):
            n = max(6, int(ring.length/step)); q = []
            for i in range(n): a = ring.interpolate((i+r.uniform(-.3, .3))*ring.length/n); q.append((a.x+r.uniform(-by, by), a.y+r.uniform(-by, by)))
            return q
        h = Polygon(go(p.exterior), [go(i) for i in p.interiors if i.length > 3]); out.append(h if h.is_valid else h.buffer(0))
    return unary_union(out)
def cut(whole, deck, must, seen=()):
    """whole: the generator's floor. must: (x, z, r) what needs room. Gives the open way, all the ground there is, and the rifts in it."""
    base = whole.intersection(ZONE); solid = base.difference(deck); P = pieces(whole); mine = [p for p in P if p.intersects(ZONE) and p.intersection(ZONE).area > 8]
    gaps = [LineString(nearest_points(a, b)) for i, a in enumerate(P) for b in P[i+1:] if a.distance(b) < 4.2 and (a in mine or b in mine)]
    rims = [q for p in pieces(solid) for q in (p.exterior, *p.interiors)]; edge = unary_union([strip(q, .75, 2.5, 100+i) for i, q in enumerate(rims)])
    thin = solid.difference(solid.buffer(-2.5).buffer(2.52)).buffer(.3)                # ways, not courts
    keep = unary_union([g.buffer(2.7) for g in gaps]+[deck.buffer(2.2), SEES]+[Point(x, z).buffer(r) for x, z, r in must]+[Polygon(h).buffer(1.9).intersection(box(Polygon(h).bounds[0]-3, Polygon(h).centroid.y-2.1, Polygon(h).bounds[2]+3, Polygon(h).centroid.y+2.1)) for p in P for h in p.interiors])
    lanes = unary_union([LineString(l).buffer(r) for r, l in LANES]).intersection(solid.buffer(-.38)); beds = unary_union([Polygon(q).buffer(-.4).buffer(.4) for q in BEDS]).difference(unary_union([Point(x, z).buffer(r-.5) for x, z, r in must]))
    way = solid.difference(edge).difference(beds).union(lanes).union(thin.intersection(solid.buffer(-.38))).union(keep.intersection(solid)).union(deck); way = way.buffer(-.55).buffer(1.15).buffer(-.6).intersection(base); way = way.union(deck.intersection(ZONE)); way = unary_union([p for p in pieces(way) if any(p.distance(Point(x, z)) < .1 for x, z, _ in must) or p.area > 9])
    rifts = [Polygon(h) for p in P for h in p.interiors if Polygon(h).intersects(ZONE)]
    for i, a in enumerate(P):
        for b in P[i+1:]:
            if a.distance(b) < 4.2 and (a in mine or b in mine): rifts.append(a.buffer(2.9).intersection(b.buffer(2.9)).buffer(1.0).difference(whole))
    rifts.append(unary_union([Point(*CANYON.interpolate(s*.8).coords[0]).buffer(2.7+1.1*wave(5)(s*.8)) for s in range(int(CANYON.length/.8))]).difference(base.difference(deck).buffer(.05)))
    rift = unary_union(rifts).intersection(ZONE).difference(deck)
    back = unary_union([shapely.affinity.translate(base.simplify(.3), 0, -k) for k in (3, 6, 9, 12, 15)]); far = unary_union([strip(q, 5.4, 9.0, 200+i) for i, q in enumerate(rims)]).union(base).union(rough(back.buffer(1.2), 9, .7, 2.2)); far = far.buffer(6).buffer(-6)          # towards the back it goes on until the mist has it
    west = unary_union([strip(LineString([(167.4, -20), (167.4, 78), (184, 78), (184, 160)]), .4, 3.0, 77)]); field = far.intersection(ZONE).difference(rift).difference(west.difference(base.buffer(.6))).difference(rough(Polygon([(178, 78.4), (183, 79.6), (186.8, 82.4), (189.4, 85.6), (190.2, 90), (190.0, 99), (188.4, 104.6), (184, 107.6), (178, 109)]), 31, .55, 1.5).difference(base)).union(base.difference(rift))
    field = field.buffer(-.3).buffer(.3).union(base.difference(rift)); rest = unary_union([p for p in pieces(field.difference(way)) if p.area > .6]); field = unary_union([way, rest]).buffer(.02).buffer(-.02)
    return {"way": way, "field": field, "rift": rift, "gaps": gaps, "base": base, "rest": field.difference(way.buffer(.01)), "deck": deck.intersection(ZONE)}
