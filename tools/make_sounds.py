"""Original, synthesised mono foley for a toy-sized scrapyard. No imports beyond stdlib."""
from pathlib import Path
import math, random, struct, wave

RATE = 44100
DIR = Path(__file__).parent
TAU = math.tau


def note(t, freq, gain, decay, start=0, sweep=0):
    p = t - start
    if p <= 0:
        return 0
    return gain * min(p / .006, 1) * math.exp(-p / decay) * math.sin(TAU * (freq * p + .5 * sweep * p * p))


def metal(t, center, gain, start=0):
    return sum(note(t, center * m, gain * a, e, start) for m, a, e in [(1,.95,.055),(1.73,.34,.031),(2.49,.18,.018),(3.36,.1,.011)])


def render(name, duration, mix):
    rng = random.Random(731319)
    frames=[]
    for i in range(math.ceil(RATE * duration)):
        t = i / RATE
        v = mix(t, rng.uniform(-1,1)) * min(1.0, t * 850, (duration - t) / .025)
        frames.append(round(max(-.83, min(.83, v)) * 32767))
    with wave.open(str(DIR / (name + '.wav')), 'wb') as f:
        f.setparams((1,2,RATE,len(frames),'NONE','not compressed'))
        f.writeframes(struct.pack(f'<{len(frames)}h', *frames))


render('pick', .19, lambda t,w: metal(t,690,.19)+metal(t,1040,.10,.043)+w*.07*math.exp(-t/.016))
render('heavy_pick', .28, lambda t,w: metal(t,305,.27)+metal(t,453,.10,.07)+w*.11*math.exp(-t/.021))
render('weigh_sale', .48, lambda t,w: metal(t,388,.10) + sum(note(t,f,.16,.085,j*.063) for j,f in enumerate((523.25,659.25,783.99))))
render('upgrade', .46, lambda t,w: sum(note(t,f,.14,.12,j*.059)+note(t,f*2,.035,.075,j*.059) for j,f in enumerate((392,523.25,659.25,880))))
render('warning', .43, lambda t,w: note(t,392,.16,.074)+note(t,347,.14,.11,.14)+note(t,523.25,.04,.07,.14))
render('gate', .24, lambda t,w: note(t,137,.18,.048)+metal(t,430,.18,.06)+w*.085*math.exp(-t/.045))

# Two quick breathy barks; finite pulse envelope without recorded audio or loops.
def bark(t,w):
    value=0.0
    for start in (0.008,.20):
        x=t-start
        if 0 < x < .135:
            envelope=min(x/.012,1)*math.exp(-x/.045)
            pitch=TAU*(194*x+600*x*x-5200*x*x*x)
            value+=envelope*(.225*math.sin(pitch)+.075*math.sin(2.4*pitch)+.105*w)
    return value
render('dog_alert', .39, bark)
