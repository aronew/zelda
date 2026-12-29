import sys, os, math, random, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from inkkit import *; from view import ground, ray, cam
from mathutils.bvhtree import BVHTree
OUT = os.path.join(HERE, "../../assets/models")
reset(); R = random.Random(7)
STONE, DARK = hexc("#786e59"), hexc("#524e46"); WOOD = hexc("#504d4c"); GOLD = (1.0, .69, .24); CYAN = (.45, .93, .95)
solid = [[], []]          # verts, faces for ivy ray casts
colliders = []
def remember(V, F, xf=None):
    b = len(solid[0]); solid[0] += [tuple(v) for v in V]; solid[1] += [[b+k for k in f] for f in F]
def block(I, c, size, seed, col=STONE, coll=True, **kw):
    V, F, foot = I.chunk(c, size, col, seed, **kw); remember(V, F)
    if coll: colliders.append(foot)

# ---------------------------------------------------------------- rocks
I = Ink(1)
rocks = [ # px, py (base, front), width, depth, height
 (150,440,2.2,1.5,1.55),(45,320,1.9,1.5,1.35),(222,235,1.45,1.2,1.5),(110,190,1.8,1.5,1.2),(395,200,1.2,1.1,.8),(446,285,1.35,1.0,.95),(368,285,.6,.5,.55),(258,385,.8,.6,.7),
 (30,470,1.7,1.4,1.2),(-10,700,1.7,1.5,1.3),(60,850,1.5,1.2,.8),(195,850,1.5,1.2,1.0),(60,930,2.0,1.5,1.0),
 (-90,560,2.4,2.4,2.4),(-120,330,2.4,2.0,2.2),(-60,850,2.2,2.0,1.6),(-40,130,2.2,2.0,1.8),(230,740,.8,.7,.5),(150,1000,2.4,1.6,.9),(-90,1050,2.4,2,1.4),
 (30,560,1.3,1.1,1.0)]
for i, (x, y, w, d, h) in enumerate(rocks):
    p = ground(x, y); block(I, (p[0], p[1]+d/2, 0), (w, d, h), 100+i, DARK, chops=7, chop=.42, tilt=.16, yaw=R.uniform(-.5, .5), taper=.12, hatch=2)
I.build("Rocks")
# far silhouettes on the right and behind the gate
I = Ink(2)
for i, (x, y, w, h) in enumerate([(1560,120,2.6,1.2),(1690,225,2.2,1.3),(1830,330,2.4,1.4),(1390,60,2.0,1.3),(1900,520,2.6,1.4),(1640,40,3,1.6),(1330,20,2,1.5),
     (900,10,1.6,1.3),(960,60,1.3,1.4),(1900,760,2.4,1.3),(1760,930,2.4,1.2),(1335,150,1.0,.9),(1375,185,.8,.55),(560,20,2.0,1.2),(420,40,2.2,1.4),(560,-90,2.5,1.4),(980,-90,2.5,1.4)]):
    p = ground(x, y); block(I, (p[0], p[1]+.7, 0), (w, 1.7, h), 200+i, shade(DARK, .85), chops=7, chop=.45, tilt=.16, yaw=R.uniform(-.6, .6), taper=.12)
I.build("RocksFar")

# ---------------------------------------------------------------- masonry
I = Ink(3)
def pillar(px, py, w, h, seed, cap=1.22, capH=.42, base=True):
    p = ground(px, py); c = (p[0], p[1]+w/2)
    if base: block(I, (*c, 0), (w*1.22, w*1.12, .42), seed, chops=3, chop=.12, tilt=.03)
    n = max(1, round(h/.75)); hh = h/n
    for k in range(n):
        block(I, (c[0]+R.uniform(-.03, .03), c[1], .4+k*hh), (w*R.uniform(.94, 1.02), w*.95, hh), seed+1+k, coll=False, chops=2, chop=.1, tilt=.02)
    block(I, (*c, .4+h), (w*cap, w*cap, capH), seed+9, coll=False, chops=4, chop=.13, tilt=.03)
