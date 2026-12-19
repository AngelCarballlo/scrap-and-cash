"""Original Scrappyard foley. No recordings or third-party assets.
Run offline with Python 3, NumPy and FFmpeg. Game builds use the baked files.
"""
from pathlib import Path
import subprocess
import wave
import numpy as np
from key_foley import YARD_REPLACEMENTS, render_cue

OUT = Path(__file__).resolve().parents[1] / "assets/foley/yard"
RATE = 22050
TAU = np.pi * 2
rng = np.random.default_rng(728)
rand = rng.uniform


def seconds(span):
    return np.arange(round(span * RATE)) / RATE


def air(t, center, width=.74):
    f = np.fft.rfftfreq(len(t), 1 / RATE)
    color = np.exp(-.5 * (np.log2(np.maximum(1, f) / center) / width)**2)
    a = np.fft.irfft(np.fft.rfft(rng.standard_normal(len(t))) * color, n=len(t))
    return a / a.std()


def sweep(t, hz, end, slide=.06):
    phase = end*t + (hz-end)*slide*(1-np.exp(-t/slide))
    return np.sin(TAU*phase)


def pcm(a):
    # Tame clumps of impacts, leave headroom and avoid hot 8–10 kHz peaks.
    a = np.tanh(.28 * (a - a.mean()) / a.std())
    a = .71*a + .145*(np.roll(a, 1) + np.roll(a, -1))
    return np.rint(a * min(5600/a.std(), 23800/np.max(np.abs(a)))).astype("<i2")


class Cue:
    def __init__(self, name, duration):
        self.name = name
        self.a = np.zeros(round(RATE*duration))

    def layer(self, at, source, decay, gain=1., rise=.001):
        start = round(RATE*at)
        t = seconds(min(rise+6*decay, (len(self.a)-start)/RATE))
        env = np.sin(np.minimum(1, t/rise)*TAU*.25)**2 * np.exp(-np.maximum(0, t-rise)/decay)
        self.a[start:start+len(t)] += source(t)*env*gain
        return self

    def hiss(self, at, freq, decay, gain=1., rise=.002, width=.74):
        return self.layer(at, lambda t: air(t, freq, width), decay, gain, rise)

    def tone(self, at, freq, decay, gain=1., end=None, rise=.002):
        return self.layer(at, lambda t: sweep(t, freq, end or freq, decay*.72), decay, gain, rise)

    def knock(self, at, freq, decay=.04, gain=1.):
        # A dent in a panel: a short scrape and inharmonic modes of the sheet.
        self.hiss(at, min(4700, freq*5), decay*.33, .38*gain)
        for ratio, level in [(1, 1), (2.31, .54), (3.87, .28), (5.24, .12)]:
            if freq*ratio < 7950:
                self.tone(at, freq*ratio, decay/ratio**.45, level*gain)
        return self

    def scatter(self, at, span, n, freq, gain):
        for k in range(n):
            pos = rand(0, 1)
            self.knock(at+pos*span, freq*rand(.6, 1.8), rand(.014, .042), gain*(1-pos*.8))
        return self

    def bubbles(self, at, span, n, gain):
        for i in range(n):
            f = rand(270, 1380)
            self.tone(at + rand(0, span), f, 8/f, gain*rand(.5, 1.), f*1.25)
        return self

    def chord(self, at, spacing, notes):
        for k, hz in enumerate(notes):
            pos = at+k*spacing
            self.tone(pos, hz*1.06, .105, .68, hz, .009)
            self.tone(pos, hz*2.013, .058, .29, hz*2., .006)
            self.tone(pos, hz*3, .023, .16)
        return self

    def save(self):
        if self.name in YARD_REPLACEMENTS:
            # Construct old layers to preserve the unrelated bank's RNG order.
            render_cue(self.name, OUT / (self.name + ".wav"))
            return
        audio = pcm(self.a)
        audio[:15] = audio[:15]*np.linspace(0, 1, 15)
        audio[-240:] = audio[-240:]*np.linspace(1, 0, 240)
        with wave.open(str(OUT / (self.name+".wav")), "wb") as file:
            file.setparams((1, 2, RATE, 0, "NONE", "NONE"))
            file.writeframes(audio.tobytes())


