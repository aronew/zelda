"""Walks a floor plan the way the hero does and checks what the plan promises.
Feet need .16 of stone and .30 clear of anything solid; a leap reaches 5.1 and comes down with .42 of stone (scripts/area.gd landing())."""
import math
import numpy as np, shapely
from scipy import ndimage
from shapely.geometry import Polygon, box

def check(P, edge, Q, solids):
    h, w = edge.shape; X, Z = np.meshgrid((np.arange(w)+.5)/Q, (np.arange(h)+.5)/Q); pts = shapely.points(X, Z); ivy = getattr(P, "IVY_GATES", {})
    things = [Polygon(c).convex_hull for c in solids]+[box(x-a, z-b, x+a, z+b) for x, z, a, b in P.SOLIDS]; tree = shapely.STRtree(things); free = np.ones((h, w), bool)
    on = np.nonzero(edge.ravel() > -.3)[0]; j, _ = tree.query(pts.ravel()[on], "dwithin", .30); free.ravel()[on[j]] = False
    burnt = free.copy()
    way = getattr(P, "GATE_WAY", {}); wide = getattr(P, "GATE_WIDE", 0)        # which way each one is walked through; how far to each side it bars a leap
    for k, (x, z) in ivy.items(): free &= ~((abs(X-x) < .65) & (abs(Z-z) < 2.4)) if way.get(k) == "x" else ~((abs(X-x) < 2.1) & (abs(Z-z) < .65))
    whole = edge
    if hasattr(P, "FALLING"): (x0, z0), (x1, z1) = P.FALLING[0], P.FALLING[2]; a, b = (1, 0) if x1-x0 > z1-z0 else (0, 1); whole = np.maximum(edge, np.minimum(np.minimum(X-x0+a, x1+a-X), np.minimum(Z-z0+b, z1+b-Z)))      # it lies a little way onto both banks
    cell = lambda p: (min(h-1, int(p[1]*Q)), min(w-1, int(p[0]*Q)))
    def world(ground, free, leap, shut):
        """Every piece of floor you can walk over is one island; leaps are one-way links between islands."""
        lab, n = ndimage.label((ground > .16) & free); links = np.zeros((n+1, n+1), bool)
        if leap:
            J, I = np.nonzero((lab > 0) & (ground < .8)); land = (ground > .42) & free
            for k in range(32):
                c, s = math.cos(k*math.pi/16), math.sin(k*math.pi/16); over = np.zeros(len(J), bool); live = np.ones(len(J), bool)
                for m in range(4, 52):
                    a = (J+.5+s*m*.1*Q).astype(int); b = (I+.5+c*m*.1*Q).astype(int); live &= (a >= 0) & (a < h) & (b >= 0) & (b < w); a, b = a.clip(0, h-1), b.clip(0, w-1)
                    for k, (x, z) in shut:
                        if not wide: continue
                        u, v, f, g_, o, q_ = ((I+.5)/Q, (b+.5)/Q, x, z, (J+.5)/Q, (a+.5)/Q) if way[k] == "x" else ((J+.5)/Q, (a+.5)/Q, z, x, (I+.5)/Q, (b+.5)/Q); live &= ~(((u-f)*(v-f) <= 0) & (abs((o+q_)/2-g_) < wide))
                    for _, (x, z) in shut if not wide else []: live &= ~(((J+.5)/Q > z) & ((a+.5)/Q <= z) & (abs((b+.5)/Q-x) < 8) | ((J+.5)/Q < z) & ((a+.5)/Q >= z) & (abs((b+.5)/Q-x) < 8))      # ivy is not leapt over
                    g = ground[a, b]; hit = live & over & (g >= 0) & land[a, b]; links[lab[J[hit], I[hit]], lab[a[hit], b[hit]]] = True; live &= ~hit; over |= g < 0
        def reach(p):
            seen = np.zeros(n+1, bool); seen[lab[cell(p)]] = True; seen[0] = False; old = 0
            while seen.sum() != old: old = seen.sum(); seen |= links[seen].any(0); seen[0] = False
            return seen
        return lab, reach
    bad = []; start = P.MARK["spawn"]
    lw, rw = world(whole, free, False, []); ll, rl = world(edge, free, True, list(ivy.items())); le, re = world(edge, burnt, True, [])
    walk, leap, last = rw(start), rl(P.SPOTS.get("gift", start)), re(start); at = lambda lab, seen, k: seen[lab[cell(P.SPOTS[k])]]
    bad += [f"{k}: cannot be walked to" for k in P.PROMISE["walk"] if not at(lw, walk, k)]+[f"{k}: can be walked to too early" for k in P.PROMISE["not_yet"] if at(lw, walk, k)]
    bad += [f"{k}: cannot be reached with the leap" for k in P.PROMISE["leap"] if not at(ll, leap, k)]+[f"{k}: can be reached without fire" for k in P.PROMISE.get("fire", []) if at(ll, leap, k)]+[f"{k}: cannot be reached with fire" for k in P.PROMISE.get("fire", []) if not at(le, last, k)]
    bad += [f"{a} - {b}: not on foot" for a, b in P.PROMISE.get("feet", []) if lw[cell(P.SPOTS[a])] != lw[cell(P.SPOTS[b])] or not lw[cell(P.SPOTS[a])]]
    for k, p in P.SPOTS.items():                  # and nowhere is a trap (what waits for a felled tree has its own proof in the plan)
        if k in getattr(P, "WAIT", {}): continue
        if not re(p)[le[cell(start)]]: bad.append(f"{k}: no way back")
    q = Q*Q; lost = ((edge > .42) & burnt & ~last[le])
    print("PROVED" if not bad else "NOT PROVED", "walk %.0f of %.0f, leap %.0f, unreachable floor %.1f" % ((walk[lw] & (lw > 0)).sum()/q, ((edge > .16) & burnt).sum()/q, (leap[ll] & (ll > 0)).sum()/q, lost.sum()/q), *bad, sep="\n  ")
    if lost.sum()/q > 3: j, i = np.nonzero(lost); print("  lost around", sorted({(int(a/Q/4)*4, int(b/Q/4)*4) for a, b in zip(i, j)})[:12])
    return not bad