pillar(672, 182, .88, .95, 300)
pillar(998, 188, .88, 1.05, 320)
pillar(1270, 205, .88, 1.15, 340)
def wall(points, seed, h=.75, w=.62, L=.95, col=STONE):
    P = [Vector(ground(*p)) for p in points]; k = 0
    for a, b in zip(P, P[1:]):
        n = max(1, round((b-a).length/L)); d = b-a; yaw = math.atan2(d.y, d.x)
        for i in range(n):
            c = a.lerp(b, (i+.5)/n); hh = h*R.uniform(.8, 1.12); l = d.length/n
            block(I, (c.x, c.y, 0), (l*.98, w*R.uniform(.9, 1.1), hh), seed+k, col, chops=2, chop=.09, tilt=.025, yaw=yaw+R.uniform(-.03, .03)); k += 1
wall([(868,168),(968,168)], 400, .62, .7, .75)                                   # stub wall by the gate
wall([(238,440),(212,520),(178,630)], 420, .85, .5, .8)                          # left parapet
pillar(138, 738, .66, .85, 440, capH=.32)
wall([(180,735),(215,745)], 450, .4, .5, .6)
wall([(1385,335),(1412,392)], 460, .95, .55, 1.1)
wall([(1476,372),(1800,790)], 470, .95, .62, .84) # right parapet
pillar(335, 930, .62, .55, 500, base=False, capH=.28)
pillar(405, 960, .75, .15, 510, base=False, capH=.3)
pillar(1352, 945, .72, .2, 520, base=False, capH=.35)
wall([(1250,985),(1330,975)], 530, .3, .6, .9)
wall([(1430,985),(1700,990)], 535, .45, .6, 1.0)
wall([(440,1000),(640,1010),(840,1012),(1050,1012),(1250,1005)], 545, .3, .55, 1.15)      # low front kerb
p = ground(1570, 545); block(I, (p[0], p[1], 0), (.55, .4, .16), 560, coll=False, chops=3, yaw=.2)
p = ground(490, 300); block(I, (p[0], p[1], 0), (.4, .3, .15), 561, coll=False, chops=3, yaw=.5)
# gate step
for i, x in enumerate((745, 815)):
    p = ground(x, 175); block(I, (p[0], p[1]+.25, 0), (.98, .62, .12), 570+i, coll=False, chops=2, chop=.06, tilt=.01)
# brazier: tapering shaft and a wide square bowl
bp = ground(1450, 300); bc = (bp[0], bp[1]+.6)
block(I, (*bc, 0), (1.2, 1.1, .45), 580, chops=2, chop=.1)
block(I, (*bc, .45), (.92, .9, 1.02), 581, coll=False, chops=2, chop=.07, tilt=.02, taper=.03)
rim, top = 1.34, 1.86
block(I, (*bc, 1.46), (rim, rim, .40), 582, coll=False, chops=4, chop=.12, tilt=.015, cracks=0, hatch=1)
z = top+.012; q = .43
I.mesh([(bc[0]+a*q, bc[1]+b*q, z) for a, b in ((-1,-1),(1,-1),(1,1),(-1,1))], [[0,1,2,3]], hexc("#1b1411"), hull=0)
ring = [(bc[0]+a*q, bc[1]+b*q, z+.005) for a, b in ((-1,-1),(1,-1),(1,1),(-1,1),(-1,-1))]
for a, b in zip(ring, ring[1:]): I.stroke([a, b], .03)
bowl = [(bc[0]+math.cos(a)*.30, bc[1]+math.sin(a)*.30) for a in [k*math.pi/3+.3 for k in range(6)]]
V = [(x, y, z-.02) for x, y in bowl]+[(bc[0]+(x-bc[0])*1.25, bc[1]+(y-bc[1])*1.25, z+.22) for x, y in bowl]+[(bc[0]+(x-bc[0])*1.0, bc[1]+(y-bc[1])*1.0, z+.16) for x, y in bowl]
F = [[k, (k+1)%6, 6+(k+1)%6, 6+k] for k in range(6)]+[[6+k, 6+(k+1)%6, 12+(k+1)%6, 12+k] for k in range(6)]+[[12+k for k in range(6)]]
I.mesh(V, F, [hexc("#4a3021")]*12+[(1, .45, .08)], hull=.025)
I.build("Masonry")
flame = (bc[0], bc[1], z+.2)

