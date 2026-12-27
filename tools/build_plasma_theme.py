#!/usr/bin/env python3
"""Writes the brick versions of Breeze's popup, button, field and slider graphics into the BrickByBrick theme.

Only the visible frames are replaced; margins, shadows and everything else stay as Breeze has them.
The colours are taken from the active colour scheme, so they follow the accent.
"""
import gzip, os, re, sys
import xml.etree.ElementTree as ET
import gi
gi.require_version('Rsvg', '2.0')
from gi.repository import Rsvg

SRC = '/usr/share/plasma/desktoptheme/default/'
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser('~/.local/share/plasma/desktoptheme/BrickByBrick/')
SVG = 'http://www.w3.org/2000/svg'
ET.register_namespace('', SVG)
LINE = 1.65
FOCUS, BACK, TEXT = 'ButtonFocus', 'Background', 'Text'
PARTS = ['topleft', 'top', 'topright', 'left', 'center', 'right', 'bottomleft', 'bottom', 'bottomright']


class Theme:
    def __init__(self, name):
        raw = open(SRC + name + '.svgz', 'rb').read()
        self.data = gzip.decompress(raw)
        self.name, self.root = name, ET.fromstring(self.data)
        self.handle = Rsvg.Handle.new_from_data(self.data)
        self.ids = {e.get('id'): e for e in self.root.iter() if e.get('id')}
        self.spot = 0

    def size(self, element):
        view = Rsvg.Rectangle()
        ok, w, h = self.handle.get_intrinsic_size_in_pixels()
        view.width, view.height = (w, h) if ok else (288, 224)
        ink = self.handle.get_geometry_for_layer('#' + element, view)[1]
        return ink.width, ink.height

    def put(self, name, shapes):
        """Replaces an element; shapes are (class, opacity, path data)."""
        if name in self.ids:
            self.ids[name].set('id', 'breeze-' + name)
        self.spot += 1
        group = ET.SubElement(self.root, f'{{{SVG}}}g', id=name)
        inner = ET.SubElement(group, f'{{{SVG}}}g', transform=f'translate({2000 + self.spot * 100} 2000)')
        for cls, opacity, d in shapes:
            attrs = {'class': 'ColorScheme-' + cls, 'fill': 'currentColor', 'fill-opacity': f'{opacity:g}', 'd': d}
            ET.SubElement(inner, f'{{{SVG}}}path', attrs)

    def frame(self, prefix, fill=(BACK, 0), border=1.0, corner=6, radius=4, mask=False):
        c, r, L, i = corner, radius, LINE, max(radius - LINE, 0.01)
        p = prefix + '-' if prefix else ''
        m = 32
        for part in PARTS:
            x, y = 'left' in part, 'top' in part
            if part == 'center':
                body, line, box = f'M0,0H{m}V{m}H0Z', None, (m, m)
            elif part in ('top', 'bottom', 'left', 'right'):
                flat = part in ('top', 'bottom')
                w, h = (m, c) if flat else (c, m)
                body, box = f'M0,0H{w}V{h}H0Z', (w, h)
                line = {'top': f'M0,0H{m}V{L}H0Z', 'bottom': f'M0,{c-L}H{m}V{c}H0Z',
                        'left': f'M0,0H{L}V{m}H0Z', 'right': f'M{c-L},0H{c}V{m}H{c-L}Z'}[part]
            else:
                # drawn as the top left corner, mirrored for the others
                X = (lambda v: v) if x else (lambda v: c - v)
                Y = (lambda v: v) if y else (lambda v: c - v)
                s, t = (1, 0) if x == y else (0, 1)
                body = f'M{X(0)},{Y(c)}V{Y(r)}A{r},{r} 0 0 {s} {X(r)},{Y(0)}H{X(c)}V{Y(c)}Z'
                line = (f'M{X(0)},{Y(c)}V{Y(r)}A{r},{r} 0 0 {s} {X(r)},{Y(0)}H{X(c)}V{Y(L)}H{X(r)}'
                        f'A{i},{i} 0 0 {t} {X(L)},{Y(r)}V{Y(c)}Z')
                box = (c, c)
            shapes = [(BACK, 0, f'M0,0H{box[0]}V{box[1]}H0Z')]  # keeps the element's full size
            if fill[1]:
                shapes.append((*fill, body))
            if border and line and not mask:
                shapes.append((FOCUS, border, line))
            self.put(p + part, shapes)

    def brick(self, name, w, h, box, fill=0.0, solid=True):
        """A single handle, centred in the element's original size."""
        x, y, r, L = (box[0] - w) / 2, (box[1] - h) / 2, 3, LINE
        def rounded(x, y, w, h, r, sweep=1):
            if sweep:
                return (f'M{x+r},{y}H{x+w-r}A{r},{r} 0 0 1 {x+w},{y+r}V{y+h-r}A{r},{r} 0 0 1 {x+w-r},{y+h}'
                        f'H{x+r}A{r},{r} 0 0 1 {x},{y+h-r}V{y+r}A{r},{r} 0 0 1 {x+r},{y}Z')
            return (f'M{x+r},{y}A{r},{r} 0 0 0 {x},{y+r}V{y+h-r}A{r},{r} 0 0 0 {x+r},{y+h}H{x+w-r}'
                    f'A{r},{r} 0 0 0 {x+w},{y+h-r}V{y+r}A{r},{r} 0 0 0 {x+w-r},{y}Z')
        shapes = [(BACK, 0, f'M0,0H{box[0]}V{box[1]}H0Z')]
        if solid:
            shapes.append((BACK, 1, rounded(x, y, w, h, r)))
        if fill:
            shapes.append((FOCUS, fill, rounded(x, y, w, h, r)))
        shapes.append((FOCUS, 1, rounded(x, y, w, h, r) + rounded(x + L, y + L, w - 2 * L, h - 2 * L, r - L, 0)))
        self.put(name, shapes)

    def save(self):
        path = OUT + self.name + '.svg'
        os.makedirs(os.path.dirname(path), exist_ok=True)
        ET.ElementTree(self.root).write(path, encoding='utf-8', xml_declaration=True)
        print('wrote', os.path.relpath(path, OUT))


