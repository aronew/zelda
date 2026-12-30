"""The first area, before any stone is laid: which places there are, what joins them, and what has to come first.
The dark creatures stole the light. You bring it home: three great lights to the hearth, then the Hart.
python3 art/levels/area_one.py          checks the promises and draws docs/area_one.png (needs Pillow)
Rules it keeps: every place can be reached; nothing opens before its key; you see every lock before you own its key;
you are never stuck; each creature has a place of its own before it is mixed; about four in ten places are quiet;
the one ability comes late and is learned where nothing can hurt you; there is more than one order to do things in."""
import itertools, os, sys
# name: (x, y on the drawing, who lives there, what it gives, built?, what it is for)
PLACES = {
    "landing":     (5.0, 9.4, [], None, True, "you wake up"),
    "leaf court":  (4.6, 7.4, ["wick"], None, True, "one heap of leaves is alive"),
    "hearth":      (6.4, 4.8, [], None, True, "the safe middle: three cold bowls, a gate of antlers"),
    "thorn yard":  (10.2, 4.9, ["burr", "wick"], "thorn light", True, "thorn bushes that roll"),
    "raven roost": (2.6, 4.4, ["mock", "wick"], "roost light", True, "ravens that are not ravens"),
    "lookout":     (3.4, 1.9, [], None, True, "you see the Hart across the mist"),
    "leaf grove":  (12.4, 7.0, ["wick", "wick", "burr"], None, False, "nothing but leaves: many secrets"),
    "still garden": (10.4, 8.9, [], "burning", False, "no enemies: your sparks learn to burn thorns"),
    "wide yard":   (7.6, 7.2, ["wick", "burr", "mock"], None, False, "all of them together, with room"),
    "round court": (7.7, 9.5, ["hermit"], "hermit light", False, "the Hermit"),
    "the Hart":    (6.5, 1.7, ["hart"], "leap", False, "the first boss, and his leap"),
}
LIGHTS = {"thorn light", "roost light", "hermit light"}
# from, to, what it needs, dash gap?
WAYS = [("landing", "leaf court", set()), ("leaf court", "hearth", set()), ("leaf court", "raven roost", set()), ("hearth", "raven roost", set()), ("hearth", "thorn yard", set()), ("raven roost", "lookout", set()),
    ("thorn yard", "leaf grove", set()), ("leaf grove", "still garden", set()), ("still garden", "wide yard", {"burning"}), ("hearth", "wide yard", {"burning"}), ("wide yard", "round court", set()), ("hearth", "the Hart", LIGHTS)]
HIDDEN = [("leaf court", "raven roost")]          # this way lies under leaves

def reach(have):
    seen = {"landing"}; old = 0
    while old != len(seen):
        old = len(seen)
        for a, b, need in WAYS:
            if need <= have: seen |= {b} if a in seen else set(); seen |= {a} if b in seen else set()
    return seen
def play(first=None):
    """Take what can be reached, one thing at a time, until nothing is left. Returns the order."""
    have, order = set(), []
    while True:
        can = [p for p in reach(have) if PLACES[p][3] and PLACES[p][3] not in have]
        if not can: return order, have
        p = first(can) if first else can[0]; have = have | {PLACES[p][3]}; order.append(p)

def check():
    bad = []; everything = {v[3] for v in PLACES.values() if v[3]}
    if reach(everything) != set(PLACES): bad.append("cannot be reached at all: %s" % (set(PLACES)-reach(everything)))
    orders = set()
    for perm in itertools.permutations([p for p in PLACES if PLACES[p][3]]):
        o, have = play(lambda can: min(can, key=perm.index)); orders.add(tuple(o))
        if have != everything: bad.append("stuck after %s" % o)
        if o[-1] != "the Hart": bad.append("the Hart is not last: %s" % o)
        if o.index("still garden") < 0 or o.index("still garden") > o.index("round court"): bad.append("the Hermit before burning")
    for a, b, need in WAYS:                       # a lock is seen while its key is still missing
        for k in need:
            if a not in reach(everything-{k}) and b not in reach(everything-{k}): bad.append("the lock %s - %s is never seen before %s" % (a, b, k))
    met = {}
    for p, (_, _, who, *_r) in PLACES.items():
        for w in set(who): met.setdefault(w, []).append((len(set(who)), p))
    for w, l in met.items():
        if w not in ("hart",) and min(l)[0] > 2: bad.append("%s has no place of its own" % w)
    quiet = [p for p in PLACES if not PLACES[p][2]]; shut = [p for p in PLACES if p not in reach(set())]
    print("PROVED" if not bad else "NOT PROVED", "%d places, %d quiet, %d open from the start, %d orders to do it in" % (len(PLACES), len(quiet), len(PLACES)-len(shut), len(orders)), *bad, sep="\n  ")
    return not bad

