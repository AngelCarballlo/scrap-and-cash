"""Hand-keyed salvage units. Coordinates are relative to the soles."""
from math import atan2, hypot, sin, tau

from ink import ease, eye, opaque, ramp, wash

INK = '0e1020'
STEEL = '394760'
RED = 'ff2014'
BRASS = 'fec65f'
# Paint, highlight, shadow for each shell.
COATS = {
    'miner': ('d7772b','ffd574','7a3830'),
    'thief': ('9a373c','fa6948','442238'),
    'watch': ('63768d','bfbfbe','313452'),
}


def joint(d, x, y, radius):
    d.dot(x,y,radius,wash(y-radius,y+radius,'96a2a3','516176','2f3349'),INK,4)
    d.dot(x,y,radius*.49,'19283f',INK,2)
    d.line([(x-radius*.23,y+radius*.17),(x+radius*.19,y-radius*.19)],'7d8d96',2)


def strut(d, a, b, w, color):
    x,y = a
    u,v = b
    with d.at(x,y,1,atan2(x-u,v-y)):
        h = hypot(u-x,v-y)
        d.box(-w/2,0,w,h,color,INK,4)
        d.box(-w*.37,1,5,h-2,opaque('afb5b5',.31))
        d.box(w*.21,1,w*.26,h-1,opaque('040d20',.51))
        d.box(-w*.53,h*.49,w*1.06,9,'192638',INK,2)


def boot(d, x, y, stride, swing, coat):
    col,light,shade = coat
    with d.at(x,y,1+.21*stride,-.21*swing):
        d.shape([(-38,-6),(-31,-28),(-20,-37),(18,-37),(49,-21),(55,-4),(52,0),(-37,0)],
                wash(-37,0,light,col,shade),INK,4)
        d.line([(-31,-26),(13,-26),(35,-21)],light,3)
        d.shape([(-39,-11),(53,-11),(56,-2),(55,1),(-36,1)],'182135',INK,3)
        d.box(-11,-28,13,16,shade)
        for k in range(5):
            d.box(-29+k*17,-9,7,9,'0a1228')


def arm(d, x, y, tilt, deploy, clench, coat):
    col,light,shade = coat
    with d.at(x,y,1,tilt):
        strut(d,(0,0),(7,60),32,STEEL)
        with d.at(7,60,1,.46*deploy):
            strut(d,(0,0),(0,59),29,'4b526a')
            d.shape([(-22,18),(20,13),(24,49),(18,58),(-20,58)],
                    wash(16,54,col,shade), INK,4)
            d.line([(-16,21),(15,17)],light,3)
            d.box(-15,41,31,7,'242234')
            with d.at(0,68,1,-.28*deploy):
                for sign in (-1,1):
                    with d.at(0,0,sign,0,1):
                        with d.at(12,1,1,-.24+.46*clench):
                            d.shape([(-7,1),(8,-1),(13,22),(-1,34),(-10,30),(1,19)],
                                    wash(0,33,'8b9394','4d596c','bfb2a3'),INK,3)
                d.shape([(-21,-10),(-13,-16),(13,-16),(22,-7),(18,8),(-18,8)],
                        wash(-15,8,col,shade),INK,4)
        joint(d,7,60,18)
        joint(d,0,0,27)
        d.shape([(-25,-26),(4,-37),(27,-26),(34,-3),(23,1),(8,-12),(-19,-7)],
                wash(-37,0,light,col,shade),INK,4)
        d.line([(-22,-25),(2,-34),(15,-29)],light,3)


def chest(d, kind, energy, pose, coat):
    col,light,shade = coat
    d.shape([(-73,-39),(61,-46),(81,12),(55,47),(-45,51),(-75,20)],
            wash(-41,45,col,shade),INK,5)
    d.shape([(-73,-40),(-19,-47),(33,-43),(74,-39),(61,19),(38,32),(-48,32)],
            '302636',INK,4)
    d.line([(-69,-31),(-52,33),(42,33),(62,17)],light,3)
    d.box(-48,-24,96,44,'101324',INK,3)
    d.shape([(-47,-23),(43,-23),(14,-11),(-48,-8)],'2a2a3a')
    # The chest receiver uses the Central's mark instead of a solar collector.
    d.shape([(-40,0),(-9,-16),(9,-16),(40,0),(9,16),(-9,16)],'39313f')
    eye(d,0,0,40,energy)
    d.glow(0,0,111,'ff2611',.28*energy,.54)
    for s in (-1,1):
        d.bolt(s*55,22,5)
    if kind=='miner':
        d.line([(-47,39),(-7,39)],BRASS,3)
    if pose>0:
        d.glow(0,0,136,'ff6321',.73*pose,.15)


