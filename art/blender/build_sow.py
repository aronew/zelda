"""The Sow: she digs the graves up here, and she does not ask first. In the spirit of the doorman in Hell, whom the maker liked, but dead pale, twice as heavy, and not joking.
Bonnet, apron, a string of other people's teeth, a belly that has come open, with a light in it, and a spade.
python build_sow.py  ->  assets/models/sow.glb"""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from darkkit import *
OUT = os.path.join(HERE, "../../assets/models")
S_, SD, SL = hexc("#b08e84"), hexc("#7a5a58"), hexc("#d8bcae"); CLOTH, CLOTHD, CLOTHL = hexc("#2a222b"), hexc("#17121a"), hexc("#473a48"); APR, APRD, APRL = hexc("#5a3a30"), hexc("#3a2420"), hexc("#7d5644"); BONE_ = hexc("#e6dcc0"); IRON_, IROND, IRONL = hexc("#6a6a72"), hexc("#3d3d45"), hexc("#9a9aa4"); SHAFT = hexc("#7b5a3e"); GORE = hexc("#3b1216")
def skin(n, a=S_, d=SD, l=SL): return [(l if v > .72 else a if v > -.25 else d) for v in (math.cos(2*math.pi*(k+.5)/n-2.3) for k in range(n))]
r = random.Random(41); reset(); root = empty("Sow")
# ---- all belly
b = empty("Body", root, (0, 0, .84)); I = Ink(900)
I.tube([(0, .04, -.32), (0, .02, -.04), (0, .02, .34), (0, .06, .70), (0, .06, .98)], [(.60, .52), (.84, .74), (.88, .78), (.70, .60), (.40, .34)], S_, 15, .046, True, cols=skin(15))
f = lambda u, v, d=0.0: Vector((math.sin(u)*(.875+d)*math.cos(v*.55), .02-math.cos(u)*(.775+d)*math.cos(v*.55), .16+v*.62))          # a spot on her front: u to the side, v up
n = 18; hole = [(math.cos(k*math.tau/n)*.40*(1+.10*math.sin(k*2.4)), math.sin(k*math.tau/n)*.52*(1+.10*math.cos(k*3.1))) for k in range(n)]
I.mesh([f(u, v, .012) for u, v in hole], [list(range(n))], hexc("#0b0709"), hull=0); I.mesh([f(u*.72, v*.72, .018) for u, v in hole], [list(range(n))], hexc("#12313c"), hull=0)          # it has come open
I.stroke([f(u, v, .022) for u, v in hole+hole[:1]], .060, .014, .02, color=hexc("#5c1d22")); I.stroke([f(u*1.10, v*1.08, .016) for u, v in hole+hole[:1]], .022, .008, .02)
for k in range(4): v = -.28+.19*k; q = .40*math.sqrt(max(.05, 1-(v/.56)**2)); I.tube([f(-q*1.02, v+.03, .02), f(-q*.55, v-.02, .075), f(0, v-.05, .10), f(q*.55, v-.02, .075), f(q*1.02, v+.03, .02)], [.036, .042, .045, .042, .036], BONE_, 6, .022, True, cols=[shade(BONE_, z) for z in (1.05, 1.05, .9, .7, .7, .9)])          # and the ribs are all that keeps it in
for k in range(7): a = -1.5+.5*k; u, v = math.cos(a+1.57)*.44, math.sin(a+1.57)*.56; I.stroke([f(u*.86, v*.90, .03), f(u*1.22, v*1.16, .03)], .026, .004, .1, color=hexc("#cfc4a8"))          # somebody has tried to sew it up
# the apron, tied under it
m = 11; top = [(-1.25+2.5*k/(m-1)) for k in range(m)]; V = [f(u, -.62+.05*math.cos(u*2), .05) for u in top]+[Vector((math.sin(u)*.86, .02-math.cos(u)*.78, -.36-.03*(k % 2))) for k, u in enumerate(top)]+[Vector((math.sin(u)*.84, .0-math.cos(u)*.80, -.62-.05*(k % 2)-r.uniform(0, .05))) for k, u in enumerate(top)]
I.mesh(V, [[j*m+k, (j+1)*m+k, (j+1)*m+k+1, j*m+k+1] for j in range(2) for k in range(m-1)], [shade(APRL if k < 4 else APR if k < 8 else APRD, 1.0-.10*j-(.07 if k % 2 else 0)) for j in range(2) for k in range(m-1)], hull=.034)
for k in (2, 5, 8): I.stroke([V[k], V[m+k], V[2*m+k]], .018, .008, .3)
for u, v in ((-.6, -.50), (.15, -.56), (.7, -.47)): p = Vector((math.sin(u)*.88, .0-math.cos(u)*.82, v)); I.stroke([p, p+Vector((.03, -.01, -.10)), p+Vector((-.01, .0, -.16))], .07, .02, .5, color=GORE)
I.tube([(math.sin(a)*.80, .04-math.cos(a)*.68, -.28) for a in [1.2+.4*k for k in range(10)]], [.04]*10, APRD, 6, .020, True)
# other people's teeth
for k in range(11): a = -1.25+.25*k; p = Vector((math.sin(a)*.56, -.02-math.cos(a)*.56, .80-.16*math.cos(a))); I.spike(p, p+Vector((math.sin(a)*.05, -.07, -.15-.03*(k % 3))), .040, BONE_, (0, 0, 0), 5, .016, .8, True)
I.stroke([(math.sin(a)*.57, -.03-math.cos(a)*.57, .81-.16*math.cos(a)) for a in [-1.5+.25*k for k in range(13)]], .030, .004, .05)
for e in (-1, 1): I.ball((e*.62, .02, .74), (.28, .27, .27), SL if e < 0 else SD, 11, 8, .036); [I.stroke([(e*(.70+.03*k), -.42+.06*k, .46-.10*k), (e*(.76+.02*k), -.30+.05*k, .54-.10*k)], .015, .006, .5) for k in range(4)]
I.tube([(0, .74, .02), (.10, .92, .06), (.02, 1.0, .18), (-.09, .92, .16), (-.02, .88, .04)], [.05, .045, .04, .035, .025], S_, 6, .022, True); I.build("BodyMesh", b); empty("Light", b, (0, -.80, .12))
# ---- the head: a snout, and a bonnet tied under it
h = empty("Skull", b, (0, -.10, 1.00)); I = Ink(901); I.ball((0, -.06, .24), (.42, .42, .38), S_, 13, 9, .042)
for e in (-1, 1): I.ball((e*.27, -.30, .12), (.20, .19, .21), SL if e < 0 else SD, 9, 7, .028)
I.tube([(0, -.30, .20), (0, -.52, .15), (0, -.68, .14)], [(.29, .25), (.235, .195), (.23, .185)], S_, 12, .038, True, cols=skin(12)); I.mesh([(math.cos(a)*.215, -.70, .14+math.sin(a)*.17) for a in [k*math.tau/12 for k in range(12)]], [list(range(12))], hexc("#c99a90"), hull=.020)
for e in (-1, 1):
    I.mesh([(e*.085+math.cos(a)*.046, -.712, .145+math.sin(a)*.068) for a in [k*math.tau/8 for k in range(8)]], [list(range(8))], hexc("#1a0c0f"), hull=0); I.stroke([(e*.20, -.44, .27), (e*.13, -.60, .29), (e*.04, -.64, .30)], .018, .006, .4)
    # she does not need eyes for this
    I.mesh([(e*.185+math.cos(a)*.098, -.435+.03*abs(math.cos(a)), .345+math.sin(a)*.078) for a in [k*math.tau/10 for k in range(10)]], [list(range(10))], hexc("#0d0709"), hull=.018); I.ball((e*.175, -.440, .338), (.027, .020, .030), hexc("#f2e8cc"), 6, 5, .0); I.tube([(e*.31, -.36, .42), (e*.19, -.46, .455), (e*.05, -.46, .405)], [.040, .058, .036], SD, 7, .022, True)
    for k in range(2): I.stroke([(e*(.13+.05*k), -.462, .265), (e*(.12+.06*k), -.475, .20-.03*k)], .026, .008, .6, color=hexc("#3a0f14"))
    I.spike((e*.19, -.54, .06), (e*.29, -.66, .33), .056, BONE_, (e*.05, 0, 0), 6, .022, .9, True)
    # ears that have been bitten
    q = lambda u, v, w: Vector((e*(.34+u), .02-w, .44+v)); V = [q(0, .08, .02), q(.22, .20, .10), q(.46, .08, .16), q(.40, -.04, .20), q(.44, -.16, .20), q(.30, -.20, .18), q(.10, -.12, .10)]; g = list(range(7)); g = g if e < 0 else g[::-1]; I.mesh(V, [g, g[::-1]], [S_ if e < 0 else SD]*2, hull=.030); I.stroke([V[0]*.5+V[1]*.5+Vector((0, -.02, -.04)), V[2]*.8+V[6]*.2+Vector((0, -.02, 0))], .018, .006, .4)
