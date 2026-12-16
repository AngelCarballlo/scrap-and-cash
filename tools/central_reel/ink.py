"""Shared brushwork for the Central review cut. All units are drawing pixels."""
from contextlib import contextmanager
from functools import lru_cache
from math import cos, sin, tau
from random import Random

import cairo


def ramp(t, a, b):
    return min(1., max(0., (t-a)/(b-a)))


def ease(t, a, b):
    u = ramp(t, a, b)
    return u*u*(3-2*u)


@lru_cache(maxsize=512)
def rgb(code):
    return tuple(n/255 for n in bytes.fromhex(code))


def opaque(code, opacity):
    return (*rgb(code), min(1., max(0., opacity)))


def paint(gradient, colors):
    for i, col in enumerate(colors):
        gradient.add_color_stop_rgba(i/(len(colors)-1), *(opaque(col, 1) if isinstance(col, str) else col))
    return gradient


def wash(top, bottom, *colors):
    return paint(cairo.LinearGradient(0, top, 0, bottom), colors)


def disk(x, y, rad, *colors):
    return paint(cairo.RadialGradient(x, y, 0, x, y, rad), colors)


class Ink:
    def __init__(self, width, height):
        self.sheet = cairo.ImageSurface(cairo.FORMAT_ARGB32, width, height)
        self.ctx = cairo.Context(self.sheet)
        self.ctx.set_line_join(cairo.LINE_JOIN_ROUND)
        self.ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        self.ctx.translate(width/2, height/2)
        self.w, self.h = width, height
        self.tall = height > width

    @contextmanager
    def at(self, x=0, y=0, zoom=1, angle=0, yscale=None):
        c = self.ctx
        c.save()
        c.translate(x, y)
        if angle:
            c.rotate(angle)
        c.scale(zoom, zoom if yscale is None else yscale)
        yield
        c.restore()

    def color(self, col):
        if isinstance(col, str):
            self.ctx.set_source_rgb(*rgb(col))
        elif isinstance(col, tuple):
            self.ctx.set_source_rgba(*col)
        else:
            self.ctx.set_source(col)

    def finish(self, col, edge=None, weight=2):
        c = self.ctx
        if col:
            self.color(col)
            c.fill_preserve()
        if edge:
            self.color(edge)
            c.set_line_width(weight)
            c.stroke()
        else:
            c.new_path()

    def box(self, x, y, w, h, col, edge=None, weight=2):
        self.ctx.rectangle(x, y, w, h)
        self.finish(col, edge, weight)

    def path(self, points):
        self.ctx.move_to(*points[0])
        for pt in points[1:]:
            self.ctx.line_to(*pt)

    def shape(self, pts, col, edge=None, weight=2):
        self.path(pts)
        self.ctx.close_path()
        self.finish(col, edge, weight)

    def line(self, pts, col, weight=2):
        self.path(pts)
        self.finish(None, col, weight)

    def arc(self, x, y, r, a, b, edge, weight):
        self.ctx.arc(x, y, r, a, b)
        self.finish(None, edge, weight)

    def dot(self, x, y, r, col, edge=None, weight=2):
        self.ctx.arc(x, y, r, 0, tau)
        self.finish(col, edge, weight)

    def oval(self, x, y, rx, ry, col):
        if ry > 0 and rx > 0:
            with self.at(x, y, rx, 0, ry):
                self.dot(0, 0, 1, col)

    def glow(self, x, y, r, col, a=1, spread=1):
        if a < .003:
            return
        with self.at(x, y, 1, 0, spread):
            bloom = disk(0, 0, r, opaque(col, a), opaque(col, .21*a), opaque(col, 0))
            self.dot(0, 0, r, bloom)

    def bolt(self, x, y, r):
        self.dot(x, y+1, r*1.12, '0c1020')
        self.dot(x, y, r, wash(y-r, y+r, 'c1cacd', '566278', '253043'))
        self.dot(x, y+1, .49*r, '202743')

    def cable(self, a, b, sag, col, width):
        x, y = a
        u, v = b
        self.ctx.move_to(x, y)
        self.ctx.curve_to(x+(u-x)/3, y+sag, u-(u-x)/3, v+sag, u, v)
        self.finish(None, col, width)

    def coat(self, layer, x=0, y=0):
        self.ctx.set_source_surface(layer.sheet, x-layer.w/2, y-layer.h/2)
        self.ctx.paint()

    def dust(self, t, count=80, color='f9f8df'):
        rnd = Random(621)
        for _ in range(count):
            x = rnd.uniform(-780, 780)
            y = rnd.uniform(-760, 760)
            depth = rnd.uniform(.45, 2)
            x += (t*16 + sin(t+y)*10)*depth
            y -= (t*9 + cos(t+x*.01)*5)*depth
            self.dot(x, y, depth, opaque(color, .13+.11*sin(y+t*3)))

    def finish_frame(self, t, length):
        vignette = disk(0, 0, 810, opaque('020315', 0), opaque('020315', .03), opaque('020315', .53))
        self.box(-645, -645, 1290, 1290, vignette)
        opacity = max(1-ease(t, -.08, .27), ease(t, length-.58, length-.045))
        if opacity:
            self.box(-645, -645, 1290, 1290, opaque('000000', opacity))


def cog(ink, x, y, radius, teeth, color, edge, weight=3):
    points = []
    for tooth in range(teeth):
        for step, height in ((-.36,.89),(-.32,1),(.32,1),(.36,.89)):
            theta = tau*(tooth+step)/teeth
            points.append((x+radius*height*cos(theta), y+radius*height*sin(theta)))
    ink.shape(points, color, edge, weight)


def eye(ink, x, y, radius, power, gaze=0):
    """Match the red hexagon and slit first seen in the approved intro."""
    if power < .003:
        return
    with ink.at(x, y, radius/100, 0, power*radius/100):
        ink.shape([(-100,0),(-24,-42),(24,-42),(100,0),(24,42),(-24,42)],
                  wash(-42, 42, 'ff9350', 'fc2917', 'cf0f1b'), 'fb3817', 2)
        ink.glow(gaze, 0, 68, 'ff5219')
    ink.glow(x, y, radius*1.9, 'ff1d0d', .39*power, .72)
    ink.oval(x+radius*gaze/100, y, radius*.137, radius*.385*power, 'ffffdc')
