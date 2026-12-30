"""Walks a floor plan the way the hero does and checks what the plan promises.
Feet need .16 of stone and .30 clear of anything solid; a leap reaches 5.1 and comes down with .42 of stone (scripts/area.gd landing())."""
import math, collections
import numpy as np, shapely
from shapely.geometry import Polygon, box

def check(P, edge, Q, solids):
    h, w = edge.shape; X, Z = np.meshgrid((np.arange(w)+.5)/Q, (np.arange(h)+.5)/Q); pts = shapely.points(X, Z)
    things = shapely.unary_union([Polygon(c).convex_hull for c in solids]+[box(x-a, z-b, x+a, z+b) for x, z, a, b in P.SOLIDS]); free = shapely.distance(things, pts) > .30
    whole = edge
    if hasattr(P, "FALLING"): (x0, z0), (x1, z1) = P.FALLING[0], P.FALLING[2]; whole = np.maximum(edge, np.minimum(np.minimum(X-x0, x1-X), np.minimum(Z-z0+1, z1+1-Z)))
    cell = lambda p: (min(h-1, int(p[1]*Q)), min(w-1, int(p[0]*Q)))
    jumps = {}
    def flood(ground, leap, start):
        ok = (ground > .16) & free; seen = np.zeros_like(ok); todo = collections.deque([cell(start)]); seen[cell(start)] = True
        while todo:
            j, i = todo.popleft(); out = [(j+a, i+b) for a, b in ((0, 1), (1, 0), (0, -1), (-1, 0))]
            if leap and ground[j, i] < .8 and (j, i) in jumps: out += jumps[j, i]
            elif leap and ground[j, i] < .8:
                for k in range(32):
                    c, s = math.cos(k*math.pi/16), math.sin(k*math.pi/16); over = False
                    for n in range(4, 52):
                        a, b = int(j+.5+s*n*.1*Q), int(i+.5+c*n*.1*Q)
                        if not (0 <= a < h and 0 <= b < w): break
                        if ground[a, b] < 0: over = True
                        elif over and ground[a, b] > .42 and free[a, b]: out.append((a, b)); break
                jumps[j, i] = out[4:]
            for a, b in out:
                if 0 <= a < h and 0 <= b < w and ok[a, b] and not seen[a, b]: seen[a, b] = True; todo.append((a, b))
        return seen
    walk, leap, bad = flood(whole, False, P.MARK["spawn"]), flood(edge, True, P.SPOTS.get("shrine", P.MARK["spawn"])), []
    bad += [f"{k}: cannot be walked to" for k in P.PROMISE["walk"] if not walk[cell(P.SPOTS[k])]]+[f"{k}: can be walked to too early" for k in P.PROMISE["not_yet"] if walk[cell(P.SPOTS[k])]]
    bad += [f"{k}: cannot be reached with the leap" for k in P.PROMISE["leap"] if not leap[cell(P.SPOTS[k])]]
    for k, p in P.SPOTS.items():                  # and nowhere is a trap
        if not flood(edge, True, p)[cell(P.MARK["spawn"])]: bad.append(f"{k}: no way back")
    lost = ((edge > .42) & free & ~leap).sum()/Q/Q
    print("PROVED" if not bad else "NOT PROVED", "walk %.0f of %.0f, leap %.0f, unreachable floor %.1f" % (walk.sum()/Q/Q, ((edge > .16) & free).sum()/Q/Q, leap.sum()/Q/Q, lost), *bad, sep="\n  ")
    return not bad