I.ball((0, .03, .30), (.455, .43, .40), CLOTH, 13, 9, .040, xf=Matrix.Translation((0, .06, .05)))
I.tube([(math.sin(a)*.475, -.10-.16*math.cos(a)*0-.10*math.cos(a), .34+.36*math.cos(a)) for a in [-1.9+.38*k for k in range(11)]], [(.075, .10)]*11, CLOTHL, 7, .026, True, cols=[CLOTHL, CLOTHL, CLOTH, CLOTHD, CLOTHD, CLOTH, CLOTHL])          # the frill round her face
for k in range(9): a = -1.6+.4*k; I.stroke([(math.sin(a)*.47, -.20-.10*math.cos(a), .34+.36*math.cos(a)), (math.sin(a)*.53, -.16-.10*math.cos(a), .35+.43*math.cos(a))], .020, .006, .2)
for k in range(8): a = -1.2+.34*k; rag(I, (math.sin(a)*.40, .14+.34*math.cos(a), .14), (math.sin(a)*.35, .30, -1), .52+.18*(k % 2), .12, [CLOTH if k % 3 else CLOTHL, CLOTHD])
for e in (-1, 1): I.tube([(e*.44, -.10, .16), (e*.30, -.30, -.08), (0, -.38, -.13)], [.030, .032, .034], CLOTHL, 6, .020, True); rag(I, (e*.02, -.40, -.13), (e*.45, -.15, -1), .30, .055, [CLOTHL, CLOTH])
I.build("SkullMesh", h)
j = empty("Jaw", h, (0, -.24, .06)); I = Ink(902); I.tube([(0, .02, 0), (0, -.18, -.04), (0, -.34, -.03)], [(.24, .10), (.19, .085), (.12, .06)], SD, 10, .030, True, cols=skin(10)); I.mesh([(math.sin(a)*.16, -.20-.12*math.cos(a), .045) for a in [k*math.tau/10 for k in range(10)]], [list(range(10))], hexc("#3a1216"), hull=0)
for k in range(5): a = -1.0+.5*k; I.spike((math.sin(a)*.15, -.20-.13*math.cos(a), .02), (math.sin(a)*.16, -.22-.14*math.cos(a), .12+.02*(k % 2)), .026, BONE_, (0, 0, 0), 5, .012, .9, True)
I.build("JawMesh", j)
# ---- arms like hams, one of them with the spade
for e, nm in ((-1, "R"), (1, "L")):
    a = empty("Arm"+nm, b, (e*.66, .0, .74)); I = Ink(903+e); I.tube([(0, 0, .02), (e*.16, -.03, -.30), (e*.13, -.10, -.50), (e*.08, -.17, -.74)], [.24, .20, .155, .13], S_, 11, .040, True, cols=skin(11)); I.ball((e*.07, -.20, -.84), (.155, .155, .145), SL if e < 0 else S_, 10, 8, .034)
    for k in range(3): I.tube([(e*.07+(k-1)*.085, -.32, -.82), (e*.07+(k-1)*.085, -.36, -.92), (e*.07+(k-1)*.080, -.28, -.97)], [.050, .046, .030], S_, 7, .020, True)
    I.tube([(e*.10+math.cos(q)*.165, -.13+math.sin(q)*.165, -.60-.03*math.cos(q)) for q in [k*math.tau/10 for k in range(11)]], [.034]*11, CLOTHL, 5, .016, True); I.build("ArmMesh"+nm, a)
    l = empty("Leg"+nm, root, (e*.36, .02, .62)); I = Ink(906+e); I.tube([(0, 0, .10), (e*.02, -.04, -.20), (e*.02, .02, -.44)], [.29, .235, .155], S_, 10, .038, True, cols=skin(10)); I.tube([(e*.02, 0, -.42), (e*.02, -.03, -.52), (e*.02, -.07, -.62)], [(.15, .15), (.155, .165), (.19, .21)], hexc("#241a1c"), 9, .030, False); I.stroke([(e*.02, -.27, -.50), (e*.02, -.29, -.62)], .040, 0, .1); I.build("LegMesh"+nm, l)
