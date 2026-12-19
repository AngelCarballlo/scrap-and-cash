"""Original impact/release palette. Only these five WAVs, deterministic, stdlib."""
from pathlib import Path
from array import array
import math
import random
import sys
import wave

ROOT = Path(__file__).resolve().parents[1] / "assets" / "foley"
# name -> rate, seconds, RMS target dBFS, deterministic layers' seed
CUES = {
    "land": (22050,.245,-22.,107),
    "enemy_off": (22050,.337,-20.,213),
    "break": (22050,.354,-21.,442), # fence gives way, not robot damage
    "gate": (44100,.566,-25.,633),
    "smash": (22050,.439,-21.,891),
}
YARD_REPLACEMENTS = {"land","break","smash"}


class Sound:
    def __init__(self, key):
        self.rate, length, self.target, seed = CUES[key]
        self.a = [0.] * round(self.rate * length)
        self.rng = random.Random(seed)

    def layer(self, at, life, attack, decay):
        start = round(at * self.rate)
        limit = min(len(self.a) - start, round(life * self.rate))
        for i in range(limit):
            p = i / self.rate
            # Remove discontinuities at both ends without a click or long tail.
            swell = .5 - .5 * math.cos(math.pi * min(p / attack, 1.))
            end = .5 - .5 * math.cos(math.pi * min((limit-i) / (.009*self.rate), 1.))
            yield start+i, p, swell * end * math.exp(-max(0.,p-attack) / decay)

    def tone(self, at, life, f0, f1, decay, gain, attack=.006, glide=.038):
        for i,p,e in self.layer(at,life,attack,decay):
            phase = f1*p + (f0-f1)*glide*(-math.expm1(-p/glide))
            self.a[i] += gain*e*math.sin(math.tau*phase)

    def texture(self, at, life, low, high, decay, gain, attack=.007):
        lo = hi = 0.
        lp_lo = -math.expm1(-math.tau*low/self.rate)
        lp_hi = -math.expm1(-math.tau*high/self.rate)
        for i,_p,e in self.layer(at,life,attack,decay):
            x = self.rng.uniform(-1.,1.)
            lo += lp_lo*(x-lo)
            hi += lp_hi*(x-hi)
            self.a[i] += gain*e*(hi-lo)

    def wav(self, dst):
        rms = math.sqrt(sum(x*x for x in self.a)/len(self.a))
        gain = min(10**(self.target/20.)/rms, .66/max(map(abs,self.a)))
        pcm = array("h",(round(x*gain*32767) for x in self.a))
        if sys.byteorder!="little":
            pcm.byteswap()
        dst.parent.mkdir(parents=True,exist_ok=True)
        with wave.open(str(dst),"wb") as file:
            file.setparams((1,2,self.rate,len(pcm),"NONE","not compressed"))
            file.writeframes(pcm.tobytes())


def render_cue(key, dst):
    s = Sound(key)
    if key=="land":
        # Rubber/soil: a single rounded weight, then powder, no panel knock.
        s.tone(0.,.122,83.,53.,.022,.70,.010)
        s.tone(.006,.092,157.,110.,.024,.14,.012)
        s.texture(.003,.128,90.,342.,.026,1.08,.009)
        for i,at in enumerate((.029,.056,.084,.111)):
            s.texture(at,.083,590.+i*85.,1820.+i*115.,.019,.15*(1.-i*.13),.008)
    elif key=="enemy_off":
        # Descending motor coast, contact releases, two quick low indicator ticks.
        s.tone(.002,.193,418.,143.,.057,.51,.015,.048)
        s.tone(.006,.142,634.,304.,.039,.078,.013,.046)
        s.texture(.046,.121,421.,995.,.033,.22,.022)
        s.texture(.146,.054,620.,1270.,.012,.23,.004)
        s.tone(.149,.079,594.,525.,.019,.31,.006,.014)
        s.tone(.208,.105,440.,349.,.033,.24,.007,.024)
    elif key=="break":
        # Fence tension tears, then the loosened panel settles. Not a shutdown.
        s.tone(.015,.175,173.,259.,.061,.12,.021,.078)
        s.texture(.021,.164,243.,884.,.056,.56,.018)
        s.texture(.092,.066,311.,1061.,.017,.9,.008)
        s.texture(.132,.073,271.,865.,.021,.76,.007)
        s.texture(.172,.154,191.,707.,.042,.56,.012)
        s.tone(.177,.133,135.,92.,.037,.21,.010,.051)
    elif key=="gate":
        # A latch releases, hinge breathes, and a short fifth resolves upward.
        s.texture(.006,.085,578.,1520.,.022,.56,.006)
        s.tone(.024,.109,211.,159.,.030,.16,.012)
        s.texture(.062,.178,214.,642.,.067,.47,.029)
        s.tone(.075,.144,246.,288.,.049,.057,.020)
        s.tone(.148,.224,392.,392.,.074,.44,.012)
        s.tone(.162,.168,783.99,783.99,.048,.077,.014)
        s.tone(.257,.298,523.25,523.25,.093,.48,.011)
        s.tone(.272,.216,659.25,659.25,.072,.118,.020)
    elif key=="smash":
        # A palé/obstruction yields and settles, then a short passage cue.
        s.texture(.006,.128,442.,1390.,.042,.85,.013)
        s.texture(.055,.105,219.,913.,.023,.97,.008)
        s.texture(.153,.118,262.,646.,.035,.52,.014)
        s.tone(.142,.116,126.,93.,.033,.34,.010)
        s.tone(.231,.183,349.23,349.23,.063,.29,.010)
        s.tone(.294,.135,466.16,466.16,.045,.18,.011)
    s.wav(dst)


if __name__=="__main__":
    for key in CUES:
        directory=ROOT if key=="gate" else ROOT/"yard"
        render_cue(key,directory/(key+".wav"))
