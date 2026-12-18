"""Bake scene-length mono stems with Python, NumPy and FFmpeg/libvorbis.
Times in seconds follow cinema.gd. Music remains an independent stereo stream.
"""
from pathlib import Path
import subprocess
import numpy as np
from yard_foley import Cue, RATE, TAU, air, rand, rng, seconds

OUT = Path(__file__).resolve().parents[1] / "assets/foley/cinema"


class Scene(Cue):
    def __init__(self, name, duration):
        super().__init__(name, duration)
        rng.bit_generator.state = np.random.default_rng(list(name.encode())).bit_generator.state

    def wash(self, at, span, center, gain, speed=.21):
        # Gusts of filtered air and water with a drifting upper band.
        t = seconds(span)
        pulse = np.sin(TAU*speed*t+rand(0, TAU)+.53*np.sin(1.7*t))
        x = air(t, center, .91)*(.75+.23*pulse)
        x += air(t, center*3.1, .84)*(.19+.15*pulse)
        self.sustain(at, t, x*gain)

    def sustain(self, at, t, x):
        start = round(at*RATE)
        fade = min(.55, t[-1]/3)
        env = np.minimum(1, np.minimum(t, t[-1]-t)/fade)
        window = self.a[start:start+len(t)]
        window += (x*env)[:len(window)]

    def engine(self, at, span, rpm, gain):
        # A continuous combustion pulse train. Pitch follows load / deceleration.
        t = seconds(span)
        f = np.interp(t, np.linspace(0, span, len(rpm)), rpm)/60
        p = TAU*np.cumsum(f*(1+.012*np.sin(14*t)+.006*np.sin(43*t)))/RATE
        x = sum(np.sin(h*p+.25*h)/h**.8 for h in range(1, 11))
        x += (.3+.16*np.sin(p))*air(t, 230)
        self.sustain(at, t, x*gain*(f/f.max())**.75)

    def arc(self, at, span):
        self.wash(at, span, 1640, .13, 3.2)
        for _ in range(round(35*span)):
            self.hiss(at+rand(0,span), rand(930,3500), rand(.005,.032), rand(.05,.3))

    def strike(self, at, weight=1., hz=140):
        self.knock(at,hz,.099,weight)
        self.tone(at,139,.19,.53*weight,52,.009)
        self.hiss(at+.018,154,.16,.28*weight)
        self.scatter(at+.042,.26,7,385,.21*weight)

    def surf(self, at, span):
        self.wash(at,span,235,.084,.29)
        self.wash(at,span,1060,.045,.36)
        for s in np.arange(.15,span-.7,1.77):
            self.bubbles(at+s,.67,25,.063)
            self.hiss(at+s,634,.4,.065,.28)

    def save(self):
        # Common gain staging. Short, irregular reflections tie the close
        # transients to the air, while quiet shots retain dynamic range.
        dry = self.a.copy()
        for delay in (.036,.059,.084,.13,.177,.211,.292,.355):
            n = round(delay*RATE)
            self.a[n:] += dry[:-n]*.116*np.exp(-delay*5.)
        x = np.tanh(.155*self.a)
        x *= min(.047/x.std(), .48/np.max(np.abs(x)))
        x[:RATE//5] *= np.linspace(0,1,RATE//5)
        x[-RATE//2:] *= np.linspace(1,0,RATE//2)
        subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(RATE),
                        "-ac","1","-i","pipe:0","-c:a","libvorbis","-q:a","1",
                        "-fflags","+bitexact",str(OUT/(self.name+".ogg"))],
                       input=x.astype("<f4").tobytes(),check=True)


