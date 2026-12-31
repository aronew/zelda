"""Who lives in Hell.
Devil      on his throne, five times as tall as you and bored: body, head with jaw and lids, two forearms (one holds up his head, the other drums its fingers), tail
Clerk      behind a desk with the book everybody is in, except you: head, writing arm, and a page that turns
Imp        the doorman of the deep gate. He has tied a mattress to his belly, painted a ring on it and waits for somebody to hit it
Hand       what comes up out of the soil
python build_hellfolk.py   ->  assets/models/hell_folk.glb"""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from darkkit import *
OUT = os.path.join(HERE, "../../assets/models"); cs = lambda a: (math.cos(a), math.sin(a)); GOLD, GOLDD = hexc("#d2a04a"), hexc("#7e5a28"); HORN, HORND, HORNL = hexc("#4b3d35"), hexc("#2b2320"), hexc("#cdbb94")
RED, REDD, REDL, DEEP = hexc("#96352a"), hexc("#6a211e"), hexc("#bd5138"), hexc("#401616"); FUR, FURL = hexc("#241c1d"), hexc("#43353a"); CAPE, CAPED, CAPEL = hexc("#3b1c26"), hexc("#23121a"), hexc("#5a2a36"); PAPER, WOODB, WOODBL = hexc("#dccdaa"), hexc("#4c3529"), hexc("#6d4d38")
def skin(n, a=RED, d=REDD, l=REDL):
    """Light from the upper left, like everything here: what turns away from it is dark."""
    r = []
    for k in range(n): v = math.cos(2*math.pi*(k+.5)/n-2.3); r.append(l if v > .72 else a if v > -.25 else d)
    return r
def horn(I, P, r, n=9, rings=9, pale=.55, hull=.045):
    """Dark where it grows, pale at the tip."""
    m = 14; Q = []; seg = [Vector(p) for p in P]; k_ = len(seg)-1
    def at(u):
        x = u*k_; i = min(k_-1, int(x)); f = x-i; p0, p1, p2, p3 = seg[max(0, i-1)], seg[i], seg[i+1], seg[min(k_, i+2)]; return .5*((2*p1)+(p2-p0)*f+(2*p0-5*p1+4*p2-p3)*f*f+(3*p1-p0-3*p2+p3)*f**3)
    Q = [at(j/m) for j in range(m+1)]; R_ = [r*(1-(j/m)**1.35)+.014 for j in range(m+1)]
    for j0, j1, c in ((0, 5, HORND), (5, 10, HORN), (10, 14, HORNL)): c = c if j1 < 14 or pale > 0 else HORN; I.tube(Q[j0:j1+1], R_[j0:j1+1], c, n, hull, True, cols=[shade(c, k) for k in ([1.5, 1.2, 1.0, .75, .6, .6, .75, 1.0, 1.35][:n])])
    for j in range(1, rings+1):
        u = j/(rings+1)*.90; p = at(u); w = r*(1-u**1.35)+.014; d = (at(min(1, u+.02))-at(max(0, u-.02))).normalized(); g = Vector((0, -.68, .73)); s = d.cross(g).normalized(); g = s.cross(d).normalized(); g = g if g.dot(Vector((0, -.68, .73))) > 0 else -g
        I.stroke([p+s*w*math.sin(a)*1.02+g*w*math.cos(a)*1.02 for a in (-1.4, -.7, 0, .7, 1.4)], .030, .005, .25)
