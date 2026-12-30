"""Earth and timber: how build_area.py dresses a floor plan with THEME = "field".
Paths, beds and edges go into a small picture of distances (<name>_zones.png) that shaders/earth.gdshader paints from."""
import math, os
import numpy as np, shapely
from shapely.geometry import Polygon, LineString, Point
from shapely.ops import unary_union
from inkkit import *
EARTH, WOOD, WOODL, WOODD, STRAW, OLIVE = hexc("#5a4634"), hexc("#6f5a45"), hexc("#8b7353"), hexc("#4a3b2e"), hexc("#a98a45"), hexc("#6b6236")

def kit(A):
    """Small timber things that any place may use."""
    R, ink, block, colliders = A.R, A.ink, A.block, A.colliders
    def beam(a, b, r, col, hull=.024): ink(a[0], a[1]).tube([a, tuple((u+v)/2+R.uniform(-.02, .02) for u, v in zip(a, b)), b], [r, r*.94, r], col, 6, hull, False, cols=[shade(col, 1.12), col, shade(col, .75), shade(col, .7), shade(col, .8), col])
    def post(x, y, h, w=.19, z=-.3, col=WOOD): block(x, y, z, (w, w, h-z), shade(col, R.uniform(.88, 1.08)), chops=3, chop=.16, tilt=.05, yaw=R.uniform(-.3, .3), hatch=0, cracks=.6, ink=.016)
    def rope(a, b, sag, r=.028): ink(a[0], a[1]).tube([(a[0]+(b[0]-a[0])*u, a[1]+(b[1]-a[1])*u, a[2]+(b[2]-a[2])*u-sag*4*u*(1-u)) for u in [k/7 for k in range(8)]], [r]*8, hexc("#8f7a55"), 5, .014, True)
    def straws(x, y, z, n, r):
        for k in range(n): a = R.uniform(0, 6.28); u = R.uniform(.2, 1)*r; q = (x+math.cos(a)*u, y+math.sin(a)*u*.8, z); ink(x, y).stroke([q, (q[0]+R.uniform(-.2, .2), q[1]+R.uniform(-.16, .16), z+R.uniform(0, .05))], .020, .004, .3, color=shade(STRAW, R.uniform(.55, 1.05)))
    def barrel(x, z):
        y = -z; I = ink(x, y); I.tube([(x, y, 0), (x, y, .22), (x, y, .52), (x, y, .78)], [.25, .315, .315, .25], WOOD, 12, .028, False, cols=[WOOD, shade(WOOD, .86), WOODL, WOOD, shade(WOOD, .7), shade(WOOD, .62)]); I.mesh([(x+math.cos(k*math.pi/5)*.2, y+math.sin(k*math.pi/5)*.2, .785) for k in range(10)], [list(range(10))], hexc("#1d1612"), hull=0)
        for h, q in ((.14, .30), (.62, .30)): I.stroke([(x+math.cos(a)*q, y+math.sin(a)*q, h) for a in [k*math.pi/8-math.pi for k in range(9)]], .05, .002, .02)
        colliders.append([(x+math.cos(k*math.pi/4)*.3, y+math.sin(k*math.pi/4)*.3) for k in range(8)])
    def wheel(c, r, yaw, lean, I):
        ax = Vector((math.cos(yaw), math.sin(yaw), 0)); up = Vector((0, 0, 1)); nrm = Vector((-math.sin(yaw), math.cos(yaw), 0)); up = (up*math.cos(lean)+nrm*math.sin(lean)); c = Vector(c); q = lambda a, k: c+ax*math.cos(a)*k+up*math.sin(a)*k
        for k in range(12): a, b = k*math.pi/6, (k+1)*math.pi/6; I.tube([q(a, r), q((a+b)/2, r*1.02), q(b, r)], [.055]*3, shade(WOOD, R.uniform(.8, 1.05)), 5, .02, False)
        for k in range(6): I.tube([q(k*math.pi/3, .06), q(k*math.pi/3, r)], [.034, .028], WOODL, 5, .016, False)
        I.ball(c, .09, WOODD, 7, 5, .02)
    def cart(x, z, yaw):
        y = -z; c, s = math.cos(yaw), math.sin(yaw); W = lambda u, v: (x+c*u-s*v, y+s*u+c*v); I = ink(x, y)
        for k in range(5): p = W(0, -.42+.21*k); block(p[0], p[1], .44, (2.0, .195, .08), shade(WOOD, R.uniform(.85, 1.08)), chops=1, tilt=.02, yaw=yaw, hatch=1, ink=.016)
        for v in (-.56, .56): p = W(0, v); block(p[0], p[1], .48, (2.0, .07, .34), shade(WOOD, .92), chops=2, chop=.2, tilt=.03, yaw=yaw, hatch=1, ink=.016)
        p = W(1.0, 0); block(p[0], p[1], .48, (.07, 1.1, .36), shade(WOOD, .8), chops=1, tilt=.03, yaw=yaw, hatch=1); wheel((*W(.1, -.72), .46), .46, yaw, .05, I); wheel((*W(1.5, .9), .06), .46, yaw+.6, 1.45, I)
        for v in (-.4, .4): beam((*W(-.9, v), .42), (*W(-2.2, v*.8), .06), .05, WOODL, .018)
        colliders.append([W(u, v) for u, v in ((-1.05, -.7), (1.05, -.7), (1.05, .65), (-1.05, .65))]); straws(x, y, .56, 22, .7)
    return beam, post, rope, straws, barrel, wheel, cart

