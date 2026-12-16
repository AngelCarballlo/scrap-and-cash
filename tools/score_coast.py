"""Six original 40-second day scores. Run with Python + NumPy + FFmpeg/libvorbis.

The coast shares a four-note call (D, E, F#, A), not a backing track. Each
arrangement closes its own phrase on the 40s boundary. Synths, percussion,
room reflections and score live here; the game streams only the Ogg files.
"""

from pathlib import Path
import math
import subprocess
import sys
import numpy as np

MUSIC = Path(__file__).resolve().parents[1] / 'assets' / 'music'
SR = 32000
SECONDS = 40
TAU = math.tau
sin = np.sin
exp = np.exp


class Take:
    def __init__(self, pulses, seed, room):
        self.beat = SECONDS / pulses
        self.rng = np.random.default_rng(seed)
        self.room = room
        self.mix = np.zeros((SR * SECONDS, 2), dtype=np.float32)

    def put(self, at, x, gain, pan):
        # Ring the last notes into the opening, including room and delays.
        pos = round((at * self.beat + self.rng.uniform(-.007, .007)) * SR) % len(self.mix)
        gain *= self.rng.uniform(.94, 1.05)
        n = min(len(x), len(self.mix) - pos)
        for channel, side in enumerate((1-pan, 1+pan)):
            scale = gain * math.sqrt(side / 2)
            self.mix[pos:pos+n, channel] += x[:n] * scale
            self.mix[:len(x)-n, channel] += x[n:] * scale

    def note(self, instrument, at, note, length, gain, pan=0):
        t = np.arange(round(SR * length * self.beat)) / SR
        f = 440 * 2 ** ((note - 69 + self.rng.uniform(-.024, .024)) / 12)
        p = TAU * f * t
        attack, release = .005, .075
        if instrument == 'wood':  # softened rosewood bar; woody knock, then the lower mode
            x = sin(p) * exp(-3.9*t) + .47*sin(3.993*p)*exp(-17*t) + .15*sin(8.7*p)*exp(-45*t)
        elif instrument == 'tine':
            x = sin(p + (1.43*exp(-9*t)+.18)*sin(2.003*p))*exp(-1.85*t)
            x += .24*sin(2.01*p)*exp(-2.2*t) + .09*sin(5.015*p)*exp(-12*t)
        elif instrument == 'bass':
            p += .45*(1-exp(-38*t))
            x = (.93*sin(p)+.42*sin(2*p)*exp(-2.3*t)+.21*sin(3*p)*exp(-5*t))*exp(-1.4*t)
            attack = .012
        elif instrument == 'pick':  # short nylon strings
            x = sum(a*sin(p*n*(1+.00005*n*n))*exp(-(1.8+.52*n)*t)
                    for n,a in enumerate((0,.83,.5,.26,-.04,-.15,-.11,-.03,.04)) if n)
            x += .12*self.rng.standard_normal(len(t))*exp(-120*t)
        elif instrument == 'wire':
            x = sin(p + (2.1*exp(-7*t)+.24)*sin(p*1.001))*exp(-3.7*t)
            x += .18*sin(2.995*p)*exp(-3*t)
        elif instrument == 'cell':
            x = (.81*sin(p + .63*sin(2*p)) + .29*sin(p*.997+.18) + .26*sin(2*p))*exp(-.85*t)
            attack = .017
        elif instrument == 'arc':
            phase = p+.041*sin(TAU*4.8*t)+.24*(exp(-16*t)-1)
            x = sum(sin(phase*n)*exp(-n*(.17+.77*t))/n for n in range(1,10))
            x += .51*sin(phase*1.006+.2)*exp(-1.4*t)
            attack = .032
        elif instrument == 'veil':
            x = .7*sin(p+.12*sin(2.6*t)) + .41*sin(.996*p+.61) + .21*sin(2.003*p+.4)
            x *= .87+.13*sin(3.2*t+pan)
            attack, release = .26, .36
        elif instrument == 'glass':
            # A water-loaded bowl: the overtones sag and drift apart.
            q = p+1.6*exp(-23*t)
            x = sin(q)*exp(-1.85*t)+.21*sin(q*2.71)*exp(-4.2*t)+.09*sin(q*4.47)*exp(-7.3*t)
            x += .28*sin(p*1.006)*exp(-3.2*t)
        elif instrument == 'reed':
            q = p+.13*sin(TAU*4.6*t)*np.minimum(1,t/.5)+.6*exp(-39*t)
            x = (.86*sin(q)+.23*sin(3*q)+.07*sin(5*q))*exp(-.51*t)
            attack, release = .088, .24
        elif instrument == 'bellows':
            q = p+.055*sin(TAU*4.2*t)
            x = sum((sin(q*n)+.65*sin(q*n*1.008+.56))*a for n,a in enumerate((0,.48,.21,.23,.11,.08,.04)) if n)
            x *= (.89+.11*sin(TAU*3.1*t))*exp(-.31*t)
            attack, release = .073, .16
        elif instrument == 'bow':
            q = p+.11*sin(TAU*4.7*t)+.08*sin(TAU*3.35*t)
            x = sum((sin(q*n)+.76*sin(q*n*.995+.33))*math.exp(-n*.26)/n for n in range(1,12))
            x *= .8+.2*sin(t*4.6)
            attack, release = .33, .39
        elif instrument == 'iron':
            x = (sin(p)+.53*sin(1.998*p+.4)+.21*sin(2.001*p))*exp(-1.14*t)
            x += (.26*sin(2.755*p)+.19*sin(4.38*p)+.16*sin(5.89*p))*exp(-4.5*t)
            attack, release = .014, .26
        elif instrument == 'air':
            q = p+.13*sin(TAU*5.7*t)*np.minimum(1,t/.31)+.75*exp(-13*t)
            x = sin(q)+.14*sin(2*q)+.08*sin(3*q)
            x *= (.85+.15*sin(t*5.3))*exp(-.43*t)
            attack, release = .105, .29
        elif instrument == 'tongue':
            x = (.79*sin(p)+.27*sin(p*1.993)+.21*sin(p*2.969))*exp(-3.35*t)
            x += .36*sin(1.006*p+.62)*exp(-2.87*t)+.16*sin(5.012*p)*exp(-17*t)
        else:
            raise ValueError(instrument)
        env = np.minimum(1,t/attack) * np.minimum(1,(t[-1]-t)/release)
        self.put(at, x*env, gain, pan)

    def line(self, instrument, at, notes, gain, pan=0, echo=0):
        for offset, midi, duration in notes:
            self.note(instrument, at+offset, midi, duration, gain, pan)
            if echo:
                self.note(instrument, at+offset+echo, midi, duration, gain*.185, -.54 if pan>0 else .54)

    def chord(self, instrument, at, notes, length, gain, spread=.011):
        for i, midi in enumerate(notes):
            self.note(instrument, at+i*spread, midi, length, gain, .84*(i/(len(notes)-1)-.5))

    def drum(self, name, at, gain, pan=0):
        t = np.arange(SR//3) / SR
        if name == 'thud':
            x = sin(TAU*57*t+10*(1-exp(-30*t)))*exp(-17*t)
        elif name == 'rim':
            x = (.62*sin(TAU*390*t)+.5*sin(TAU*760*t)+.4*sin(TAU*1150*t))*exp(-58*t)
            x += .34*self.rng.standard_normal(len(t))*exp(-45*t)
        elif name == 'skin':
            x = (.86*sin(TAU*147*t+3.1*(1-exp(-42*t)))+.35*sin(TAU*239*t))*exp(-22*t)
            x += .23*self.rng.standard_normal(len(t))*exp(-61*t)
        elif name == 'low':
            x = (sin(TAU*82*t+4.4*(1-exp(-27*t)))+.57*sin(TAU*132*t)+.26*sin(TAU*179*t))*exp(-9*t)
        elif name == 'brush':
            raw = self.rng.standard_normal(len(t))
            x = (raw[:-3]+raw[1:-2]-raw[2:-1]-raw[3:])*.44*exp(-28*t[3:])
            t = t[:-3]
        else:
            raise ValueError(name)
        self.put(at, x*np.minimum(1, t/.002)*np.minimum(1,(t[-1]-t)/.014), gain, pan)

    def write(self, name):
        dry = self.mix.copy()
        for i, delay in enumerate((.029, .043, .071, .109, .167, .229, .307, .457, .661)):
            self.mix += np.roll(dry[:, ::-1 if i%2 else 1], round(delay*SR), axis=0) * (self.room*.78**i)
        # Match the existing night score and leave room for collection and machinery.
        self.mix *= min(.047 / np.sqrt(np.mean(self.mix**2)), .321 / np.abs(self.mix).max())
        path = MUSIC / (name+'.ogg')
        subprocess.run(['ffmpeg','-nostdin','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','2',
                        '-i','pipe:0','-c:a','libvorbis','-q:a','1','-fflags','+bitexact',
                        '-flags:a','+bitexact',str(path)],input=self.mix.astype('<f4').tobytes(),check=True)
        print(name, path.stat().st_size, 'bytes', flush=True)


def workshop():
    # 16 bars of swung 4/4 at 96. A wooden mallet asks, an old tine piano answers.
    s = Take(64, 15, .108)
    D = (38,(57,61,64,66))
    G = (43,(54,59,62,69))
    Em = (40,(55,59,62,66))
    Bm = (35,(54,57,62,64))
    A = (33,(55,59,62,64))
    Fsm = (42,(57,61,64,68))
    for bar, (root,voicing) in enumerate((D,G,D,Em,Fsm,Bm,G,A,Bm,Fsm,G,D,Em,G,A,A)):
        a = bar*4
        s.note('bass',a,root,1.35,.67)
        if bar not in (7,15):
            s.note('bass',a+2,root+7,.81,.39)
            s.note('bass',a+2.6,root+12,.77,.35)
        if bar in (3,7,11,15):
            s.note('bass',a+3.57,(42,34,40,37)[bar//4],.42,.34)
        s.chord('pick',a+.58,voicing,.67,.22)
        s.chord('tine',a+1.59,voicing,1.4,.15)
        if bar not in (7,14,15):
            s.chord('pick',a+3.56,voicing[1:],.43,.2)
        for off in (0,2.6):
            if bar!=15:
                s.drum('thud',a+off,.34)
        for off in (1,3):
            s.drum('rim',a+off,.153,-.18)
            if bar not in (7,15):
                s.drum('brush',a+off+.57,.074,.29)
        if 8<=bar<14:
            s.chord('veil',a-.03,voicing[:3],4.3,.064,.04)

    # A, A', wandering bridge and a two-bar turnaround into the downbeat.
    s.line('wood',0,[(0,74,.56),(.59,76,.4),(1,78,1.3),(2.58,81,1.1),(4,78,.75),(5,76,.5),(5.59,74,1.74),
                     (8.57,69,.55),(9.57,74,.82),(10.56,76,.45),(11,78,.71),(12,79,1.2),(13.59,76,1.3)],.66,.08)
    s.line('tine',0,[(6.63,62,.68),(7.03,66,.8),(7.6,69,.7),(14.6,71,.6),(15,69,.55),(15.58,67,.4)],.42,-.22)
    s.line('wood',16,[(0,66,.74),(.6,69,.55),(1,73,.8),(2.58,76,1),(4,74,1.1),(5,71,.59),(5.58,69,1.15),
                       (7.59,71,.61),(8,74,1.1),(9.59,78,.84),(10.58,76,.57),(11,74,.56),(12,71,1.52)],.62,.08)
    s.line('tine',28,[(1.58,64,.55),(2,67,.58),(2.58,69,1.55),(4,74,2.44),(6.56,73,.69),(7.56,69,.55),
                       (8,68,.82),(9.57,66,2.43),(12,67,1.42),(13.55,69,.7),(14.6,71,1.15),(16,69,2.2),(18.6,66,1.17)],.48,-.1)
    s.line('wood',32,[(2,78,.64),(3,81,.83),(7.57,76,1.21),(11.58,74,.66),(13,73,.68),(14,74,.77)],.33,.29)
    s.line('wood',48,[(0,76,1.1),(1.6,74,.7),(2.6,71,1.3),(4,74,.57),(4.59,76,.54),(5,78,1.3),
                       (6.59,79,.57),(7,78,.47),(8,76,1.57),(10.56,74,.57),(11,71,1.15)],.63,.08)
    s.line('pick',60,[(0,57,.8),(.59,64,.63),(1,69,1.35),(2.6,71,.93),(3.58,73,.49)],.48,-.17)
    s.write('entrada')


def current():
    # 20 bars, 120 BPM. An asymmetric relay alternates 3+3+2 with clipped syncopation.
    s = Take(80, 31, .157)
    Em = (40,(52,59,62,66))
    C = (36,(55,59,64,67))
    D = (38,(54,57,62,64))
    Bm = (35,(54,57,62,66))
    Am = (33,(52,55,60,64))
    Fs = (42,(54,59,62,69))
    for bar,(root,v) in enumerate((Em,Em,C,D,Em,Fs,C,D,Am,Bm,C,D,Em,Em,C,Bm,Am,C,D,D)):
        a = 4*bar
        s.chord('veil',a-.28,v,4.7,.115,.08)
        s.note('cell',a,root,1.41,.56)
        if 8<=bar<12 or bar==19:
            s.note('cell',a+2.75,root+7,1.12,.28)
            continue
        for off,offset in ((1.5,12),(3,7)):
            s.note('cell',a+off,root+offset,.63,.39)
        for i,k in enumerate((0,2,1,3,2,1,3,1) if bar%2==0 else (3,1,3,0,2,1,2,3)):
            if (i==2 and bar%2==0) or (bar==15 and i>=4):
                continue
            s.note('wire',a+i*.5,v[k]+(12 if i in (3,6) else 0),.65,.21 if i in (0,3,6) else .14,(-1)**i*.42)
            if i%2 and bar not in (0,1):
                s.drum('brush',a+i*.5,.047,.18)
        for off in (0,1.5,3):
            s.drum('thud',a+off,.48 if off==0 else .27)
        if bar%4!=3:
            s.drum('rim',a+2,.16,-.3)
    s.line('arc',0,[(.5,71,.89),(1.5,74,1.38),(3,76,.72),(4.5,78,2.2),(7,76,.5),(7.5,74,.5),(8,71,2.17),
                    (11,67,.6),(12,69,1.3),(13.5,74,1.2)],.32,-.1,.75)
    s.line('arc',16,[(.5,76,.92),(1.5,79,1.37),(3,83,.66),(4.5,81,2.1),(7,79,.87),(8,76,1.95),
                     (10,74,.56),(11,71,.84),(12,69,2.48)],.31,-.1,.75)
    s.line('wire',32,[(0,64,2.5),(1.51,67,1.79),(3,71,1.41),(4,66,1.21),(6.76,62,1.5),
                      (8,64,2.1),(9.5,67,1.3),(11,71,1.3),(12,69,1.48),(13.49,74,1.45),(15,76,.81)],.46,.12,1.5)
    s.line('arc',48,[(0,83,1.47),(1.5,81,.64),(2.5,79,.5),(3,76,1.41),(6,74,.7),(7,71,.82),
                     (8,76,1.4),(9.5,79,1.3),(11,76,.8),(12,74,2.33),(15,69,.72)],.29,-.15,.75)
    s.line('arc',64,[(0,72,1.45),(1.5,71,1.35),(3,67,.77),(4,64,2.48),(7,67,.59),
                     (8,69,1.54),(9.5,74,1.15),(11,76,.74),(12,78,2.43),(15,74,.75)],.33,-.1,.75)
    s.write('muelle')


def outfall():
    # 24 measures of slow 6/8 (72 dotted quarters). A low reed, wet glass
    # and widely spaced footfalls; each phrase takes two measures to breathe.
    s = Take(144, 43, .204)
    dm = (38,(53,57,60,64))
    gm = (43,(53,58,62,69))
    bb = (34,(53,57,62,65))
    c = (36,(52,55,62,67))
    a = (33,(52,55,61,64))
    for bar, (root,v) in enumerate((dm,gm,bb,c,dm,c,gm,a,bb,gm,dm,a)):
        at = 12*bar
        s.chord('veil',at-.68,v,13.4,.155,.19)
        s.note('cell',at,root,5.6,.38)
        if bar not in (3,7,11):
            s.note('bass',at+6,root+7,2.4,.23)
            s.drum('low',at+9,.13)
        for i,k in enumerate((2,0,1) if bar%2==0 else (3,1,2)):
            s.note('glass',at+(1.95,5,10)[i],v[k]+12,3.8,(.17,.23,.12)[i],(-1)**i*.51)
        if bar in (1,5,9):
            s.drum('skin',at+5.73,.12,.34)
            s.drum('skin',at+6,.13,-.3)
    s.line('reed',0,[(0,57,4.7),(5,60,1.52),(6.1,62,5.2),(12,65,4.7),(17,62,1.45),(18,58,5.2),
                     (26,57,2.9),(29,53,4.8),(35,55,1.1),(36,52,5.4)],.47,-.15,3)
    s.line('glass',36,[(5,67,3),(8,64,3),(11,62,6),(15,57,4),(18,60,3.5),(21,65,4.4),
                        (24,64,4),(29,60,3.2),(32,55,4)],.35,.04,2)
    s.line('reed',72,[(0,55,4.2),(5,57,1.4),(6,58,4.3),(11,62,1.6),(12,61,4.2),(18,57,4.6)],.48,-.13,3)
    s.line('reed',96,[(0,65,4.2),(5,64,1.5),(6,62,4),(11,57,1.5),(12,58,6.3),(19,55,3),
                       (24,57,6.8),(31,53,3.4),(35,55,1.35),(36,52,5.1)],.44,-.13,3)
    s.line('glass',132,[(5,64,3),(8,67,3.3),(11,61,3.1)],.32,.22,2)
    s.write('taller')


def graveyard():
    # 16 bars at 72, a crooked 3/4. The bellows stretch out over an empty
    # first beat, answered by bowed strings instead of a drum loop.
    s = Take(48, 71, .143)
    am = (33,(52,57,60))
    em = (40,(55,59,64))
    f = (41,(53,57,60))
    g = (43,(55,59,62))
    c = (36,(52,55,60))
    dm = (38,(53,57,62))
    e = (40,(52,56,59))
    for bar,(root,v) in enumerate((am,em,f,c,dm,am,f,e,c,g,am,em,dm,am,e,e)):
        a = bar*3
        s.note('bow',a-.26,root+12,3.56,.20,-.26)
        s.note('bass',a,root,1.93,.55)
        if 8<=bar<12 or bar in (7,15):
            s.chord('veil',a,v,3.36,.147)
        else:
            s.chord('pick',a+1.025,v,.91,.208,.032)
            s.chord('pick',a+2.01,v[1:],.87,.129,.027)
    s.line('bellows',0,[(.6,64,.55),(1,69,1.48),(2.5,72,.65),(3,71,1.36),(4.5,67,.88),
                         (6,65,1.57),(7.5,64,.71),(8,62,.89),(9,60,1.81)],.32,.14)
    s.line('bow',9,[(1.2,55,1.73),(3,57,2.69),(6.13,60,1.75),(8,57,.76),(9,53,2.78),(12,56,2.11)],.22,-.06)
    s.line('bellows',12,[(0,62,2.4),(2.5,65,.66),(3,64,2.58),(6,60,1.4),(7.5,57,.67),(8,55,.63),
                          (9,56,2.64)],.31,.14)
    s.line('pick',24,[(0,60,.75),(.5,64,.83),(1,67,1.3),(2,72,1.3),(3,71,1.45),(4,67,.8),
                       (4.5,62,.95),(5,59,.99),(6,60,1.14),(7,64,1.12),(8,69,1.1),(9,67,1.7),(10.5,64,1.24)],.39,.24,.63)
    s.line('bellows',24,[(0,64,2.56),(3,62,2.4),(6,60,2.32),(9,59,2.56)],.21,-.19)
    s.line('bellows',36,[(0,69,1.74),(2,65,.78),(3,64,1.66),(4.5,60,.7),(5,57,.88),(6,59,2.46),
                          (8.5,60,.67),(9,59,1.59)],.32,.14)
    s.line('pick',45,[(1,52,1.63),(1.54,56,1.4),(2.05,59,1.02)],.29,-.25)
    s.write('darsena')


def ridge():
    # 12 bars of 5/4 at 90. Iron suspended across three footsteps and two,
    # then a break where the crossing is almost all breath and harmonics.
    s = Take(60, 113, .227)
    d = (38,(50,57,64,69))
    g = (43,(55,62,66,69))
    b = (35,(54,59,62,69))
    e = (40,(52,59,62,67))
    a = (33,(52,57,62,69))
    for bar,(root,v) in enumerate((d,d,g,b,e,d,g,a,b,g,e,a)):
        at = 5*bar
        s.chord('veil',at-.29,v,5.7,.128,.09)
        if bar not in (6,7):
            s.note('bow',at-.13,root,4.91,.37)
            s.drum('low',at,.25,-.11)
            s.drum('low',at+3,.17,.27)
        if bar%2==0:
            s.note('iron',at,v[0],3.64,.26,-.32)
            s.note('iron',at+3,v[1],3.14,.206,.42)
        else:
            s.note('iron',at+1.5,v[2]+12,2.58,.133,.28)
            s.note('iron',at+4,v[2],2.42,.171,-.32)
    s.line('air',0,[(1,69,2.1),(3,74,1.89),(5.5,76,1.69),(7,78,2.62),(10,81,3.23),(13,78,1.58),
                    (15,76,1.64),(16.5,74,1.56),(18,71,2.08)],.31,.08,1.4)
    s.line('iron',20,[(0,64,3.53),(1,67,3.31),(3,71,2.8),(5,69,3.19),(8,64,2.64)],.267,-.03)
    s.line('air',30,[(0,74,3.36),(3.5,71,1.4),(5,69,4.5),(10,66,1.7),(11.5,69,1.66),
                     (13,71,1.98),(15,74,3.29),(18,78,1.64),(20,79,1.86),(22,76,2.63),
                     (25,74,1.72),(26.5,71,1.43),(28,69,2.41)],.328,.08,1.4)
    s.write('sierra')


def offshore():
    # 18 bars at 108. A lightly syncopated island song with hand percussion,
    # palm-muted strings and a steel tongue drum; two bars to come back to port.
    s = Take(72, 152, .119)
    g = (43,(55,59,62,69))
    c = (36,(55,59,64,67))
    d = (38,(54,57,62,64))
    e = (40,(55,59,62,66))
    a = (33,(55,60,64,67))
    b = (35,(54,59,62,69))
    for bar,(root,v) in enumerate((g,d,e,c,g,b,a,d,c,b,a,e,c,d,g,e,a,d)):
        at = bar*4
        s.note('bass',at-.41,root,.97,.51)
        s.note('bass',at+1.54,root+7,1.03,.47)
        if bar%2==0:
            s.note('bass',at+2.55,root+12,.51,.26)
        for off in ((0,.77,2.5) if bar%2==0 else (.49,1.75,2.99)):
            s.chord('pick',at+off,v,.47,.176,.022)
        if bar in (7,11,17):
            continue
        for off in (0,1.75,3):
            s.drum('skin',at+off,.23 if off==0 else .156,.23)
        for off in (.5,1.5,2.5,3.5):
            s.drum('brush',at+off,.057,-.36)
        if bar%4==2:
            s.drum('rim',at+3.51,.13,-.12)
            s.drum('skin',at+3.73,.18,.3)
    s.line('tongue',0,[(0,71,.55),(.78,74,.98),(2.46,76,.54),(3,78,.75),(4.5,76,.61),(5,74,1.12),
                        (7.5,69,.65),(8,71,1.01),(9.5,67,.57),(10.5,64,.74),(11.5,62,.61),
                        (12,64,.87),(13.75,67,.66),(14.51,69,.92)],.54,.11)
    s.line('tongue',16,[(0,71,.55),(.77,74,.91),(2.5,79,.54),(3,78,.77),(4.5,74,1.09),(6,71,1.18),
                         (7.55,72,.67),(8,76,.92),(9.48,72,.82),(10.5,69,1.32),(11.5,67,.51),(12,69,1.7)],.51,.11)
    s.line('air',32,[(0,67,2.17),(2.4,71,.97),(3.6,69,1.48),(6,66,1.71),(8,64,2.08),
                     (10,67,1.4),(11.5,71,3.18)],.235,-.11)
    s.line('tongue',32,[(1.5,64,.84),(2,67,.74),(5.5,62,.74),(7.52,66,.78),(9.5,60,.78),(10.5,64,.84),
                         (14.5,67,.71),(15.5,71,.72)],.39,.28)
    s.line('tongue',48,[(0,72,.61),(.75,76,.78),(2.47,79,1.05),(4,78,.83),(5.5,76,.7),
                         (6.48,74,.81),(7.5,69,.89),(8,71,1.15),(10.5,74,.54),(11,71,.73),
                         (12.52,67,1.04),(14.52,64,.91),(16,69,1.51),(18.5,72,.73),
                         (19,71,.86),(20,69,1.01),(21.5,66,.74),(22.5,62,.95)],.534,.11)
    s.write('islas')


def night():
    # Keep the original eight-bar raid cue unchanged, including its 16-bit
    # input and Vorbis quality. Only regenerate on explicit request: "noche".
    beat = 60 / 90
    n = round(SR * beat * 32)
    mix = np.zeros((n, 2), dtype=np.float64)
    chords = [(38,50,57,64,65), (34,46,53,60,62), (41,53,57,60,67), (36,48,55,62,65)]
    motif = [(1,50),(3,53),(6,52),(9,46),(12,48),(15,53),(17,57),(20,55),(24,48),(27.5,50),(30,45)]

    def place(at, sound, pan=0):
        slots = (round(at * beat * SR) + np.arange(len(sound))) % n
        gains = np.sqrt(np.array([(1 - pan) / 2, (1 + pan) / 2]))
        mix[slots] += sound[:, None] * gains

    def tone(at, length, note, volume, instrument, pan=0):
        t = np.arange(round(length * beat * SR)) / SR
        p = TAU * (440 * 2 ** ((note - 69) / 12)) * t
        attack = np.minimum(1, t / (.18 if instrument == 'pad' else .019))
        end = np.minimum(1, (t[-1] - t) / (.30 if instrument == 'pad' else .066))
        if instrument == 'pad':
            x = .60*sin(p)+.27*sin(p*1.003+.4)+.10*sin(2*p)
            env = attack * end * (.86+.14*sin(t*2.7+4))
        elif instrument == 'keys':
            x = sin(p+.27*exp(-3*t)*sin(2*p))+.19*sin(3*p)*exp(-3.8*t)
            env = attack * end * exp(-2.2*t)
        else:
            x = .86*sin(p)+.15*sin(2*p)
            env = attack * end * exp(-.69*t)
        place(at, volume * env * x, pan)

    for bar in range(8):
        chord = chords[bar//2]
        for j, note in enumerate(chord[1:]):
            tone(bar*4-.12,4.35,note-12,.049,'pad',[-.66,-.32,.27,.68][j])
        tone(bar*4,2.05,chord[0],.148,'bass')
        for off in (0,2):
            t = np.arange(SR//5)/SR
            kick = sin(TAU*(47*t+27*(1-exp(-19*t))/19))
            place(bar*4+off,kick*exp(-21*t)*np.minimum(1,t/.008)*.095)

    for j,(at,note) in enumerate(motif):
        tone(at,1.9,note,.091,'keys',(-1)**j*.24)
        tone(at+.72,1.7,note,.028,'keys',(-1)**(j+1)*.52)
    mix = mix*.66/max(.66,np.max(np.abs(mix)))
    subprocess.run(['ffmpeg','-nostdin','-v','error','-y','-f','s16le','-ar',str(SR),'-ac','2',
                    '-i','pipe:0','-c:a','libvorbis','-q:a','2',str(MUSIC/'noche.ogg')],
                   input=(mix*32767).astype('<i2').tobytes(),check=True)


if __name__ == '__main__':
    scores = {'entrada': workshop, 'taller': outfall, 'muelle': current,
              'darsena': graveyard, 'sierra': ridge, 'islas': offshore}
    MUSIC.mkdir(parents=True, exist_ok=True)
    for cue in sys.argv[1:] or scores:
        (night if cue == 'noche' else scores[cue])()
