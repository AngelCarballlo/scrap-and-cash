"""Original 8-bar score for Scrap & Cash. Render with NumPy and FFmpeg."""
from pathlib import Path
import math
import subprocess
import tempfile
import wave
import numpy as np

SR, BPM = 32000, 90
BEAT = 60 / BPM
N = round(SR * BEAT * 32)
DEST = Path(__file__).resolve().parents[1] / "assets" / "music"
# D minor, Bb major, F major, C sus. One motif, five distinct orchestrations.
CHORDS = [(38, 50, 57, 64, 65), (34, 46, 53, 60, 62),
          (41, 53, 57, 60, 67), (36, 48, 55, 62, 65)]
MOTIFS = [
    [(0, 62), (1.5, 65), (3, 69), (5, 67), (6.5, 64), (8, 62), (10.5, 60), (13, 65), (14.5, 67),
     (16, 69), (17.5, 72), (19, 74), (21, 69), (23, 65), (24, 67), (26.5, 65), (29, 62)],
    [(0, 50), (.75, 62), (2, 65), (3.5, 69), (5, 62), (6, 58), (7.5, 60), (9, 65), (10.5, 62),
     (12, 57), (13.5, 60), (15, 65), (16, 69), (17, 72), (18.5, 65), (21, 67), (22, 65), (26, 62), (29, 60)],
    [(0, 69), (2.5, 65), (5, 64), (8, 65), (9.5, 67), (12, 62), (16, 60), (19, 69),
     (22, 71), (24, 67), (27, 62), (30, 65)],
    [(0, 74), (.5, 69), (2, 65), (3, 62), (4.5, 69), (6, 72), (7, 74), (8, 70), (10, 65),
     (12, 67), (13.5, 65), (16, 69), (17, 72), (18.5, 77), (20, 74), (22, 69), (25, 67), (28, 62), (30, 65)],
    [(1, 50), (3, 53), (6, 52), (9, 46), (12, 48), (15, 53), (17, 57), (20, 55), (24, 48), (27.5, 50), (30, 45)],
]

def render(index):
    mix = np.zeros((N, 2), dtype=np.float64)
    rng = np.random.default_rng(38 + index)

    def place(beat, sound, pan=0):
        pos = round(beat * BEAT * SR)
        # Ring buffer: any tails overlap the head without a loop seam.
        slots = (pos + np.arange(len(sound))) % N
        gains = np.sqrt(np.array([(1 - pan) / 2, (1 + pan) / 2]))
        mix[slots] += sound[:, None] * gains

    def tone(at, length, note, volume, instrument, pan=0):
        t = np.arange(round(length * BEAT * SR)) / SR
        f = 440 * 2 ** ((note - 69) / 12)
        p = 2 * math.pi * f * t
        attack = np.minimum(1, t / (.18 if instrument == "pad" else .019))
        end = np.minimum(1, (t[-1] - t) / (.30 if instrument == "pad" else .066))
        if instrument == "pad":
            wave_ = .60*np.sin(p) + .27*np.sin(p*1.003+.4) + .10*np.sin(2*p)
            env = attack * end * (.86 + .14*np.sin(t*2.7 + index))
        elif instrument == "keys":
            wave_ = np.sin(p+.27*np.exp(-3*t)*np.sin(2*p)) + .19*np.sin(3*p)*np.exp(-3.8*t)
            env = attack * end * np.exp(-2.2*t)
        elif instrument == "bell":
            wave_ = .79*np.sin(p) + .19*np.sin(p*2.009) + .13*np.sin(p*3.93)*np.exp(-6*t)
            env = attack * end * np.exp(-1.48*t)
        else:
            wave_ = .86*np.sin(p) + .15*np.sin(2*p)
            env = attack * end * np.exp(-.69*t)
        place(at, volume * env * wave_, pan)

    for bar in range(8):
        chord = CHORDS[bar // 2]
        for j, note in enumerate(chord[1:]):
            tone(bar*4-.12, 4.35, note - (12 if index == 4 else 0),
                 [.048,.04,.055,.047,.049][index], "pad", [-.66,-.32,.27,.68][j])
        for pulse in ([0, 2.5] if index in [1,3] else [0]):
            tone(bar*4+pulse, 2.05, chord[0], .148 if index == 4 else .12, "bass")
        if index in [1,3,4]:
            for beat in ([0, 2] if index == 4 else [0, 2, 3.5]):
                t = np.arange(SR//5)/SR
                kick = np.sin(2*np.pi*(47*t+27*(1-np.exp(-19*t))/19))
                subs = kick * np.exp(-21*t)*np.minimum(1,t/.008)
                place(bar*4+beat,subs*(.095 if index==4 else .068))
        if index in [1,2,3]:
            for beat in ([1.5,3.5] if index==2 else [.5,1.5,2.5,3.5]):
                raw = rng.standard_normal(SR//18)
                t = np.arange(len(raw))/SR
                brush = np.diff(raw,prepend=raw[0])*np.exp(-74*t)*np.minimum(1,t/.002)
                place(bar*4+beat,brush*.012, .54 if beat<2 else -.54)

    for j,(at,note) in enumerate(MOTIFS[index]):
        kind = "bell" if index in [2,3] else "keys"
        tone(at,1.9,note,.117 if index != 4 else .091,kind,(-1)**j*.24)
        tone(at+.72,1.7,note,.028,kind,(-1)**(j+1)*.52)
    return mix * .66/max(.66,np.max(np.abs(mix)))

DEST.mkdir(parents=True,exist_ok=True)
for zone,name in enumerate(("entrada","taller","muelle","darsena","noche")):
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "cue.wav"
        with wave.open(str(wav),"wb") as w:
            w.setparams((2,2,SR,N,"NONE","not compressed"))
            w.writeframes((render(zone)*32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg","-v","error","-y","-i",str(wav),"-c:a","libvorbis","-q:a","2",
                        str(DEST/(name+".ogg"))],check=True)
