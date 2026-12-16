"""One payout. The gold stays in the tray; only the acknowledgement travels."""
from functools import lru_cache
from math import cos, sin, tau
from random import Random

from ink import Ink, cog, disk, ease, opaque, ramp, wash

STEEL = '111629'
CYAN = '55fbff'


def ping(d, x, y, t, incoming=False):
    for delay in (0., .18, .36):
        f = ramp(t-delay, 0, .74)
        if f == 0 or f == 1:
            continue
        radius = 34+255*(1-f if incoming else f)
        strength = min(1., f*6, (1-f)*3)
        a = -2.35 if incoming else -.79
        for w, c, k in [(22,CYAN,.14), (9,CYAN,.37), (4,'cbffff',.95)]:
            d.arc(x, y, radius, a-.56, a+.56, opaque(c, strength*k), w)


@lru_cache(maxsize=1)
def housing():
    d = Ink(1760, 1760)
    d.box(-880, -880, 1760, 1760, wash(-500, 300, '1f2233','bd6243','7d3e37','2b2232'))
    d.box(-290,-770,580,615,'15172a')
    # Cast metal side rails with shallow bevels.
    for sign in (-1, 1):
        with d.at(0, 0, sign, 0, 1):
            d.shape([(281,-880),(588,-880),(588,206),(522,268),(281,221)],
                    wash(-700,290,'592c34','e9773d','bc4625','692935'), STEEL, 9)
            d.box(288,-880,21,1050,opaque('ffb566',.45))
            d.box(543,-880,32,1040,opaque('2d1f37',.47))
            for y in range(-590, 191, 176):
                d.bolt(325,y,12)
                d.bolt(548,y,12)
            for y in range(-490, -245, 39):
                d.shape([(389,y),(524,y),(488,y+22),(368,y+22)],'351f2a','ee8554')
            for i in range(-2,3):
                x = 363+42*i
                d.box(x+350,-700,29,1000,STEEL)
                d.box(x+351,-700,7,1000,'556079')
            d.line([(308,132),(381,132),(415,99),(480,99)],'65303a',4)
    d.box(-357,-235,714,85, wash(-235,-150,'c49959','ac582a'), STEEL, 10)
    for x in range(-337,302,80):
        d.shape([(x,-165),(x+34,-165),(x+69,-221),(x+35,-221)],'392d35')
    d.box(-349,-235,698,7,'ffc680')
    d.box(-349,-164,698,9,'70342c')
    d.shape([(-293,-152),(285,-152),(328,-109),(328,98),(290,136),(-284,136),(-332,88),(-332,-108)],
            wash(-152,140,'b9b4a1','736c68','514555','352c3b'), STEEL, 10)
    d.line([(-325,-106),(-285,-145),(282,-145),(320,-109)],'efe1c2',7)
    d.box(-281,-90,493,164,wash(-94,62,'110f22','2f2534','6f382f'),STEEL,12)
    d.line([(-283,75),(208,75)],'bf7e57',6)
    d.box(-277,-90,476,10,opaque('00010e',.6))
    for x in (-304,303):
        for y in (-83,85):
            d.bolt(x,y,10)
    for x in (-232,-194,-156,-118):
        d.box(x,-129,26,17,STEEL)
    # Cyan strip, brass-rimmed acknowledgement light.
    d.dot(250,-30,53,'593d35',STEEL,6)
    d.dot(250,-30,44,wash(-68,16,'ffcc84','9d5a39','74302d'))
    d.dot(250,-30,33,disk(241,-46,46,'417182','162235','121527'),STEEL,4)
    d.line([(240,-43),(250,-49),(261,-48)],opaque('d1e4dc',.39),5)
    d.shape([(-454,165),(454,165),(1250,880),(-1250,880)],
            wash(165,580,'262638','574154','322937','171e30'),STEEL,8)
    d.box(-563,299,1126,380, wash(299,652,'645465','293045','0d1120'),STEEL,8)
    d.box(-557,303,1114,8,'a17565')
    for s in (-1,1):
        with d.at(0,0,s,0,1):
            d.shape([(263,146),(486,146),(688,313),(366,313)],
                    wash(141,317,'715e59','383344'),STEEL,7)
            d.line([(268,146),(481,146),(667,302)],'d19973',6)
            d.shape([(314,162),(347,162),(459,291),(407,291)],'dd773d')
            d.shape([(435,162),(471,162),(622,291),(567,291)],'94503d')
            for y in range(371,630,56):
                d.box(89,y,333,31,'11182a','695360',3)
    rnd = Random(9516)
    for _ in range(750):
        x,y = rnd.uniform(-590,590),rnd.uniform(-650,650)
        if abs(x)<278 and y<141:
            continue
        w = rnd.uniform(1,13)
        d.shape([(x,y),(x+w*1.7,y-w*.61),(x+w*.48,y+1),(x-2,y+2)],
                opaque(rnd.choice(['ffc38e','ffbf86','110f20','331f26']),rnd.random()*.42))
    return d