# ---------------------------------------------------------------- trees
def tree(name, px, py, seed, h=3.4, r0=.42, lean=(.25, .1), depth=4, tint=1.0):
    T = Ink(seed); r = random.Random(seed); bark = shade(hexc("#6a5042"), tint); black = shade(hexc("#1d1715"), tint)
    b = Vector(ground(px, py))
    def limb(p, d, L, rad, lvl):
        n = 6 if lvl == 0 else 4; pts, rr = [p], [rad*1.7 if lvl == 0 else rad]
        for i in range(n):
            d = (d+Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.55, .7)))*(.20 if lvl == 0 else .34)).normalized()
            pts.append(pts[-1]+d*L/n); rr.append(max(.012, rad*(1-.42*(i+1)/n) if lvl < depth else rad*(1-(i+1)/n)))
        T.tube(pts, rr, black, 7 if lvl < 2 else 5, .022 if lvl < 3 else .012, True, cols=[bark, black, black, bark, black, shade(bark, .7), black] if lvl < 2 else [black, shade(bark, .6), black, black, black])
        if lvl < 2:
            for k in range(5):      # flowing bark lines on the camera side
                a = r.uniform(-.9, .9)
                T.stroke([q+Vector((math.sin(a)*w, -math.cos(a)*w*.8, w*.3)) for q, w in zip(pts, rr)], .014, .02, .6, gap=.15)
        if lvl < depth:
            for k in range(3 if lvl == 0 else 2+(r.random() < .4)):
                t = pts[-1] if k < 2 else pts[r.randint(max(2, n-2), n-1)]
                nd = (d*.6+Vector((r.uniform(-1.1, 1.1), r.uniform(-.8, .8), r.uniform(-.1, .85)))).normalized()
                limb(t, nd, L*r.uniform(.55, .78), rr[-1]*r.uniform(.68, .9), lvl+1)
    limb(b, Vector((lean[0], lean[1], 1)).normalized(), h*.62, r0, 0)
    for k in range(6):              # roots
        a = k*1.05+r.uniform(-.2, .2); d = Vector((math.cos(a), math.sin(a), 0))
        T.tube([b+Vector((0, 0, .42))+d*r0*.7, b+d*r0*1.9+Vector((0, 0, .12)), b+d*r0*r.uniform(2.7, 3.6)+Vector((0, 0, -.03))], [r0*.42, r0*.27, .02], black, 5, .02, True, cols=[bark, black, black, black, black])
    colliders.append([(b.x+math.cos(a)*r0*1.5, b.y+math.sin(a)*r0*1.5) for a in [k*math.pi/4 for k in range(8)]])
    T.build(name)
