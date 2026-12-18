"""Bake the robot's original sole contacts. This is the authoring source, not runtime DSP.
Run: python tools/boot_foley.py    Requires NumPy. Packed mono PCM16, 16 kHz.
A 300 ms slot holds the contact plus short room decay; a single voice per step
also works with Web sample playback without a global effects bus.
"""
from pathlib import Path
import wave
import numpy as np

RATE, SLOT, TAKES = 16000, 4800, 4
T = np.arange(SLOT)/RATE
F = np.fft.rfftfreq(SLOT, 1/RATE)
SURFACES = ("grit", "deck", "plate", "slush", "snow", "stone", "sand")
# Ordering shared with BootBank. Only two floors occur inside rooms.
PROFILES = [(s, 0) for s in SURFACES] + [(s, r) for r in (1, 2) for s in ("deck", "plate")]


def contact(material, take):
    rng = np.random.default_rng(5013 + SURFACES.index(material)*183 + take*41)
    def noise(hz, width):
        z = np.fft.rfft(rng.normal(size=SLOT))
        z *= np.exp(-.5*(np.log2(np.maximum(1., F)/hz)/width)**2)
        a = np.fft.irfft(z, n=SLOT)
        return a/max(.001, a.std())
    def env(start, rise, decay):
        u = np.maximum(0., T-start)
        return (1.-np.exp(-u/rise))**2 * np.exp(-u/decay)
    def mode(hz, phase=0.):
        return np.sin(2*np.pi*hz*T + phase)
    # Padded heel taking weight, then the shorter toe. Mostly band-limited
    # impulses, not two pitched steel strikes on every kind of ground.
    heel = .003 + rng.uniform(0.,.003)
    a = (.48*noise(190., .65) + .38*mode(rng.uniform(112,139))) * env(heel,.0035,.022)
    toe = .038 + rng.uniform(-.009,.008)
    a += .25*noise(330., .65)*env(toe,.004,.014)
    if material == "grit":
        for g in sorted(rng.uniform(.009,.062,9)):
            a += rng.uniform(.10,.24)*noise(rng.uniform(620,1400),.55)*env(g,.0015,.007)
    elif material == "deck":
        f = rng.uniform(170,195)
        a += (.70*mode(f)+.38*mode(2.51*f)+.10*mode(4.72*f))*env(.006,.0028,.034)
        a += .18*noise(680,.74)*env(toe,.002,.013)
    elif material == "plate":
        f = rng.uniform(232,256)
        a += (.54*mode(f)+.32*mode(1.71*f)+.14*mode(3.21*f))*env(.005,.003,.042)
        a += .24*noise(850,.73)*env(toe,.0016,.011)
    elif material == "slush":
        a += .55*noise(440.,.77)*env(.005,.012,.037) + .28*noise(730.,.73)*env(toe,.008,.021)
    elif material == "snow":
        a += .54*noise(1100.,.62)*env(.005,.013,.044) + .21*noise(620.,.58)*env(toe,.008,.024)
    elif material == "stone":
        a += .50*noise(605.,.71)*env(.004,.0019,.016) + .26*mode(268.)*env(.007,.002,.017)
    else: # Salt-packed sand, soft brushing toe without pebbles.
        a += .50*noise(810.,.76)*env(.013,.013,.033)
    a -= a.mean()
    a *= np.minimum(T/.002,1)*np.clip((.158-T)/.030,0,1)
    target = .118 * [1.,.94,1.04,.98][take]
    return a*min(target/np.sqrt(np.mean(a[:int(.145*RATE)]**2)), .62/max(abs(a)))


def room_ir(size):
    # Dense diffuse reflections, not copies of a step or a pitched echo.
    rng = np.random.default_rng(43+size)
    decay, onset, strength = (.014,.006,.12) if size == 1 else (.030,.012,.28)
    response = np.convolve(rng.normal(size=SLOT),np.hanning(13)/6.,mode="same")
    age = np.maximum(0.,T-onset)
    response *= (1.-np.exp(-age/.0025))*np.exp(-age/decay)
    response *= strength/np.sqrt(np.dot(response,response))
    # Bound coloration at low frequencies; same room for left and right.
    peak = np.max(np.abs(np.fft.rfft(response)))
    response *= min(1.,.72/peak) * (.40 if size == 1 else 1.)
    response[0] += 1.
    return response


def build(path):
    takes = []
    for material, room in PROFILES:
        for i in range(TAKES):
            a = contact(material,i)
            if room:
                a = np.convolve(a[:int(.16*RATE)],room_ir(room))[:SLOT]
                a[-160:] *= np.linspace(1.,0.,160)
            assert max(abs(a)) < .88
            takes.append(np.rint(a*32767).astype('<i2').tobytes())
    with wave.open(str(path),'wb') as out:
        out.setparams((1,2,RATE,0,'NONE','NONE'))
        out.writeframes(b''.join(takes))


if __name__ == "__main__":
    build(Path(__file__).resolve().parents[1]/"assets/foley/steps/sole.wav")