def gestures():
    # The same small, rubber-soled servo walks every surface.
    for ground in ("grit", "deck", "plate", "slush", "snow"):
        c = Cue("foot_"+ground, .152).knock(.003, 156, .022).knock(.027, 381, .014, .35)
        c.tone(.043, 1260, .018, .10, 810)
        if ground == "grit":
            c.scatter(.006, .073, 21, 1120, .12).hiss(.013, 618, .031, .25)
        if ground == "deck":
            c.knock(.01, 233, .046).knock(.02, 286, .043, .45)
        if ground == "plate":
            c.knock(.008, 509, .045, .78).knock(.022, 917, .032, .36)
        if ground == "slush":
            c.hiss(.008, 1350, .033, .52, .015).bubbles(.014, .065, 15, .41)
        if ground == "snow":
            c.hiss(.006, 2600, .04, .44, .016).hiss(.026, 856, .034, .33, .027)
        c.save()
    Cue("cock", .26).knock(0, 343).scatter(.02, .09, 6, 890, .32).tone(.02, 310, .07, .41, 760).save()
    Cue("spring", .32).knock(0, 203).tone(.01, 174, .077, .57, 672).hiss(0, 738, .073, .49, .043).save()
    Cue("land", .29).tone(0, 161, .054, .82, 62).knock(.008, 207).knock(.032, 137).scatter(.02, .14, 14, 869, .28).save()
    Cue("bag", .24).hiss(0, 901, .044, .30, .036).scatter(.004, .076, 15, 1272, .22).knock(.088, 266).save()
    Cue("switch", .154).knock(0, 678, .021).knock(.038, 463, .018).tone(.038, 286, .023, .45, 196).save()
    Cue("socket", .165).knock(0, 804, .023).knock(.021, 360).knock(.046, 1050, .02, .5).save()
    Cue("refuse", .19).tone(0, 350, .036, .7, 231).knock(.01, 141).knock(.091, 237, .024, .67).save()
    Cue("radio", .28).tone(0, 240, .051, 1., 370).tone(.059, 580, .043, .59, 741).hiss(0, 1341, .049, .15).save()
    Cue("low", .48).tone(0, 639, .074, 1., 517, .018).tone(.17, 519, .087, .86, 356, .018).save()
    Cue("dawn", .74).chord(.01, .109, (330, 493.88, 659.25)).hiss(.06, 1357, .14, .12, .17).save()
    Cue("sleep", .67).knock(0, 281).tone(.024, 416, .22, .67, 82, .012).hiss(.011, 554, .14, .14).save()
    Cue("blackout", 1.49).tone(0, 453, .36, .44, 58).hiss(.31, 1756, .11, .13).knock(.63, 225, .04, .45).knock(1.13, 118, .068).scatter(1.14, .18, 12, 593, .32).save()


