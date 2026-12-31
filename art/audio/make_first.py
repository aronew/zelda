"""Sounds of the first court. Yours are warm and dry (sparks, a blade); its are cold and hollow (wood, breath, stone).
Nothing here rings: no bells, no chimes, no tuned metal."""
import os, numpy as np, wave
from scipy.signal import butter, sosfilt
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/audio/first"); R = 32000; g = np.random.default_rng(21); os.makedirs(O, exist_ok=True)
def t(d): return np.arange(int(R*d))/R
def n(d): return g.standard_normal(int(R*d))
def bp(x, lo, hi): return sosfilt(butter(2, [lo, hi], 'band', fs=R, output='sos'), x)
def lp(x, f): return sosfilt(butter(2, f, 'low', fs=R, output='sos'), x)
def env(d, a=.004, k=8.): T = t(d); return np.minimum(T/a, 1)*np.exp(-T*k)
def sweep(d, f0, f1, k=6.): T = t(d); return np.sin(2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-T*k))/R)
def voice(f, tilt=1.2, m=9): return sum(np.sin(2*np.pi*np.cumsum(f*k)/R+k*1.7)/k**tilt for k in range(1, m))
def hall(x, wet=.5, size=1.0, tail=1.2):
    y = np.r_[x, np.zeros(int(R*tail))]; out = y.copy()
    for k, (dl, a) in enumerate(((.071, .5), (.113, .42), (.187, .34), (.269, .26), (.389, .18), (.547, .12))): m = int(R*dl*size); e = np.zeros_like(y); e[m:] = y[:-m]; out += wet*a*lp(e, 2800/(1+k*.6))
    return out