def coin(d, t, size, angle):
    """The S stroke follows assets/ui/cash.svg, not the old lightning mark."""
    side = sin(angle)
    face = abs(cos(angle))
    with d.at(0,0,size):
        d.box(-abs(side)*13,-93,26*abs(side),186,wash(-93,93,'ffdd54','c3660f','e0810a','823004'))
        for offset, base in ((-13,'74300d'),(-7,'e1a018'),(0,'ae5c11'),(12,'ffe75a')):
            with d.at(offset*side, 0, .025+.975*face, 0, 1):
                cog(d,0,0,97,16,base,'663010' if offset<0 else 'b96d0c',4)
        with d.at(13*side, 0, .025+.975*face, 0, 1):
            with d.at(0,0,1,-.08*(1-ease(t,1.31,1.81))+.39*sin(12*t)*(1-ease(t,.99,1.61))):
                cog(d,0,0,95,16,wash(-102,100,'fffcd1','ffd939','ffb413','e98606'),'ffec72',3)
                d.dot(0,0,76,'ae4b05')
                d.dot(0,1,71,wash(-66,69,'ec7705','ffa50a','ffca25'),'ffef79',6)
                with d.at(-96,-94,3):
                    for y,col,width in ((2,'9e480b',8),(0,'fff798',6)):
                        d.ctx.move_to(43,19+y)
                        d.ctx.curve_to(37,12+y,22,15+y,23,23+y)
                        d.ctx.curve_to(24,31+y,43,26+y,41,36+y)
                        d.ctx.curve_to(39,46+y,25,46+y,20,39+y)
                        d.finish(None,col,width)
            with d.at(0,0,1,.47):
                d.ctx.arc(0,0,93,0,tau)
                d.ctx.clip()
                x = -148+310*ramp(t,1.49,1.94)
                d.box(x,-95,20,190,opaque('fffed2',.34))
                d.box(x-12,-95,6,190,opaque('fffed2',.34))


def payout(d, t):
    follow = ease(t,1.14,2.23)
    zoom = (.92 if d.tall else 1.07) + ease(t,0,1.36)*.12 + .21*follow
    start = 169*(1-ease(t,0,.68))
    pan = 13-174*follow if d.tall else 41-143*follow
    with d.at(pan, -35+start, zoom):
        d.coat(housing())
        # Pair of crusher rollers winds down on payment.
        for s in (-1,1):
            with d.at(s*133,-396,1,s*(min(1.5,t)*2.5-ease(t,.58,1.5)*.8)):
                cog(d,0,0,125,18,'363543',STEEL,6)
                d.dot(0,0,95,'786867',STEEL,5)
                for k in range(8):
                    d.dot(68*cos(k*tau/8),68*sin(k*tau/8),11,'342936')
                d.dot(0,0,39,'302938',STEEL,6)
        d.glow(-40,44,280,'ff9c31',.48*(1-ease(t,.5,1.4)),.53)
        for i in range(4):
            value = ease(t,.95+.061*i,1.06+.061*i)
            d.box(-229+38*i,-126,20,11,opaque('a9feff',value))
            d.glow(-219+38*i,-121,33,CYAN,.41*value)
        a = ease(t,1.24,1.39)
        d.dot(250,-30,27,opaque('9bffff',a))
        d.glow(250,-30,122,CYAN,.64*a)
        d.glow(250,-30,65,'eeffff',a,.16)
        with d.at(250,-30,1,-.60 if d.tall else 0):
            ping(d,0,0,t-1.42)
        if t < .30:
            return
        phase = ramp(t,.30,.98)
        x = -54+32*ease(t,.28,1.72)
        y = 6+132*phase**2-40*sin(phase*3.14)
        y -= 57*sin(3.14*ramp(t,.98,1.39)) + 11*sin(3.14*ramp(t,1.39,1.63))
        size = .03+.97*ease(t,.30,.90)
        angle = .23+7.86*(1-ease(t,.31,1.67))+.09*sin(36*t)*(1-ease(t,1.33,1.91))
        d.glow(x,235,156,'ff8c17',size*.61,.37)
        d.oval(x,234,100*size,12*size,opaque('0c1123',.27+.54*ramp(y,0,138)))
        with d.at(x, y):
            d.glow(0,0,203*size,'ffbb23',.54)
            coin(d,t,size,angle)
        for delay in (.98,1.39):
            u = ramp(t-delay,0,.26)
            if 0 < u < 1:
                for s in (-1,1):
                    for j in range(3):
                        sx = x+s*(37+u*(74+27*j))
                        sy = 230-(j*10+12)*sin(u*3.14)
                        d.line([(sx,sy),(sx+12*s,sy-2)],opaque('ffd675',1-u),3)