def helmet(d, kind, gaze, blink, tilt, coat):
    col,light,shade = coat
    for s in (-1,1):
        joint(d,s*96,2,18)
        if kind == 'watch':
            with d.at(s*97,3,s,0,1):
                d.shape([(-9,4),(24,-17),(47,-79),(56,-89),(53,-28),(29,13),(2,29)],
                        wash(-79,10,'81939e','47435e','282835'),INK,5)
                d.line([(48,-75),(28,-11),(11,-5)],light,3)
    # Face mask follows the same narrow bevel and dark visor as the opening.
    d.shape([(-105,-43),(-84,-68),(78,-68),(108,-41),(104,45),(75,72),(-75,72),(-106,41)],
            wash(-68,73,light,col,shade),INK,6)
    d.line([(-102,-37),(-83,-63),(73,-63),(98,-41)],light,4)
    d.shape([(-94,-29),(-76,-50),(73,-50),(95,-31),(92,31),(70,51),(-69,51),(-94,33)],
            wash(-54,50,'101528','080d1b','171325'),INK,4)
    d.line([(-90,31),(-70,49),(64,49),(86,36)],'e49058' if kind!='watch' else '748095',3)
    d.shape([(-92,-32),(-73,-48),(73,-48),(89,-31),(89,-19),(-78,-25)],'29364d')
    for s in (-1,1):
        d.bolt(s*86,-44,4)
        d.line([(s*76,55),(s*58,55),(s*47,65)],shade,4)
    if kind=='miner':
        d.shape([(-116,-38),(-80,-91),(-61,-99),(60,-99),(84,-90),(116,-38)],
                wash(-100,-36,light,col),INK,6)
        d.line([(-110,-42),(-72,-92),(-21,-94)],'ffe4a0',4)
        d.line([(-119,-38),(119,-38)],shade,9)
        d.line([(-116,-41),(116,-41)],BRASS,5)
        for x in (-52,35):
            d.box(x,-88,15,46,'ba5b2b')
        d.box(-28,-88,56,47,'353348',INK,5)
        d.dot(0,-65,18,'1a2235','717484',4)
        d.dot(0,-65,14,opaque('fff5c3',blink))
        d.glow(0,-65,73,'ffd962',blink*.66)
    elif kind=='thief':
        d.shape([(-93,-52),(-125,-114),(-46,-78),(42,-78),(123,-114),(95,-50)],
                wash(-112,-50,'ec653c','a22e32','692535'),INK,6)
        d.line([(-117,-107),(-44,-74),(38,-74),(113,-106)],light,4)
        d.shape([(61,-73),(81,-82),(76,-75),(78,-73)],shade)
        for x in (-63,61):
            d.bolt(x,-61,5)
    with d.at(gaze,5):
        d.glow(0,0,129,RED,.48*blink,.56)
        if kind=='watch':
            d.box(-64,-1,128,3,'212b41')
            if blink>0:
                d.box(-68,-11*blink,136,22*blink,'ff3721')
                d.box(-66,-6*blink,132,7*blink,'ff9561')
        else:
            for s in (-1,1):
                with d.at(s*37,0,s,0,1):
                    d.line([(-14,1),(17,-1)],'283142',4)
                    if blink>0:
                        with d.at(0,0,1,0,blink):
                            d.shape([(-18,-16+12*tilt),(18,-17),(18,14),(12,18),(-14,18),(-18,14)],
                                    wash(-15,18,'ff7843','ff301e'),'fc3218',2)
                            d.line([(-14,-14+12*tilt),(16,-14)],'ffae72',4)
                        d.glow(0,0,60,'ff351e',blink*.45)
    # Scratched paint at exposed edges.
    d.line([(-101,21),(-96,12)],light,2)
    d.line([(22,65),(32,62),(28,65)],light,1.5)
    d.line([(92,-28),(97,-20)],light,2)


def bot(d, x, y, zoom, kind, t, sign=1, walk=False):
    """t=0 is the energy wave. Chest, head, eyes and feet have separate cues."""
    coat = COATS[kind]
    power = ease(t,0,.17)
    speed = 1.16 if kind == "watch" else 1
    lift = ease(t*speed,.19,.81)
    settle = sin(ramp(t,.54,1.16)*tau) * (1-ramp(t,.67,1.16))
    blink = ease(t,.56,.67) - .76*ease(t,.73,.81)+.76*ease(t,.81,.89)
    clench = ease(t,.81,1.18)
    look = ease(t,1.08,1.31)
    aim = ease(t,1.24,1.54)
    p = ramp(t,1.53,2.1) if walk else 0
    swing = sin(p*3.141593)
    stride = ease(p,.20,1.)
    recoil = sin(ramp(t,2.1,2.44)*tau)*(1-ease(t,2.1,2.44)) if walk else 0
    torso = -151-38*lift-6*settle+22*stride+10*recoil+2*sin(5*t)*lift
    lean = 14*(1-lift)-9*swing+11*stride
    with d.at(x,y,sign*zoom,0,zoom):
        d.oval(0,3,121,16,opaque('07101e',.76))
        for s in (-1,1):
            step = stride if s==1 else 0
            raised = swing if s==1 else 0
            legx = s*61+20*step
            legy = 49*step-61*raised
            hip = (lean+s*35, torso+46)
            knee = (s*(59+16*(1-lift)+21*raised)+lean*.55,(hip[1]+legy-14)*.5-16*raised)
            strut(d,hip,knee,35,'475068')
            strut(d,knee,(legx,legy-17),41,'3d485c')
            joint(d,*knee,22)
            d.oval(legx,2+49*step,57,9,opaque('06091b',.71-.53*raised))
            boot(d,legx,legy,step,raised,coat)
        with d.at(lean,torso,1,-.057*(1-lift)+.042*swing):
            chest(d,kind,power,sin(3.14159*ramp(t,0,.56)),coat)
            for s in (-1,1):
                tilt = -.21+.09*lift-.21*settle+s*.20*swing
                with d.at(0,0,s,0,1):
                    arm(d,76,-16,tilt,clench*.28+s*.22*swing,clench,coat)
            d.box(-31,-78,62,38,'29334b',INK,5)
            droop = 1-ease(t,.28,.84)
            with d.at(14*droop+8*look,-104+14*droop-6*settle+7*recoil,
                      1+.08*stride,.36*droop-.07*settle-.047*look+.055*swing):
                helmet(d,kind,-3+11*look-9*aim,blink,aim,coat)