def drawn_tree(name, base, limbs, seed):
    """Tree redrawn from its silhouette: limbs are (pixel points, start px, end px) on an upright plane."""
    T = Ink(seed); r = random.Random(seed); bark, dark, black = hexc("#806454"), hexc("#574439"), hexc("#30261f"); b = ground(*base); o = cam()
    def at(x, y, off=0): d = ray(x, y); t = (b[1]+off-o[1])/d[1]; return Vector((o[0]+d[0]*t, b[1]+off, o[2]+d[2]*t))
    for pts, w0, w1 in limbs:
        P = [at(x, y, r.uniform(-.12, .12)*(k > 0)) for k, (x, y) in enumerate(pts)]; Q = []
        for a, c in zip(P, P[1:]): Q += [a.lerp(c, u)+Vector((r.uniform(-1, 1), 0, r.uniform(-1, 1)))*.018 for u in (0, .5)]
        Q.append(P[-1]); n = len(Q); R0 = [max(.012, (w0+(w1-w0)*(k/(n-1))**.8)/170) for k in range(n)]; big = w0 > 26
        T.tube(Q, R0, black, 9 if big else 6, .02 if w0 > 10 else .010, True, cols=[dark, black, black, bark, dark, bark, black, black, black] if big else [black, dark, black, bark, black, black])
        if big:
            for k in range(7): a = r.uniform(-1.1, .9); T.stroke([q+Vector((math.sin(a)*w, -math.cos(a)*w, 0)) for q, w in zip(Q, R0)][r.randint(0, 2):], .015, .012, .6, gap=.18)
    colliders.append([(b[0]+math.cos(a)*.5, b[1]+math.sin(a)*.5) for a in [k*math.pi/4 for k in range(8)]]); T.build(name)
drawn_tree("TreeHero", (308, 330), [
 ([(318,338),(306,290),(296,240),(303,195),(322,152),(340,112)], 88, 46), ([(338,120),(322,75),(316,30),(318,-20),(300,-80)], 40, 24), ([(330,150),(366,112),(398,82),(436,62),(462,38),(486,8),(500,-30)], 34, 8),
 ([(436,62),(466,66),(494,92)], 11, 3), ([(466,66),(490,74),(512,88)], 7, 2), ([(462,38),(490,42),(516,30)], 8, 2), ([(318,72),(288,46),(262,30),(236,-10)], 20, 6), ([(276,40),(248,42),(222,28)], 9, 3), ([(322,60),(352,34),(372,6),(380,-40)], 18, 6), ([(352,34),(384,28),(412,6)], 9, 3), ([(398,82),(404,44),(420,10)], 10, 3),
 ([(316,-10),(360,-60),(420,-90)], 22, 5), ([(302,-70),(250,-120),(190,-140)], 20, 4), ([(304,-60),(330,-130),(390,-170)], 20, 4), ([(360,-60),(400,-120),(470,-140)], 14, 3),
 ([(300,300),(268,336),(238,352)], 30, 5), ([(318,300),(346,330),(384,342)], 30, 5), ([(310,310),(318,346),(330,362)], 26, 5)], 23)
tree("TreeBackL", 105, 118, 5, 3.6, .3, (-.1, .1), 3, .6)
tree("TreeBackR", 1555, 215, 14, 4.0, .28, (.3, .1), 3, .6)
tree("TreeBackR2", 1690, 120, 31, 3.8, .3, (.1, .1), 3, .5)

# ---------------------------------------------------------------- door (its own node: it sinks when opened)
D = Ink(9); a, b = ground(1034, 178), ground(1228, 178);  door_y = a[1]+.3; cx = (a[0]+b[0])/2; dw = b[0]-a[0]; N = 8
for k in range(N):
    x = -dw/2+dw*(k+.5)/N; h = 2.45-.62*(abs(k-(N-1)/2)/((N-1)/2))**2
    D.chunk((x, 0, 0), (dw/N*.97, .16, h), shade(WOOD, R.uniform(.85, 1.1)), 600+k, chops=1, chop=.05, tilt=.012, hull=.022, ink=.02, hatch=0, cracks=1)
    for j in range(3):
        zz = R.uniform(.3, h-.4); D.stroke([(x+R.uniform(-.06, .06), -.09, zz), (x+R.uniform(-.06, .06), -.09, zz+R.uniform(.15, .5))], .010, .006, .5)
for zz in (.30,):
    D.chunk((0, -.07, zz), (dw*.97, .1, .14), hexc("#4c4a4a"), 640+int(zz*10), chops=2, chop=.05, tilt=.01, hatch=0, cracks=0, hull=.02)