def build(A):
    P, R, ink, block, floor, deck, inner, draw, along, core, colliders, remember = A.P, A.R, A.ink, A.block, A.floor, A.deck, A.inner, A.draw, A.along, A.core, A.colliders, A.remember
    flip = lambda pts: Polygon([(x, -z) for x, z in pts])
    path = unary_union([LineString([(x, -z) for x, z in l]).buffer(w) for l, w in P.PATHS]); beds = unary_union([flip(b) for b in P.BEDS]).intersection(floor.buffer(-.6)); wheat = unary_union([flip(b) for b in P.WHEAT])
    A.zones = (path, beds)
    # ------------------------------------------------ the ground: one skin, painted by the shader, with a few real strokes on it
    ground = floor.difference(deck)
    for i in range(int(P.SIZE[0]//7)+2):
        for j in range(int(P.SIZE[1]//7)+2):
            g = shapely.box(i*7-7, -j*7, i*7, -j*7+7).intersection(ground)
            for q in getattr(g, "geoms", [g]):
                if q.geom_type != "Polygon" or q.area < .02: continue
                for t in shapely.constrained_delaunay_triangles(q).geoms: c = list(shapely.geometry.polygon.orient(t).exterior.coords)[:3]; ink(i*7-3.5, -j*7+3.5, "Floor").mesh([(x, y, 0) for x, y in c], [[0, 1, 2]], (1, 1, 1), hull=0, mat="earth")
    minx, miny, maxx, maxy = ground.bounds; area = ground.area
    def spots(n, where, pad=.4):
        w = where.buffer(-pad); k = 0
        while k < n:
            p = Point(R.uniform(minx, maxx), R.uniform(miny, maxy))
            if w.contains(p): k += 1; yield p.x, p.y
    for x, y in spots(int(area*.42), ground):                                # small dry marks, always the same hand
        for k in range(R.randint(1, 3)): l = R.uniform(.05, .16); draw([(x+k*.09, y+R.uniform(-.05, .05)), (x+k*.09+l*.6, y+l*.5)], R.uniform(.008, .013), 0, .002, .5)
    for x, y in spots(int(area*.10), ground.difference(beds)):               # pebbles, drawn as half rings
        s = R.uniform(.05, .12); a0 = R.uniform(-.5, .5); draw([(x+math.cos(a0+k*.55)*s, y-math.sin(a0+k*.55)*s*.7) for k in range(9)], .013, 0, .004, .3)
    for x, y in spots(int(area*.07), ground.difference(path)):               # tufts
        for k in range(R.randint(3, 6)): u = (k-2)*.055; ink(x, y, "Floor").stroke([(x+u, y, .01), (x+u*1.6+R.uniform(-.02, .05), y, R.uniform(.10, .24))], .016, .002, .8, color=(.13, .11, .07))
    for l, w in P.PATHS:                                                     # wheel ruts
        for s in (-.42, .42):
            g = LineString([(x, -z) for x, z in l]).parallel_offset(abs(s), "left" if s > 0 else "right")
            if g.geom_type == "LineString":
                L = 0
                while L < g.length: n = R.uniform(.8, 2.6); a = [g.interpolate(L+n*k/5).coords[0] for k in range(6)]; draw(a, .018, .05, .02, .4); L += n+R.uniform(.5, 2.4)
    # ------------------------------------------------ the rim: a lip of turf, earth and shoring under it
    blades = [STRAW, OLIVE, shade(STRAW, .7), shade(OLIVE, .7)]
    for part in A.parts:
        ring = shapely.geometry.polygon.orient(part).exterior; core(part.difference(deck.buffer(.3)), -.3, -8, .55, shade(EARTH, .5)); core(part.difference(deck), -.01, -.5, .14, shade(EARTH, .62)); s = 0
        for a, b in along(ring, .62):
            x, y = (a[0]+b[0])/2, (a[1]+b[1])/2; tx, ty = b[0]-a[0], b[1]-a[1]; l = math.hypot(tx, ty); n = (ty/l, -tx/l); s += l
            if deck.buffer(.12).contains(Point(x, y)): continue
            block(x-n[0]*.16, y-n[1]*.16, -.40, (l*1.12, R.uniform(.36, .56), .42+R.uniform(-.02, .05)), shade(EARTH, R.uniform(.82, 1.05)), chops=5, chop=.34, tilt=.10, yaw=math.atan2(ty, tx)+R.uniform(-.15, .15), hatch=0, cracks=0, ink=.017)
            I = ink(x, y)
            for k in range(R.randint(2, 5)):                                 # grass that hangs over
                u = R.uniform(-.5, .5)*l; bx, by = x+tx/l*u-n[0]*R.uniform(.0, .28), y+ty/l*u-n[1]*R.uniform(.0, .28); o = R.uniform(.12, .34); h = R.uniform(-.24, .22) if n[1] < .2 else R.uniform(.05, .30); c = R.choice(blades)
                I.spike((bx, by, -.02), (bx+n[0]*o+R.uniform(-.1, .1), by+n[1]*o, h), .035, c, (n[0]*.05, n[1]*.05, .10), 3, .013, .5, cols=[c, shade(c, .72)])
            if n[1] < -.35 and int(s/6.5) % 2 and Point(x+n[0], y+n[1]).distance(deck) > .8:        # shored up with timber
                yaw = math.atan2(ty, tx)
                for k in range(3): block(x-n[0]*(.02+.05*k), y-n[1]*(.02+.05*k), -.82-k*.42, (l*1.04, .12, .37), shade(WOOD, R.uniform(.7, .95)-.12*k), chops=1, chop=.1, tilt=.03, yaw=yaw+R.uniform(-.03, .03), hatch=1, cracks=.7, ink=.016)
                if int(s/.62) % 2: block(x+n[0]*.10, y+n[1]*.10, -2.1, (.2, .2, 2.0), shade(WOODL, .8), chops=2, chop=.2, tilt=.04, yaw=yaw, hatch=1, ink=.018)
            elif R.random() < .30 and n[1] < .4:                             # roots
                d = [(x+n[0]*.02, y+n[1]*.02, -.3)]
                for k in range(4): d.append((d[-1][0]+n[0]*R.uniform(-.04, .10)+R.uniform(-.12, .12), d[-1][1]+n[1]*R.uniform(-.04, .10), d[-1][2]-R.uniform(.16, .34)))
                I.tube(d, [.045, .036, .028, .018, .005], WOODD, 5, .014, True)
        for d, (z0, h, inset, step, k) in enumerate([(-1.75, 1.45, .40, 1.25, .84), (-3.6, 2.0, .74, 1.9, .66), (-6.4, 2.95, 1.1, 2.7, .50)]):
            for a, b in along(ring, step):
                x, y = (a[0]+b[0])/2, (a[1]+b[1])/2; tx, ty = b[0]-a[0], b[1]-a[1]; l = math.hypot(tx, ty); n = (ty/l, -tx/l)
                if n[1] > .45 or deck.contains(Point(x-n[0]*.3, y-n[1]*.3)): continue
                rock = R.random() < .3; block(x-n[0]*(inset+.3), y-n[1]*(inset+.3), z0+R.uniform(-.25, .25), (l*1.12, 1.0+.2*d, h), shade(A.DARK if rock else EARTH, k*R.uniform(.88, 1.12)), chops=8, chop=.36, tilt=.16, yaw=math.atan2(ty, tx)+R.uniform(-.2, .2), hatch=1, cracks=1, taper=.07, ink=.020)
    # ------------------------------------------------ bridges of planks on trestles
    beam, post, rope, straws, barrel, wheel, cart = kit(A)
    def planks(g, d):
        x0, y0, x1, y1 = g.bounds; n = lambda u, v: (u, v) if d == "x" else (v, u); u0, u1, v0, v1 = (x0, x1, y0, y1) if d == "x" else (y0, y1, x0, x1); core(g.buffer(-.02), -.10, -.12, .1, shade(WOODD, .5)); s = u0+.02
        while s < u1-.1:
            w = min(R.uniform(.34, .50), u1-s); j = R.uniform(-.07, .07); c = n(s+w/2, (v0+v1)/2+j); L = v1-v0+R.uniform(-.02, .22)
            block(c[0], c[1], -.13, (w*.93, L, .13+R.uniform(0, .035)) if d == "x" else (L, w*.93, .13+R.uniform(0, .035)), shade(R.choice((WOOD, WOOD, WOODL, shade(WOOD, .82))), R.uniform(.92, 1.08)), chops=1, chop=.10, tilt=.015, yaw=R.uniform(-.022, .022), hatch=1, cracks=1, ink=.017)
            for e in (-1, 1): q = n(s+w/2, (v0+v1)/2+e*(L/2-.22)); ink(*q).stroke([(q[0]-.02, q[1], .055), (q[0]+.025, q[1]+.01, .055)], .034, 0, .5)
            s += w
        for v in (v0+.35, v1-.35): beam((*n(u0, v), -.27), (*n(u1, v), -.27), .15, WOODD)
        k = max(1, round((u1-u0)/2.4))
        for i in range(k):
            u = u0+(i+.5)*(u1-u0)/k
            for e, v in ((-1, v0+.4), (1, v1-.4)): beam((*n(u, v), -.3), (*n(u+R.uniform(-.1, .1), v+e*.55), -8.5), .15, shade(WOODD, .9), .03)
            for z, zz in ((-1.2, -2.9), (-2.9, -1.2), (-3.4, -5.6)): beam((*n(u, v0+.3), z), (*n(u, v1-.3), zz), .085, shade(WOODD, .8), .02)
        k = max(1, round((u1-u0)/2.2)); tops = {}
        for e, v in ((0, v0-.02), (1, v1+.02)):
            for i in range(k+1):
                u = u0+.15+(u1-u0-.3)*i/k; h = R.uniform(.78, .98) if (e, i) != (1, 1) else .5; p = n(u, v); post(p[0], p[1], h, .2); tops[e, i] = (p[0], p[1], h-.12)
                for z in (h-.14, h-.19): ink(*p).stroke([(p[0]+math.cos(a)*.135, p[1]+math.sin(a)*.135, z) for a in [q*math.pi/5-math.pi for q in range(6)]], .022, .002, .1, color=hexc("#8f7a55"))
            for i in range(k): rope(tops[e, i], tops[e, i+1], R.uniform(.16, .28))
    for g, d in A.bridges.values(): planks(g, d)
    # ------------------------------------------------ fences
    for pts in P.FENCES:
        for a, b in zip(pts, pts[1:]):
            a, b = (a[0], -a[1]), (b[0], -b[1]); L = math.dist(a, b); n = max(1, round(L/1.6)); yaw = math.atan2(b[1]-a[1], b[0]-a[0]); q = [(a[0]+(b[0]-a[0])*i/n, a[1]+(b[1]-a[1])*i/n) for i in range(n+1)]; nx, ny = -math.sin(yaw), math.cos(yaw)
            for i, p in enumerate(q): post(p[0], p[1], R.uniform(.78, .98), .19, -.05); ink(*p).stroke([(p[0]-.11, p[1]-.125, .62), (p[0]+.11, p[1]-.125, .55)], .02, .002, .2, color=hexc("#8f7a55")); ink(*p).stroke([(p[0]-.11, p[1]-.125, .56), (p[0]+.11, p[1]-.125, .62)], .02, .002, .2, color=hexc("#8f7a55"))
            for i in range(n):
                p, o = q[i], q[i+1]; m = ((p[0]+o[0])/2, (p[1]+o[1])/2); l = L/n
                for z in (.32, .60):
                    if R.random() < .12: block(m[0]+nx*-.35, m[1]+ny*-.35, 0, (l*.8, .14, .09), shade(WOOD, .9), chops=1, tilt=.04, yaw=yaw+R.uniform(-.5, .5), hatch=0); continue
                    block(m[0]-nx*.07, m[1]-ny*.07, z+R.uniform(-.04, .04), (l*R.uniform(1.0, 1.1), .075, .16), shade(R.choice((WOOD, WOODL)), R.uniform(.88, 1.05)), chops=1, chop=.12, tilt=.03, yaw=yaw+R.uniform(-.03, .03), hatch=1, cracks=1, ink=.015)
                colliders.append([(m[0]+math.cos(yaw)*u*l/2+nx*v, m[1]+math.sin(yaw)*u*l/2+ny*v) for u, v in ((-1.05, -.12), (1.05, -.12), (1.05, .12), (-1.05, .12))])
    # ------------------------------------------------ what was left behind
    for x, z, k in P.HAY:
        y = -z; z0 = .66 if k == 2 else 0; yaw = {0: R.uniform(-.2, .2), 1: 1.3+R.uniform(-.2, .2), 2: .5}[k]; block(x, y, z0, (1.24, .82, .66), shade(STRAW, R.uniform(.86, 1.0)), coll=k != 2, chops=3, chop=.10, tilt=.03, yaw=yaw, hatch=4, cracks=0, ink=.020); c, s = math.cos(yaw), math.sin(yaw); W = lambda u, v, h: (x+c*u-s*v, y+s*u+c*v, z0+h)
        for u in (-.3, .3): ink(x, y).stroke([W(u, -.435, .02), W(u, -.43, .665), W(u, 0, .69), W(u, .43, .665)], .034, .003, .05, color=hexc("#4f3a24"))
        for _ in range(26): u, v = R.uniform(-.6, .6), R.uniform(-.4, .4); ink(x, y).stroke([W(u, v, .672), W(u+R.uniform(-.14, .14), v+R.uniform(-.08, .08), .69)], .012, .002, .4, color=shade(STRAW, R.choice((.5, .6, 1.2))))
        for _ in range(12): u, h = R.uniform(-.58, .58), R.uniform(.08, .6); ink(x, y).stroke([W(u, -.43, h), W(u+R.uniform(-.12, .12), -.435, h+R.uniform(-.05, .05))], .012, .002, .4, color=shade(STRAW, R.choice((.45, .55, 1.1))))
        if k != 2: straws(x, y, .02, 26, 1.1)
    for x, z in P.BARRELS: barrel(x, z)
    if getattr(P, "CART", None): cart(*P.CART)
    for x, z, k in P.SIGNS:
        y = -z; post(x, y, 1.25, .16, -.05); block(x+.05, y-.12, .80, (.95, .07, .30), WOODL, chops=2, chop=.3, tilt=.04, yaw=-.08, hatch=0, ink=.018); d = 1 if k else -1; ink(x, y).stroke([(x-.26*d, y-.17, .94), (x+.28*d, y-.19, .96)], .03, .003, .2); ink(x, y).stroke([(x+.12*d, y-.185, 1.04), (x+.30*d, y-.19, .96), (x+.12*d, y-.185, .87)], .03, .002, .2); colliders.append([(x+u, y+v) for u, v in ((-.12, -.12), (.12, -.12), (.12, .12), (-.12, .12))])
    for x, z, yaw in P.TIMBER:
        for k in range(R.randint(1, 3)): block(x+R.uniform(-.5, .5), -z+R.uniform(-.35, .35), 0, (R.uniform(1.0, 1.9), .24, .065), shade(R.choice((WOOD, WOODL)), R.uniform(.8, 1.0)), chops=2, chop=.12, tilt=.02, yaw=yaw+R.uniform(-.35, .35), hatch=1, cracks=1, ivy=False, ink=.015)
    if getattr(P, "SILO", None):
        cx, cz, r, h = P.SILO; cy = -cz; n = 18; I = ink(cx, cy); top = {}
        for k in range(n):
            a = 2*math.pi*k/n; f = abs((a+math.pi) % (2*math.pi)-math.pi)
            if f < .62: continue                                            # the way in, on the right
            x, y = cx+math.cos(a)*r, cy+math.sin(a)*r; back = math.sin(a); H = h*(1.0 if back > .1 else .30 if back < -.45 else .55)*R.uniform(.8, 1.05); top[k] = (x, y, H)
            I.tube([(x, y, -.05), (cx+math.cos(a)*(r+.10), cy+math.sin(a)*(r+.10), H*.5), (cx+math.cos(a)*(r-.12), cy+math.sin(a)*(r-.12), H)], [(.11, .085)]*3, WOOD, 4, .026, False, cols=[WOODL, WOOD, shade(WOOD, .7), shade(WOOD, .8)])
        for k in range(n):
            if k not in top or (k+1) % n not in top: continue
            a, b = 2*math.pi*k/n, 2*math.pi*(k+1)/n; H = min(top[k][2], top[(k+1) % n][2])
            for z in (.35, 1.0, 1.7, 2.4):
                if z < H and R.random() < .9: I.tube([(cx+math.cos(u)*(r+.12), cy+math.sin(u)*(r+.12), z+R.uniform(-.03, .03)) for u in (a, (a+b)/2, b)], [(.03, .08)]*3, shade(WOOD, .88), 4, .02, False)
            colliders.append([(cx+math.cos(u)*q, cy+math.sin(u)*q) for u in (a, b) for q in (r-.1, r+.2)])
        for k in range(5): a = 1.0+k*.45; I.tube([(cx+math.cos(a)*(r-.1), cy+math.sin(a)*(r-.1), h*.95), (cx+math.cos(a)*r*.45, cy+math.sin(a)*r*.45+.3, h*1.15)], [.06, .04], WOODD, 5, .02, False)
        straws(cx, cy, .02, 120, r*.95)
        for k in range(5): block(cx+R.uniform(-1.4, 1.2), cy+R.uniform(-1.4, 1.4), 0, (R.uniform(.9, 1.6), .2, .07), shade(WOOD, .9), chops=1, tilt=.03, yaw=R.uniform(0, 3), hatch=1, ivy=False)
    if getattr(P, "MILL", None):
        cx, cz = P.MILL; cy = -cz; I = ink(cx, cy, "Mill"); n = 8; at = lambda k, r, z: (cx+math.cos((k+.5)*2*math.pi/n)*r, cy+math.sin((k+.5)*2*math.pi/n)*r, z)
        for k in range(20):                                                 # a skirt of field stone
            a = 2*math.pi*k/20
            for row in range(2): block(cx+math.cos(a+row*.15)*(1.86-.08*row), cy+math.sin(a+row*.15)*(1.86-.08*row), row*.44, (.62, .5, .46), shade(A.STONE, R.uniform(.72, .92)), chops=4, chop=.24, tilt=.06, yaw=a+row*.15+math.pi/2, hatch=1, ink=.02)
        r0, r1, z0, z1 = 1.80, 1.16, .7, 4.1; V, F, C = [], [], []
        for k in range(n):                                                  # boards, one by one
            a0, a1, b0, b1 = at(k, r0, z0), at(k+1, r0, z0), at(k, r1, z1), at(k+1, r1, z1); m = 4; L = lambda p, q, u: tuple(i+(j-i)*u for i, j in zip(p, q))
            for j in range(m):
                b = len(V); V += [L(a0, a1, j/m), L(a0, a1, (j+1)/m), L(b0, b1, (j+1)/m), L(b0, b1, j/m)]; F.append([b, b+1, b+2, b+3]); C.append(shade(R.choice((WOOD, WOOD, WOODL)), R.uniform(.70, .98)))
                I.stroke([L(a0, a1, j/m), L(L(a0, a1, j/m), L(b0, b1, j/m), .5), L(b0, b1, j/m)], .034 if j == 0 else .018, .008, .1, .3, .03)
                for _ in range(2): u = R.uniform(.1, .9); p, q = L(L(a0, a1, (j+.4)/m), L(b0, b1, (j+.4)/m), u), L(L(a0, a1, (j+.55)/m), L(b0, b1, (j+.55)/m), min(1, u+R.uniform(.04, .12))); I.stroke([p, q], .010, .003, .4)
        I.mesh(V, F, C, hull=.0); I.mesh([at(k, r0+.05, z0) for k in range(n)]+[at(k, r1+.05, z1) for k in range(n)], [[(k+1) % n, k, n+k, n+(k+1) % n] for k in range(n)], INK, hull=0, mat="hull"); remember(V, F)
        for z, r in ((1.55, 1.66), (2.9, 1.42)): I.tube([at(k, r+.02, z) for k in range(-5, 4)], [(.05, .085)]*9, WOODD, 4, .02, False)
        I.tube([(cx, cy, 4.05), (cx, cy, 4.35), (cx, cy, 4.95), (cx, cy, 5.45)], [1.48, 1.30, .72, .06], hexc("#5b4a3e"), 10, .05, False, cols=[hexc("#6d5a49"), hexc("#574638"), hexc("#4a3b30")])
        q = 1/math.sqrt(2); I.tube([(cx, cy, 3.9), (cx+q*1.95, cy-q*1.95, 3.9)], [.16, .13], WOODD, 8, .03, False)                                  # the axle, out towards the camera's right
        for z, w, hh in ((.95, .62, 1.15),): c = lambda u, v, o: (cx+u, cy-1.72+.18*(v/2.4)-o, v); V = [c(-w/2, .05, .10), c(w/2, .05, .10), c(w/2, 1.35, .10), c(0, 1.55, .10), c(-w/2, 1.35, .10)]; I.mesh(V, [[0, 1, 2, 3, 4]], hexc("#241a15"), hull=0); I.stroke(V+[V[0]], .05, .004, .02)
        V = [(cx-.24, cy-1.40, 2.35), (cx+.24, cy-1.40, 2.35), (cx+.24, cy-1.31, 2.85), (cx-.24, cy-1.31, 2.85)]; I.mesh(V, [[0, 1, 2, 3]], (.95, .50, .16), hull=0, mat="glow"); I.stroke(V+[V[0]], .06, .003, .02); I.stroke([(cx, cy-1.42, 2.35), (cx, cy-1.33, 2.85)], .04, 0, .05); I.stroke([(cx-.24, cy-1.37, 2.6), (cx+.24, cy-1.37, 2.6)], .04, 0, .05)
        colliders.append([(cx+math.cos(k*math.pi/4)*2.1, cy+math.sin(k*math.pi/4)*2.1) for k in range(8)])
        for dx, dy, lean in ((3.0, .6, 0), (2.6, 1.3, .9)): x, y = cx+dx, cy+dy; J = ink(x, y); c = Vector((x, y, .14 if lean == 0 else .55)); ax = Vector((0, -math.sin(lean), math.cos(lean))); J.tube([c-ax*.13, c+ax*.13], [.62, .62], shade(A.STONE, .95), 14, .032, False, cols=[shade(A.STONE, v) for v in (1, .9, .82, .95)]); J.ball(c+ax*.12, .11, hexc("#1d1815"), 8, 4, 0); colliders.append([(x+math.cos(k*math.pi/3)*.6, y+math.sin(k*math.pi/3)*.5) for k in range(6)])
    A.kept = [Polygon(c).convex_hull for c in colliders if len(c) > 2]

def barn(A, x, y, w, top, yaw):
    """The roof of a farm that went down with the ground: a gable, a few bare rafters, walls going into the mist."""
    R = A.R; I = A.ink(x, y); l = w*R.uniform(1.25, 1.7); h = w*R.uniform(.62, .8); c, s = math.cos(yaw), math.sin(yaw); lean = R.uniform(-.09, .09)
    at = lambda a, b, z: (x+a*c-b*s, y+a*s+b*c, top+z+a*lean)
    wall, roof = shade(WOODD, R.uniform(.62, .8)), shade(hexc("#5b4433"), R.uniform(.72, .95)); k = .46
    V = [at(-l, -w*k, -h), at(l, -w*k, -h), at(l, w*k, -h), at(-l, w*k, -h), at(-l, -w*k, -9), at(l, -w*k, -9), at(l, w*k, -9), at(-l, w*k, -9), at(-l, 0, -.1), at(l, 0, -.1)]
    I.mesh(V, [[4, 5, 1, 0], [5, 6, 2, 1], [6, 7, 3, 2], [7, 4, 0, 3], [1, 2, 9], [3, 0, 8]], [wall, shade(wall, .8), shade(wall, .6), shade(wall, .8), shade(wall, .8), shade(wall, .8)], hull=.03)
    n = 9; gone = {R.randrange(n) for _ in range(R.randint(1, 3))}
    for side in (-1, 1):
        for i in range(n):
            a0, a1 = -l*1.08+2.16*l*i/n, -l*1.08+2.16*l*(i+1)/n
            if i in gone and side < 0 or i in gone and R.random() < .4:                       # a hole, with the rafter showing
                I.tube([at((a0+a1)/2, 0, 0), at((a0+a1)/2, side*w*.62, -h*1.12)], [.05, .05], WOODD, 5, .02, False); continue
            e = R.uniform(-.08, .10); q = [at(a0+.015, 0, .04), at(a1-.015, 0, .04), at(a1-.015, side*w*.62, -h*1.12-e), at(a0+.015, side*w*.62, -h*1.12-e)]; I.mesh(q+[(u, v, z-.08) for u, v, z in q], [[0, 1, 2, 3], [3, 2, 6, 7], [0, 3, 7, 4], [2, 1, 5, 6]] if side < 0 else [[3, 2, 1, 0], [7, 6, 2, 3], [4, 7, 3, 0], [6, 5, 1, 2]], shade(roof, R.uniform(.86, 1.12)), hull=.02)
    I.tube([at(-l*1.1, 0, .07), at(0, 0, .03), at(l*1.1, 0, .07)], [.08, .07, .08], WOOD, 5, .024, False)
    for u in (-.5, .1, .6): I.stroke([at(l*u, -w*k-.02, -h-.1), at(l*u+.03, -w*k-.02, -h-1.6)], .02, .003, .3)

def data(A):
    """Where things grow, and the picture of distances the ground is painted from."""
    from PIL import Image
    P, R, floor = A.P, A.R, A.floor; path, beds = A.zones; q = 8; w, h = int(P.SIZE[0]*q), int(P.SIZE[1]*q); X, Y = np.meshgrid((np.arange(w)+.5)/q, -(np.arange(h)+.5)/q); pts = shapely.points(X, Y)
    d = lambda g: np.clip(shapely.distance(g.boundary, pts)*np.where(shapely.contains(g, pts), 1, -1)*48+128, 0, 255).astype(np.uint8)
    Image.fromarray(np.dstack([d(path), d(beds), d(floor)])).save(os.path.join(A.OUT, "models", A.NAME+"_zones.png"))
    shapely.prepare(A.kept); block = unary_union(A.kept+[Point(x, -z).buffer(.5) for x, z in P.MARK["rest"]+P.MARK["still"]+P.MARK["straws"]]); wheat = []; pumps = []
    for b in P.WHEAT:
        (x0, z0), (x1, z1) = b[0], b[2]; z = z0
        while z < z1:
            x = x0+R.uniform(0, .4)
            while x < x1:
                p = Point(x+R.uniform(-.13, .13), -z+R.uniform(-.13, .13)); e = min(x-x0, x1-x, z-z0, z1-z)
                if floor.buffer(-.55).contains(p) and path.distance(p) > .25 and block.distance(p) > .22 and e > R.uniform(-.1, .5): wheat.append([round(p.x, 2), round(-p.y, 2)])
                x += .44
            z += .40
    full = [Point(x, -z).buffer(.75) for x, z in P.MARK["gourds"]]+[block]; full = unary_union(full)
    for k in range(4000):
        if len(pumps) >= 54: break
        b = R.choice(P.BEDS); (x0, z0), (x1, z1) = b[0], b[2]; row = round(R.uniform(z0+.5, z1-.5)/.86)*.86+.43; x = R.uniform(x0+.4, x1-.4); s = R.choice((.30, .36, .42, .5)); p = Point(x, -row)
        if floor.buffer(-.7).contains(p) and path.distance(p) > .3 and full.distance(p) > s+.1 and all(math.dist((x, row), q[:2]) > s+q[2]+.12 for q in pumps): pumps.append([round(x, 2), round(row, 2), s, R.randrange(3), round(R.uniform(0, 6.28), 2)])
    print("wheat", len(wheat), "pumpkins", len(pumps)); return {"wheat": wheat, "pumpkins": pumps, "mill": P.MILL}