def workshop():
    Cue("slide", .31).knock(0, 290).hiss(.004, 680, .06, .38, .041).tone(0, 267, .066, .41, 560).knock(.184, 159).save()
    Cue("hatch", .33).knock(0, 414).tone(.02, 310, .052, .33, 158).knock(.159, 191, .066).save()
    Cue("drop", .29).knock(.008, 292).knock(.067, 414).scatter(.03, .17, 15, 827, .53).save()
    Cue("wrench", .36).knock(0, 179).scatter(.014, .116, 10, 842, .43).knock(.155, 257, .06).tone(.156, 657, .036, .19).save()
    Cue("girder", .54).hiss(0, 400, .075, .33, .027).knock(.078, 138, .081).knock(.096, 282, .124, .78).scatter(.117, .251, 19, 810, .23).save()
    Cue("weld", .37).hiss(.01, 710, .087, .43, .04).scatter(.002, .26, 29, 2062, .48).tone(.001, 186, .087, .48, 225).save()
    Cue("smash", .64).hiss(0, 616, .041, .42, .143).knock(.17, 153, .08, 1.74).tone(.17, 199, .09, .83, 53).scatter(.186, .326, 35, 645, .6).save()
    Cue("cache", .68).knock(0, 276).scatter(0, .13, 9, 1460, .18).chord(.075, .081, (493.88, 659.25, 830.61, 987.77)).save()
    Cue("charge", .49).knock(0, 465).tone(.011, 167, .117, .75, 698).chord(.094, .061, (659.25, 987.77)).save()
    Cue("fizz", .46).knock(0, 747).hiss(.036, 1927, .12, .42, .027).bubbles(.065, .24, 21, .56).save()
    Cue("board", .32).knock(0, 210, .035).tone(.044, 163, .084, .69, 371).knock(.139, 416, .03, .48).save()
    Cue("park", .364).tone(.002, 219, .069, .66, 75).hiss(0, 1613, .061, .31).knock(.141, 203, .052, .72).save()
    Cue("scoop", .268).hiss(0, 408, .07, .47, .049).scatter(.104, .124, 9, 327, .62).save()
    Cue("ram", .59).knock(0, 113).tone(.026, 192, .142, .51, 429).hiss(.004, 777, .146, .34, .064).save()
    Cue("splash", .54).hiss(.009, 542, .087, .49, .026).hiss(.05, 2149, .084, .21, .09).bubbles(.011, .312, 49, .25).save()
    Cue("steam", .87).knock(0, 379, .041, .52).hiss(.003, 1316, .193, .38, .045).hiss(.147, 436, .19, .29, .094).save()
    Cue("beacon", 1.08).tone(0, 139, .271, .94, 146.83, .122).tone(0, 212, .29, .65, 220., .111).tone(.02, 428, .225, .36, 440., .132).save()


def night():
    # Arcade feedback, not recordings. A bright swipe, dry rotary tick,
    # falling whistle and impact are separate from robot shield/death sounds.
    Cue("swipe", .202).hiss(0, 1863, .035, .56, .046).tone(.003, 1128, .048, .91, 329, .026).tone(.026, 472, .029, .4, 142).save()
    Cue("pulse", .128).tone(.001, 385, .024, .88, 128).hiss(.008, 1067, .023, .48).knock(.031, 412, .022, .46).save()
    Cue("falling", .484).tone(0, 874, .135, .72, 152, .135).hiss(0, 633, .09, .49, .22).save()
    Cue("blast", .604).tone(0, 174, .124, .97, 47).hiss(.012, 199, .115, .77).hiss(.001, 1629, .038, .45).scatter(.066, .398, 31, 697, .55).save()
    Cue("aurora", .397).tone(0, 530, .079, .85, 1340).chord(.058, .04, (1320, 988, 659)).hiss(.008, 2646, .077, .19).save()
    Cue("shield", .206).knock(0, 824, .052).tone(.003, 274, .056, .77, 537).save()
    Cue("break", .436).knock(0, 190, .05).tone(.036, 432, .055, .57, 54).scatter(.033, .276, 19, 714, .57).save()
    Cue("arc", .213).tone(.001, 910, .041, .68, 169).hiss(.01, 1824, .041, .37).scatter(.002, .065, 10, 2064, .25).save()
    Cue("alarm", .324).tone(.002, 332, .088, .76, 655, .04).tone(.073, 742, .067, .53, 479, .035).save()
    Cue("jam", .412).scatter(0, .26, 19, 565, .43).hiss(.035, 1378, .059, .28).tone(.065, 613, .06, .71, 154).save()
    Cue("boss", .745).tone(.002, 82, .19, 1., 68, .055).tone(.003, 162, .197, .73, 139, .076).tone(.022, 251, .166, .54, 206, .092).knock(.198, 129, .097).save()
    Cue("stolen", .412).knock(0, 420, .036).chord(.014, .068, (587, 392, 277)).save()


def bed(name, a):
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "1",
                    "-i", "-", "-c:a", "libvorbis", "-q:a", "3", "-threads", "1",
                    str(OUT / (name+".ogg"))], input=pcm(a).tobytes(), check=True)