D.build("Door", None, (cx, a[1]+.3, 0))
G = Ink(10); y = -.17; zc = 1.0        # keyhole rune
G.quadstrip([(0, y, zc+.36), (.25, y, zc+.06), (.08, y, zc-.18), (.08, y, zc-.42), (0, y, zc-.5), (-.08, y, zc-.42), (-.08, y, zc-.18), (-.25, y, zc+.06)], .045, CYAN, (0, -1, 0), True)
G.mesh([(math.cos(k*math.pi/4)*.055, y, zc+.09+math.sin(k*math.pi/4)*.055) for k in range(8)], [list(range(8))], CYAN, hull=0, mat="glow")
G.mesh([(-.022, y, zc+.06), (-.034, y, zc-.08), (.034, y, zc-.08), (.022, y, zc+.06)], [[0, 1, 2, 3]], CYAN, hull=0, mat="glow")
G.build("DoorRune", bpy.data.objects["Door"])
G = Ink(11); y0 = -.32                 # light leaking round the frame
G.quadstrip([(-dw/2-.03, y0, .02), (dw/2+.03, y0, .02)], .05, CYAN)
for s in (-1, 1):
    for z0, z1 in ((.05, .45), (.52, .95), (1.02, 1.3)): G.quadstrip([(s*(dw/2-.03), y0+.04, z0), (s*(dw/2-.03), y0+.04, z1)], .04, CYAN, (0, -1, 0))
G.build("DoorLight", None, (cx, a[1]+.3, 0))

# ---------------------------------------------------------------- plate, conduit, node, push block
pc = ground(917, 345); nc = ground(1242, 333); nc = (nc[0], pc[1], 0)
def frame(I, c, ro, ri, z, col):
    V = [(c[0]+a*r, c[1]+b*r, z) for r in (ro, ri) for a, b in ((-1,-1),(1,-1),(1,1),(-1,1))]
    I.mesh(V, [[k, (k+1)%4, 4+(k+1)%4, 4+k] for k in range(4)], col, hull=0)
    for r in (ro, ri):
        q = [(c[0]+a*r, c[1]+b*r, z+.004) for a, b in ((-1,-1),(1,-1),(1,1),(-1,1),(-1,-1))]
        for u, v in zip(q, q[1:]): I.stroke([u, v], .026, .004, .1)
P = Ink(12); block(P, (*pc[:2], 0), (1.92, 1.92, .07), 700, coll=False, chops=0, tilt=0, cracks=0, hatch=0)
frame(P, pc, .955, .74, .074, shade(STONE, .82)); V = [(pc[0]+a*.74, pc[1]+b*.74, .073) for a, b in ((-1,-1),(1,-1),(1,1),(-1,1))]; P.mesh(V, [[0,1,2,3]], hexc("#2e2820"), hull=0)
block(P, (*nc[:2], 0), (.92, .92, .06), 701, coll=False, chops=0, tilt=0, cracks=0, hatch=0)
frame(P, nc, .455, .30, .064, shade(STONE, .85)); V = [(nc[0]+a*.30, nc[1]+b*.30, .063) for a, b in ((-1,-1),(1,-1),(1,1),(-1,1))]; P.mesh(V, [[0,1,2,3]], hexc("#3a2c18"), hull=0)
x0, x1 = pc[0]+.96, nc[0]-.46
P.mesh([(x0, pc[1]-.07, .012), (x1, pc[1]-.07, .012), (x1, pc[1]+.07, .012), (x0, pc[1]+.07, .012)], [[0,1,2,3]], hexc("#3a3022"), hull=0)
for s in (-1, 1): P.stroke([(x0, pc[1]+s*.075, .016), (x1, pc[1]+s*.075, .016)], .02, .004, .05)
P.build("Plates")
G = Ink(13); s = .60; G.quadstrip([(-s, -s, .085), (s, -s, .085), (s, s, .085), (-s, s, .085)], .055, GOLD, closed=True); G.build("GlowPlate", None, (*pc[:2], 0))
G = Ink(14); G.mesh([(x0, pc[1]-.026, .02), (x1, pc[1]-.026, .02), (x1, pc[1]+.026, .02), (x0, pc[1]+.026, .02)], [[0,1,2,3]], GOLD, hull=0, mat="glow"); G.build("GlowLine")
G = Ink(15); G.mesh([(.15, 0, .075), (0, .15, .075), (-.15, 0, .075), (0, -.15, .075)], [[0,1,2,3]], GOLD, hull=0, mat="glow"); G.build("GlowNode", None, (*nc[:2], 0))
B = Ink(16)
# the block is an octagonal prism with a bevelled foot, like the reference
def octa(w, c): return [(-w+c, -w), (w-c, -w), (w, -w+c), (w, w-c), (w-c, w), (-w+c, w), (-w, w-c), (-w, -w+c)]
lv = [(0, .50, .13), (.14, .565, .13), (1.02, .565, .13), (1.10, .555, .14)]
V = [(x, y, z) for z, w, c in lv for x, y in octa(w, c)]; F = [[i*8+k, i*8+(k+1)%8, i*8+8+(k+1)%8, i*8+8+k] for i in range(3) for k in range(8)]+[[24+k for k in range(8)], [7-k for k in range(8)]]
sc = hexc("#857a63"); B.mesh(V, F, [shade(sc, R.uniform(.82, .95)) for _ in range(24)]+[shade(sc, 1.05), sc], hull=.035)
VV = [Vector(v) for v in V]
for i in (1, 3):
    for k in range(8): B.stroke([VV[i*8+k], VV[i*8+(k+1)%8]], .026, .004, .1)