def prologue():
    c = Scene("intro",96)
    # Elevated railway, an iris focusing, then the footsteps of the drones.
    c.wash(0,10.2,414,.072)
    c.engine(.5,8.7,[3580,4870,4450,3100],.17)
    for i in range(8):
        c.knock(3.9+.38*i,160,.074,.42)
    c.hiss(6.39,1240,.6,.18,.27)
    c.wash(9.7,19.5,118,.092)
    c.tone(12,65,2.1,.24,161,1.8)
    c.arc(15.8,1.25)
    for i in range(14):
        c.strike(20.3+.61*i,.75 if i%4==0 else .31,rand(116,166))
    c.surf(28.7,10)
    c.strike(30,1.38,88)
    c.hiss(30,550,2.6,.24,.13)
    # Engine ignition, receding pressure wave, then near silence on cut.
    c.wash(37.8,16.3,124,.19,.097)
    c.wash(39,12.2,550,.106)
    c.engine(38,15.8,[2710,5040,6210,5830,3910,2250],.165)
    c.tone(45,180,.93,.29,68,.09)
    c.wash(54,24,370,.037,.13)
    for i in range(3):
        at = 55.1+2*i
        c.tone(at,341-25*i,.52,.23,91,.33)
        c.knock(at+1.23,253-31*i,.10,.55)
    c.hiss(67,425,2.9,.095,2.4)
    c.wash(73,23,620,.054)
    c.tone(84.65,66,.85,.31,171,.47)
    c.knock(85.1,421,.073,.64).knock(88,294,.04,.32)
    c.hiss(91,234,.73,.11,.21)
    c.save()

    c = Scene("coin",15)
    c.wash(0,4.7,360,.065)
    c.strike(.35,.8)
    c.knock(1.3,798,.18,.53).knock(3.28,975,.14,.42)
    c.hiss(4.17,482,.24,.16,.53)
    c.wash(4.7,10.3,105,.102)
    c.tone(7.5,81,1.27,.23,163,1.49)
    c.arc(9.7,.87)
    for i in range(6):
        c.knock(10.47+i*.33,rand(115,210),.085,.46)
    c.save()


def harbour():
    for arrival in (True,False):
        c = Scene("merchant" if arrival else "voyage",12)
        c.surf(0,12)
        if arrival:
            c.engine(0,8.52,[3420,4140,3680,2600,1730],.235)
            c.hiss(4.18,810,.56,.14,.22)
            c.knock(8.35,145,.13,.84).scatter(8.42,.51,14,415,.26)
            c.tone(9.15,243,.14,.25,312,.053)
        else:
            c.engine(0,11.94,[2030,3100,4610,4300,3960],.173)
            c.hiss(1.44,1270,.7,.14,.23)
            c.scatter(4.52,.42,12,339,.3)
            c.wash(7.35,4.65,484,.078)
        c.save()
    c = Scene("port",8)
    c.surf(0,8)
    c.scatter(.38,.31,14,243,.48)
    for i in range(7):
        c.knock(1.92+.37*i,120+14*i,.08,.91 if i%3==0 else .57)
    c.arc(4.5,1.3)
    c.knock(6.1,532,.42,.31)
    c.save()


def watch():
    c = Scene("first_watch",12)
    c.wash(0,12,1360,.091)
    c.wash(0,12,335,.064)
    for _ in range(140):
        c.knock(rand(.2,4.1),rand(350,914),.021,rand(.03,.16))
    c.hiss(.95,74,1.25,.148,.49)
    c.strike(3.35,.67,158)
    c.strike(4.65,1.44,103)
    c.scatter(4.73,.91,25,382,.41)
    c.knock(6.65,163,.45,.54)
    c.hiss(9,1245,.14,.23,.16)
    c.save()

    c = Scene("boss_hammer",10)
    c.wash(0,10,159,.091)
    c.engine(.1,4.65,[2560,3480,4010],.16)
    c.scatter(3.2,.92,14,297,.32)
    c.hiss(5,372,.15,.41,.38)
    c.strike(5.4,1.92,84)
    c.scatter(5.58,1.53,31,255,.55)
    c.hiss(5.47,90,.98,.31)
    c.save()

    c = Scene("boss_spider",10)
    c.wash(0,10,471,.082)
    for t in (.35,.8,1.32,1.54,2.2,2.58,3.35):
        c.knock(t,rand(235,431),.071,.69).knock(t+.08,197,.051,.37)
    c.arc(4.28,.81)
    c.tone(5,318,.31,.52,94)
    c.hiss(5.95,753,.29,.28,.24)
    c.save()

    c = Scene("boss_king",10)
    c.wash(0,10,207,.075)
    for i,t in enumerate((2.1,3.2)):
        c.strike(t,.83,250-i*58)
        c.hiss(t-.28,798,.21,.17,.28)
    c.tone(4.36,134,.61,.29,238,.46)
    c.hiss(5.74,436,.15,.27,.25)
    c.strike(6.,1.38,119)
    c.save()


