"""Synthesises every sound effect and the ambience bed."""
import os, numpy as np, wave
from scipy.signal import butter, sosfilt
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/audio"); R = 32000; g = np.random.default_rng(5)
def t(d): return np.arange(int(R*d))/R
def n(d): return g.standard_normal(int(R*d))
def bp(x, lo, hi): return sosfilt(butter(2, [lo, hi], 'band', fs=R, output='sos'), x)
def lp(x, f): return sosfilt(butter(2, f, 'low', fs=R, output='sos'), x)
def env(d, a=.004, k=8.): T = t(d); return np.minimum(T/a, 1)*np.exp(-T*k)
def sweep(d, f0, f1, k=6.): T = t(d); return np.sin(2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-T*k))/R)
def save(name, x, v=.8):
    x = np.tanh(x/np.abs(x).max()*1.4)/np.tanh(1.4)*v; f = min(200, len(x)//4)
    if name not in ("ambience", "fire", "fight", "dusk"): x[-f:] *= np.linspace(1, 0, f)
    with wave.open(f"{O}/{name}.wav", "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x*32767).astype('<i2').tobytes())
def sw(d, lo, hi, pk=.35):
    T = t(d)/d; e = np.exp(-((T-pk)/.17)**2); x = n(d); return (bp(x, lo, lo*2.2)*(1-T)+bp(x, hi, hi*1.7)*T)*e
for i in range(3): save(f"swing{i+1}", sw(.24+.05*(i == 2), 600+150*i, 1900+300*i)+.12*sweep(.24+.05*(i == 2), 2600, 1200)*env(.24+.05*(i == 2), .03, 14), .5)
d = .32; save("hit", 1.3*sweep(d, 260, 55, 22)*env(d, .001, 12)+.9*bp(n(d), 900, 5000)*env(d, .001, 38)+.3*lp(n(d), 500)*env(d, .001, 14), .95)
d = .6; save("kill", 1.2*sweep(d, 300, 36, 12)*env(d, .001, 6)+.7*bp(n(d), 500, 4000)*env(d, .001, 14)+.35*bp(n(d), 2500, 7000)*env(d, .05, 9), .95)
d = .45; save("hurt", sweep(d, 420, 90, 9)*env(d, .002, 9)+.5*np.sign(sweep(d, 190, 70, 8))*env(d, .002, 11)+.6*bp(n(d), 300, 2500)*env(d, .001, 20), .8)
d = .7; T = t(d); save("block", sum(a*np.sin(2*np.pi*f*T)*np.exp(-T*k) for f, a, k in ((523, .6, 9), (1187, .5, 12), (1911, .4, 16), (2873, .3, 22), (4211, .2, 30)))+.8*bp(n(d), 1500, 6000)*env(d, .001, 45), .7)
d = .3; save("dodge", sw(d, 300, 900, .3)+.4*lp(n(d), 300)*env(d, .01, 14), .5)
for i in range(3): d = .11; save(f"step{i+1}", lp(n(d), 700+200*i)*env(d, .002, 45)+.4*bp(n(d), 1800, 5000)*env(d, .004, 60), .3)
d = 1.0; T = t(d); save("grind", (lp(n(d), 260)*1.6+bp(n(d), 300, 1400)*.5)*(0.6+.4*np.sign(np.sin(2*np.pi*13*T+2*np.sin(9*T))))*np.minimum(1, np.minimum(T, d-T)/.02), .6)
d = 1.3; T = t(d); save("click", sweep(d, 160, 42, 16)*env(d, .001, 7)+.6*lp(n(d), 900)*env(d, .001, 20)+.35*sum(np.sin(2*np.pi*f*T)*np.exp(-T*3.5)*np.minimum(1, T/.04) for f in (330, 495, 660)), .85)
d = 2.0; T = t(d); save("rune", sum(np.sin(2*np.pi*f*(1+.002*np.sin(5*T))*T)*np.exp(-np.maximum(0, T-o)*2.4)*(T > o)*np.minimum(1, np.maximum(0, T-o)/.01) for f, o in ((440, 0), (554.4, .12), (659.3, .24), (880, .36), (1318.5, .5))), .55)
d = 2.6; T = t(d); save("door", (lp(n(d), 170)*2.2+bp(n(d), 200, 900)*.35*(.6+.4*np.sin(2*np.pi*9*T)))*np.minimum(1, T/.1)*np.minimum(1, (d-T)/.25)+np.r_[np.zeros(int(R*2.2)), 2.5*sweep(.4, 140, 35, 12)*env(.4, .001, 9)][:len(T)], .85)
d = .5; T = t(d); save("growl", np.sign(np.sin(2*np.pi*np.cumsum(82+22*np.sin(2*np.pi*3*T)+12*lp(n(d), 60))/R))*.4*env(d, .08, 4)*(1+.5*np.sin(2*np.pi*31*T))+.5*bp(n(d), 300, 1100)*env(d, .08, 5), .45)
d = .35; save("lunge", sw(d, 500, 1400, .25)+.6*np.sign(sweep(d, 210, 95, 7))*env(d, .01, 9)*.6, .55)
d = .4; save("lantern", bp(n(d), 500, 3000)*env(d, .03, 9)+.5*sweep(d, 300, 620, 10)*env(d, .02, 9), .4)
def loop(x, f): m = int(R*f); y = x[:-m].copy(); w = np.linspace(0, 1, m); y[:m] = y[:m]*np.sqrt(w)+x[-m:]*np.sqrt(1-w); return y
d = 5; x = lp(n(d), 400)*.5; 
for _ in range(80): i = g.integers(0, len(x)-900); x[i:i+800] += bp(n(.025), 1000, 6000)*np.exp(-np.arange(800)/120)*g.uniform(.5, 2.4)
save("fire", loop(x, .5), .4)
d = 17; T = t(d); x = bp(n(d), 120, 420)*(1+.6*np.sin(2*np.pi*T/8))+.45*bp(n(d), 500, 1000)*(.5+.5*np.sin(2*np.pi*T/5.33+1))**2
x = x/np.abs(x).max()+.13*sum(np.sin(2*np.pi*f*T+p)*(.6+.4*np.sin(2*np.pi*T/q)) for f, p, q in ((55, 0, 16), (82.5, 1, 8), (110.25, 2, 5.33), (130.75, .5, 16)))
save("ambience", loop(x, 1.0), .45)
# the living room: gusts, blood, birds
d = 3.2; T = t(d); e = np.exp(-((T-1.25)/.62)**2); x = bp(n(d), 180, 700)*e+.55*bp(n(d), 700, 2200)*e**2+.10*bp(n(d), 2500, 6500)*e**2*(np.sin(2*np.pi*23*T) > 0); save("gust", x, .6)
d = .34; T = t(d); save("wet", (bp(n(d), 250, 1300)*np.exp(-T*24)+.8*bp(n(d), 1300, 3600)*np.exp(-T*30)*(.5+.5*np.sin(2*np.pi*(38+60*T)*T))+.7*sweep(d, 340, 90, 16)*env(d, .004, 22)), .6)
d = .8; T = t(d); save("flap", bp(n(d), 260, 1500)*np.maximum(0, np.sin(2*np.pi*9.5*T))**3*np.exp(-T*2.6), .5)
d = .75; T = t(d); f = 560+90*np.sin(np.pi*np.minimum(1, (T % .36)/.26)); g_ = np.sin(np.pi*np.minimum(1, (T % .36)/.25))**.6*(T < .62); save("caw", np.tanh(3*sum(np.sin(2*np.pi*np.cumsum(f*k)/R)/k for k in (1, 2, 3, 4, 5)))*g_*(.7+.3*np.sin(2*np.pi*74*T))+.3*bp(n(d), 1200, 3200)*g_, .4)
# the viaduct: the leap, the drop, the bloom and the Bell Warden
d = .62; save("leap", sw(d, 350, 1500, .28)+.7*sw(d, 180, 520, .45)+.10*sweep(d, 500, 1250, 5)*env(d, .08, 7), .6)
d = .30; save("land", 1.1*sweep(d, 170, 50, 20)*env(d, .001, 14)+.6*lp(n(d), 900)*env(d, .001, 26), .6)
d = 1.1; T = t(d); save("fall", sweep(d, 620, 120, 2.2)*env(d, .03, 2.6)*.35+bp(n(d), 300, 1600)*np.minimum(1, T/.3)*np.exp(-T*2.2), .5)
d = .34; save("spit", sweep(d, 760, 210, 14)*env(d, .003, 12)+.5*bp(n(d), 500, 2400)*env(d, .002, 22), .45)
d = 3.6; T = t(d); save("bell", sum(a*np.sin(2*np.pi*f*T*(1+.0006*np.sin(7*T)))*np.exp(-T*k) for f, a, k in ((98, 1, .8), (196.6, .8, 1.1), (235, .55, 1.5), (294, .4, 1.9), (393, .5, 2.2), (523, .25, 3.2), (787, .2, 4.5), (1244, .12, 7)))+.4*bp(n(d), 900, 4000)*env(d, .001, 40), .8)
d = 1.1; T = t(d); save("slam", 1.7*sweep(d, 150, 28, 9)*env(d, .001, 4.5)+lp(n(d), 700)*env(d, .001, 8)+.5*bp(n(d), 700, 3500)*env(d, .002, 16)+.3*bp(n(d), 300, 1500)*np.exp(-T*4)*(n(d) > 1.2), .98)
d = .9; T = t(d); save("thorns", (bp(n(d), 400, 2600)*(np.sin(2*np.pi*(26-12*T)*T) > .1)+lp(n(d), 240)*1.4)*np.exp(-T*3.4)*np.minimum(1, T/.02), .6)
d = 1.5; T = t(d); save("heal", sum(np.sin(2*np.pi*f*T)*np.exp(-np.maximum(0, T-o)*4)*(T > o) for f, o in ((523.25, 0), (659.3, .09), (784, .18), (1046.5, .27))), .4)
d = 1.8; T = t(d); save("burn", bp(n(d), 200, 1800)*np.minimum(1, T/.25)*np.exp(-T*1.4)+.5*bp(n(d), 2000, 7000)*(n(d) > 2.1)*np.exp(-T*1.1)*3, .6)
# the harvest: wheat, pumpkins, scarecrows and the mill
d = .30; save("reap", sw(d, 1400, 4200, .3)+.7*bp(n(d), 2500, 8000)*env(d, .01, 16)*(n(d) > .7)*2, .42)
d = .50; T = t(d); save("smash", 1.0*sweep(d, 210, 48, 18)*env(d, .001, 11)+.8*bp(n(d), 350, 1900)*np.exp(-T*17)*(.6+.4*np.sin(2*np.pi*(30+50*T)*T))+.5*bp(n(d), 1500, 5000)*env(d, .001, 34), .75)
d = .95; T = t(d); save("fuse", bp(n(d), 2600, 8500)*np.minimum(1, T/.03)*(.35+.65*T/d)*(.7+.3*np.sign(np.sin(2*np.pi*(14+26*T)*T)))+.22*np.sin(2*np.pi*np.cumsum(380+720*(T/d)**2)/R)*np.minimum(1, T/.05), .42)
d = 1.3; T = t(d); save("burst", 1.6*sweep(d, 180, 26, 10)*env(d, .001, 4.2)+1.0*lp(n(d), 1100)*env(d, .001, 7)+.5*bp(n(d), 900, 5200)*env(d, .001, 13)+.35*bp(n(d), 1800, 7000)*np.exp(-T*3)*(n(d) > 1.9)*2, .95)
d = .9; T = t(d); f = 150+60*np.sin(2*np.pi*1.1*T+.6)+25*np.sin(2*np.pi*3.7*T); save("creak", bp(np.sign(np.sin(2*np.pi*np.cumsum(f*(.5+.5*(n(d) > -.4)))/R))*(.6+.4*np.sin(2*np.pi*17*T)), 350, 2400)*np.sin(np.pi*T/d)**.7+.12*bp(n(d), 1500, 5000)*np.sin(np.pi*T/d), .42)
d = .42; T = t(d); save("twang", sum(a*np.sin(2*np.pi*f*(1+.012*np.exp(-T*20))*T)*np.exp(-T*k) for f, a, k in ((174, 1, 9), (349, .6, 13), (523, .4, 18), (880, .25, 26)))+.7*bp(n(d), 1200, 5000)*env(d, .001, 34), .6)
d = 1.1; T = t(d); save("rustle", bp(n(d), 1600, 7000)*np.maximum(0, np.sin(2*np.pi*5.2*T+1.5*np.sin(7*T)))**2*np.exp(-T*2.0)+.5*bp(n(d), 700, 2400)*np.exp(-((T-.25)/.2)**2), .45)
d = 13; T = t(d); x = .10*bp(n(d), 200, 700)                       # dusk: crickets near and far over a low hum
for f, p, q, a in ((4150, .0, 1.31, .55), (4480, .4, 1.73, .30), (3720, .9, 2.17, .22)): x += a*np.sin(2*np.pi*f*T)*np.maximum(0, np.sin(2*np.pi*31*T))*(((T+p) % q) < .42)*np.sin(np.pi*np.minimum(1, ((T+p) % q)/.42))
save("dusk", loop(x, 1.0), .16)
# the fight bed: eight bars of low drums, a bowed fifth and a far bell, 100 to the minute
b = .6; d = b*16+1.0; T = t(d); x = np.zeros(len(T))
def put(at, y, v): i = int(at*R); y = y[:max(0, len(x)-i)]; x[i:i+len(y)] += y*v
for k in range(16):
    put(k*b, 1.5*sweep(.5, 120, 40, 14)*env(.5, .002, 8)+.3*lp(n(.5), 500)*env(.5, .001, 20), 1.0 if k % 4 == 0 else .55)
    if k % 4 in (1, 3): put(k*b+b/2, sweep(.3, 190, 80, 18)*env(.3, .002, 13), .5)
    if k % 8 in (3, 7): put(k*b+b*.75, sweep(.3, 210, 95, 18)*env(.3, .002, 14), .42)
    put(k*b+b/2, bp(n(.1), 3000, 8000)*env(.1, .002, 50), .09)
for f, a in ((55, .5), (82.4, .32), (110, .2)):
    q = np.where((T // (b*8)).astype(int) % 2 == 0, 1.0, 1.0595); x += .5*a*np.tanh(1.8*np.sin(2*np.pi*np.cumsum(f*q)/R))*(.55+.45*np.sin(2*np.pi*T/(b*4)-1.2))
for k in (0, 8): put(k*b, sum(a*np.sin(2*np.pi*f*t(3))*np.exp(-t(3)*q) for f, a, q in ((196, 1, 1.3), (235, .6, 1.8), (392, .4, 2.6))), .16)
y = x[:int(b*16*R)].copy(); y[:len(x)-len(y)] += x[len(y):]; save("fight", y, .75)
# a lamp remembers: glass, breath and a far voice without words. And iron on iron, for the guards
d = 3.2; T = t(d); save("echo", sum(a*np.sin(2*np.pi*f*T*(1+.0012*np.sin(5*T+f)))*np.minimum(1, T/.25)*np.exp(-T*k) for f, a, k in ((440, .5, 1.3), (554.4, .35, 1.5), (659.3, .4, 1.2), (987.8, .22, 1.9), (1318.5, .10, 2.4)))+.5*bp(n(d), 500, 1500)*np.sin(np.pi*T/d)**2*(.6+.4*np.sin(2*np.pi*3.1*T)), .42)
d = .55; T = t(d); save("clank", sum(a*np.sin(2*np.pi*f*T)*np.exp(-T*k) for f, a, k in ((523, .6, 13), (1187, .8, 17), (1903, .55, 22), (2711, .35, 30)))+.9*bp(n(d), 900, 5000)*env(d, .001, 40)+.6*sweep(d, 170, 60, 22)*env(d, .001, 18), .6)
# the fight, second round: a blade that is ready, a cinder picked up, and a blow that breaks something
d = .75; T = t(d); save("ready", sum(a*np.sin(2*np.pi*f*T)*np.exp(-T*k) for f, a, k in ((1318.5, .7, 6), (1975.5, .55, 7), (2637, .35, 9), (3951, .18, 14)))*np.minimum(1, T/.004)+.35*sw(d, 3000, 9000, .06)*np.exp(-T*18), .4)
d = .16; T = t(d); save("cinder", (np.sin(2*np.pi*(1150+900*T/d)*T)+.4*np.sin(2*np.pi*2900*T))*env(d, .002, 26)+.25*bp(n(d), 3000, 9000)*env(d, .001, 60), .35)
d = .42; T = t(d); save("crunch", 1.5*sweep(d, 240, 45, 24)*env(d, .001, 14)+1.0*bp(n(d), 500, 2600)*env(d, .001, 26)*(.5+.5*np.sign(np.sin(2*np.pi*46*T)))+.5*bp(n(d), 2500, 8000)*env(d, .001, 55), .9)
