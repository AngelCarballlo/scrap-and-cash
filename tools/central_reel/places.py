"""Layered coastal and mine backdrops, generated once per location."""
from functools import lru_cache
from math import sin, tau
from random import Random

import numpy as np
from scipy.ndimage import zoom

from ink import Ink, opaque, rgb, wash


def misty_sky(d, sunset, x, y):
    """Octaves stretched along the coast, then lit by the low sun / moon."""
    n = 960
    rng = np.random.default_rng(128 if sunset else 39)
    clouds = np.zeros((n,n), dtype='f')
    for count in (6,12,24,48,96,192,384,768):
        noise = rng.normal(size=(count,count//2)).astype('f')
        clouds += zoom(noise, (n/count, 2*n/count), order=1) * (count/6)**-.62
    rows, cols = np.ogrid[-960:960:960j,-960:960:960j]
    sun = np.hypot((cols-x), (rows-y)*1.5)
    halo = np.exp(-sun/250)
    horizon = np.clip((rows+700)/850, 0, 1)
    density = np.clip((clouds+1.1)*.43, 0, .9)
    sky = Ink(n, n)
    pixels = np.frombuffer(sky.sheet.get_data(),dtype=np.uint8).reshape((n,n,4))
    high, low, cloud, rim = (('522f54','feaa68','663750','ffb84f') if sunset
                             else ('071525','417ba1','192f57','72c7e9'))
    for i, (a,b,c,k) in enumerate(zip(rgb(high),rgb(low),rgb(cloud),rgb(rim))):
        base = a*(1-horizon)+b*horizon
        light = (1-density)*base + density*c + k*halo*(1.15-.55*density)
        pixels[:,:,2-i] = np.clip(light*255,0,255)
    pixels[:,:,3] = 255
    sky.sheet.mark_dirty()
    with d.at(0,0,2):
        d.coat(sky)
    d.dot(x,y,58,'ffea95' if sunset else 'c0eff9')
    d.glow(x,y,178,'ffd678' if sunset else '99ebff',.61)
    d.glow(x,y,310,'ffbd66' if sunset else '99ebff',.43,.17)
    stars = Random(87)
    for _ in range(112):
        sx = stars.uniform(-850,850)
        sy = stars.uniform(-690,-135)
        d.dot(sx,sy,stars.uniform(.6,1.35),opaque('fefdce',stars.uniform(.08,.58)))


def ridge(d, seed, top, color, height):
    rnd = Random(seed)
    pts = [(-950,950)]
    for x in range(-950,971,35):
        y = top + height*(.72*sin(x/290 + seed)+.25*sin(x/75)+.18*rnd.random())
        pts += [(x,y),(x+18,y-rnd.uniform(-8,9))]
    d.shape(pts+[(958,950)],color)


def bridge(d, x, y, angle, length, color):
    with d.at(x,y,1,angle):
        d.box(0,0,length,5,color)
        d.box(0,29,length,6,color)
        for i in range(0,length-34,34):
            d.line([(i,0),(i+17,30),(i+34,0)],color,4)


def skyline(d, y, color, count):
    rnd = Random(65)
    for i in range(count):
        x = rnd.uniform(-910,910)
        h = rnd.uniform(16,87)
        w = rnd.uniform(41,104)
        d.box(x,y-h,w,h+100,color)
        if i%2 == 0:
            b = h+rnd.uniform(40,134)
            d.box(x+13,y-b,10,b,color)
            d.box(x+11,y-b+7,14,4,color)
            if i%6 == 0:
                d.box(x+14,y-b-2,7,3,'f49068')
        if i%5 == 0:
            d.cable((x+15,y-h),(x-237,y-h-40),76,color,3)


def crane(d, x, y, size, tint):
    with d.at(x,y,size):
        d.shape([(-47,180),(-22,0),(12,0),(43,180),(20,180),(0,56),(-24,180)],tint)
        d.box(-34,-20,66,33,tint)
        d.box(-12,-37,37,18,tint)
        bridge(d,-160,-99,.47,239,tint)
        d.line([(-150,-93),(-57,-128),(0,0)],tint,5)
        for k in (0,7):
            d.line([(-154+k,-78),(-154+k,38)],tint,2)
        d.box(-161,38,19,21,tint)
        d.arc(-154,66,9,-.6,3.8,tint,5)


@lru_cache(maxsize=3)
def vista(place, tall):
    d = Ink(1760,1760)
    quarry = place == 'mine'
    sun_x = (-231 if tall else -386) * (1 if place=='dock' else -1)
    sun_y = -439 if tall else -195
    if quarry and tall:
        sun_x, sun_y = -218, -490
    if place == 'central' and not tall:
        sun_x, sun_y = 519, -234
    misty_sky(d,quarry,sun_x,sun_y)
    if quarry:
        ridge(d,23,-111,'845160',72)
        ridge(d,31,-87,'683d4e',89)
        mine(d)
    else:
        ridge(d,76,70,'304568',65)
        skyline(d,69,'203657',39)
        if place == 'dock':
            crane(d,409,-33,1.1,'172844')
            crane(d,-235,-9,.82,'192745')
        ridge(d,23,61,'192542',53)
        d.box(-888,63,1776,817,wash(63,280,'447499','152c4d','101934'))
        rnd = Random(245)
        for _ in range(870):
            x = rnd.uniform(-825,825)
            y = rnd.uniform(65,345)
            w = rnd.uniform(10,110)
            a = .16 if abs(x-sun_x)>w*.4+65 else .61
            d.line([(x,y),(x+w,y)],opaque('89eafb',a*rnd.random()),rnd.uniform(1,3))
        if place=='dock':
            wreck(d)
    d.glow(sun_x,71,850,'ff9656' if quarry else '6addf4',.33,.16)
    return d


def mine(d):
    # Conveyor, loading tower and bucket wheel over open benches.
    tint = '432b40'
    bridge(d,-850,-111,.014,841,tint)
    with d.at(-37,-164,.91,-.06):
        d.shape([(-62,0),(-42,-53),(32,-53),(57,0)],tint)
        d.box(-31,-85,47,61,tint)
        d.box(-19,-76,10,9,'e69e6e')
        d.box(-1,-76,8,9,'e69e6e')
        d.line([(-442,-12),(-137,-173),(-83,-24)],tint,8)
        d.cable((-301,-18),(-137,-173),22,tint,4)
        d.cable((-28,-38),(-137,-173),21,tint,4)
        d.line([(-136,-169),(240,-32)],tint,4)
        bridge(d,0,0,-.20,374,tint)
        d.dot(339,-59,86,None,tint,11)
        for k in range(15):
            with d.at(339,-59,1,k*tau/15):
                d.line([(0,0),(85,0)],tint,6)
                d.shape([(76,-16),(101,-11),(96,9),(83,17)],tint)
        d.dot(339,-59,24,tint)
        d.box(-76,0,124,80,tint)
        d.box(-133,68,263,30,tint)
    d.glow(-235,-45,670,'fec073',.29,.34)
    for layer in range(4):
        with d.at(0,48*layer-19):
            ridge(d,54+layer,0,('a1523e','893b35','642d35','3f2838')[layer],44)
    rnd = Random(129)
    for _ in range(130):
        x = rnd.uniform(-800,800)
        y = rnd.uniform(0,166)
        d.line([(x,y),(x+rnd.uniform(9,88),y-6)],opaque('ffb467',rnd.uniform(.07,.38)),2)


def wreck(d):
    with d.at(299,40,.87,.19):
        d.shape([(-115,127),(-194,-43),(329,-20),(321,120)],'17243c')
        d.line([(-193,-42),(329,-21)],'82929d',4)
        d.box(-63,-125,164,92,'17273a')
        d.box(-78,-142,185,21,'152337')
        for x in range(-39,90,31):
            d.box(x,-117,21,18,'355374')
        d.box(129,-211,46,184,'132035')
        d.box(121,-195,62,20,'244164')
        d.line([(16,-142),(16,-254)],'111d2a',7)
        d.line([(-19,-225),(56,-225)],'111d2a',5)
        d.cable((-119,-40),(16,-247),49,'16233a',2)
        d.cable((16,-247),(216,-42),57,'16233a',2)
        for x in range(-109,283,45):
            d.dot(x,2,11,'051323','37526a',3)
        d.shape([(-119,122),(-153,52),(331,48),(369,150)],'352039')


@lru_cache(maxsize=2)
def ground(place):
    mine_zone = place == 'mine'
    d = Ink(1820,1820)
    d.box(-910,128,1820,782,wash(128,540,*(
        ('5f3645','3d2335','1a1628') if mine_zone else ('2a435e','18283d','09111e'))))
    rnd = Random(77)
    for i in range(1150):
        x = rnd.uniform(-900,900)
        y = rnd.uniform(128,829)
        w = rnd.uniform(3,78)
        tint = rnd.choice(('e49759','20132d') if mine_zone else ('79ccda','000717'))
        d.shape([(x,y),(x+w,y-2),(x+w*.57,y+3),(x+6,y+3)],opaque(tint,rnd.random()*.32))
    for sign in (-1,1):
        with d.at(0,0,sign,0,1):
            if mine_zone:
                d.line([(167,130),(932,728)],'221a2b',26)
                d.line([(167,130),(932,728)],'99666a',6)
                for k in range(7):
                    y = 145+k*k*10
                    x = 148+(y-130)*1.24
                    d.box(x,y,94+7*k,9+3*k,'24182a')
            # Tangled industrial scrap banks with foreground rims.
            for k in range(56):
                x = rnd.uniform(494,920)
                y = 201-(x-423)*rnd.uniform(.21,.88)
                r = rnd.uniform(16,88)
                tint = rnd.choice(['312037','473044','292237'] if mine_zone else ['101b33','172340','29243b'])
                edge = '8e5353' if mine_zone else '314665'
                with d.at(x,y,1,rnd.uniform(0,tau)):
                    if k%4==0:
                        d.dot(0,0,r,tint,edge,4)
                        d.dot(0,0,r*.44,'10142a',edge,6)
                    else:
                        d.box(-r,-.56*r,2*r,r,tint,edge,3)
                        d.line([(-r+5,-r*.51),(r,-.51*r)],edge,3)
            for x in (503,658):
                d.box(x,130,206,227,'13172b','513342',9)
                d.oval(x+104,127,99,27,'523542')
                d.oval(x+104,127,91,20,'211b2c')
    return d
