"""What every small dark creature is made of: charred wood, old bone, torn black strips and dead leaves."""
from inkkit import *
COAT = [hexc(c) for c in ("#2a2422", "#1c1817", "#3a302b", "#141111")]; LEAF = [hexc(c) for c in ("#6b3332", "#80433d", "#5c2e2d", "#8c4340", "#7d3b3a", "#94503c")]
BONE, BONED = hexc("#ddd0b2"), hexc("#94866a"); BARK, BARKD = hexc("#5b4639"), hexc("#2f2520")
STAR = [(0, 1.0), (.22, .42), (.62, .62), (.66, .18), (1.0, -.05), (.52, -.30), (.42, -.62), (.0, -.42), (-.42, -.62), (-.52, -.30), (-1.0, -.05), (-.66, .18), (-.62, .62), (-.22, .42)]
def leaf(I, c, n, size, col, turn):
    """One dead leaf lying against n, dark underneath, with an ink edge."""
    n = Vector(n).normalized(); u = n.orthogonal().normalized(); w = n.cross(u); u, w = u*math.cos(turn)+w*math.sin(turn), w*math.cos(turn)-u*math.sin(turn); c = Vector(c)
    for k, off, cc in ((1.0, .012, col), (1.30, 0.0, INK)):
        V = [c+n*off+n*.10*size*(1 if k == 1 else .6)]+[c+n*off+(u*x+w*y)*size*k-n*.18*size*(x*x+y*y) for x, y in STAR]; m = len(STAR); F = [[0, 1+i, 1+(i+1) % m] for i in range(m)]
        I.mesh(V, F, [shade(cc, 1.0 if i % 2 else .80) for i in range(m)] if k == 1 else cc, False, 0); I.mesh(V, [list(reversed(f)) for f in F], INK if k > 1 else shade(col, .55), False, 0)
def rag(I, p, d, L, w, cols): d = Vector(d).normalized(); I.spike(p, Vector(p)+d*L, w, cols[0], Vector((0, 0, .10*L)), 5, .020, .26, cols=[cols[0], cols[1], cols[1], cols[0], COAT[3]])
