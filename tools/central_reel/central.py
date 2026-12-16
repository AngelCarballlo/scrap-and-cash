"""Receive the sale, wake the optical core, return a red activation wave."""
from math import cos, sin, tau

from ink import cog, disk, ease, eye, opaque, ramp, wash
from places import vista
from press import ping

DARK = '0b1021'
RED = 'ff301b'


def iris(d, time):
    """Time is relative to the cut to the close-up."""
    release = ease(time, .16, .97)
    alert = ease(time, .58, 1.21)
    lock = ease(time, 1.88, 2.04)
    glow = alert*(.85+.08*cos(9*time))+.19*lock
    # Toothed retaining ring, outer bearing and pins.
    d.dot(0,0,295,'151829',DARK,11)
    with d.at(angle=-.33*release):
        cog(d,0,0,286,36,'454d64',DARK,6)
    d.dot(0,0,264,wash(-261,267,'b4bfba','454c60','202943','132039'), DARK,6)
    d.arc(0,0,254,3.54,5.44,'b8d5d9',5)
    d.arc(0,0,250,.31,2.38,'344461',6)
    for i in range(12):
        with d.at(angle=(i+.5)*tau/12):
            d.bolt(233,0,12)
            d.box(221,-77,11,25,DARK)
            d.box(223,-75,7,21,opaque('ff653a',ease(time,.39+.03*i,.50+.03*i)))
    d.dot(0,0,210,DARK)
    d.dot(0,0,196,disk(-30,-57,251,'39425c','0d1020','050914'),'131021',5)
    d.dot(0,0,182,None,'303044',3)
    d.dot(0,0,168,None,opaque('fd3017',alert*.67),5)
    for i in range(60):
        with d.at(angle=i*tau/60):
            d.box(171,-1,8 if i%5==0 else 4,3,opaque('f65e38',alert*.73))
    d.glow(0,0,198,'fc2716',glow*.84)
    gaze = -27*ease(time,1.05,1.18)+47*ease(time,1.4,1.54)-20*ease(time,1.82,1.95)
    d.glow(0,0,405,RED,glow*.47)
    eye(d,0,0,151,alert*(1-.44*lock+.20*ease(time,2.14,2.3)),gaze)
    # Optical shutters slide radially on a rotating aperture ring. They
    # physically occlude the emitter until the iris begins opening.
    with d.at(angle=.30*release):
        d.ctx.arc(0,0,198,0,tau)
        d.ctx.clip()
        for i in range(8):
            with d.at(angle=i*tau/8):
                with d.at(196*release,0):
                    d.shape([(0,0),(222,-92),(222,92)],wash(-69,73,'434f64','252c40','161627'),DARK,5)
                    d.line([(30,-8),(185,-72)],'697084',3)
                    d.line([(103,30),(182,63)],'0b1224',4)
                    d.bolt(158,-28,8)
    d.arc(0,0,192,3.75,4.90,opaque('bfd3de',.20*(1-release)),5)
    flare = ease(time,1.86,2.06)*(1-ease(time,2.22,2.58))
    d.glow(0,0,730,'fe401b',flare*.71,.056)
    d.glow(0,0,448,'ffe1ad',flare*.56,.019)


def core(d, t):
    z = (.89 if d.tall else .96)+.25*ease(t,.15,1.27)+.14*ease(t,1.91,2.55)
    d.box(-644,-644,1288,1288,wash(-560,570,'223655','070918','141429'))
    with d.at(0,0,z):
        for i in range(8):
            with d.at(angle=tau*(i+.5)/8):
                d.shape([(228,-68),(310,-100),(880,-100),(880,100),(310,100),(228,68)],
                        wash(-85,95,'303749','19263c','172037'),DARK,6)
                for k in (-66,-27,27,66):
                    d.box(204,k-10,693,22,'101526',DARK,5)
                    d.box(285,k-8,612,4,'5e6170')
                for k in range(5):
                    x = 349+122*k
                    d.box(x,-83,25,166,wash(-83,81,'626f7e','292f48','182033'),DARK,4)
                    d.bolt(x+13,-64,6)
                    d.bolt(x+13,64,6)
                d.box(213,-21,670,42,'0a1223',DARK,6)
                a = ramp(t,2.035,2.46)
                if a>0:
                    length = a*618
                    d.box(254,-14,length,28,RED)
                    d.box(254,-5,length,10,'ffbd66')
                    d.glow(254+length,0,142,'ff6c30',.86)
        iris(d,t)
        d.dust(t,145)