def fur(I, p, d, L, w, c, r): rag(I, Vector(p), Vector(d)+Vector((r.uniform(-.2, .2), r.uniform(-.2, .2), r.uniform(-.1, .1))), L*r.uniform(.8, 1.25), w, [c, shade(c, .7)])
def devil():
    root = empty("Devil"); r = random.Random(66); I = Ink(700); H = .05
    # ---- a body that has not got up for a long time
    I.tube([(0, .30, 1.70), (0, .12, 2.30), (0, .08, 3.00), (0, .16, 3.70), (0, .22, 4.35), (0, .12, 4.72)], [(1.48, 1.05), (1.62, 1.22), (1.55, 1.16), (1.80, 1.08), (1.62, .86), (.78, .62)], RED, 16, H, True, cols=skin(16))
    I.ball((0, -.62, 2.72), (1.18, .74, .84), RED, 14, 9, 0); I.ball((0, -.62, 2.72), (1.20, .76, .86), RED, 14, 9, H*.8)
    for e in (-1, 1): I.ball((e*.70, -.62, 3.88), (.78, .44, .48), REDL if e < 0 else RED, 12, 8, H*.7); I.ball((e*1.80, .05, 4.28), (.70, .62, .60), REDL if e < 0 else REDD, 12, 8, H); I.stroke([(e*1.30, -.88, 3.60), (e*.80, -1.08, 3.48), (e*.18, -1.02, 3.60)], .055, .012, .4)
    I.stroke([(0, -1.02, 4.20), (.02, -1.04, 3.80), (0, -1.06, 3.52)], .035, .010, .4); I.stroke([(-.10, -1.36, 2.66), (0, -1.38, 2.60), (.10, -1.36, 2.66)], .05, .006, .3); I.stroke([(-.62, -1.24, 2.98), (-.2, -1.34, 3.10), (.3, -1.33, 3.08), (.66, -1.22, 2.96)], .026, .010, .5); I.stroke([(-.80, -1.16, 2.28), (-.2, -1.30, 2.12), (.5, -1.24, 2.16), (.86, -1.10, 2.32)], .040, .010, .4)
    for k in range(6): I.stroke([(.62+.07*k, -1.12+.05*k, 2.46-.03*k), (.80+.07*k, -.98+.06*k, 2.78-.03*k)], .018, .006, .5); I.stroke([(1.05+.07*k, -.72+.05*k, 3.66), (1.18+.07*k, -.62+.05*k, 3.98)], .018, .006, .5)
    # the belt, and the cloth that hangs from it
    I.tube([(math.sin(a)*1.50, -.02-math.cos(a)*1.24, 2.02+.05*math.sin(a*3)) for a in [-1.9+.38*k for k in range(11)]], [(.10, .16)]*11, hexc("#2d211d"), 6, H*.7, True); n = 9; q = [(-1.25+2.5*k/(n-1), -1.14+.40*abs(-1+2*k/(n-1))**2-.08*(k % 2)) for k in range(n)]; V = [(x, y, 1.98) for x, y in q]+[(x*1.04, y-.34, 1.34) for x, y in q]+[(x*1.02, y-.42, .74+r.uniform(-.10, .16)) for x, y in q]
    I.mesh(V, [[j*n+k, (j+1)*n+k, (j+1)*n+k+1, j*n+k+1] for j in range(2) for k in range(n-1)], [shade(CAPE, 1.15 if k % 2 else .82) for j in range(2) for k in range(n-1)], hull=0)
    for k in range(n): I.stroke([V[k], V[n+k], V[2*n+k]], .034 if k in (0, n-1) else .020, .008, .1)
    I.stroke(V[2*n:], .034, .006, .05); I.ball((0, -1.40, 2.02), (.26, .14, .26), GOLD, 10, 7, H*.6); I.stroke([(-.10, -1.55, 2.06), (-.05, -1.55, 2.04)], .06, 0, 0); I.stroke([(.05, -1.55, 2.04), (.10, -1.55, 2.06)], .06, 0, 0); I.stroke([(-.08, -1.54, 1.90), (.08, -1.54, 1.90)], .03, .004, .2)
    # legs of a goat
    for e in (-1, 1):
        I.tube([(e*.80, -.15, 2.05), (e*1.05, -1.10, 2.36), (e*1.22, -1.95, 2.36)], [.74, .70, .56], FUR, 10, H, True, cols=skin(10, FUR, hexc("#151011"), FURL)); I.tube([(e*1.22, -1.98, 2.42), (e*1.28, -2.12, 1.78), (e*1.32, -1.86, 1.28), (e*1.34, -2.06, .92)], [.54, .40, .25, .24], FUR, 9, H, True, cols=skin(9, FUR, hexc("#151011"), FURL))
        I.tube([(e*1.34, -2.08, .98), (e*1.36, -2.24, .78), (e*1.36, -2.34, .61)], [(.26, .26), (.33, .34), (.38, .42)], hexc("#17110f"), 8, H*.8, False, cols=[hexc("#3a302c"), hexc("#17110f"), hexc("#0f0b0a"), hexc("#17110f")]*2); I.stroke([(e*1.36, -2.68, .74), (e*1.36, -2.78, .62)], .05, 0, .1)
        for k in range(16): a = r.uniform(-1.5, 1.5); u = r.uniform(0, 1); fur(I, (e*1.25+math.sin(a)*.46, -1.98-math.cos(a)*.40+.1*u, 2.42-.9*u), (math.sin(a)*.4, -math.cos(a)*.25, -1), .40, .10, (FUR, FURL)[k % 4 == 0], r)
        for k in range(7): a = r.uniform(-1.4, 1.4); fur(I, (e*1.34+math.sin(a)*.22, -2.02-math.cos(a)*.18, 1.08), (math.sin(a)*.5, -math.cos(a)*.4, -1), .26, .08, FUR, r)
    # what he wears: a cloak that has spread over everything
    for e in (-1, 1):
        n, m = 8, 6; line = [((1.55, -.35, 4.62), (2.55, -.75, 3.22), (3.42, -1.30, 2.96), (3.86, -1.65, 1.90), (4.12, -2.00, .90), (4.40, -2.30, .36)), ((1.40, 1.10, 4.80), (2.60, 1.20, 3.60), (3.70, 1.10, 3.20), (4.30, .90, 2.0), (4.70, .60, 1.0), (4.95, .30, .32))]; G = [[Vector(line[0][j]).lerp(Vector(line[1][j]), i/(n-1)) for i in range(n)] for j in range(m)]
        for j in range(m):
            for i in range(n): w = (.10+.035*j)*(1 if i % 2 else -1)*(0 < i < n-1); G[j][i] += Vector((e*0+w*.6, -w*.4, w*.5)); G[j][i].x *= e
        for i in range(n): G[-1][i] += Vector((e*r.uniform(-.1, .35), r.uniform(-.2, .1), 0))
        V = [p for row in G for p in row]; f = lambda q_: q_ if e > 0 else q_[::-1]; F = [f([j*n+i, (j+1)*n+i, (j+1)*n+i+1, j*n+i+1]) for j in range(m-1) for i in range(n-1)]; I.mesh(V, F, [shade((CAPEL, CAPE)[i % 2], 1.0-.06*j) for j in range(m-1) for i in range(n-1)], hull=0); I.mesh([v-Vector((0, 0, .03)) for v in V], [q_[::-1] for q_ in F], CAPED, hull=H)
        for i in range(n): I.stroke([G[j][i]+Vector((0, -.01, .012)) for j in range(m)], .050 if i in (0, n-1) else .024, .010, .06)
        I.stroke([p+Vector((0, -.01, .012)) for p in G[-1]], .045, .010, .04)
    for k in range(46): a = -2.35+4.7*k/45; x, y = math.sin(a), -math.cos(a); fur(I, (x*(1.28+.52*abs(x)), .16+y*.74, 4.70-.16*(1-abs(x))-.16*(y < -.5)), (x*.9, y*.75-.15, -.62), .78 if k % 2 else .62, .17, (FUR, FURL, FUR)[k % 3], r)          # a collar of black fur
    for k in range(9): a = -.62+1.24*k/8; I.tube([(math.sin(a)*1.32, -.60-.30*math.cos(a), 4.22-.40*math.cos(a)), (math.sin(a)*1.32+.01, -.66-.32*math.cos(a), 4.10-.42*math.cos(a))], [(.115, .07), (.115, .07)], GOLD if k % 2 else GOLDD, 6, .026, True)          # and a chain
    I.build("DevilBody", root)
    # ---- the head: brow like a cliff, a mouth that has seen it all
    h = empty("DevilHead", root, (0, -.10, 4.72)); I = Ink(701); I.tube([(0, .20, -.30), (0, -.05, .10), (0, -.20, .42)], [.62, .56, .52], REDD, 10, 0, True, cols=skin(10)); I.ball((0, -.32, .70), (.72, .70, .66), RED, 14, 10, H); I.tube([(0, -.55, .52), (0, -.92, .44), (0, -1.14, .36)], [(.56, .38), (.46, .30), (.33, .22)], RED, 12, H, True, cols=skin(12))
    for e in (-1, 1):
        I.ball((e*.48, -.68, .50), (.24, .24, .18), REDL if e < 0 else RED, 9, 7, H*.6); I.ball((e*.275, -.915, .725), (.175, .09, .135), hexc("#160d0c"), 10, 7, 0); I.ball((e*.275, -.955, .718), (.130, .065, .100), hexc("#ffc244"), 10, 7, 0, mat="glow"); I.stroke([(e*.278, -1.028, .80), (e*.278, -1.034, .64)], .046, .002, .3)
        I.tube([(e*.70, -.66, .98), (e*.44, -.98, .955), (e*.13, -1.08, .80)], [.13, .155, .10], REDL if e < 0 else RED, 8, H*.8, True); I.spike((e*.62, -.30, .62), (e*1.34, -.12, .82), .20, RED, (0, -.04, .10), 7, H*.8, .42, True, cols=[REDL, RED, REDD, DEEP, DEEP, REDD, RED]); I.stroke([(e*.72, -.42, .64), (e*1.12, -.26, .74)], .034, .006, .4)
        I.stroke([(e*.16, -1.18, .34), (e*.42, -1.02, .30), (e*.60, -.80, .18)], .044, .008, .4); I.stroke([(e*.50, -.92, .60), (e*.62, -.78, .52)], .026, .006, .4); I.ball((e*.105, -1.245, .43), (.05, .04, .035), hexc("#160d0c"), 6, 5, 0); I.spike((e*.25, -1.06, .20), (e*.28, -1.17, .47), .070, BONE, (0, -.02, 0), 6, .026, .9, True)
        horn(I, [(e*.42, -.26, 1.12), (e*.98, -.14, 1.36), (e*1.50, -.14, 1.92), (e*1.52, -.36, 2.62), (e*1.10, -.60, 3.08)], .32)
    I.tube([(0, -.98, .82), (0, -1.16, .62), (0, -1.27, .47)], [(.11, .10), (.13, .12), (.17, .11)], REDL, 8, H*.6, True, cols=skin(8, RED, REDD, REDL)); I.stroke([(-.10, -1.08, .92), (-.04, -1.12, .84)], .034, .004, .3); I.stroke([(.10, -1.08, .92), (.04, -1.12, .84)], .034, .004, .3)
    for k in range(3): I.stroke([(-.26+.04*k, -.92+.02*k, 1.10+.075*k), (0, -.98+.03*k, 1.06+.075*k), (.26-.04*k, -.92+.02*k, 1.10+.075*k)], .024, .008, .4)
    for k in range(15): a = -1.5+3.0*k/14; fur(I, (math.sin(a)*.52, -.42+.10*abs(a), 1.24-.10*abs(a)), (math.sin(a)*.55, .95, .28), .72, .15, (FUR, FURL)[k % 3 == 0], r)          # hair, combed back
    p = Vector((1.30, -.13, 1.66)); d = (Vector((1.50, -.14, 1.92))-Vector((.98, -.14, 1.36))).normalized(); s = d.cross(Vector((0, 1, 0))).normalized(); g = s.cross(d); n = 12; rr = .36          # a crown far too small for him, hung up on one horn
    V = [p+d*z+(s*math.cos(a)+g*math.sin(a))*(rr+z*.15) for z in (0, .17) for a in [k*math.tau/n for k in range(n)]]+[p+d*.40+(s*math.cos(a)+g*math.sin(a))*(rr+.09) for a in [(k+.5)*math.tau/n for k in range(0, n, 2)]]; F = [[k, (k+1) % n, n+(k+1) % n, n+k] for k in range(n)]+[[n+k, n+(k+1) % n, 2*n+k//2] for k in range(0, n, 2)]; I.mesh(V, F, [GOLD if k % 3 else shade(GOLD, 1.3) for k in range(n)]+[shade(GOLD, 1.15)]*(n//2), hull=.032); I.mesh(V, [q_[::-1] for q_ in F], GOLDD, hull=0)
    for k in range(n//2): I.ball(V[2*n+k], .05, (hexc("#b5352f"), BONE)[k % 2], 6, 5, .016)
    I.build("DevilHeadMesh", h)
    for e, n_ in ((-1, "R"), (1, "L")): l = empty("DevilLid"+n_, h, (e*.275, -.90, .80)); I = Ink(705+e); I.ball((0, -.035, -.03), (.185, .125, .10), REDD, 10, 6, .0); I.stroke([(-.16, -.13, -.07), (0, -.165, -.10), (.16, -.13, -.07)], .040, .004, .15); I.build("DevilLidMesh"+n_, l)
    j = empty("DevilJaw", h, (0, -.45, .28)); I = Ink(704); I.tube([(0, .10, -.02), (0, -.30, -.10), (0, -.62, -.08)], [(.50, .20), (.42, .17), (.27, .13)], REDD, 12, H, True, cols=skin(12, REDD, DEEP, RED)); I.mesh([(-.30, -.40, .06), (0, -.66, .08), (.30, -.40, .06), (0, -.05, .06)], [[0, 1, 2, 3]], hexc("#180b0b"), hull=0)
    for k in range(13): a = -1.0+2.0*k/12; fur(I, (math.sin(a)*.30, -.50-.14*math.cos(a), -.14), (math.sin(a)*.25, -.35, -1), .78-.40*abs(a), .10, (FUR, FURL)[k % 4 == 1], r)          # the beard
    I.build("DevilJawMesh", j)
    # ---- arms: one holds his head, the other counts the time
    for e, n_ in ((-1, "R"), (1, "L")):
        I = Ink(710+e); I.tube([(e*1.86, .02, 4.28), (e*2.30, -.06, 3.78), (e*2.62, -.18, 3.36)], [.56, .50, .40], RED, 11, H, True, cols=skin(11)); I.stroke([(e*1.80, -.52, 4.10), (e*2.12, -.52, 3.80), (e*2.36, -.46, 3.52)], .030, .010, .5); I.build("DevilArm"+n_, root)
        f = empty("DevilFore"+n_, root, (e*2.62, -.16, 3.34)); I = Ink(712+e); I.ball((0, 0, 0), .41, RED, 10, 8, H*.7); I.tube([(0, 0, 0), (0, -.60, .03), (0, -1.20, .0), (0, -1.62, -.02)], [.41, .46, .34, .26], RED, 11, H, True, cols=skin(11))
        I.tube([(0, -1.28, 0), (0, -1.58, 0)], [.37, .35], GOLD, 10, .034, False, cols=[GOLD, shade(GOLD, 1.25), GOLD, GOLDD, GOLDD]*2)          # a bracelet
        if n_ == "R":                                                   # a fist, knuckles forward
            I.ball((0, -1.98, .02), (.40, .36, .34), RED, 11, 8, H*.8)
            for k in range(4): x = -.27+.18*k; I.tube([(x, -2.18, .22), (x, -2.36, .06), (x, -2.24, -.18), (x, -2.02, -.20)], [.110, .125, .115, .08], REDL if k < 2 else RED, 7, .032, True)
            I.tube([(-.34, -1.92, .06), (-.38, -2.20, -.02), (-.16, -2.38, -.08)], [.12, .115, .08], RED, 7, .032, True)
        else:
            I.ball((0, -1.90, .02), (.36, .34, .20), RED, 11, 8, H*.8); I.tube([(-.26, -1.76, .02), (-.52, -2.02, .02), (-.56, -2.30, -.10)], [.12, .11, .04], RED, 7, .032, True)
        I.build("DevilForeMesh"+n_, f)
        if n_ == "L":
            for k in range(4):
                x = -.27+.18*k; g = empty("DevilFinger%d" % k, f, (x, -2.12, .06)); I = Ink(720+k); L = (.50, .60, .56, .42)[k]; I.tube([(0, .06, 0), (0, -L*.55, .10), (0, -L, -.10)], [.105, .10, .07], REDL if k < 2 else RED, 7, .032, True); I.spike((0, -L+.03, -.06), (0, -L-.22, -.24), .062, hexc("#1b1413"), (0, -.03, .03), 5, .022, .8, True); I.build("DevilFingerMesh%d" % k, g)
    t = empty("DevilTail", root, (1.95, -1.75, 1.00)); I = Ink(730); P_ = [(0, 0, 0), (.62, -.52, -.40), (1.42, -.42, -.62), (2.20, .10, -.52), (2.72, .30, -.10)]; I.tube(P_, [.20, .17, .14, .10, .07], REDD, 8, H*.8, True, cols=skin(8, REDD, DEEP, RED)); q = Vector(P_[-1]); I.mesh([q+Vector(v) for v in ((-.05, 0, -.05), (-.34, .02, .16), (-.06, .02, .14), (.16, .04, .66), (.20, .02, .10), (.44, .02, .02), (.06, 0, -.08))], [[0, 6, 5, 4, 2, 1], [1, 2, 3], [2, 4, 3], [4, 5, 3]], [DEEP, REDD, RED, REDD], hull=.045); I.build("DevilTailMesh", t)
def clerk():
    """Nobody has read more names than he has. Behind the desk, on a heap of old books."""
    root = empty("Clerk"); r = random.Random(12); I = Ink(740); G, GD, GL = hexc("#8b8577"), hexc("#5f5b52"), hexc("#b0a996"); COATC, COATD = hexc("#2b2a30"), hexc("#18181c"); B = [hexc(c) for c in ("#6b2e2c", "#3e4a55", "#5d5133", "#4a3550", "#39503f")]
    def book(x, y, z, w, d, t, yaw, c, I):
        X = Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, 'Z'); q = lambda *p: X @ Vector(p)
        for h, k, cc in ((0, 1, c), (t*.16, .95, PAPER), (t*.84, 1, c)): hh = t*.16 if cc is c else t*.68; V = [q(a*w/2*k, b*d/2*k, h+v) for v in (0, hh) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; I.mesh(V, [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [3, 0, 4, 7], [2, 3, 7, 6]], [shade(cc, 1.1), cc, shade(cc, .7), shade(cc, .85), shade(cc, .6)], hull=.022 if cc is c else 0)
        for v in (.35, .55): I.stroke([q(-w*.46, -d/2*.96, t*v), q(w*.46, -d/2*.96, t*v)], .010, .003, .3)
    # the desk: two trestles and a slanting board, wide enough for a book like that
    for e in (-1, 1): I.chunk((e*.86, -.16, 0), (.20, .92, 1.02), WOODB, 740+e, chops=2, chop=.08, tilt=.02, hatch=1); I.chunk((e*.86, -.16, 0), (.34, 1.18, .12), shade(WOODB, .8), 743+e, chops=2, chop=.1, tilt=.02, hatch=0)
    I.chunk((0, -.10, .46), (1.62, .12, .16), WOODB, 748, chops=1, chop=.05, tilt=.01, hatch=0); S = Matrix.Translation((0, -.14, 1.06)) @ Matrix.Rotation(.24, 4, 'X'); s = lambda *p: S @ Vector(p)
    V = [s(a, b, v) for v in (0, .10) for a, b in ((-1.16, -.66), (1.16, -.66), (1.16, .66), (-1.16, .66))]; I.mesh(V, [[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [3, 0, 4, 7]], [WOODBL, shade(WOODBL, .8), shade(WOODB, .8), WOODB], hull=.034); I.stroke([V[4], V[5]], .026, .004, .05); [I.stroke([s(-1.1, b, .104), s(1.1, b+r.uniform(-.03, .03), .104)], .012, .006, .3) for b in (-.4, -.05, .35)]
    # the book. It is open at your page, and your name is not on it
    for e in (-1, 1):
        n = 6; V = [s(e*(.02+.86*k/(n-1)), b, .13+.13*math.sin(math.pi*min(1, .25+.80*k/(n-1)))*(1 if k else .3)) for b in (-.54, .54) for k in range(n)]; f = lambda q_: q_ if e > 0 else q_[::-1]; I.mesh(V, [f([k, k+1, n+k+1, n+k]) for k in range(n-1)], [shade(PAPER, 1.0+.05*(k % 2)-(.12 if k == 0 else 0)) for k in range(n-1)], hull=0); I.mesh([s(e*.0, -.60, .10), s(e*.98, -.60, .10), s(e*.98, .60, .10), s(e*.0, .60, .10)], [f([0, 1, 2, 3])], B[0], hull=.030); I.mesh([s(e*.02, -.55, .11), s(e*.90, -.55, .11), s(e*.90, -.55, .20), s(e*.02, -.55, .17)], [f([0, 1, 2, 3])], shade(PAPER, .72), hull=0)
        I.stroke([V[k] for k in range(n)], .020, .004, .05); I.stroke([V[n-1], V[2*n-1]], .020, .004, .05); I.stroke([V[n+k] for k in range(n)], .020, .004, .05)
        for k in range(9):
            b = .42-.10*k; x = .14
            while x < .74: l = r.uniform(.05, .13); u = lambda x_: s(e*x_, b, .137+.13*math.sin(math.pi*min(1, .25+.80*(x_-.02)/.86))); I.stroke([u(x), u(x+l)], .014, .002, .2, color=hexc("#4a3a30") if not (e > 0 and k == 5) else hexc("#a3302a")); x += l+r.uniform(.03, .06)
    I.stroke([s(0, -.54, .15), s(0, 0, .16), s(0, .54, .15)], .026, .004, .05); I.stroke([s(.10, .5, .27), s(.12, -.2, .28), s(.16, -.62, .18), s(.18, -.76, -.02), s(.15, -.80, -.30)], .050, .006, .05, color=hexc("#b5352f"))
    I.tube([s(1.02, .30, .10), s(1.02, .30, .26)], [.09, .07], hexc("#20303a"), 8, .022, False); I.tube([s(1.02, .30, .26), s(1.02, .30, .30)], [.05, .06], hexc("#20303a"), 8, .016, False)
    for x, y, w, d, t, yaw, c in ((-1.34, .10, .62, .50, .20, .2, 1), (-1.30, .14, .56, .46, .17, -.2, 2), (-1.36, .10, .50, .42, .15, .5, 0), (1.42, .24, .66, .50, .22, -.3, 3), (1.38, .20, .56, .44, .18, .1, 4), (1.34, -.52, .50, .38, .16, .8, 2), (-1.18, -.66, .54, .40, .18, -.7, 3)): z = {-1.30: .20, -1.36: .37, 1.38: .22}.get(x, 0); book(x, y, z, w, d, t, yaw, B[c], I)
    for k in range(6): book(r.uniform(-.06, .06), .92+r.uniform(-.05, .05), .19*k, .92-.04*k, .74, .19, r.uniform(-.25, .25), B[k % 5], I)
    # he himself
    I.tube([(0, .92, 1.12), (0, .90, 1.42), (0, .86, 1.72), (0, .80, 1.90)], [(.40, .36), (.38, .32), (.27, .23), (.13, .12)], COATC, 10, .032, True, cols=skin(10, COATC, COATD, hexc("#46454e"))); I.tube([(-.62, .58, 1.10), (0, .56, 1.06), (.62, .58, 1.10)], [.02, .10, .02], COATC, 6, 0, True)
    for e in (-1, 1): I.mesh([(e*.02, .62, 1.80), (e*.26, .66, 1.98), (e*.20, .72, 2.06), (e*.03, .66, 1.92)], [[0, 1, 2, 3] if e > 0 else [3, 2, 1, 0]], hexc("#e2d8c2"), hull=.020)
    I.tube([(.26, .84, 1.66), (.52, .56, 1.50), (.44, .22, 1.44)], [.12, .10, .075], COATC, 8, .028, True, cols=skin(8, COATC, COATD, hexc("#46454e"))); I.ball((.42, .12, 1.42), (.09, .10, .06), G, 8, 6, .020)          # one hand holds the page down
    for k in range(3): I.tube([(.36+.05*k, .06, 1.42), (.34+.06*k, -.08, 1.36)], [.026, .018], G, 5, .014, True)
    I.build("ClerkMesh", root)
    h = empty("ClerkHead", root, (0, .76, 1.92)); I = Ink(750); I.ball((0, -.04, .30), (.27, .27, .33), G, 12, 9, .034); I.ball((0, -.10, .10), (.17, .17, .13), G, 10, 7, .028)
    for e in (-1, 1): I.spike((e*.22, .02, .30), (e*.66, .10, .50), .13, G, (0, 0, .04), 7, .028, .35, True, cols=skin(7, G, GD, GL)); I.spike((e*.15, .0, .56), (e*.22, -.03, .78), .05, HORN, (e*.03, 0, 0), 6, .020, .9, True)
    I.tube([(0, -.26, .30), (0, -.42, .22), (0, -.58, .08)], [(.055, .05), (.060, .05), (.035, .03)], shade(G, 1.1), 7, .024, True); I.stroke([(-.09, -.26, .04), (0, -.29, .02), (.10, -.26, .05)], .020, .004, .2)
    for e in (-1, 1): I.tube([(e*.145+math.cos(a)*.125, -.315-.02*math.sin(a), .345+math.sin(a)*.125) for a in [k*math.tau/12 for k in range(13)]], [.021]*13, GOLDD, 5, .014, True); I.mesh([(e*.145+math.cos(a)*.115, -.305, .345+math.sin(a)*.115) for a in [k*math.tau/12 for k in range(12)]], [list(range(12))], hexc("#d9ddc8"), hull=0); I.stroke([(e*.145-.015, -.325, .335), (e*.145+.015, -.325, .335)], .050, 0, 0)
    I.stroke([(-.03, -.32, .36), (.03, -.32, .36)], .030, 0, .1, color=GOLDD); [I.stroke([(e*.26, -.27, .37), (e*.28, .0, .38)], .020, .002, .1, color=GOLDD) for e in (-1, 1)]
    for k in range(7): a = -.9+.3*k; I.stroke([(math.sin(a)*.12, -.02, .62), (math.sin(a)*.26, .02, .74+.04*math.cos(a*3))], .022, .010, .4, color=hexc("#cfc8b8"))
    for k in range(3): I.stroke([(-.16, -.27+.01*k, .50+.04*k), (.0, -.30+.02*k, .49+.04*k), (.16, -.27+.01*k, .50+.04*k)], .012, .004, .4)
    I.build("ClerkHeadMesh", h)
    a = empty("ClerkArm", root, (-.28, .82, 1.66)); I = Ink(751); I.tube([(0, 0, .02), (-.24, -.24, -.14), (-.06, -.52, -.18)], [.12, .10, .075], COATC, 8, .028, True, cols=skin(8, COATC, COATD, hexc("#46454e"))); I.ball((-.02, -.62, -.18), (.075, .09, .06), G, 8, 6, .020); I.tube([(.02, -.72, -.30), (-.04, -.62, -.08), (-.16, -.44, .26)], [.008, .014, .010], hexc("#1c1a1c"), 5, .010, True)
    for k in range(9): u = .25+.08*k; p = Vector((.0, -.62, -.10)).lerp(Vector((-.18, -.40, .34)), u); I.stroke([p, p+Vector((-.13, .02, .05))], .030, .004, .5, color=hexc("#1c1a1c")); I.stroke([p, p+Vector((.10, .03, .07))], .030, .004, .5, color=hexc("#1c1a1c"))          # a raven's feather
    I.build("ClerkArmMesh", a)
    g = empty("ClerkPage", root, tuple(s(0, 0, .16))); g.rotation_euler = (.24, 0, 0); I = Ink(752); n = 5; V = [(.84*k/(n-1), b, .09*math.sin(math.pi*k/(n-1))) for b in (-.52, .52) for k in range(n)]; F = [[k, k+1, n+k+1, n+k] for k in range(n-1)]; I.mesh(V, F, PAPER, hull=0); I.mesh(V, [f_[::-1] for f_ in F], shade(PAPER, .82), hull=0); I.stroke(V[:n], .018, .003, .05); I.stroke([V[n-1], V[-1]], .018, .003, .05); I.stroke(V[n:], .018, .003, .05); I.build("ClerkPageMesh", g)
def imp():
    """The doorman. Nobody has come through that gate since he was put there."""
    root = empty("Imp"); r = random.Random(23); S_, SD, SL = hexc("#b0604a"), hexc("#7a3a33"), hexc("#d2836a"); sk = lambda n: skin(n, S_, SD, SL)
    b = empty("ImpBody", root, (0, 0, .82)); I = Ink(760); I.tube([(0, .02, -.22), (0, .0, .10), (0, .02, .52), (0, .04, .92), (0, .0, 1.14)], [(.46, .40), (.66, .56), (.62, .52), (.50, .40), (.20, .18)], S_, 13, .040, True, cols=sk(13))
    CR, BL = hexc("#d9c9a2"), hexc("#75808a"); n = 9; W = .74; f = lambda u, v, d=0: Vector((math.sin(u*1.05)*(W+d*.8), -.10-math.cos(u*1.05)*(.60+d), -.28+1.24*v))          # the mattress goes round him
    for k in range(n): u0, u1 = -1+2*k/n, -1+2*(k+1)/n; V = [f(u0, 0), f(u1, 0), f(u1, .5, .07), f(u0, .5, .07), f(u1, 1), f(u0, 1)]; I.mesh(V, [[0, 1, 2, 3], [3, 2, 4, 5]], [shade(CR if k % 2 == 0 else BL, q) for q in (.88, 1.05)], hull=0); I.stroke([V[0], V[3], V[5]], .016, .004, .05)
    e_ = [f(-1+2*k/n, 0) for k in range(n+1)]+[f(1, .5, .07)]+[f(1-2*k/n, 1) for k in range(n+1)]+[f(-1, .5, .07)]; I.stroke(e_+e_[:1], .050, .006, .02); back = [f(-1+2*k/n, v, -.12) for v in (0, 1) for k in range(n+1)]; I.mesh(back, [[k+1, k, n+1+k, n+2+k] for k in range(n)], shade(CR, .5), hull=.05)
    for v in (0, 1): rim_ = [f(-1+2*k/n, v) for k in range(n+1)]+[f(-1+2*k/n, v, -.12) for k in range(n+1)]; I.mesh(rim_, [([k, k+1, n+2+k, n+1+k] if v else [k+1, k, n+1+k, n+2+k]) for k in range(n)], shade(CR, 1.1 if v else .55), hull=0)
    for rad, w in ((.36, .075), (.13, .12)): I.stroke([f(math.cos(a)*rad*1.25, .52+math.sin(a)*rad*.92, .085) for a in [k*math.tau/18 for k in range(19)]], w, .010, .01, .05, color=hexc("#b1302a"))          # the ring, so that nobody can miss it
    for v in (.16, .86):                                                  # tied on with rope
        P_ = [f(-1+.2*k, v, .08) for k in range(11)]+[Vector((math.sin(a)*.72, .02+math.cos(a)*.60, -.28+1.24*v)) for a in (1.7, 1.0, .3, -.3, -1.0, -1.7)]; I.tube(P_+P_[:1], [.030]*(len(P_)+1), hexc("#a08a5e"), 5, .018, True)
    for a_, b_ in ((-.72, .30), (.60, .72)): p = f(a_, b_, .09); I.stroke([p, p+Vector((.10, -.05, .06)), p+Vector((.06, -.08, -.08)), p+Vector((.16, -.06, -.02))], .030, .010, .3, color=hexc("#efe6cc"))          # and the straw comes out
    I.build("ImpBodyMesh", b)
    h = empty("ImpHead", b, (0, -.02, 1.10)); I = Ink(761); I.ball((0, -.02, .34), (.43, .40, .37), S_, 13, 9, .040); I.tube([(0, -.10, .16), (0, -.30, .10), (0, -.40, .10)], [(.36, .20), (.30, .16), (.18, .10)], SL, 11, .036, True, cols=sk(11)); I.stroke([(-.24, -.38, .20), (0, -.46, .24), (.24, -.38, .20)], .030, .005, .2)
    for e in (-1, 1):
        I.spike((e*.14, -.40, .17), (e*.16, -.45, .34), .045, BONE, (0, -.01, 0), 6, .020, .9, True); I.ball((e*.155, -.335, .42), (.085, .06, .075), hexc("#efe3bd"), 9, 6, .018); I.stroke([(e*.155, -.398, .405), (e*.155, -.399, .385)], .050, 0, 0); I.tube([(e*.28, -.28, .47), (e*.16, -.40, .49), (e*.05, -.38, .47)], [.055, .060, .04], S_, 7, .022, True)
        I.spike((e*.38, .0, .32), (e*.80, .06, .40), .13, S_, (0, -.02, .06), 7, .030, .4, True, cols=sk(7)); horn(I, [(e*.20, -.02, .64), (e*.30, -.03, .80), (e*.24, -.08, .98)], .085, 7, 3, .5, .026)
    I.ball((0, -.44, .33), (.085, .06, .065), SD, 8, 6, .022); I.stroke([(-.10, -.02, .70), (.02, -.10, .71), (.10, .0, .71)], .030, .012, .4, color=FUR); I.build("ImpHeadMesh", h)
    for e, n_ in ((-1, "R"), (1, "L")):
        a = empty("ImpArm"+n_, b, (e*.52, .0, .84)); I = Ink(763+e); I.ball((0, 0, 0), .17, S_, 9, 7, .034); I.tube([(0, 0, 0), (e*.12, -.02, -.28), (e*.10, -.14, -.56)], [.155, .125, .10], S_, 9, .034, True, cols=sk(9)); I.ball((e*.09, -.19, -.66), (.12, .12, .11), S_, 9, 7, .030)
        for k in range(3): I.tube([(e*.09+(k-1)*.075, -.26, -.68), (e*.09+(k-1)*.085, -.36, -.76)], [.040, .024], S_, 6, .018, True)
        I.build("ImpArmMesh"+n_, a); l = empty("ImpLeg"+n_, root, (e*.27, .02, .62)); I = Ink(766+e); I.tube([(0, 0, .06), (e*.03, -.06, -.26), (e*.03, .02, -.44), (e*.03, -.02, -.54)], [.20, .16, .10, .11], S_, 9, .034, True, cols=sk(9)); I.tube([(e*.03, -.04, -.50), (e*.03, -.10, -.62)], [(.12, .13), (.15, .18)], hexc("#1d1614"), 8, .028, False); I.build("ImpLegMesh"+n_, l)
    t = empty("ImpTail", b, (0, .46, -.10)); I = Ink(769); I.tube([(0, 0, 0), (.16, .34, -.10), (.44, .46, .10), (.52, .40, .42)], [.075, .06, .045, .035], S_, 7, .026, True); q = Vector((.52, .40, .42)); I.mesh([q+Vector(v) for v in ((-.02, 0, -.03), (-.17, 0, .06), (0, 0, .34), (.17, 0, .06))], [[0, 3, 2, 1], [0, 1, 2, 3]], SD, hull=.030); I.build("ImpTailMesh", t)
    p = empty("ImpPole"); I = Ink(770); I.tube([(0, 0, 0), (.02, .0, 1.4), (0, 0, 3.0)], [.045, .042, .040], WOODBL, 7, .024, True); IR = hexc("#8d8a86"); I.mesh([(0, -.03, 2.45), (-.50, -.03, 2.30), (-.62, -.03, 2.62), (-.50, -.03, 2.94), (0, -.03, 2.78), (.30, -.03, 2.60)], [[0, 5, 4, 3, 2, 1]], IR, hull=.034); I.mesh([(0, .03, 2.45), (-.50, .03, 2.30), (-.62, .03, 2.62), (-.50, .03, 2.94), (0, .03, 2.78), (.30, .03, 2.60)], [[1, 2, 3, 4, 5, 0]], shade(IR, .6), hull=0); I.spike((0, 0, 2.9), (0, 0, 3.55), .07, IR, (0, 0, 0), 5, .026, .5); I.build("ImpPoleMesh", p)
def hand():
    """Yours. Out of the soil, fingers spread, up to the elbow."""
    root = empty("Hand"); I = Ink(780); GL, GLD, GLL = hexc("#5a4036"), hexc("#33241f"), hexc("#7d5b49"); I.tube([(0, 0, -.9), (.02, 0, -.3), (0, 0, .10)], [.13, .12, .095], hexc("#6e2f30"), 9, .030, True, cols=skin(9, hexc("#6e2f30"), hexc("#451d20"), hexc("#8c4340"))); I.tube([(0, 0, .04), (0, 0, .16)], [.125, .115], GLD, 9, .026, True); I.tube([(0, 0, .14), (0, -.01, .28), (0, -.02, .40)], [(.095, .075), (.135, .075), (.13, .065)], GL, 9, .028, True, cols=skin(9, GL, GLD, GLL))
    I.build("HandMesh", root)
    for k in range(5):
        thumb = k == 4; x = -.105+.07*k if not thumb else .13; f = empty("HandFinger%d" % k, root, (x, -.02, .40 if not thumb else .24)); I = Ink(781+k); L = (.20, .25, .24, .19, .19)[k]; s = (-.10, -.03, .03, .10, .75)[k]; I.tube([(0, 0, -.02), (s*L*.5, -.02, L*.52), (s*L*.9, -.07, L)], [.036, .034, .024], GL, 7, .020, True, cols=skin(7, GL, GLD, GLL)); I.build("HandFingerMesh%d" % k, f)
reset(); devil(); clerk(); imp(); hand(); export(os.path.join(OUT, "hell_folk.glb")); print("OK hell folk", sum(len(p.vertices)-2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons), "tris")
