"""Receive the activation at two physically separated outposts."""
from math import sin
from random import Random

from ink import ease, opaque, ramp
from places import ground, vista
from salvagers import bot


def arrival(d, t):
    """The same wave that left the Central, passing behind the units."""
    k = ramp(t,-.69,.55)
    if 0 < k < 1:
        x = 1700*k-895
        d.glow(x,35,361,'fd401b',.59,2.4)
        for offset in (0,-68):
            d.arc(x+offset-1020,0,1020,-.96,.96,opaque('ff3011',.61),17)
            d.arc(x+offset-1020,0,1020,-.96,.96,opaque('ffa470',.79),4)
        d.glow(0,37,1000,'ff5831',.41*sin(k*3.14159),.34)


def impact(d, t):
    rnd = Random(21)
    for k in range(25):
        u = ramp(t,0,.26+rnd.random()*.32)
        x = (1 if k%2 else -1)*(32+u*rnd.uniform(59,221))
        y = -rnd.uniform(8,81)*4*u*(1-u)
        color = opaque('87bde2',.81*(1-u))
        d.line([(x,y),(x*.95,y-7*(2*u-1))],color,rnd.uniform(1,5))
    for delay in (.0,.14):
        u = ramp(t-delay,0,.56)
        if 0<u<1:
            with d.at(0,0,1,0,.17):
                d.dot(0,0,40+207*u,None,opaque('91e7ff',.62*(1-u)),4)


def wake(d, t, shore=False):
    place = 'dock' if shore else 'mine'
    cue = t-(.62 if shore else .41)
    pulse = sin(6.283*ramp(cue,2.10,2.48)) if shore else 0
    dolly = ease(t,.07,2.18)
    step = ease(cue,1.4,2.37) if shore else 0
    if shore:
        z = (1.07 if d.tall else .95) + .11*dolly + step*.09
        pan = -(1-dolly)*(38 if d.tall else 97)
        truck = -7*pulse-46*step
    else:
        z = 1+.08*dolly
        pan = -25+21*dolly
        truck = -61+96*ease(cue,.17,1.31) if d.tall else -15+105*ease(cue,.13,1.24)
    d.coat(vista(place,d.tall),pan*.24,truck*.22)
    with d.at(pan,truck,z):
        d.coat(ground(place))
        arrival(d,cue)
        back = 228 if d.tall else 334
        if shore:
            bot(d,-back,181,.74,'watch',cue+.25,-1)
            bot(d,back-11,163,.66,'thief',cue-.28,1)
        elif not d.tall:
            bot(d,back+18,190,.73,'miner',cue-.36,-1)
        if not shore:
            # Close shot: the first chest to receive the signal.
            bot(d,0 if d.tall else -151,432 if d.tall else 502,
                2.19 if d.tall else 1.97,'miner',cue+.12,1)
            d.dust(t,336,'ffcb9c')
            return
        size = 1.39 if d.tall else 1.14
        foot = 283 if d.tall else 219
        bot(d,0,foot,size,'thief',cue,-1,True)
        if cue>=2.10:
            with d.at(-81*size,foot+49*size,size):
                impact(d,cue-2.1)
        d.dust(t,150,'c0e0fc')
        # Fine spray blows in from the wreck, strongest at the edge.
        rnd = Random(21)
        for _ in range(145):
            speed = rnd.uniform(.45,1.12)
            x = rnd.uniform(-910,1120)-t*125*speed
            y = (rnd.uniform(0,1700)+t*397*speed)%1700-850
            d.line([(x,y),(x-7*speed,y+23*speed)],opaque('a1ecff',.19*speed),1.2)
