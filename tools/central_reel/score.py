"""Original score and foley. The receipt's rising three notes return inverted."""
from math import pi
import wave

import numpy as np
from scipy.signal import butter, sosfilt

RATE = 48000


def clock(seconds):
    return np.arange(round(seconds*RATE),dtype='f')/RATE


def tone(length, start, end=None, attack=.006, decay=4, color=0.):
    t = clock(length)
    slide = ((end if end is not None else start)-start)/length
    phase = (2*pi*start+pi*slide*t)*t
    wavelet = np.sin(phase)+color*(np.sin(2.003*phase)+.47*np.sin(3.008*phase))
    gate = np.minimum(1,t/attack) * np.minimum(1,(length-t)/.045)
    return gate * np.exp(-decay*t/length)*wavelet


def record(output, duration):
    rng = np.random.default_rng(411)
    mix = np.zeros((round(RATE*duration),2), dtype='f')

    def add(when, signal, gain, pan=0.):
        i = round(when*RATE)
        n = min(len(signal),len(mix)-i)
        mix[i:i+n,0] += signal[:n]*gain*(1-pan)
        mix[i:i+n,1] += signal[:n]*gain*(1+pan)

    def air(when, length, pitch, volume, pan=0, attack=.002, decay=6):
        t = clock(length)
        noise = rng.normal(size=len(t)).astype('f')
        sos = butter(2,[pitch*.54,pitch*1.35],fs=RATE,btype='bandpass',output='sos')
        noise = sosfilt(sos,noise)
        noise /= np.std(noise)
        gate = np.minimum(1,t/attack)*np.minimum(1,(length-t)/.032)
        add(when, noise*gate*np.exp(-decay*t/length), volume, pan)

    def metal(when, pitch, volume, pan=0., length=.53):
        air(when,.14,3200,volume*.34,pan)
        for overtone,amp in ((1,1.),(1.47,.65),(2.18,.37),(3.79,.16),(5.14,.11)):
            add(when,tone(length,pitch*overtone,attack=.0015,decay=6),volume*amp,pan)
        add(when,tone(.23,128,66,decay=8),volume*.82,pan)

    def drop(when, volume):
        add(when,tone(.36,113,28,attack=.008,decay=3.,color=.23),volume)
        add(when,tone(.92,62,47,attack=.013,decay=4.,color=.35),volume*.71)
        air(when,.76,112,volume*.27)
        air(when,.30,850,volume*.27)

    def pad(when, length, pitches, gain):
        for i,pitch in enumerate(pitches):
            pan = .27 if i%2 else -.27
            add(when,tone(length,pitch,pitch*.995,attack=.27,decay=1.55,color=.26),gain,pan)
            add(when,tone(length,pitch*1.004,pitch,attack=.38,decay=2.1,color=.16),gain*.64,-pan)

    # Rollers, spring release, hard coin on metal, two diminishing bounces.
    air(0,2.52,182,.028,attack=.06,decay=2)
    add(.03,tone(.78,161,75,.08,2,.48),.094)
    for i in range(7):
        metal(.058*i,253+i*15,.037*(-.045*i+1),-.23,.16)
    metal(.31,170,.132,-.13)
    air(.36,.78,1290,.053,-.24,.29)
    pad(.06,3.54,(146.83,220,329.63),.064)
    for when,gain in ((.98,.125),(1.39,.084),(1.63,.045)):
        metal(when,1174.66,gain,0,.78)
        metal(when+.009,568.3,gain*.58,-.16,.54)
    # Radio acknowledgement: same chord on either side of the cut.
    for when,pan in ((1.42,.37),(2.69,-.32)):
        for i,f in enumerate((587.33,739.99,880.)):
            add(when+.18*i,tone(.52,f,f+.92,attack=.009,decay=4,color=.10),.094,pan)
            add(when+.18*i+.21,tone(.58,f*.5,decay=3),.038,-pan)
    # Receiver relays sequence before the optic goes live.
    air(2.28,3.55,393,.052,.25,.78,3)
    pad(2.54,3.65,(73.42,110.,155.56),.087)
    for i in range(6):
        metal(3.16+.075*i,314+i*26,.058,-.4+.12*i,.16)
    add(3.91,tone(.76,60,182,.44,1,.6),.105)
    drop(4.41,.2)
    air(4.43,.97,1656,.048,0,.34,2)
    add(4.45,tone(.83,265,448,.15,1.9,.55),.081)
    for i in range(8):
        metal(4.44+.085*i,198+i*12,.036,(-1)**i*.26,.18)
    metal(5.18,146.83,.133)
    drop(5.28,.25)
    pad(5.27,2.83,(55,82.4,116.54,164.81),.085)
    for when,pan in ((5.30,-.24),(5.65,.32),(6.07,0.)):
        add(when,tone(.18,468,216,.02,3.7,.24),.060,pan)
        air(when,.15,2655,.019,pan)
    # Capacitor and discharge. The answers are lower and descend in pitch.
    add(5.93,tone(.64,126,466,.45,.69,.34),.110)
    air(5.92,1.1,2204,.073,0,.52,1.98)
    drop(6.31,.27)
    for i in range(3):
        add(6.37+i*.21,tone(.87,(440.,369.99,293.66)[i],color=.27),.089)
    pad(6.76,2.52,(36.71,73.42,110.,146.83,155.56),.069)
    for i in range(2):
        pan = .44 if i==0 else -.44
        air(6.81+i*.17,.62,2603,.063,pan,.05,4)
        add(6.91+i*.18,tone(.49,314,79,.04,2,.74),.069,pan)
    air(7.21,1.63,335,.089,.15,.57,1.85)
    # Energy, visor, articulated fingers. Distant bodies answer in stereo.
    for arrival,offsets in ((8.54,[(.48,.5)]),(11.37,[(-.25,-.5),(.28,.49)])):
        pad(arrival-.38,2.65,(55.,82.4,110,164.81),.072)
        air(arrival-.27,1.07,884,.065,-.14,.30,2.47)
        for delta,pan in offsets+[(0.,0.)]:
            gain = .41 if delta else 1.
            at = arrival+delta
            add(at,tone(.49,160,52,.006,3,.43),.173*gain,pan)
            add(at+.20,tone(.56,156,334,.14,1.41,.66),.063*gain,pan)
            metal(at+.28,262,.075*gain,pan,.31)
            air(at+.41,.42,1158,.044*gain,pan,.06)
            metal(at+.58,208,.099*gain,pan)
            add(at+.63,tone(.30,643,596,.008,4,.27),.065*gain,pan)
            metal(at+.85,234,.067*gain,pan,.25)
            metal(at+1.26,134,.06*gain,pan,.28)
        drop(arrival+1.37,.17)
    # The first footfall punctures the sound bed; no loop or voice-over.
    air(10.73,3.39,2113,.018,.27,.39,.45)
    air(12.91,.73,475,.068,-.32,.37,1.41)
    add(12.91,tone(.52,227,144,.12,.87,.62),.095,-.17)
    drop(13.47,.39)
    metal(13.47,117,.175,-.21)
    air(13.49,.62,3820,.083,-.15,.016)
    for i in range(21):
        t = 13.47+rng.uniform(.016,.44)
        pitch = rng.uniform(330,1090)
        add(t,tone(.081,pitch,pitch*1.53,decay=4),.026,rng.uniform(-.6,.6))
    # Crossed early reflections, high-pass to keep small speakers clear.
    for delay, gain in ((.029,.15),(.087,.12),(.153,.074),(.228,.047)):
        n = round(delay*RATE)
        mix[n:] += mix[:-n,::-1]*gain
    mix = sosfilt(butter(2,38,btype='highpass',fs=RATE,output='sos'),mix,axis=0)
    mix = .86*np.tanh(1.32*mix)
    mix[:960] *= np.linspace(0,1,960)[:,None]
    mix[-9600:] *= np.linspace(1.,0.,9600)[:,None]
    with wave.open(str(output),'wb') as stream:
        stream.setnchannels(2)
        stream.setframerate(RATE)
        stream.setsampwidth(2)
        stream.writeframes((mix*32767).astype('<i2').tobytes())