for k in range(8): B.stroke([VV[k], VV[8+k], VV[24+k]], .024, .004, .1)
f = -.572; t = 1.108
for pts, w in ([[(-.18, f, .14), (-.16, f, .5), (-.19, f, 1.02)], .016], [[(.55, -.1, t), (.2, -.14, t), (0, -.32, t), (-.2, -.46, t)], .02], [[(.36, f, .9), (.24, f, .62), (.3, f, .4), (.2, f, .16)], .014], [[(-.56, .15, t), (-.42, .05, t), (-.47, -.08, t)], .015]): B.stroke(pts, w, .006, .6)
for k in range(4): B.stroke([(.1+k*.06, -.35, t), (.28+k*.06, -.18, t)], .008, .003, .5)
for k in range(3): B.stroke([(-.42+k*.05, f, .25), (-.36+k*.05, f, .45)], .008, .003, .5)
B.build("PushBlock", None, (*pc[:2], .07))

# ---------------------------------------------------------------- collision (footprints extruded, Godot reads the suffix)
from scipy.spatial import ConvexHull
import numpy as np
for i, f in enumerate(colliders):
    f = np.array(f); h = f[ConvexHull(f).vertices]; n = len(h)
    me = bpy.data.meshes.new("c"); me.from_pydata([(x, y, z) for z in (-.5, 3) for x, y in h], [], [[k, (k+1)%n, n+(k+1)%n, n+k] for k in range(n)]+[[n-1-k for k in range(n)], [n+k for k in range(n)]])
    bpy.context.collection.objects.link(bpy.data.objects.new(f"Solid{i:03d}-convcolonly", me))