for folder, opacity in (('', 0.85), ('translucent/', 0.75), ('solid/', 1), ('opaque/', 1)):
    for name in ('dialogs/background', 'widgets/tooltip'):
        t = Theme(folder + name)
        t.frame('', (BACK, opacity))
        if 'mask-topleft' in t.ids:
            t.frame('mask', (TEXT, 1), mask=True)
        t.save()

t = Theme('widgets/button')
print('button prefixes', sorted({i[:-7] for i in t.ids if i.endswith('-center') and not i.startswith('mask')}))
nothing = (BACK, 0)
for prefix, fill, border in (('normal', (BACK, 0.25), 1), ('hover', (FOCUS, 0.16), 1), ('focus', (FOCUS, 0.1), 1), ('pressed', (FOCUS, 0.34), 1),
                             ('toolbutton-hover', (FOCUS, 0.16), 1), ('toolbutton-focus', (FOCUS, 0.1), 1), ('toolbutton-pressed', (FOCUS, 0.34), 1),
                             ('shadow', nothing, 0)):
    if prefix + '-center' in t.ids:
        t.frame(prefix, fill, border, corner=4, radius=3)
t.save()

t = Theme('widgets/lineedit')
for prefix, fill, border in (('base', (BACK, 0.4), 0.6), ('hover', nothing, 1), ('focus', nothing, 1), ('focusframe', nothing, 1)):
    if prefix + '-center' in t.ids:
        t.frame(prefix, fill, border, corner=4, radius=3)
t.save()

t = Theme('widgets/viewitem')
for prefix, fill, border in (('normal', nothing, 0), ('hover', (FOCUS, 0.16), 0), ('selected', (FOCUS, 0.3), 1), ('selected+hover', (FOCUS, 0.38), 1)):
    t.frame(prefix, fill, border, corner=4, radius=3)
t.save()

t = Theme('widgets/slider')
print('slider sizes', {i: t.size(i) for i in t.ids if 'slider' in i or i in ('groove-topleft', 'groove-center', 'hint-handle-size')})
for axis, w, h in (('horizontal', 10, 18), ('vertical', 18, 10)):
    for kind, fill in (('handle', 0), ('hover', 0.25), ('focus', 0.25)):
        name = f'{axis}-slider-{kind}'
        t.brick(name, w, h, t.size(name), fill, solid=kind == 'handle')
    if f'{axis}-slider-shadow' in t.ids:
        box = t.size(f'{axis}-slider-shadow')
        t.put(f'{axis}-slider-shadow', [(BACK, 0, f'M0,0H{box[0]}V{box[1]}H0Z')])
corner = t.size('groove-topleft')[0]
t.frame('groove', (FOCUS, 0.25), 0, corner=corner, radius=1)
t.frame('groove-highlight', (FOCUS, 1), 0, corner=corner, radius=1)
t.save()

for name in ('widgets/bar_meter_horizontal', 'widgets/bar_meter_vertical'):
    t = Theme(name)
    corner = t.size('bar-inactive-topleft')[0]
    print(name, 'corner', corner)
    t.frame('bar-inactive', (FOCUS, 0.25), 0, corner=corner, radius=1)
    t.frame('bar-active', (FOCUS, 1), 0, corner=corner, radius=1)
    t.save()