def loops():
    # Integer-period rotors with uneven pulses and a different surface for each drive.
    t = seconds(2.)
    for name, hz, texture, flutter in [("bike", 92, 850, 13), ("loader", 64, 403, 7),
                                      ("boat", 71, 1400, 4), ("digger", 55, 297, 9)]:
        drive = TAU*hz*t + .31*np.sin(TAU*2*t) + .053*np.sin(TAU*flutter*t)
        cam = .5+.5*np.cos(TAU*flutter*t+.22*np.sin(TAU*1.5*t))
        body = np.sin(drive)+.54*np.sin(2*drive)+.19*np.sin(3*drive)+.10*np.sin(5*drive)
        sound = (.36 + .33*cam)*body + .19*air(t, hz*2, .54)
        sound += (.09+.27*cam**3)*air(t, texture)
        if name == "boat":
            sound += .26*air(t, 628)*(.73+.27*np.sin(TAU*1.5*t))
        elif name == "bike":
            sound += .095*np.sin(4*drive+.12*np.sin(TAU*31*t))
        else:
            sound += .21*cam**5*air(t, 1564)
        bed(name, sound)
    t = seconds(8.)
    gust = .75+.17*np.sin(TAU*t/4)+.14*np.cos(3*TAU*t/8)
    bed("wind", gust*air(t, 265, .94)+.36*air(t, 608, .14)*gust**3+.24*air(t, 1214))
    rain = gust*(air(t, 672)+.74*air(t, 2752))
    tap = seconds(.07)
    for i in range(522):
        k = rng.integers(len(t))
        drop = sweep(tap, rand(620, 2500), rand(960, 2622), .021)*np.exp(-tap/.009)
        rain[(k+np.arange(len(tap)))%len(t)] += drop*rand(1.4, 4.2)
    bed("rain", rain)
    bed("forge", .57*air(t, 139)+.31*air(t, 439)*(1+.5*np.sin(TAU*3*t))+
        .25*np.sin(TAU*102*t+.42*np.cos(TAU*t))+.17*air(t, 860)*np.sin(TAU*5*t)**4)


def waterwheel():
    # 16 paddles; fastest droplet ejection when sin(-.932*t*16) peaks.
    random = np.random.default_rng(461)
    interval = TAU/(16*.932)
    t = seconds(20*interval)
    a = .075*random.normal(size=len(t))
    splash = seconds(.32)
    for i in range(20):
        at = round((i+.75)*interval*RATE)
        force = random.uniform(.6, 1.)
        jet = random.normal(size=len(splash))
        jet = np.convolve(jet, np.hanning(12)/3., mode="same")
        hit = jet*np.exp(-splash/.076)*np.minimum(splash/.011, 1.)
        hit += .43*sweep(splash, 189, 141, .021)*np.exp(-splash/.031)
        for k in range(16):
            p = np.maximum(0, splash-random.uniform(0., .18))
            hz = random.uniform(410., 1280.)
            hit += .35*sweep(p, hz, hz*1.14, .012)*np.exp(-p/.013)
        a[(at+np.arange(len(splash)))%len(t)] += force*hit
    bed("wheel", a)


def salvage_boat():
    # Keep these two samples reproducible independently of other vehicles.
    rng.bit_generator.state = np.random.default_rng(303).bit_generator.state
    c = Cue("winch", .82).knock(0, 182, .047).knock(.042, 344, .029, .48)
    c.tone(.018, 109, .21, .29, 249, .075).hiss(.013, 681, .16, .14, .093)
    for i, t in enumerate([.088, .168, .230, .279, .32, .36, .399, .44, .491, .566]):
        c.knock(t, 576 if i%2 else 439, .012, .29)
    c.knock(.61, 257, .038, .59).tone(.61, 321, .041, .17, 91).save()
    c = Cue("hold", .46).knock(0, 145, .053).knock(.042, 243, .062, .79)
    c.knock(.119, 540, .032, .37).knock(.188, 734, .018, .21)
    c.hiss(.021, 844, .07, .19, .035).bubbles(.068, .244, 22, .14).save()


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True, parents=True)
    gestures()
    workshop()
    night()
    render_cue("enemy_off", OUT / "enemy_off.wav")
    loops()
    waterwheel()
    salvage_boat()