# ---------------------------------------------------------------- ivy: grown along paths drawn over the reference picture
remember([(-20, -20, 0), (20, -20, 0), (20, 20, 0), (-20, 20, 0)], [[0, 1, 2, 3]])
bvh = BVHTree.FromPolygons(*solid); O = Vector(cam()); ivy = []
paths = [ # pixel path, spread px, leaves
 ([(525,0),(590,60),(640,130),(660,175),(610,195)],34,120),([(690,0),(640,60)],25,30),
 ([(930,0),(900,60),(880,110)],22,55),([(1000,60),(1010,110),(990,150),(985,205)],15,60),
 ([(420,300),(480,310),(520,290),(440,335)],34,95),([(330,362),(370,365)],16,16),
 ([(95,480),(140,465),(175,480),(120,500)],20,26),([(285,515),(262,560),(280,600),(256,650),(265,700)],27,150),([(300,555),(360,555)],14,18),
 ([(225,765),(270,750),(330,765),(250,810),(290,840)],28,105),([(490,850),(500,890),(450,900)],22,36),
 ([(1290,215),(1330,240),(1350,290)],18,45),([(1345,150),(1385,180),(1400,230)],16,28),([(1520,240),(1490,270),(1465,320),(1440,365)],19,85),([(1385,382),(1400,378)],10,7),
 ([(1610,420),(1660,440),(1600,470),(1620,500)],22,60),([(1540,530),(1525,520)],10,8),([(1620,370),(1672,380)],20,24),
 ([(1390,880),(1420,900),(1400,930)],18,34),([(1500,910),(1520,900)],14,12)]
for pts, sp, n in paths:
    seg = [math.dist(a, b) for a, b in zip(pts, pts[1:])]
    for _ in range(int(n*3.2)):
        t = R.uniform(0, sum(seg)); k = 0
        while t > seg[k] and k < len(seg)-1: t -= seg[k]; k += 1
        a, b = pts[k], pts[k+1]; u = t/seg[k]
        d = Vector(ray(a[0]+(b[0]-a[0])*u+R.gauss(0, sp*.6), a[1]+(b[1]-a[1])*u+R.gauss(0, sp*.6)))
        h, nn, _, _ = bvh.ray_cast(O, d)
        if h is None: continue
        if nn.dot(d) > 0: nn = -nn
        nn = (nn*1.0-d*.55+Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1)))*.16).normalized()
        p = h+nn*R.uniform(.03, .11); size = R.uniform(.19, .31)
        if any((p.x-q[0])**2+(p.z-q[1])**2+(p.y+q[2])**2 < (.52*(size+q[6])/2*1.1)**2 for q in ivy): continue
        ivy.append([round(v, 3) for v in (p.x, p.z, -p.y, nn.x, nn.z, -nn.y, size, R.uniform(-.9, .9), R.random())])
export(os.path.join(OUT, "courtyard.glb"))
perches = []
for x, y in [(120, 612), (222, 395), (672, 48), (1655, 520), (455, 668), (520, 700)]:
    h, nn, _, _ = bvh.ray_cast(O, Vector(ray(x, y))); print("perch", x, y, h and tuple(round(v, 2) for v in h), nn and round(abs(nn.z), 2)); perches.append(h)
g = lambda p: [round(p[0], 3), round(p[2] if len(p) > 2 else 0, 3), round(-p[1], 3)]
json.dump({"ivy": ivy, "perches": [g(p) for p in perches], "flame": g(flame), "plate": g(pc), "node": g(nc), "door": g((cx, door_y, 0)),
   "hero": g(ground(836, 760)), "beasts": [g(ground(1195, 548)), g(ground(1368, 640))], "door_w": dw,
   "shadow": [g(ground(*p)) for p in json.load(open(os.path.join(HERE, "../paint/tree_shadow.json")))],
   "leaves": [g(ground(x, y)) for x, y in [(715,213),(652,230),(662,265),(583,373),(624,362),(603,395),(662,383),(643,411),(613,422),(1397,415),(1432,433),(1130,606),(1175,618),(1137,641),(1090,660),(1562,585),(440,840),(470,820),(310,687),(545,857),(753,70),(818,97),(755,108),(320,513),(1310,268),(1330,238),(555,303)]],
   "grass": [g(ground(x, y)) for x, y in [(540,185),(570,180),(430,140),(350,632),(405,632),(1190,680),(1225,688),(1480,500),(1510,520),(1485,620),(1200,825),(550,930),(460,150),(600,170),(330,425),(1130,850)]]},
   open(os.path.join(OUT, "courtyard.json"), "w"))
print("OK ivy", len(ivy), "colliders", len(colliders))
