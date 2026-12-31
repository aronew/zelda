"""What stands about in the stone places and tells what they were for: statues, a fallen bell, the great hearth, the wall of names, graves, market stalls.
P.SETS lists them as (name, x, z, ...); every function here places one."""
import math
from inkkit import *
from field import kit, WOOD, WOODL, WOODD
BRONZE, BRONZED, IRON, CLOTH = hexc("#7d6a4c"), hexc("#54462f"), hexc("#4a4440"), (hexc("#6e2f30"), hexc("#7a6238"), hexc("#4d5148")); PALE, SOOT, WAX = hexc("#a89d86"), hexc("#25201d"), hexc("#b3a78c")

def build(A):
    R, ink, block, coll, remember = A.R, A.ink, A.block, A.colliders, A.remember; STONE, DARK = A.STONE, A.DARK; beam, post, rope, straws, barrel, wheel, cart = kit(A)
    def ground_box(x, y, w, d): coll.append([(x-w, y-d), (x+w, y-d), (x+w, y+d), (x-w, y+d)])
    def ring(x, y, r, n=10): coll.append([(x+math.cos(k*2*math.pi/n)*r, y+math.sin(k*2*math.pi/n)*r) for k in range(n)])
    def crate(x, z, s):
        y = -z; yaw = R.uniform(-.35, .35); block(x, y, 0, (s, s*.92, s*.86), shade(WOOD, R.uniform(.88, 1.08)), coll=True, chops=1, chop=.08, tilt=.02, yaw=yaw, hatch=1, cracks=0, ink=.02); c, q = math.cos(yaw), math.sin(yaw); W = lambda u, v, h: (x+c*u-q*v, y+q*u+c*v, h)
        for h in (.30, .60): ink(x, y).stroke([W(-s/2, -s*.462, h*s), W(s/2, -s*.462, h*s)], .014, .002, .1)
        for u in (-.17, .17): ink(x, y).stroke([W(u*s, -s*.45, s*.862), W(u*s, s*.45, s*.862)], .014, .002, .1)
        for a, b in (((-s*.46, .06), (s*.46, .80*s)),): ink(x, y).stroke([W(a[0], -s*.468, a[1]), W(b[0], -s*.468, b[1])], .045, .002, .05, color=shade(WOODD, .9))
    def masonry(pts, h):
        """A wall in courses, its top broken away."""
        for a, b in zip(pts, pts[1:]):
            a, b = (a[0], -a[1]), (b[0], -b[1]); L = math.dist(a, b); yaw = math.atan2(b[1]-a[1], b[0]-a[0]); n = max(1, round(L/1.05)); rows = max(1, round(h/.52)); hh = h/rows; top = [R.uniform(.55, 1.12)*h for _ in range(n+2)]
            for j in range(rows):
                o = .5*(j % 2)
                for i in range(n+(j % 2)):
                    u0, u1 = max(0, (i-o)/n), min(1, (i+1-o)/n)
                    if (j+.5)*hh > top[i] or u1-u0 < .02: continue
                    u = (u0+u1)/2; block(a[0]+(b[0]-a[0])*u, a[1]+(b[1]-a[1])*u, j*hh, (L*(u1-u0)*.985, .55*R.uniform(.92, 1.08), hh*1.0), shade(STONE, R.uniform(.86, 1.04)), chops=2, chop=.12, tilt=.02, yaw=yaw+R.uniform(-.02, .02), hatch=1, cracks=.5)
            nx, ny = -math.sin(yaw)*.3, math.cos(yaw)*.3; coll.append([(a[0]+nx, a[1]+ny), (b[0]+nx, b[1]+ny), (b[0]-nx, b[1]-ny), (a[0]-nx, a[1]-ny)])
    def candles(x, z, n):
        y = -z; I = ink(x, y)
        for k in range(n): a, q = R.uniform(0, 6.28), R.uniform(.05, .42); u, v, h = x+math.cos(a)*q, y+math.sin(a)*q*.7, R.uniform(.08, .26); I.tube([(u, v, 0), (u, v, .02), (u+R.uniform(-.01, .01), v, h)], [.075, .042, .036], shade(WAX, R.uniform(.8, 1.0)), 6, .014, False); I.stroke([(u, v, h), (u+.01, v, h+.05)], .016, 0, .2)
    def lantern(x, y, z, s=1.0, tilt=0.0):
        I = ink(x, y); X = Matrix.Translation((x, y, z)) @ Matrix.Rotation(tilt, 4, 'Y'); q = lambda *p: X @ Vector([v*s for v in p])
        I.tube([q(0, 0, 0), q(0, 0, .05)], [.13*s, .12*s], IRON, 6, .016, False); I.tube([q(0, 0, .05), q(0, 0, .25)], [.085*s, .085*s], SOOT, 6, .0, False); I.tube([q(0, 0, .25), q(0, 0, .30), q(0, 0, .38)], [.14*s, .12*s, .03*s], IRON, 6, .016, False)
        for k in range(6): a = (k+.5)*math.pi/3; I.tube([q(math.cos(a)*.11, math.sin(a)*.11, .04), q(math.cos(a)*.11, math.sin(a)*.11, .27)], [.014*s]*2, IRON, 4, .010, False)
    def cairn(x, z, lit):
        y = -z; h = 0; w = R.uniform(.72, .95); n = R.randint(3, 4)
        for k in range(n): t = R.uniform(.17, .25); block(x+R.uniform(-.06, .06), y+R.uniform(-.05, .05), h, (w*R.uniform(.85, 1.1), w*.86, t), shade(STONE if k % 2 else DARK, R.uniform(.9, 1.1)), chops=5, chop=.30, tilt=.06, yaw=R.uniform(-.6, .6), hatch=1, cracks=.5); h += t*.94; w *= .78
        if lit: lantern(x, y, h, 1.0, R.uniform(-.2, .2))
        else: lantern(x+.6, y-.35, .10, 1.0, 1.45)
        ring(x, y, .46, 7)
    def bell(x, z):
        """The great bell, fallen on its side with its mouth to the camera's left, sunk a little into the paving."""
        y = -z; I = ink(x, y); X = Matrix.Translation((x, y, 1.18)) @ Matrix.Rotation(-.42, 4, 'Z') @ Matrix.Rotation(1.30, 4, 'Y') @ Matrix.Translation((0, 0, -1.3)); n = 20; prof = [(0, 1.62), (.10, 1.66), (.30, 1.44), (.75, 1.18), (1.35, 1.02), (1.90, .92), (2.20, .70), (2.36, .34)]
        V = [X @ Vector((math.cos(k*2*math.pi/n)*r, math.sin(k*2*math.pi/n)*r, z_)) for z_, r in prof for k in range(n)]; F, C = [], []
        for j in range(len(prof)-1):
            for k in range(n):
                if j < 3 and k in (6, 7) and not (j == 2 and k == 6): continue            # a piece is broken out of the lip
                F.append([j*n+k, j*n+(k+1) % n, (j+1)*n+(k+1) % n, (j+1)*n+k]); C.append(shade(BRONZE if j not in (0, 6) else BRONZED, (1.08, 1.0, .92, .80, .70, .80, .92, 1.0)[int(k/n*8)]*R.uniform(.97, 1.03)))
        F.append([(len(prof)-1)*n+k for k in range(n)]); C.append(BRONZED); I.mesh(V, F, C, False, .045)
        q = [X @ Vector((math.cos(k*2*math.pi/n)*r, math.sin(k*2*math.pi/n)*r, z_)) for z_, r in ((.02, 1.60), (.5, 1.2), (1.8, .8)) for k in range(n)]; I.mesh(q, [[j*n+(k+1) % n, j*n+k, (j+1)*n+k, (j+1)*n+(k+1) % n] for j in range(2) for k in range(n)]+[[2*n+k for k in range(n)]], SOOT, hull=0)
        for z_, r in ((.34, 1.43), (.50, 1.34), (1.62, .985), (1.78, .955)): I.stroke([X @ Vector((math.cos(a)*r*1.012, math.sin(a)*r*1.012, z_)) for a in [k*math.pi/14 for k in range(29)]], .030, .004, .02)
        I.stroke([X @ Vector((math.cos(a)*r*1.02, math.sin(a)*r*1.02, z_)) for z_, r, a in ((.30, 1.45, 2.42), (.55, 1.32, 2.55), (.85, 1.15, 2.40), (1.2, 1.06, 2.58), (1.55, 1.0, 2.44))], .05, .01, .5)
        I.tube([X @ Vector(p) for p in ((0, 0, 1.6), (.25, 0, .5), (.45, .1, -.25))], [.07, .08, .10], IRON, 6, .025, False); I.ball(X @ Vector((.5, .1, -.42)), .26, IRON, 8, 6, .03)
        I.tube([X @ Vector(p) for p in ((0, -.3, 2.3), (0, -.2, 2.72), (0, .2, 2.72), (0, .3, 2.3))], [.12]*4, BRONZED, 6, .03)
        for k in range(7): a = k*.9; block(x+math.cos(a)*2.0+R.uniform(-.2, .2), y+math.sin(a)*1.5, 0, (R.uniform(.3, .6), R.uniform(.3, .5), R.uniform(.14, .3)), shade(STONE, R.uniform(.8, 1.0)), chops=5, chop=.35, tilt=.12, yaw=R.uniform(0, 3), hatch=0, cracks=0)
        for k in range(9): a = R.uniform(0, 6.28); u = R.uniform(1.3, 1.7); A.draw([(x+math.cos(a)*u, y+math.sin(a)*u*.8), (x+math.cos(a+.1)*(u+.5), y+math.sin(a+.1)*(u+.5)*.8), (x+math.cos(a-.05)*(u+1.1), y+math.sin(a-.05)*(u+1.1)*.8)], .03, 0, .02, .8)
        coll.append([(x+a, y+b) for a, b in ((-1.7, -1.5), (.6, -1.35), (1.5, -.7), (1.6, .5), (.8, 1.3), (-1.0, 1.55), (-1.9, .8))])
    def hearth(x, z):
        """The great hearth of the crossing: a stepped bowl, cold."""
        y = -z
        for r, n, w, h, col in ((2.35, 18, .72, .22, DARK), (1.86, 15, .66, .52, STONE), (1.42, 12, .50, .82, STONE)):
            for k in range(n):
                a = 2*math.pi*(k+.5*(r < 2))/n
                if r < 1.5 and k == 8: continue
                block(x+math.cos(a)*r, y+math.sin(a)*r, 0, (2*math.pi*r/n*1.0, w, h*R.uniform(.94, 1.05)), shade(col, R.uniform(.9, 1.06)), chops=3, chop=.14, tilt=.03, yaw=a+math.pi/2, hatch=1, cracks=.6)
        I = ink(x, y); I.mesh([(x+math.cos(k*math.pi/8)*1.3, y+math.sin(k*math.pi/8)*1.3, .46) for k in range(16)], [list(range(16))], SOOT, hull=0)
        for k in range(26): a, q = R.uniform(0, 6.28), R.uniform(0, 1.05); block(x+math.cos(a)*q, y+math.sin(a)*q, .44, (R.uniform(.12, .3), R.uniform(.1, .22), R.uniform(.05, .16)), shade(hexc("#4b4642"), R.uniform(.7, 1.3)), chops=4, chop=.3, tilt=.2, yaw=R.uniform(0, 3), hatch=0, cracks=0, ink=.012)
        for a0, l in ((.4, 1.5), (1.9, 1.3), (3.3, 1.6), (4.6, 1.2)): c, s = math.cos(a0), math.sin(a0); I.tube([(x+c*l*.7, y+s*l*.7, .62), (x+c*.2, y+s*.2, .78), (x-c*.5, y-s*.5, .56)], [.13, .12, .07], hexc("#2c2522"), 6, .024, False, cols=[hexc("#453a34"), hexc("#2c2522"), SOOT])
        ring(x, y, 2.62, 14)
    def names(x0, x1, z):
        """A long wall scratched full of names."""
        y = -z; n = round((x1-x0)/1.3); w = (x1-x0)/n
        for i in range(n):
            x = x0+(i+.5)*w; h = 2.35*(1-.16*abs(math.sin(i*2.3))) if i not in (n-2,) else 1.45; block(x, y, 0, (w*1.0, .62, h*.52), shade(STONE, R.uniform(.94, 1.04)), chops=2, chop=.08, tilt=.012, hatch=0, cracks=.4); block(x+R.uniform(-.03, .03), y, h*.52, (w*.99, .60, h*.48), shade(STONE, R.uniform(.96, 1.08)), chops=4, chop=.16, tilt=.02, hatch=0, cracks=.4)
            I = ink(x, y)
            for r in range(int((h-.42)/.17)):
                zz = .28+r*.17; u = x-w/2+.10+R.uniform(0, .08)
                while u < x+w/2-.16:
                    m = R.randint(3, 7)                                       # one name: a few quick strokes
                    if u+m*.05 > x+w/2-.06: break
                    c = shade(PALE, R.uniform(.72, 1.0)) if R.random() < .8 else INK
                    for k in range(m): I.stroke([(u, y-.325, zz+R.uniform(-.01, .01)), (u+R.uniform(-.02, .035), y-.325, zz+R.choice((.05, .07, .10)))], .013, .002, .3, color=c); u += .048
                    if R.random() < .5: I.stroke([(u-m*.048, y-.326, zz+.05), (u-.03, y-.326, zz+.05+R.uniform(-.02, .02))], .010, .003, .3, color=c)
                    u += R.uniform(.07, .16)
            if i == n//2:                                                    # the one that was scratched out
                for k in range(9): I.stroke([(x-.30+R.uniform(-.05, .05), y-.335, 1.02+R.uniform(-.07, .07)), (x+.30+R.uniform(-.05, .05), y-.335, 1.02+R.uniform(-.07, .07))], .024, .006, .3, color=PALE if k % 3 else hexc("#8a3036"))
        coll.append([(x0, y-.34), (x1, y-.34), (x1, y+.34), (x0, y+.34)])
    def statue(x, z):
        """A lamplighter in stone, the lantern arm raised, twice as tall as the hero."""
        y = -z; block(x, y, 0, (1.75, 1.6, .26), shade(DARK, 1.1), chops=3, chop=.12, tilt=.02); block(x, y, .26, (1.35, 1.2, .56), STONE, chops=3, chop=.12, tilt=.015); I = ink(x, y); c = shade(STONE, 1.08); d = shade(STONE, .8); m = hexc("#5f6048"); fold = [c, d, c, m, d, c, c, d, c]
        q = lambda u, v, w: (x+u, y+v, .80+w); I.tube([q(0, 0, 0), q(.02, -.02, .55), q(0, 0, 1.15), q(0, .02, 1.55), q(0, .03, 1.78)], [(.52, .44), (.42, .36), (.34, .28), (.36, .25), (.15, .14)], c, 9, .04, False, cols=fold)
        I.ball(q(0, -.02, 1.98), (.20, .21, .23), c, 9, 7, .035); I.tube([q(0, .06, 1.84), q(0, .10, 2.04), q(0, .06, 2.24), q(0, -.03, 2.30)], [(.27, .22), (.27, .23), (.19, .18), (.04, .04)], d, 9, .035, False, cols=[c, d, m, d, c, c, d, c, c])
        I.tube([q(.30, 0, 1.55), q(.58, -.10, 1.82), q(.70, -.18, 2.30)], [.13, .11, .085], c, 7, .035, False, cols=[c, d, c, d]); lantern(x+.72, y-.22, .80+2.22-.62, 1.5); I.tube([q(.72, -.2, 2.30), q(.72, -.22, 2.12)], [.03, .03], IRON, 5, .02)
        I.tube([q(-.30, 0, 1.52), q(-.46, -.05, 1.20), q(-.44, -.12, .98)], [.13, .11, .10], c, 7, .035, False, cols=[c, d, c]); I.tube([q(-.05, .14, 1.62), q(.1, .30, 1.2), q(.12, .36, .5), q(.05, .30, .05)], [(.36, .06), (.42, .07), (.46, .07), (.44, .06)], d, 7, .035, False, cols=[d, m, d, shade(d, .85)])
        for u in (-.24, -.05, .16): I.stroke([q(u, -.37, 1.1), q(u*1.2, -.41, .6), q(u*1.5, -.45, .04)], .024, .01, .5, gap=.15)
        I.stroke([q(-.09, -.225, 1.93), q(.10, -.225, 1.98)], .02, .01, .4); I.stroke([q(-.07, -.23, 2.03), q(.08, -.22, 1.90)], .016, .01, .4); ground_box(x, y, .88, .8)
    def gate(x, z, h):
        """One side of a gate across the road, the arch above it gone."""
        y = -z; block(x, y, 0, (1.25, 1.0, .4), shade(STONE, .95), coll=True, chops=3, chop=.12); n = round((h-.4)/.62)
        for k in range(n): block(x+R.uniform(-.03, .03), y, .4+k*.62, (1.0, .86, .63), shade(STONE, R.uniform(.92, 1.05)), chops=2, chop=.12, tilt=.02)
        block(x+.02, y, .4+n*.62, (1.2, 1.05, .3), shade(STONE, 1.05), chops=5, chop=.25, tilt=.05)
        for z_ in (.9, 1.5): block(x-.53, y-.1, z_, (.10, .34, .12), IRON, chops=0, tilt=0, hatch=0, cracks=0)
    def banner(x, z, h, c):
        y = -z; I = ink(x, y); post(x, y, h, .13, -.05); beam((x-.42, y-.08, h-.14), (x+.42, y-.08, h-.10), .045, WOODL, .018); col = CLOTH[c]; n = 5; rows = 5; L = h*.58
        P_ = [[(x-.36+.72*i/(n-1), y-.12-.05*math.sin(i*1.9+j*.8), h-.14-L*j/(rows-1)*(1 if j < rows-1 else (.72, 1.0, .80, 1.06, .66)[i])) for i in range(n)] for j in range(rows)]; V = [p for r in P_ for p in r]
        F = [[j*n+i, (j+1)*n+i, (j+1)*n+i+1, j*n+i+1] for j in range(rows-1) for i in range(n-1)]; I.mesh(V, F, [shade(col, .88+.22*((i+j) % 2 == 0)) for j in range(rows-1) for i in range(n-1)], hull=0); I.mesh([(a, b+.02, z_) for a, b, z_ in V], [f[::-1] for f in F], shade(col, .55), hull=0)
        I.stroke([P_[j][0] for j in range(rows)], .028, .003, .1); I.stroke([P_[j][-1] for j in range(rows)], .028, .003, .1); I.stroke(P_[-1], .028, .004, .1); I.stroke(P_[0], .024, .002, .1)
        cx, cz = x, h-.14-L*.42; I.stroke([(cx+math.cos(a)*.17, y-.185, cz+math.sin(a)*.17) for a in [k*math.pi/6 for k in range(13)]], .030, .003, .02, color=PALE); I.stroke([(cx, y-.185, cz-.09), (cx-.05, y-.185, cz), (cx+.02, y-.185, cz+.10)], .04, .002, .5, color=PALE); ground_box(x, y, .14, .14)
    def stall(x, z, c):
        """A market stall: a counter under a torn awning."""
        y = -z; I = ink(x, y); w = 1.25
        for u in (-w, w): post(x+u, y+.55, 1.95, .13, -.05); post(x+u, y-.55, 1.55, .12, -.05)
        beam((x-w-.1, y+.55, 1.92), (x+w+.1, y+.55, 1.95), .05, WOOD, .02); beam((x-w-.1, y-.55, 1.52), (x+w+.1, y-.55, 1.50), .05, WOOD, .02); n, m = 9, 4; hole = {(R.randrange(1, 7), 1), (R.randrange(1, 7), 2)}
        V = [(x-w-.12+(2*w+.24)*i/(n-1), y+.66-1.42*j/(m-1), 2.0-.50*j/(m-1)-.09*math.sin(math.pi*i/(n-1))-.05*math.sin(i*2.1+j)) for j in range(m) for i in range(n)]; F = [[j*n+i, (j+1)*n+i, (j+1)*n+i+1, j*n+i+1] for j in range(m-1) for i in range(n-1) if (i, j) not in hole]
        C = [shade(CLOTH[c] if i % 2 else PALE, (.84 if i % 2 else .64)*R.uniform(.93, 1.05)) for j in range(m-1) for i in range(n-1) if (i, j) not in hole]; I.mesh(V, F, C, hull=0); I.mesh([(a, b, h-.02) for a, b, h in V], [f[::-1] for f in F], shade(CLOTH[c], .45), hull=0)
        for i in range(n-1): a, b = V[(m-1)*n+i], V[(m-1)*n+i+1]; d = R.uniform(.12, .30); q = [a, b, (b[0]-.02, b[1]-.01, b[2]-d*.7), ((a[0]+b[0])/2, a[1]-.01, a[2]-d), (a[0]+.02, a[1]-.01, a[2]-d*.7)]; I.mesh(q, [[0, 4, 3, 2, 1]], shade(CLOTH[c] if i % 2 else PALE, .80 if i % 2 else .64), hull=0); I.stroke([q[0], q[4], q[3], q[2], q[1]], .022, .002, .05)
        for e in ([V[i] for i in range(n)], [V[j*n] for j in range(m)], [V[j*n+n-1] for j in range(m)], [V[(m-1)*n+i] for i in range(n)]): I.stroke(e, .028, .003, .05)
        for i, j in hole: k = j*n+i; I.stroke([V[k], V[k+1], V[k+n+1], V[k+n], V[k]], .022, .012, .05)
        for i in range(2, n-1, 2): I.stroke([V[j*n+i] for j in range(m)], .012, .003, .1)
        block(x, y-.1, 0, (2*w-.1, .62, .66), shade(WOOD, .92), chops=1, chop=.08, tilt=.015, hatch=1); block(x, y-.12, .66, (2*w+.1, .78, .09), WOODL, chops=1, chop=.08, tilt=.015, hatch=2, cracks=1)
        for k in range(5): u = x-w+.3+k*.48+R.uniform(-.1, .1); (I.tube([(u, y-.2, .75), (u, y-.2, .98)], [.05, .04], shade(WAX, R.uniform(.8, 1)), 6, .014, False) if c == 1 or k % 2 else block(u, y-.12, .75, (.28, .24, .16), shade(WOOD, R.uniform(.8, 1.1)), chops=2, chop=.2, tilt=.06, yaw=R.uniform(-.4, .4), hatch=0, cracks=0, ink=.014))
        ground_box(x, y-.0, w+.12, .68)
    def bench(x, z):
        """The lamp maker's table."""
        y = -z; block(x, y, .62, (2.3, .8, .10), WOODL, chops=1, chop=.08, tilt=.015, hatch=2, cracks=1)
        for u in (-1, 1): post(x+u, y-.28, .64, .12, 0); post(x+u, y+.28, .64, .12, 0)
        lantern(x-.75, y-.05, .72, .9); lantern(x-.35, y+.12, .72, .7, .1); lantern(x+.80, y-.02, .78, .9, 1.4); block(x+.2, y-.1, .72, (.5, .36, .05), PALE, chops=2, chop=.2, tilt=.02, yaw=.2, hatch=1, cracks=0, ink=.012); ink(x, y).tube([(x+.45, y-.22, .75), (x+.62, y+.05, .76)], [.025, .02], WOODD, 5, .012); candles_at(x-.05, y+.18, .72); ground_box(x, y, 1.2, .46)
    def candles_at(x, y, z): ink(x, y).tube([(x, y, z), (x, y, z+.16)], [.045, .04], WAX, 6, .012, False)
    def cage(x, z):
        """Hung out for signals once: an iron basket on a crooked arm."""
        y = -z; I = ink(x, y); block(x, y, 0, (.62, .6, .3), shade(STONE, .9), coll=True, chops=3, chop=.14); post(x, y, 3.0, .17, .1); beam((x-.1, y, 2.86), (x+.95, y-.12, 2.96), .06, WOOD, .02); beam((x+.02, y, 2.2), (x+.55, y-.06, 2.9), .045, WOODD, .018); cx, cy = x+.86, y-.12; I.tube([(cx, cy, 2.92), (cx, cy, 2.42)], [.018]*2, IRON, 4, .012)
        for r, h in ((.12, 2.40), (.30, 2.22), (.33, 1.86), (.26, 1.60)): I.tube([(cx+math.cos(k*math.pi/6)*r, cy+math.sin(k*math.pi/6)*r, h) for k in range(13)], [.020]*13, IRON, 4, .012)
        for k in range(8): a = k*math.pi/4; I.tube([(cx+math.cos(a)*r, cy+math.sin(a)*r, h) for r, h in ((.05, 2.44), (.24, 2.32), (.32, 2.05), (.32, 1.82), (.22, 1.58), (.02, 1.54))], [.016]*6, IRON, 4, .011)
        for k in range(5): block(cx+R.uniform(-.12, .12), cy+R.uniform(-.1, .1), 1.60, (.16, .13, .12), SOOT, chops=3, chop=.3, tilt=.2, yaw=R.uniform(0, 3), hatch=0, cracks=0, ink=.01)
    def gibbet(x, z, side, who):
        """A crooked post by the graves and a cage on its chain. who: 0 nobody any more, 1 somebody still sits in it, 2 it has fallen."""
        y = -z; I = ink(x, y); block(x, y, 0, (.80, .74, .34), shade(STONE, .78), coll=True, chops=4, chop=.18, tilt=.04); dark = hexc("#2a221f")
        P_ = [(x, y, .1), (x-.05*side, y+.02, 1.1), (x+.04*side, y+.04, 2.2), (x-.02*side, y+.02, 3.25), (x+.10*side, y, 3.62)]; I.tube(P_, [.15, .13, .125, .11, .07], dark, 7, .03, False); I.tube([(x-.05*side, y+.02, 3.18), (x+.55*side, y-.06, 3.42), (x+1.20*side, y-.14, 3.30)], [.085, .075, .05], dark, 6, .026, False); I.tube([(x+.02*side, y+.02, 2.45), (x+.62*side, y-.05, 3.36)], [.055, .045], dark, 5, .02, False)
        for k in range(5): I.stroke([(x-.10+.05*k, y-.14, .5+.5*k), (x-.06+.04*k, y-.14, 1.0+.5*k)], .016, .003, .3)
        cx, cy = (x+1.08*side, y-.16) if who != 2 else (x+1.15*side, y-.55); low = .62 if who != 2 else -.14; top = low+1.62; lean = Matrix.Translation((cx, cy, 0)) if who != 2 else Matrix.Translation((cx, cy, .30)) @ Matrix.Rotation(1.18*side, 4, 'Y'); q = lambda a, r, h: lean @ Vector((math.cos(a)*r, math.sin(a)*r, h))
        prof = ((low, .05), (low+.05, .24), (low+.38, .40), (low+.90, .41), (low+1.30, .28), (top, .04))
        for k in range(9): a = k*math.tau/9; I.tube([q(a, r, h) for h, r in prof], [.021]*6, IRON, 4, .013, False)
        for h, r in ((low+.06, .25), (low+.40, .405), (low+.90, .415), (low+1.30, .285)): I.tube([q(k*math.tau/14, r, h) for k in range(15)], [.026]*15, IRON, 4, .013)
        if who != 2:
            z_ = top
            while z_ < 3.24: I.tube([(cx, cy, z_), (cx+.03, cy, z_+.07), (cx, cy, z_+.14)], [.016]*3, IRON, 4, .010, False); I.tube([(cx, cy, z_), (cx-.03, cy, z_+.07), (cx, cy, z_+.14)], [.016]*3, IRON, 4, .010, False); z_ += .125
        else: ground_box(cx+.55*side, cy, .62, .34)
        if who == 1:                                                     # knees up, head down
            rag = hexc("#3b2a2a"); I.tube([q(0, 0, low+.08), q(0, .02, low+.42), q(0, .03, low+.78), q(0, .02, low+.92)], [(.27, .24), (.25, .21), (.20, .16), (.08, .07)], rag, 8, .024, False, cols=[rag, shade(rag, .7), shade(rag, 1.2)]*3)
            skull = lean @ Vector((.03*side, -.12, low+1.0)); I.ball(skull, .135, PALE, 8, 6, .022)
            for u in (-.05, .05): I.stroke([(skull.x+u, skull.y-.125, skull.z+.02), (skull.x+u+.012, skull.y-.125, skull.z-.02)], .042, .002, .0)
            I.tube([q(-1.0, .20, low+.72), q(-1.1, .42, low+.55), q(-1.15, .47, low+.22)], [.045, .036, .026], PALE, 5, .014, False)
        for k in range(4): u = cx+R.uniform(-.22, .22); I.mesh([(u-.05, cy-.2, low+.12), (u+.06, cy-.2, low+.12), (u+R.uniform(-.02, .03), cy-.22, low-R.uniform(.12, .36))], [[0, 2, 1]], hexc("#4a2a2c"), hull=0) if who == 1 else None
    def shut(x, z):
        """The door that was closed on the people outside: iron bands, no handle, and the marks of hands."""
        y = -z; masonry([(x-4.4, z), (x-1.5, z)], 2.5); masonry([(x+1.5, z), (x+4.4, z)], 2.2); I = ink(x, y)
        for s in (-1, 1):
            for k in range(6): block(x+s*1.42, y, k*.5, (.62, .78, .51), shade(STONE, R.uniform(.98, 1.1)), chops=2, chop=.12, tilt=.02, hatch=1)
            for k in range(3): block(x+s*(.19+.38*k), y-.02, 0, (.375, .20, 2.72+R.uniform(-.05, .05)), shade(WOOD, R.uniform(.78, .98)), chops=1, chop=.05, tilt=.01, hatch=0, cracks=1)
        block(x, y, 3.0, (3.7, .84, .42), shade(STONE, 1.06), chops=4, chop=.14, tilt=.02)
        for h in (.42, 1.36, 2.28): block(x, y-.13, h, (2.24, .07, .19), IRON, chops=1, chop=.1, tilt=.01, hatch=0, cracks=0)
        for h in (.51, 1.45, 2.37):
            for k in range(7): I.ball((x-.99+.33*k, y-.18, h), .034, shade(IRON, 1.4), 5, 4, .010)
        for k in range(30): u, h, l = R.uniform(-.95, .95), R.uniform(.62, 1.9), R.uniform(.10, .26); I.stroke([(x+u, y-.125, h+l), (x+u+R.uniform(-.03, .03), y-.125, h)], .013, .002, .3, color=shade(PALE, R.uniform(.7, 1)))
        for u, h in ((-.6, 1.05), (.25, .95), (.62, 1.18), (-.2, 1.72)):       # hands
            for k in range(4): I.stroke([(x+u+.045*k, y-.128, h+.02), (x+u+.05*k+(k-1.5)*.012, y-.128, h+.15-.02*abs(k-1.5))], .028, .002, .2, color=hexc("#8a3036"))
            I.stroke([(x+u-.02, y-.128, h-.03), (x+u+.16, y-.128, h-.03)], .085, .003, .2, color=hexc("#8a3036"))
        ground_box(x, y, 1.75, .42)
    def grave(x, z, kind, lean):
        """A stone for somebody: 0 round at the top, 1 broken off, 2 a tall post, 3 two that lean on each other. Nothing is written on them that can still be read."""
        y = -z; I = ink(x, y); col = shade(STONE, R.uniform(.80, .98)); w, h, d = R.uniform(.78, .98), R.uniform(1.15, 1.5), .26; yaw = R.uniform(-.22, .22)
        def slab(cx, cy, w, h, tilt, top, back=.06):
            X = Matrix.Translation((cx, cy, -.08)) @ Matrix.Rotation(yaw, 4, 'Z') @ Matrix.Rotation(tilt, 4, 'Y') @ Matrix.Rotation(-back, 4, 'X')
            if top == "round": o = [(-w/2, 0), (-w/2*1.02, h*.66)]+[(-math.cos(a)*w/2*(1.02 if a < 1 else 1), h*.66+math.sin(a)*h*.34) for a in [k*math.pi/8 for k in range(1, 8)]]+[(w/2*1.02, h*.66), (w/2, 0)]
            elif top == "broken": o = [(-w/2, 0), (-w/2*1.02, h*.78), (-w*.30, h*.66), (-w*.12, h*.70), (w*.06, h*.46), (w*.24, h*.50), (w/2*1.0, h*.34), (w/2, 0)]
            else: o = [(-w/2, 0), (-w/2*.86, h*.86), (0, h), (w/2*.86, h*.86), (w/2, 0)]
            o = [(u+R.uniform(-.02, .02), v+(R.uniform(-.02, .02) if v > 0 else 0)) for u, v in o]; n = len(o); V = [X @ Vector((u, s, v)) for s in (-d/2, d/2) for u, v in o]
            I.mesh(V, [list(range(n-1, -1, -1))]+[list(range(n, 2*n))]+[[k, (k+1) % n, n+(k+1) % n, n+k] for k in range(n)], [col, shade(col, .6)]+[shade(col, 1.12 if .15 < k/n < .8 else .62) for k in range(n)], False, .034)
            f = lambda u, v: X @ Vector((u, -d/2-.012, v)); m = h*(.62 if top != "broken" else .40)
            for k in range(R.randint(2, 4)):                      # what the weather has left of a name
                v = m-.14*k; u = -w*.30
                while u < w*.28: l = R.uniform(.04, .13); I.stroke([f(u, v), f(min(u+l, w*.32), v+R.uniform(-.02, .02))], .014, .003, .4, color=shade(col, .42)); u += l+R.uniform(.03, .09)
            for k in range(6): u = -w*.42+k*.055; I.stroke([f(u, .10), f(u+.13, .34+.03*k)], .011, .004, .5)            # shaded low on one side, like everything here
            I.stroke([f(w*.1, h*(.60 if top != "broken" else .40)), f(w*.2, h*.36), f(w*.08, h*.2)], .016, .012, .6)
        if kind == 0: slab(x, y, w, h, lean, "round")
        elif kind == 1:
            slab(x, y, w, h*1.1, lean, "broken"); block(x+.62, y-.30, 0, (.5, .42, .2), shade(STONE, .85), chops=5, chop=.3, tilt=.2, yaw=.5, hatch=1, cracks=0)
        elif kind == 2: block(x, y, 0, (.86, .8, .3), shade(STONE, .82), chops=3, chop=.14, tilt=.03); d = .40; slab(x, y, .46, 2.15, lean, "post", .02)
        else: slab(x-.34, y+.12, w*.86, h, .16+lean, "round"); slab(x+.38, y-.05, w*.8, h*.88, -.20+lean, "round")
        for k in range(4): a = R.uniform(0, 6.28); q = R.uniform(.5, .8); block(x+math.cos(a)*q, y+math.sin(a)*q*.5-.1, 0, (R.uniform(.14, .26), R.uniform(.12, .2), R.uniform(.07, .14)), shade(STONE, R.uniform(.7, .95)), chops=4, chop=.3, tilt=.15, yaw=R.uniform(0, 3), hatch=0, cracks=0, ivy=False)
        ground_box(x, y, .46 if kind != 3 else .78, .26)
    make = dict(grave=grave, crate=crate, masonry=masonry, candles=candles, cairn=cairn, bell=bell, hearth=hearth, names=names, statue=statue, gate=gate, banner=banner, stall=stall, bench=bench, cage=cage, gibbet=gibbet, shut=shut, barrel=barrel, cart=cart)
    for name, *args in A.P.SETS: make[name](*args)