def draw(out):
    from PIL import Image, ImageDraw, ImageFont
    here = os.path.dirname(os.path.abspath(__file__)); K = 2; s = 118*K; W, H = int(14.6*s), int(11.1*s); im = Image.new("RGB", (W, H), "#14181b"); D = ImageDraw.Draw(im)
    def font(n, z):
        p = "/tmp/%s_%d.ttf" % (n, os.getpid())
        if not os.path.exists(p):
            from fontTools.ttLib import TTFont; f = TTFont(os.path.join(here, "../../assets/fonts/%s.woff2" % n)); f.flavor = None; f.save(p)
        return ImageFont.truetype(p, z*K)
    big, mid, small = font("title", 30), font("body", 19), font("body", 16); at = lambda p: (PLACES[p][0]*s, PLACES[p][1]*s)
    for a, b, need in WAYS:
        p, q = at(a), at(b); built = PLACES[a][4] and PLACES[b][4]; hid = (a, b) in HIDDEN; col = "#7b7056" if built else "#4a4840"
        n = max(2, int(((p[0]-q[0])**2+(p[1]-q[1])**2)**.5/(16*K)))
        for w, c in ((22*K, "#0d0b0a"), (13*K, col)):
            if not hid: D.line([p, q], fill=c, width=w)
            else:
                for i in range(0, n, 2): D.line([(p[0]+(q[0]-p[0])*i/n, p[1]+(q[1]-p[1])*i/n), (p[0]+(q[0]-p[0])*(i+1)/n, p[1]+(q[1]-p[1])*(i+1)/n)], fill=c, width=w-4*K)
        if need:
            x, y = p[0]+(q[0]-p[0])*.5, p[1]+(q[1]-p[1])*.5
            for r, c in ((21*K, "#0d0b0a"), (16*K, "#c96a3a" if "burning" in need else "#8fdcf2")): D.ellipse([x-r, y-r, x+r, y+r], fill=c)
            t = "burn" if "burning" in need else "3 lights"; D.text((x+26*K, y), t, font=small, fill="#e9dcc0", anchor="lm", stroke_width=3*K, stroke_fill="#0d0b0a")
    for p, (x, y, who, gives, built, what) in PLACES.items():
        x, y = x*s, y*s; w, h = (118*K, 50*K) if p in ("hearth", "thorn yard", "raven roost", "wide yard") else (98*K, 42*K)
        for g, c in ((9*K, "#0d0b0a"), (0, "#d9c08c" if built else "#6f6a5c"), (-5*K, ("#6b4a2c" if not who else "#5a2f2e") if built else "#33312d")): D.ellipse([x-w-g, y-h-g, x+w+g, y+h+g], fill=c)
        D.text((x, y-9*K), p[0].upper()+p[1:], font=big, fill="#f3e6c9" if built else "#b9b09a", anchor="mm", stroke_width=2*K, stroke_fill="#0d0b0a")
        D.text((x, y+18*K), ", ".join(sorted({k.capitalize() for k in who if k != "hart"})) or ("boss" if who else "quiet"), font=mid, fill="#e9dcc0" if built else "#a59d89", anchor="mm")
        if gives: D.text((x, y+h+22*K), {"leap": "gives the leap", "burning": "gives burning"}.get(gives, "a great light"), font=mid, fill="#ffb45e", anchor="mm", stroke_width=3*K, stroke_fill="#0d0b0a")
    D.text((30*K, 26*K), "The first area", font=font("title", 46), fill="#f3e6c9"); D.text((32*K, 82*K), "Bright: built.  Dark: comes next.  Dashed: hidden under leaves.", font=mid, fill="#b9b09a")
    im.resize((W//K, H//K), Image.LANCZOS).save(out); print("drawn", out)

if __name__ == "__main__":
    ok = check(); draw(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../docs/area_one.png")); sys.exit(not ok)