def coil(d, x, power, t):
    with d.at(x,72):
        d.box(-41,-178,82,337,wash(-180,160,'334158','1a2238','271d31'),DARK,6)
        for k in range(8):
            y = -132+27*k
            d.box(-52,y,104,16,'455064',DARK,4)
            d.box(-49,y+2,98,4,'9bb4c9')
            d.box(-35,y+18,70,6,opaque(RED,power))
        d.box(-28,-241,56,95,'29354b',DARK,5)
        for k in range(3):
            y = -189+19*k
            d.oval(0,y,63,12,DARK)
            d.oval(0,y-3,60,8,'8493a0')
        d.oval(0,-230,94,34,DARK)
        d.oval(0,-231,87,28,wash(-254,-209,'afc9d3','516077','192239'))
        d.oval(-12,-236,43,9,'1b2a46')
        d.glow(0,-216,171,'ff3019',power*.93)
        d.glow(0,-231,165,'fb5423',power,.26)
        phase = t*9
        if power>.21:
            path = []
            for n in range(15):
                dy = 0 if n in (0,14) else 12*sin(phase*4+n*26)
                path.append((n*15-190,-163+dy-63*n/14))
            d.line(path,opaque('ff2d17',.57),11)
            d.line(path,'ffbe88',3)


def powerhouse(d, t, active=False):
    """Exterior is the same building before the close-up and on the return."""
    z = .78 if d.tall else 1.02
    zoom = z + (1-ease(t,0,.91))*.26 if active else z + .08*t+.17*ease(t,1.12,1.8)
    power = 1 if active else 0
    sweep = ease(t,.08,.63) if active else 0
    receive = 1 if active else ease(t,.43,.65)
    d.coat(vista('central', d.tall), -19*t*(.15 if active else .72))
    y = 16 if active else 119-103*ease(t,.48,1.66)
    with d.at(0,y,zoom):
        # The control hall stands over the substation. A staggered aerial
        # and high-voltage leads remain visible in the vertical camera.
        for sign in (-1,1):
            with d.at(0,0,sign,0,1):
                d.cable((166,-131),(856,-367),294,'091125',6)
                d.cable((181,-161),(856,-263),310,'091125',4)
                d.box(76,85,666,890,'182337',DARK,8)
                for k in range(2):
                    x = 315+k*163
                    d.box(x,-47-k*109,45,215+k*109,'1d2b42',DARK,4)
                    d.box(x-5,-42-k*109,55,17,'535568')
                    d.box(x+3,-2-k*109,39,30,'8b4351')
                d.box(156,-8,245,485,'172535',DARK,6)
                for k in range(14):
                    d.box(161+16*k,101,6,365,'29354b')
                coil(d,325,sweep,t)
        d.box(-204,-145,408,1060,wash(-135,523,'556781','202944','080e20'),DARK,7)
        d.box(-175,-138,350,993,'101a30',DARK,7)
        d.box(-124,-140,248,997,'25354e',DARK,7)
        for i in range(12):
            d.box(-106+18*i,-135,6,930,'111a31')
        d.box(-234,-155,468,40,'38445a',DARK,5)
        d.box(-235,-158,470,9,'8796a3')
        d.box(-119,-201,238,43,'1a2539',DARK,5)
        d.box(-86,-230,152,30,'2f3955',DARK,4)
        for i in range(12):
            d.box(-101+17*i,-192,11,21,opaque('fc5931',power))
        # Receive acknowledgement: blue, short, one-way. No gold energy.
        d.line([(-122,-154),(-122,-237)],DARK,12)
        with d.at(-122,-237,1,-.64):
            d.shape([(-54,-32),(54,-32),(32,-4),(14,7),(-14,7),(-32,-4)],
                    '42586c',DARK,4)
            d.line([(-56,-34),(56,-34)],'94b4c7',6)
            d.line([(0,-32),(0,-64)],'15243f',5)
            d.dot(0,-63,9,'79f9fb' if receive>.1 and not active else '172034',DARK,3)
        if not active:
            ping(d,-157,-275,t+.15,True)
            d.glow(-157,-283,100,'5fffff',receive*(1-ease(t,.93,1.34)))
            for i in range(6):
                a = ease(t,.66+.075*i,.74+.075*i)
                d.box(-200+33*i,-145,21,16,opaque('64e6fa',a))
            d.glow(-102,-137,159,'53d1ff',receive*.57,.28)
        for sign in (-1,1):
            with d.at(0,0,sign,0,1):
                for i in range(3):
                    path = [(67,4+i*21),(142,4+i*21),(181,-35+i*21),(257,-35+i*21)]
                    d.line(path,DARK,17)
                    d.line(path,'49536d',9)
                    d.line(path,opaque('ff4624',sweep),7)
                for x in range(114,205,20):
                    d.box(x,-89,9,47,'0d1427')
                    d.box(x,-87,9,44,opaque(RED,power))
                d.box(141,88,41,612,'364960',DARK,5)
                for k in range(5):
                    d.box(142,121+93*k,40,18,'65717e',DARK,3)
        with d.at(0,0,.389):
            iris(d,2.7+t if active else -.33)
        d.box(-386,166,772,32,'1c283e',DARK,6)
        d.box(-383,168,766,5,'676b7c')
        for x in range(-369,383,30):
            d.box(x,138,4,27,'0b1226')
            d.box(x,211,12,54,opaque('ff562d',power))
        d.box(-376,134,752,5,'162438')
        for sign in (-1,1):
            with d.at(0,0,sign,0,1):
                d.cable((160,214),(773,72),147,DARK,17)
                d.box(184,286,620,740,'0c1327')
                for offset in (0,49,98):
                    path = [(264+offset,275),(264+offset,365),(84+offset,566),(84+offset,891)]
                    d.line(path,DARK,37)
                    d.line(path,'334058',25)
                    d.line(path,'182640',14)
                    d.line(path,opaque('ff3d1c',.76*power),6)
                d.box(0,320,186,24,'303e55',DARK,5)
                for k in range(8):
                    d.box(3+22*k,329,12,8,'e45439' if power else '5d4854')
                d.box(0,623,231,20,'31405b',DARK,5)
                d.box(12,586,8,36,'485669')
                d.box(196,586,8,36,'485669')
                d.box(0,586,225,5,'58647a')
                for i in range(9):
                    d.box(15,393+i*18,64,8,'101c31')
                if active:
                    # Synchronized discharge from the two coils.
                    front = 325+660*ease(t,.44,1.42)
                    d.line([(325,-159),(front,-159)],opaque('ff2415',.59),11)
                    d.line([(325,-159),(front,-159)],'ffbe80',4)
                    d.glow(front,-159,125,'ff4923',.9)
        if active:
            f = ramp(t,.19,1.8)
            radius = 150+920*f*f
            for j in (0,57):
                d.dot(0,0,radius-j,None,opaque('ff5229',.48),9)
                d.dot(0,0,radius-j,None,opaque('ff9d66',.91),3)
            d.glow(0,0,620,RED,.16)
        d.dust(t,122)