def save(name, x, v=.8, loop=False):
    x = np.tanh(x/np.abs(x).max()*1.35)/np.tanh(1.35)*v; f = min(400, len(x)//4)
    if not loop: x[-f:] *= np.linspace(1, 0, f)
    with wave.open(f"{O}/{name}.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype('<i2').tobytes())
# yours
for i in range(6): n(.17)                          # three sounds that are gone stood here; everything after them keeps its own noise
d = .16; save("chip", 1.1*sweep(d, 330, 90, 40)*env(d, .001, 28)+.9*bp(n(d), 800, 4200)*env(d, .001, 48), .7)
d = .30; T = t(d); save("whisk", bp(n(d), 500, 2600)*np.exp(-((T-.07)/.055)**2)+.6*bp(n(d), 180, 700)*np.exp(-((T-.10)/.07)**2), .5)
d = .62; T = t(d); u = T/d; save("inhale", (bp(n(d), 250, 1500)*(1-u)**.4*u**1.4*2.2+.7*lp(n(d), 260)*u*(1-u)*3+.55*np.sin(2*np.pi*np.cumsum(62+80*u**2)/R)*np.sin(np.pi*u)**.6), .75)
d = .95; T = t(d); save("stroke", 1.5*sweep(d, 210, 30, 12)*env(d, .001, 5.5)+1.1*bp(n(d), 700, 5200)*np.exp(-((T-.045)/.035)**2)*1.6+.9*bp(n(d), 1800, 8000)*env(d, .001, 22)+.5*lp(n(d), 420)*env(d, .004, 7)+.35*bp(n(d), 900, 3000)*np.exp(-T*6)*(n(d) > 1.0), .98)
d = .7; save("ouch", 1.2*sweep(d, 240, 44, 12)*env(d, .001, 8)+.8*bp(n(d), 250, 1900)*env(d, .001, 15)+.35*np.tanh(3*voice(230*np.exp(-t(d)*2.2)+90))*env(d, .01, 9), .92)
# its
d = .14; save("kindle", bp(n(d), 900, 3600)*env(d, .012, 26)+.9*sweep(d, 210, 330, 20)*env(d, .01, 24), .42)
d = .42; T = t(d); save("loose", bp(n(d), 260, 1700)*np.exp(-((T-.06)/.06)**2)+.9*sweep(d, 260, 74, 10)*env(d, .004, 9)+.35*bp(n(d), 1500, 5000)*env(d, .004, 16), .62)
d = .34; save("snuff", bp(n(d), 500, 2600)*env(d, .01, 14)+.4*sweep(d, 300, 90, 14)*env(d, .008, 14), .4)
d = .30; save("paw", 1.2*sweep(d, 130, 46, 26)*env(d, .001, 17)+.8*bp(n(d), 500, 2600)*np.exp(-((t(d)-.05)/.05)**2), .8)
d = 1.0; T = t(d); f = 88+46*np.sin(np.pi*np.minimum(1, T/.55))**2; save("bellow", hall((np.tanh(2.2*voice(f*(1+.02*np.sin(2*np.pi*27*T)), 1.0))*.8+.55*bp(n(d), 220, 1200))*np.minimum(1, T/.03)*np.exp(-T*2.5), .5, 1.0, .7), .85)
d = 2.0; T = t(d); f = 58+62*np.sin(np.pi*np.minimum(1, T/1.5))**2+4*np.sin(2*np.pi*5.5*T); save("waken", hall((np.tanh(2.6*voice(f, .95, 11))*(.75+.25*np.sin(2*np.pi*21*T))+.7*bp(n(d), 160, 900))*np.minimum(1, T/.25)*np.minimum(1, (d-T)/.6), .8, 1.4, 1.6), .9)
d = 1.0; T = t(d); save("crash", 1.7*sweep(d, 170, 30, 12)*env(d, .001, 6)+1.0*lp(n(d), 900)*env(d, .001, 9)+.9*bp(n(d), 500, 3200)*env(d, .001, 14)+.8*bp(n(d), 260, 1500)*np.exp(-T*5)*(n(d) > 1.3)*1.6, .98)
d = .9; T = t(d); save("alight", 1.6*sweep(d, 140, 28, 10)*env(d, .001, 5.5)+.8*lp(n(d), 700)*env(d, .001, 9)+.5*bp(n(d), 300, 1500)*np.exp(-((T-.10)/.09)**2), .95)
d = 1.5; T = t(d); save("scrabble", (bp(n(d), 500, 2800)*(np.sin(2*np.pi*(9+3*np.sin(5*T))*T) > .25)+.6*lp(n(d), 300))*np.minimum(1, T/.03)*np.minimum(1, (d-T)/.3), .6)
d = 2.2; T = t(d); f = 150*np.exp(-T*.55)+34; save("plunge", hall(np.tanh(2*voice(f, 1.0))*np.exp(-T*1.7)*.8+bp(n(d), 200, 1100)*np.exp(-T*1.4)*.6, .9, 1.8, 1.8), .75)
d = 3.0; T = t(d); f = 120*np.exp(-T*.75)+30; save("lastbreath", hall((np.tanh(2.2*voice(f*(1+.015*np.sin(2*np.pi*6*T)), 1.0, 10))*np.exp(-T*1.25)+.9*bp(n(d), 180, 1300)*np.exp(-((T-.9)/.9)**2)), .9, 1.6, 2.2), .9)
# the fight: skin drums, dry sticks and a low bowed string; 116 to the minute, eight bars
b = 60/116; bars = 8; L = int(R*b*4*bars); x = np.zeros(L+R*2)
def put(at, s, a=1.0): i = max(0, int(at*b*R)); x[i:i+len(s)] += s*a
def drum(f, k=9., d=.6): return sweep(d, f*2.3, f, 34)*env(d, .001, k)+.35*lp(n(d), 1400)*env(d, .001, 40)
def stick(d=.08): return bp(n(d), 1300, 3800)*env(d, .0006, 70)
for q in range(bars):
    o = q*4
    for at, f, a in ((0, 52, 1.2), (.75, 52, .7), (1.5, 66, .75), (2.5, 52, .95), (3.0, 78, .55), (3.5, 66, .6)): put(o+at, drum(f), a)
    if q % 2: [put(o+3+k*.25, drum(88+8*k, 13, .4), .38+.1*k) for k in range(4)]
    for k in range(16): put(o+k*.25+.004*g.standard_normal(), stick(), (.20 if k % 4 else .10)*(1.5 if k in (3, 6, 11, 14) else 1)*g.uniform(.7, 1.1))
for q in range(bars):
    f0 = (36.7, 36.7, 43.65, 36.7, 36.7, 34.65, 43.65, 41.2)[q]; d = b*4*1.02; T = t(d); s = np.tanh(1.6*voice(f0*2*(1+.004*np.sin(2*np.pi*5*T)), .9, 12)); e = np.minimum(1, T/.05)*np.minimum(1, (d-T)/.12)*(.45+.55*np.abs(np.sin(np.pi*T/(b*.5)))**.6)
    put(q*4, lp(s, 620)*e, .42); put(q*4, lp(s, 2200)*e*np.linspace(.1, 1, len(e))**2, .10)
y = x[:L].copy(); y[:R*2] += x[L:L+R*2]; save("drums", y, .8, True)
print("OK first sounds")
# ------------------------------------------------ the Wick: leaves, dry sticks and a throat
def sticks(d, k, lo=700, hi=3600, a=60, seed=1):
    q = np.random.default_rng(seed); x = np.zeros(int(R*d)+R//4)
    for i in range(k): m = int(q.uniform(0, 1)**1.6*R*d); L = .05+.03*q.random(); f = q.uniform(260, 620); s = bp(n(L), lo, hi)*env(L, .0005, a)+.7*sweep(L, f*1.5, f, 60)*env(L, .0005, a*.9); x[m:m+len(s)] += s*q.uniform(.4, 1)
    return x
d = .75; T = t(d); save("wburst", np.r_[bp(n(d), 900, 7000)*np.exp(-((T-.05)/.05)**2)*1.3+.8*bp(n(d), 1500, 9000)*(n(d) > .7)*np.exp(-T*5), np.zeros(R//4)]+.6*sticks(d, 7, seed=3), .7)
for i in range(3): save(f"wtick{i+1}", sticks(.03, 2, 900+300*i, 4600, 95, 11+i)[:R//8], .4)
d = .62; T = t(d); u = T/d; f = 95+150*u**2; save("wswell", (np.tanh(2.4*voice(f*(1+.05*np.sin(2*np.pi*31*T)), 1.0, 8))*(.4+.6*(np.sin(2*np.pi*(14+16*u)*T) > -.2))*.7+.6*bp(n(d), 500, 2400)*u)*u**.7*np.minimum(1, (d-T)/.03), .55)
d = .20; save("wspit", 1.2*sweep(d, 520, 130, 32)*env(d, .001, 22)+.8*bp(n(d), 700, 4200)*env(d, .002, 30), .6)
save("wknock", sticks(.42, 9, 400, 2600, 42, 21)+np.r_[.9*sweep(.3, 260, 90, 26)*env(.3, .001, 18), np.zeros(int(R*.42)+R//4-int(R*.3))], .85)
x = sticks(.55, 22, 500, 4200, 50, 31); d = .5; T = t(d); x[:len(T)] += .9*bp(n(d), 260, 1500)*env(d, .004, 9)+1.1*sweep(d, 190, 48, 18)*env(d, .001, 10); save("wbreak", x, .95)
d = .55; T = t(d); u = T/d; save("whome", bp(n(d), 300, 1800)*np.exp(-((T-.30)/.13)**2)+.8*lp(n(d), 500)*np.exp(-((T-.33)/.10)**2)+.35*np.sin(2*np.pi*np.cumsum(120+60*u)/R)*np.exp(-((T-.33)/.09)**2), .5)
print("OK wick sounds")
# ------------------------------------------------ the others: thorns that wind up and roll, a heavy bird, a statue that gets to its feet
g = np.random.default_rng(77)                      # their own noise, so that nothing above changes
d = .72; T = t(d); u = T/d; save("bcoil", (bp(n(d), 500, 2600)*(np.sin(2*np.pi*np.cumsum(9+30*u**2)/R) > .1)*(.35+.65*u)+.7*np.tanh(2*voice(58+70*u**2, 1.0, 7))*u)*np.minimum(1, T/.02)*np.minimum(1, (d-T)/.03)+.5*sticks(d-.25, 8, 500, 3000, 60, 41)[:len(T)], .6)
d = 1.15; T = t(d); f = 13.5-4*T; save("broll", (lp(n(d), 420)*1.6+.8*bp(n(d), 350, 1900)*(n(d) > .5))*(.35+.65*np.abs(np.sin(np.pi*np.cumsum(f)/R))**1.5)*np.minimum(1, T/.05)*np.minimum(1, (d-T)/.45), .7)
x = sticks(.30, 10, 400, 2800, 55, 43); d = .34; T = t(d); x[:len(T)] += 1.4*sweep(d, 210, 58, 24)*env(d, .001, 13)+.8*bp(n(d), 500, 2600)*env(d, .001, 34); save("bbounce", x, .85)
d = .42; T = t(d); save("mflap", sum(a*lp(n(d), 900)*np.exp(-((T-c)/.045)**2)+.4*a*bp(n(d), 900, 3800)*np.exp(-((T-c-.01)/.03)**2) for c, a in ((.06, 1.2), (.24, 1.0))), .7)
d = .50; T = t(d); f = (430-190*T/d)*(1+.05*np.sin(2*np.pi*47*T)); save("mcry", (np.tanh(3*voice(f, .7, 10))*(.55+.45*np.sin(2*np.pi*61*T))*.7+.6*bp(n(d), 900, 3600))*np.minimum(1, T/.03)*np.exp(-T*5.5), .5)
d = .26; T = t(d); u = T/d; save("mdrop", bp(n(d), 500, 3400)*u**1.6*np.minimum(1, (d-T)/.02)+.5*sweep(d, 700, 240, 6)*u, .5)
d = .5; T = t(d); x = 1.5*sweep(d, 260, 60, 30)*env(d, .001, 12)+1.0*bp(n(d), 1200, 6000)*env(d, .0006, 55)+.7*lp(n(d), 900)*env(d, .001, 16); save("mstick", x+.22*sweep(d, 150, 118, 9)*np.sin(2*np.pi*23*T)*env(d, .01, 7), .9)
d = 1.25; T = t(d); q = np.repeat(np.random.default_rng(9).uniform(.2, 1, 40), int(R*d)//40+1)[:len(T)]; save("hgrind", (bp(n(d), 160, 900)*1.5+.6*bp(n(d), 900, 3000))*lp(q, 40)*np.minimum(1, T/.08)*np.minimum(1, (d-T)/.35)+.5*np.tanh(2*voice(41+9*np.sin(2*np.pi*1.3*T), 1.0, 9))*np.minimum(1, (d-T)/.4)*np.minimum(1, T/.1), .8)
d = .7; T = t(d); save("hsit", 1.6*sweep(d, 120, 32, 14)*env(d, .001, 7)+.9*lp(n(d), 700)*env(d, .001, 13)+.5*bp(n(d), 300, 1600)*np.exp(-((T-.12)/.08)**2), .9)
d = .8; T = t(d); save("hcrack", 1.5*sweep(d, 220, 46, 18)*env(d, .001, 8)+1.1*bp(n(d), 900, 5200)*env(d, .0006, 40)+.9*bp(n(d), 500, 2600)*np.exp(-T*6)*(n(d) > 1.2)*1.7, .95)
print("OK the others")
# ------------------------------------------------ Lowlight: fire that comes back, and the wood that kept it. Warm things are breath and crackle, never a note.
def crackle(d, k, seed=1, a=.5): q = np.random.default_rng(seed); x = np.zeros(int(R*d)+R//8); [x.__setitem__(slice(m, m+len(s)), x[m:m+len(s)]+s*q.uniform(.2, 1)*a) for m, s in ((int(q.uniform(0, 1)*R*d), bp(q.standard_normal(int(R*.03)), 1200, 6500)*env(.03, .0004, 120)) for _ in range(k))]; return x
def whoomp(d, lo=70, k=4.0): T = t(d); return 1.3*sweep(d, lo*2.1, lo*.6, 9)*np.minimum(1, T/.05)*np.exp(-T*k)+.9*lp(n(d), 900)*np.minimum(1, T/.07)*np.exp(-T*k*1.1)+.4*bp(n(d), 900, 3600)*np.exp(-((T-.09)/.07)**2)
d = .9; x = crackle(d, 16, 51); y = whoomp(d); x[:len(y)] += y; save("catch", x, .62)
d = 2.6; x = crackle(d, 70, 52, .55); y = whoomp(d, 58, 1.5); x[:len(y)] += 1.2*y; save("roar", hall(x, .4, 1.2, .8), .92)
d = 1.5; T = t(d); x = sticks(d, 26, 260, 2600, 34, 53); y = np.tanh(2*voice(64+18*np.sin(2*np.pi*.9*T), 1.1, 8))*(bp(n(d), 6, 40)*6 > .1)*np.exp(-T*1.4); x[:len(y)] += .7*y+.8*bp(n(d), 200, 900)*np.exp(-((T-.25)/.2)**2); save("loosen", hall(x, .5, 1.1, .8), .85)
d = 2.4; T = t(d); f = 52+16*np.sin(np.pi*T/d)**2; x = np.tanh(2.6*voice(f*(1+.03*np.sin(2*np.pi*13*T)), 1.0, 10))*np.sin(np.pi*T/d)**.7; s = sticks(1.6, 14, 220, 1800, 30, 54); x[int(.5*R):int(.5*R)+len(s)] += .8*s[:len(x)-int(.5*R)]; save("groan", hall(x, .8, 1.7, 1.4), .85)
d = 1.7; T = t(d); x = sum(a*bp(n(d), 350*k, 700*k)*np.exp(-((T-c)/w)**2) for k, c, w, a in ((1.0, .35, .22, 1), (1.6, .75, .20, .8), (1.2, 1.15, .24, .7))); save("whisper", hall(x+.25*lp(n(d), 300)*np.sin(np.pi*T/d), 1.0, 1.5, 1.4), .42)
d = 1.1; x = crackle(d, 12, 55, .4); y = whoomp(d, 95, 3.2); x[:len(y)] += y+.5*bp(n(d), 260, 1200)*np.exp(-((t(d)-.45)/.2)**2); save("keepsake", x, .7)
print("OK Lowlight")

# ------------------------------------------------ things that break and things that burn
for i in range(2):
    d = .46; T = t(d); x = 1.0*bp(n(d), 900+300*i, 5200)*env(d, .0006, 42)+.9*sweep(d, 420-90*i, 150, 40)*env(d, .001, 30)+.6*lp(n(d), 700)*env(d, .001, 24)
    for k in range(7): m = int(R*(.035+.05*k*g.uniform(.6, 1.2))); L = min(int(R*.05), len(x)-m); x[m:m+L] += g.uniform(.2, .6)*bp(n(.05), 1500, 6500)[:L]*np.exp(-np.arange(L)/R*90)
    save(f"jar{i+1}", x, .62)
print("OK things that break")
# ------------------------------------------------ blood, teeth, and what you do with them. Wet, dry, bone on wood: nothing that rings.
g = np.random.default_rng(123)
def wet(d, lo=160, k=9.): T = t(d); return 1.2*sweep(d, lo*2.2, lo*.7, 14)*env(d, .004, k)+.7*bp(n(d), 240, 1100)*env(d, .01, k*1.3)*(.6+.4*np.sin(2*np.pi*(17+30*T)*T))
d = .42; T = t(d); save("gulp", wet(d, 120, 10)+.5*np.roll(wet(d, 170, 14), int(.13*R))*(T > .13), .62)
d = 1.0; T = t(d); x = np.zeros(len(T))
for k in range(4): m = int(R*(.08+.21*k)); y = wet(.20, 190+16*k, 17); L = min(len(y), len(x)-m); x[m:m+L] += y[:L]*(1-.12*k)
save("draught", x+.10*bp(n(d), 400, 1600)*np.sin(np.pi*T/d), .55)
def clack(f, d=.07, k=70.): return 1.0*bp(n(d), f*.8, f*2.6)*env(d, .0004, k*1.3)+.6*sweep(d, f*.75, f*.42, 60)*env(d, .0004, k)
for i in range(3): save(f"tooth{i+1}", np.r_[clack(1500+260*i, .06, 95), np.zeros(int(R*.012*i)), .4*clack(1250+210*i, .05, 110)], .34)
x = np.zeros(int(R*.62))
for k in range(16): m = int(R*(.02+.42*g.random()**1.2)); y = clack(g.uniform(1000, 2100), .06, 90); x[m:m+len(y)] += y*g.uniform(.3, 1)
save("teeth", x, .5)
d = .5; T = t(d); save("whet", bp(n(d), 1900, 7800)*(.55+.45*np.sin(2*np.pi*(34+26*T/d)*T))*np.sin(np.pi*np.minimum(1, T/d))**.7*(.35+.65*T/d)+.25*lp(n(d), 500)*np.sin(np.pi*T/d), .42)
d = .16; save("fit", 1.2*sweep(d, 260, 110, 40)*env(d, .0006, 30)+.8*bp(n(d), 700, 2600)*env(d, .0005, 60), .62)
d = .11; save("unfit", .8*sweep(d, 180, 90, 40)*env(d, .001, 34)+.5*bp(n(d), 400, 1500)*env(d, .001, 50), .5)
d = 1.0; T = t(d); x = sticks(.7, 16, 260, 2400, 40, 91); y = 1.3*sweep(d, 190, 48, 13)*env(d, .001, 7)+.9*bp(n(d), 350, 2400)*env(d, .001, 14); y[:min(len(x), len(y))] += .8*x[:len(y)]; save("lid", y, .8)
d = 1.6; T = t(d); x = 1.6*sweep(d, 150, 27, 9)*env(d, .002, 4.2)+1.1*lp(n(d), 800)*env(d, .002, 5)+.9*bp(n(d), 300, 2300)*np.exp(-T*3.4)*(n(d) > .9)*1.7; save("rubble", x, .95)
d = 1.9; T = t(d); u = T/d; x = np.tanh(2.2*voice(46+60*u**3, 1.05, 9))*(bp(n(d), 5, 34)*7 > .15)*np.minimum(1, T/.05)*(.3+.7*u)*(T < 1.75)+.7*bp(n(d), 240, 1400)*u**2.2*(T < 1.8); save("felling", x, .8)
print("OK blood and teeth")
# somebody has noticed you: a breath drawn in through wood. And the way the Tailor talks: low, through a closed mouth, one syllable to every few letters
d = .95; T = t(d); u = T/d; save("heed", (bp(n(d), 260, 1300)*np.sin(np.pi*u)**1.6*u*1.8+.45*np.tanh(1.8*voice(64+26*u**2, 1.1, 8))*np.sin(np.pi*u)**2+.5*bp(n(d), 700, 2600)*(np.sin(2*np.pi*(5+9*u)*T) > .72)*u*(1-u)*3)*np.minimum(1, T/.03), .5)
for i, (f0, f1, lo, hi, d) in enumerate(((104, 92, 240, 760, .17), (118, 126, 320, 1050, .14), (92, 80, 200, 620, .21))): T = t(d); u = T/d; save(f"mumble{i+1}", (bp(np.tanh(1.6*voice(f0+(f1-f0)*u+3*np.sin(2*np.pi*27*T), .8, 14)), lo, hi)*1.6+.10*bp(n(d), 500, 1800))*np.minimum(1, T/.018)*(1-u)**.7, .42)
# ------------------------------------------------ Hell. A river of fire far below, a bored giant, a mattress that has waited two hundred years, and soil. Nothing here screams.
g = np.random.default_rng(606)
def seamless(x, over): a = int(R*over); y = x[:-a].copy(); u = np.linspace(0, 1, a); y[:a] = y[:a]*np.sqrt(u)+x[-a:]*np.sqrt(1-u); return y
def blub(f, d=.34): T = t(d); return np.sin(2*np.pi*np.cumsum(f*(1+1.5*(T/d)**2))/R)*np.exp(-((T-.08)/.07)**2)+.35*bp(n(d), 240, 900)*np.exp(-((T-.15)/.03)**2)
d = 9.0; T = t(d); x = 1.5*lp(n(d), 95)*(.75+.25*np.sin(2*np.pi*.21*T))+.55*bp(n(d), 90, 330)*(.6+.4*np.sin(2*np.pi*.13*T+1))+.10*bp(n(d), 900, 2600)*(.5+.5*np.sin(2*np.pi*.17*T+2))
for k in range(26): m = int(g.uniform(0, d-.5)*R); y = blub(g.uniform(48, 120), g.uniform(.26, .5)); x[m:m+len(y)] += y*g.uniform(.15, .55)
c = crackle(d, 46, 61, .22)[:len(x)]; save("hell", seamless(x+c, 1.5), .75, True)
d = 1.1; T = t(d); save("sizzle", 1.2*sweep(d, 160, 44, 16)*env(d, .001, 11)+1.3*bp(n(d), 1500, 7600)*(.6+.4*np.sin(2*np.pi*23*T))*np.minimum(1, T/.02)*np.exp(-T*4.2)+.6*bp(n(d), 300, 1200)*np.exp(-((T-.10)/.08)**2), .8)
d = .12; save("knuckle", 1.2*sweep(d, 230, 96, 46)*env(d, .0006, 38)+.6*bp(n(d), 500, 2100)*env(d, .0005, 80), .6)
d = 2.3; T = t(d); u = T/d; save("sigh", bp(n(d), 130, 900)*(.9*np.exp(-((u-.20)/.13)**2)*.55+1.25*np.exp(-((u-.60)/.18)**2))+.40*np.tanh(1.7*voice(46-9*u, 1.0, 12))*np.exp(-((u-.60)/.17)**2), .7)
d = .55; T = t(d); u = T/d; save("page", bp(n(d), 900, 5600)*(np.exp(-((u-.22)/.10)**2)*.7+np.exp(-((u-.62)/.12)**2))*(.6+.4*(lp(n(d), 60)*9 > 0))+.3*lp(n(d), 500)*np.exp(-((u-.74)/.05)**2), .4)
d = .42; T = t(d); save("mattress", 1.7*sweep(d, 128, 44, 24)*env(d, .003, 12)+1.0*lp(n(d), 520)*env(d, .004, 17)+.35*bp(n(d), 1400, 5200)*np.exp(-((T-.07)/.05)**2), .9)
x = np.zeros(int(R*1.5))                            # he laughs through his teeth, falling over
for k in range(8): dd = .15; T = t(dd); f = 250-13*k+36*np.sin(np.pi*T/dd); y = (np.tanh(2.0*voice(f, .85, 11))*.8+.5*bp(n(dd), 700, 2800))*np.sin(np.pi*np.minimum(1, T/dd))**.6; m = int(R*(.02+.158*k+.010*g.standard_normal())); m = max(0, m); x[m:m+len(y)] += bp(y, 260, 2300)*(1-.085*k)
save("laugh", x, .55)
d = 1.0; T = t(d); u = T/d; save("dig", (bp(n(d), 220, 1500)*(.45+.55*(lp(n(d), 34)*14 > .1))*np.exp(-((u-.34)/.20)**2)*1.4+.8*lp(n(d), 260)*np.exp(-((u-.40)/.22)**2)+.5*bp(n(d), 900, 3600)*(n(d) > 1.6)*np.exp(-((u-.62)/.22)**2)), .7)
d = 1.5; T = t(d); save("soil", 1.7*sweep(d, 140, 34, 13)*env(d, .002, 6)+1.2*lp(n(d), 720)*env(d, .003, 7)+.9*bp(n(d), 350, 2400)*np.exp(-T*3.0)*(n(d) > 1.0)*1.5+.5*bp(n(d), 200, 900)*np.exp(-((T-.30)/.2)**2), .95)
print("OK Hell")