s = empty("Spade", bpy.data.objects["ArmR"], (-.07, -.24, -.86)); I = Ink(909); I.tube([(0, 0, .92), (.012, 0, .30), (-.010, 0, -.40), (0, 0, -1.02)], [.040, .044, .043, .040], SHAFT, 7, .024, True, cols=skin(7, SHAFT, shade(SHAFT, .65), shade(SHAFT, 1.35))); I.tube([(-.17, 0, .92), (0, 0, .95), (.17, 0, .92)], [.040, .046, .040], shade(SHAFT, 1.1), 7, .022, True)
q = [(-.26, -.98), (-.29, -1.22), (-.25, -1.48), (-.10, -1.68), (0, -1.75), (.10, -1.68), (.25, -1.48), (.29, -1.22), (.26, -.98), (.07, -.94), (0, -.88), (-.07, -.94)]; m = len(q); V = [Vector((x, -.03-.04*(1-(x/.3)**2), z)) for x, z in q]+[Vector((x, .03-.04*(1-(x/.3)**2), z)) for x, z in q]; I.mesh(V, [list(range(m)), list(range(2*m-1, m-1, -1))]+[[(k+1) % m, k, m+k, m+(k+1) % m] for k in range(m)], [IRON_, IRONL]+[IRONL]*m, hull=.032)
for y in (-.085, .010): I.mesh([(-.24, y, -1.40), (-.10, y, -1.34), (.06, y, -1.44), (.23, y, -1.36), (.25, y, -1.48), (.10, y, -1.67), (0, y, -1.73), (-.10, y, -1.67), (-.25, y, -1.48)], [list(range(9)) if y < 0 else list(range(9))[::-1]], GORE, hull=0); I.stroke([(0, y, -1.0), (0, y, -1.34)], .022, .006, .3)
I.build("SpadeMesh", s)
export(os.path.join(OUT, "sow.glb")); print("OK sow", sum(len(p.vertices)-2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons), "tris")
