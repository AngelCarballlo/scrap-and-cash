"""Original Scrappyard soundscapes. Optional offline render: NumPy + FFmpeg."""
from pathlib import Path
import subprocess
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "assets/audio"
RATE = 24000
TAU = np.pi * 2
rng = np.random.default_rng(8143)
rand = rng.uniform


def seconds(duration):
    return np.arange(round(RATE * duration)) / RATE


def air(t, center, width=.6):
    """Looping noise with a log-frequency bell, width in octaves."""
    hz = np.fft.rfftfreq(len(t), 1 / RATE)
    spectrum = np.fft.rfft(rng.standard_normal(len(t)))
    shape = np.exp(-.5 * (np.log2(np.maximum(1, hz) / center) / width)**2)
    a = np.fft.irfft(spectrum * shape, n=len(t))
    return a / a.std()


def pulse(t, at, rise, decay):
    # Wrap the envelope, including its attack, across the loop boundary.
    phase = (t - at + rise) % (len(t) / RATE)
    return np.sin(np.minimum(phase / rise, 1) * TAU / 4)**2 * np.exp(-np.maximum(phase - rise, 0) / decay)


def ring(a, at, hz, gain, decay, sweep=0.):
    """Short resonances. Upward chirps are collapsing air bubbles."""
    t = seconds(decay * 7)
    tone = np.sin(TAU * hz * t * (1 + sweep * t / decay))
    env = np.minimum(1, t / .0008) * np.exp(-t / decay)
    a[(round(at * RATE) + np.arange(len(t))) % len(a)] += gain * tone * env


def foam(a, at, spread, count, size, gain=1.):
    for j in range(count):
        hz = rand(380, 1650) / size
        ring(a, at + rand(0, spread), hz, gain*rand(.09, .47), rand(6, 14) / hz, .075)


def sea():
    t = seconds(19.25)
    swell, wash, spray = air(t, 138), air(t, 540, .8), air(t, 2110, .7)
    a = .12*swell + .053*wash + .02*spray
    # Uneven sets, with the brightest wash trailing the front of the wave.
    for at in (.25, 3.65, 6.4, 10.83, 13.42, 16.9):
        force = rand(.45, 1.)
        a += force * pulse(t, at, 1.65, .76) * .35*swell
        a += force * pulse(t, at + .24, .45, .83) * (.36*wash + .12*spray)
        a += pulse(t, at + 1.55, .91, .68) * (.068*spray + .03*wash)
        foam(a, at + .21, 1.25, 48, .82, .71)
    return a


def wreck():
    # Crest in district_effects.gd: sin(ticker*2.35 - x*.83) > .76.
    period = TAU / 2.35
    t = seconds(6 * period)
    thump, spray = air(t, 156), air(t, 925, .88)
    a = .066*thump + .018*spray
    slip = air(t, 482, .76)
    for i, loud_side in enumerate((.4, 4., 4., .4, 4., .4)):
        for x in (.4, 4.):
            at = i * period + (1.09 + x*.83) / 2.35
            force = rand(.7, 1.) if x == loud_side else rand(.18, .4)
            a += force * (.36*thump*pulse(t, at, .36, .34) + .205*spray*pulse(t, at+.09, .16, .55))
            a += .14*slip*pulse(t, at+.28, .31, .54)
            for hz, gain in ((109, .43), (177, .34), (357, .22), (784, .09)):
                ring(a, at, hz, gain*force, rand(.07, .16))
            foam(a, at+.18, .63, 13, .67, .46)
    for at in (1.1, 7.6, 12.4):
        # The hull strains, then a short, uneven run of chain links answers.
        a += air(t, rand(282, 325), .021) * pulse(t, at, .53, .42) * .156
        for j in range(5):
            for hz in (484., 820., 1297.):
                ring(a, at+.32+j*.071, hz*rand(.97, 1.03), .23/(1+j*.35), .075)
    return a


def outlet():
    t = seconds(9 * 1.6)
    churn, hiss = air(t, 365, .68), air(t, 1560, .77)
    a = .12*churn + .048*hiss + air(t, 89, .095)*.064
    for at in np.arange(9) * 1.6:
        # The cracked flange coughs first. Water hits the sea .55 s later.
        pressure = rand(.52, 1.05)
        a += .13*pressure*hiss*pulse(t, at, .048, .19)
        for hz in (144., 286., 761.):
            ring(a, at, hz, rand(.105, .21)*pressure, .078)
        a += (.31*churn+.11*hiss) * pressure * pulse(t, at+.56, .075, rand(.22, .45))
        foam(a, at+.56, .59, 78, 1.23, .98*pressure)
        for j in range(11):
            ring(a, at+rand(.56, 1.59), rand(135, 340), rand(.19, .45)*pressure, rand(.012, .032), .115)
    return a


def tesla():
    # The transformer wakes on 13 of every 29 visual ticks (12 Hz).
    period = 29 / 12
    t = seconds(7 * period)
    hum = np.sin(TAU*100*t) + .5*np.sin(TAU*200*t+.5) + .22*np.sin(TAU*300*t)
    a = .094*hum + .05*air(t, 145, .44) + .017*air(t, 804, .65)
    fizz, spark = air(t, 1160), air(t, 2900, .48)
    for at in np.arange(7) * period:
        phase = (t - at) % (len(t)/RATE)
        gate = np.minimum(1, phase/.012) * np.clip((13/12-phase)/.22, 0, 1)
        # A bending, grainy corona with a short, brighter attack.
        arc = np.sin(TAU*(rand(156, 196)*phase + rand(5, 9)*(1-np.exp(-19*phase)) - 36*phase**2))
        corona = .054*hum + .119*np.tanh(4.7*arc + .79*fizz) + .056*fizz + .021*spark
        a += gate * (.61 + .65*np.exp(-4.3*phase)) * corona
        ring(a, at, rand(631.,746.), .105, .068, -.037)
        for j in range(21):
            when = at + rand(.004, .98)
            a += (fizz + .83*spark) * pulse(t, when, .0008, rand(.001, .005)) * rand(.045, .117)
    return a


def render(name, a):
    a = .72 * np.tanh(a * (.17 / a.std()))
    fade = np.pad(np.sin(np.linspace(0, TAU/4, 144))**2, (48, 0))
    a[:len(fade)] *= fade
    a[-len(fade):] *= fade[::-1]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-threads", "1", "-filter_threads", "1",
                    "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "pipe:0",
                    "-c:a", "libvorbis", "-q:a", "1.5", "-threads", "1", "-fflags", "+bitexact",
                    str(OUT / (name + ".ogg"))], input=a.astype("<f4").tobytes(), check=True)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for name, make in [("mar", sea), ("pecio", wreck), ("vertido", outlet), ("central", tesla)]:
        render(name, make())