def repairs():
    c = Scene("moto",8)
    c.wash(0,8,325,.067)
    c.knock(.25,362,.053,.49)
    c.arc(1.7,2.1)
    c.knock(4.1,241,.055,.59)
    c.engine(4.7,3.3,[2280,4980,3720,2980,4620],.25)
    c.strike(6.1,.61)
    c.save()

    c = Scene("loader",10)
    c.wash(0,10,174,.081)
    c.knock(.35,285,.062,.5)
    c.arc(1.3,1.5)
    c.knock(3.1,152,.088,.54)
    c.strike(4.25,.78,197)
    c.tone(4.25,68,.57,.17,196,.27)
    c.engine(5.8,4.2,[1830,3110,3840,2860],.21)
    c.hiss(6.45,580,.47,.16,.45)
    c.strike(8.35,1.18,89)
    c.save()

    c = Scene("grid",15)
    c.wash(0,15,317,.079)
    c.knock(.1,293,.088,.62)
    c.tone(1.7,58,1.3,.24,124,1.67)
    c.arc(4.28,1.52)
    c.strike(4.3,.84,134)
    c.tone(7.7,172,.52,.33,91)
    c.wash(10.3,4.7,750,.058)
    c.save()

    c = Scene("drain",12)
    c.knock(.35,217,.079,.52)
    c.engine(.87,7.2,[2080,3790,3290,2670],.19)
    c.hiss(3.2,1370,.57,.16,.17)
    c.surf(3.3,6.34)
    c.bubbles(5.1,.87,56,.19)
    c.strike(7.5,.72)
    c.wash(8.1,3.9,322,.063)
    c.save()

    c = Scene("build_warehouse",6)
    c.wash(0,6,382,.066)
    for i in range(3):
        c.hiss(.54+.73*i,798,.12,.19,.09)
        c.knock(1.2+.73*i,201-i*24,.078,.79)
    c.strike(3.1,.74,253)
    c.save()

    for i,name in enumerate(("foundry","robotics","expansion","ramp")):
        c = Scene("build_"+name,6)
        c.wash(0,6,166+79*i,.078)
        c.tone(.35,243+29*i,.55,.21,131,.29)
        c.scatter(.61,.97,11,312,.17)
        c.arc(1.7,1.85)
        c.strike(2.4,.95,107+24*i)
        if i==0:
            c.wash(3.55,2.45,98,.19)
        elif i==1:
            c.knock(3.55,362,.073,.64).tone(3.64,127,.23,.19,241)
        elif i==2:
            c.engine(3.55,2.45,[2510,3920,2840],.17)
        else:
            c.surf(3.55,2.45)
        c.save()


def vistas():
    for i in range(5):
        c = Scene("biome_"+str(i),6)
        c.wash(0,6,[251,582,320,480,172][i],.091)
        if i==0:
            c.strike(1.42,.72)
            c.knock(3.3,242,.12,.48)
        elif i in (1,3):
            c.surf(0,6)
            for t in (2.31,2.87+i*.24):
                c.tone(t,831,.147,.10,596,.092)
        elif i==2:
            c.tone(.18,74,1.31,.21,122,1.46)
            c.arc(2.3,.54)
        else:
            c.wash(.95,4.7,99,.13)
            c.strike(3.2,.89,122)
        c.save()


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True,parents=True)
    prologue()
    harbour()
    watch()
    repairs()
    vistas()
