#!/usr/bin/env python3
"""Generate the DartCAD website's SVG artwork and its PNG/ICO renditions.

The hero images are illustrations of the DartCAD app showing a fictional
floor plan defined below (no real drawings are used). PNGs need
rsvg-convert; favicon.ico needs ImageMagick (magick). Run from anywhere:

    python3 tool/site/make_assets.py
"""

from __future__ import annotations

import math
import shutil
import subprocess
from pathlib import Path

ASSETS = Path(__file__).resolve().parents[2] / "site" / "assets"

SANS = "IBM Plex Sans, Helvetica Neue, Helvetica, Arial, sans-serif"
MONO = "IBM Plex Mono, SF Mono, Menlo, Consolas, monospace"

# ---------------------------------------------------------------- logo

LOGO = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32">
  <defs>
    <linearGradient id="dc-bg" x1="2" y1="2" x2="30" y2="30" gradientUnits="userSpaceOnUse">
      <stop stop-color="#3584F5"/>
      <stop offset="1" stop-color="#143F9C"/>
    </linearGradient>
  </defs>
  <rect x="1" y="1" width="30" height="30" rx="7.5" fill="url(#dc-bg)"/>
  <path d="M4 10.5h24M4 21.5h24M10.5 4v24M21.5 4v24" stroke="#fff" stroke-opacity=".14" stroke-width="1"/>
  <path d="M6.5 25.5A19 19 0 0 1 25.5 6.5" stroke="#FFB547" stroke-width="2.6" stroke-linecap="round" fill="none"/>
  <path d="M16 5.5v6.2M16 20.3v6.2M5.5 16h6.2M20.3 16h6.2" stroke="#fff" stroke-width="2.3" stroke-linecap="round"/>
  <rect x="12.9" y="12.9" width="6.2" height="6.2" rx=".9" stroke="#fff" stroke-width="1.9" fill="none"/>
</svg>
"""

# ---------------------------------------------------------------- plan

# A fictional single-storey house, in millimetres, Y up.
OUTER = 230
INNER = 110
WALLS = [
    (0, 0, 12000, OUTER), (0, 8000 - OUTER, 12000, 8000),
    (0, 0, OUTER, 8000), (12000 - OUTER, 0, 12000, 8000),
    (6500 - INNER / 2, 0, 6500 + INNER / 2, 8000),            # left | right
    (3800 - INNER / 2, 4600, 3800 + INNER / 2, 8000),         # kitchen | hall, bath
    (3800, 5600 - INNER / 2, 6500, 5600 + INNER / 2),         # hall | bath
    (6500, 4300 - INNER / 2, 12000, 4300 + INNER / 2),        # bedroom 1 | study, bedroom 2
    (9200 - INNER / 2, 0, 9200 + INNER / 2, 4300),            # study | bedroom 2
]
# Windows: (axis, fixed wall span lo, hi, opening from, to).
WINDOWS = [
    ("h", 0, OUTER, 3000, 5200), ("h", 0, OUTER, 7300, 8500), ("h", 0, OUTER, 9900, 11300),
    ("h", 8000 - OUTER, 8000, 900, 2700), ("h", 8000 - OUTER, 8000, 8100, 10500),
    ("v", 0, OUTER, 1200, 3300), ("v", 12000 - OUTER, 12000, 1300, 3000),
    ("v", 12000 - OUTER, 12000, 5300, 6900),
]
# Doors: (hinge x, y, leaf direction deg, swing sign, width, wall rect to cut).
DOORS = [
    (1200, OUTER, 90, -1, 900, (1200, 0, 2100, OUTER)),                       # front
    (4400, 5600 + INNER / 2, 90, -1, 800, (4400, 5545, 5200, 5655)),           # bath
    (6500 + INNER / 2, 4750, 0, 1, 750, (6445, 4750, 6555, 5500)),             # bedroom 1
    (6500 + INNER / 2, 3800, 0, -1, 800, (6445, 3000, 6555, 3800)),            # study
    (9500, 4300 - INNER / 2, 270, 1, 800, (9500, 4245, 10300, 4355)),          # bedroom 2
]
ROOMS = [("LIVING", 3100, 2500), ("KITCHEN", 2300, 6150), ("BATH", 5150, 6900),
         ("BED 1", 9300, 5100), ("STUDY", 7850, 2000), ("BED 2", 10600, 2000)]

C = {
    "canvas": "#1E2127", "walls": "#E6EBF2", "doors": "#FFD23F", "windows": "#5AD1E6",
    "furn": "#E58BEA", "dims": "#5BD87A", "text": "#E6EBF2", "sel": "#4FA3FF",
    "grip": "#2F6FDE", "accent": "#FF9800", "grid": "#2A2F38",
}


class View:
    """Maps drawing millimetres to SVG pixels (Y flipped)."""

    def __init__(self, ox, oy, scale):
        self.ox, self.oy, self.s = ox, oy, scale

    def p(self, x, y):
        return self.ox + x * self.s, self.oy - y * self.s

    def r(self, x0, y0, x1, y1, **attrs):
        a, b = self.p(x0, y1)
        return rect(a, b, (x1 - x0) * self.s, (y1 - y0) * self.s, **attrs)

    def line(self, x0, y0, x1, y1, **attrs):
        a, b = self.p(x0, y0)
        c, d = self.p(x1, y1)
        return f'<line x1="{a:.1f}" y1="{b:.1f}" x2="{c:.1f}" y2="{d:.1f}"{fmt(attrs)}/>'

    def poly(self, pts, close=True, **attrs):
        d = " ".join(f"{'M' if i == 0 else 'L'}{x:.1f} {y:.1f}"
                     for i, (x, y) in enumerate(self.p(*q) for q in pts))
        return f'<path d="{d}{" Z" if close else ""}"{fmt(attrs)}/>'

    def circle(self, x, y, rad, **attrs):
        a, b = self.p(x, y)
        return f'<circle cx="{a:.1f}" cy="{b:.1f}" r="{rad * self.s:.1f}"{fmt(attrs)}/>'

    def text(self, x, y, s, size, rotate=0, **attrs):
        a, b = self.p(x, y)
        tr = f' transform="rotate({rotate} {a:.1f} {b:.1f})"' if rotate else ""
        return (f'<text x="{a:.1f}" y="{b:.1f}" font-size="{size * self.s:.1f}" '
                f'text-anchor="middle"{tr}{fmt(attrs)}>{s}</text>')


def fmt(attrs):
    return "".join(f' {k.replace("_", "-")}="{v}"' for k, v in attrs.items())


def rect(x, y, w, h, **attrs):
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}"{fmt(attrs)}/>'


def plan(v: View, stroke_scale=1.0, cursor=True, dims=True):
    """The floor plan as SVG elements in view [v]."""
    sw = lambda w: f"{w * stroke_scale:.2f}"
    out = []
    # Walls, solid-filled with an ANSI31-style hatch over them.
    walls = "".join(v.r(*w) for w in WALLS)
    out.append(f'<g fill="#596273">{walls}</g>')
    out.append(f'<g fill="url(#ansi31)">{walls}</g>')
    cut = []
    for axis, lo, hi, a, b in WINDOWS:
        cut.append(v.r(a, lo, b, hi) if axis == "h" else v.r(lo, a, hi, b))
    for *_, (x0, y0, x1, y1) in DOORS:
        cut.append(v.r(x0, y0, x1, y1))
    out.append(f'<g fill="{C["canvas"]}">{"".join(cut)}</g>')
    # Wall faces outline the cuts so the walls read as drawn lines.
    g = []
    for axis, lo, hi, a, b in WINDOWS:
        mid = (lo + hi) / 2
        for f in (lo, mid, hi):
            g.append(v.line(a, f, b, f) if axis == "h" else v.line(f, a, f, b))
        for e in (a, b):
            g.append(v.line(e, lo, e, hi) if axis == "h" else v.line(lo, e, hi, e))
    out.append(f'<g stroke="{C["windows"]}" stroke-width="{sw(1.1)}">{"".join(g)}</g>')
    g = []
    for hx, hy, ang, sign, w, _ in DOORS:
        t = math.radians(ang)
        ex, ey = hx + w * math.cos(t), hy + w * math.sin(t)
        g.append(v.line(hx, hy, ex, ey, stroke_width=sw(1.6)))
        t2 = t + sign * math.pi / 2
        sx, sy = hx + w * math.cos(t2), hy + w * math.sin(t2)
        a, b = v.p(ex, ey)
        c, d = v.p(sx, sy)
        sweep = 1 if sign > 0 else 0
        g.append(f'<path d="M{a:.1f} {b:.1f} A{w * v.s:.1f} {w * v.s:.1f} 0 0 {sweep} {c:.1f} {d:.1f}" '
                 f'fill="none" stroke-dasharray="3 2.5" stroke-width="{sw(.9)}"/>')
    out.append(f'<g stroke="{C["doors"]}" fill="none">{"".join(g)}</g>')
    # Furniture.
    f = [
        v.poly([(230, 7770), (3745, 7770), (3745, 7170), (830, 7170), (830, 5300), (230, 5300)]),
        v.r(1500, 7270, 2300, 7700), v.circle(1700, 7480, 120), v.circle(2100, 7480, 120),
        v.r(1100, 4400, 3200, 4900),                                          # island
        v.r(700, 900, 2900, 1800), v.r(700, 900, 900, 1800), v.r(2700, 900, 2900, 1800),
        v.r(1250, 2300, 2350, 3000),                                          # coffee table
        v.r(4100, 7000, 6345, 7700),                                          # bath tub
        v.r(5800, 5800, 6250, 6150),
        v.r(8400, 5900, 10200, 7770), v.r(8550, 7300, 9250, 7650), v.r(9350, 7300, 10050, 7650),
        v.r(10200, 1200, 11700, 3200), v.r(10350, 2750, 11550, 3080),
        v.r(6700, 230, 9000, 900),
    ]
    out.append(f'<g fill="none" stroke="{C["furn"]}" stroke-width="{sw(1)}">{"".join(f)}</g>')
    # Selected dining table with its grips.
    tx, ty, tr = 4900, 2500, 650
    chairs = "".join(v.r(tx + dx - 220, ty + dy - 220, tx + dx + 220, ty + dy + 220)
                     for dx, dy in ((0, 900), (0, -900), (900, 0), (-900, 0)))
    out.append(f'<g fill="none" stroke="{C["furn"]}" stroke-width="{sw(1)}">{chairs}</g>')
    out.append(v.circle(tx, ty, tr, fill="none", stroke=C["sel"], stroke_width=sw(2.2)))
    gs = 4.2 * stroke_scale
    grips = "".join(
        rect(v.p(x, y)[0] - gs, v.p(x, y)[1] - gs, 2 * gs, 2 * gs)
        for x, y in ((tx, ty), (tx + tr, ty), (tx - tr, ty), (tx, ty + tr), (tx, ty - tr)))
    out.append(f'<g fill="{C["grip"]}" stroke="#fff" stroke-width="{sw(.8)}">{grips}</g>')
    # Room names.
    t = "".join(v.text(x, y, n, 260) for n, x, y in ROOMS)
    out.append(f'<g fill="{C["text"]}" font-family="{SANS}" font-weight="500" letter-spacing=".5">{t}</g>')
    if dims:
        out.append(dimensions(v, sw))
    if cursor:
        out.append(cursor_layer(v, stroke_scale))
    return "\n".join(out)


def dimensions(v: View, sw):
    g, t = [], []

    def tick(x, y):
        a, b = v.p(x, y)
        k = 4
        g.append(f'<line x1="{a - k:.1f}" y1="{b + k:.1f}" x2="{a + k:.1f}" y2="{b - k:.1f}" stroke-width="{sw(1.6)}"/>')

    def hdim(x0, x1, y, base):
        g.append(v.line(x0, y, x1, y))
        for x in (x0, x1):
            g.append(v.line(x, base + 150, x, y + 200))
            tick(x, y)
        t.append(v.text((x0 + x1) / 2, y + 120, f"{x1 - x0:.0f}", 230))

    def vdim(y0, y1, x, base):
        g.append(v.line(x, y0, x, y1))
        for y in (y0, y1):
            g.append(v.line(base - 150, y, x - 200, y))
            tick(x, y)
        t.append(v.text(x - 120, (y0 + y1) / 2, f"{y1 - y0:.0f}", 230, rotate=-90))

    hdim(0, 12000, 8900, 8000)
    for x0, x1 in ((0, 6500), (6500, 12000)):
        g.append(v.line(x0, -800, x1, -800))
        for x in (x0, x1):
            g.append(v.line(x, -150, x, -1000))
            tick(x, -800)
        t.append(v.text((x0 + x1) / 2, -680, f"{x1 - x0:.0f}", 230))
    vdim(0, 8000, -900, 0)
    return (f'<g stroke="{C["dims"]}" stroke-width="{sw(.9)}" fill="none">{"".join(g)}</g>'
            f'<g fill="{C["dims"]}" font-family="{SANS}">{"".join(t)}</g>')


def cursor_layer(v: View, k):
    # LINE in progress: from an endpoint on the bedroom wall, 2400 up (ortho).
    sx, sy = 7600, 4355
    ex, ey = 7600, 6755
    a, b = v.p(sx, sy)
    c, d = v.p(ex, ey)
    s = 5.5 * k
    out = [
        f'<line x1="{a:.1f}" y1="{b:.1f}" x2="{c:.1f}" y2="{d:.1f}" stroke="{C["accent"]}" stroke-width="{1.6 * k:.2f}"/>',
        f'<rect x="{a - s:.1f}" y="{b - s:.1f}" width="{2 * s:.1f}" height="{2 * s:.1f}" fill="none" stroke="{C["accent"]}" stroke-width="{1.6 * k:.2f}"/>',
    ]
    # Crosshair cursor with pickbox.
    L = 46 * k
    p = 4.5 * k
    out.append(f'<g stroke="#fff" stroke-width="{1 * k:.2f}">'
               f'<line x1="{c - L:.1f}" y1="{d:.1f}" x2="{c - p:.1f}" y2="{d:.1f}"/>'
               f'<line x1="{c + p:.1f}" y1="{d:.1f}" x2="{c + L:.1f}" y2="{d:.1f}"/>'
               f'<line x1="{c:.1f}" y1="{d - L:.1f}" x2="{c:.1f}" y2="{d - p:.1f}"/>'
               f'<line x1="{c:.1f}" y1="{d + p:.1f}" x2="{c:.1f}" y2="{d + L:.1f}"/>'
               f'<rect x="{c - p:.1f}" y="{d - p:.1f}" width="{2 * p:.1f}" height="{2 * p:.1f}" fill="none"/></g>')
    # Length tooltip.
    tw, th = 92 * k, 20 * k
    out.append(f'<g transform="translate({c + 12 * k:.1f} {d + 10 * k:.1f})">'
               f'<rect width="{tw:.1f}" height="{th:.1f}" rx="{4 * k:.1f}" fill="#2B313C" stroke="#3B4352"/>'
               f'<text x="{tw / 2:.1f}" y="{14 * k:.1f}" font-size="{11 * k:.1f}" fill="#E6EBF2" text-anchor="middle" '
               f'font-family="{MONO}">2400 &lt; 90°</text></g>')
    return "\n".join(out)


HATCH_DEFS = """<pattern id="ansi31" width="7" height="7" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">
      <line x1="0" y1="0" x2="0" y2="7" stroke="#E6EBF2" stroke-width="1"/></pattern>"""


def grid(x, y, w, h, step):
    lines = []
    gx = x + (step - (x % step)) % step
    while gx < x + w:
        lines.append(f"M{gx:.1f} {y:.1f}v{h:.1f}")
        gx += step
    gy = y + (step - (y % step)) % step
    while gy < y + h:
        lines.append(f"M{x:.1f} {gy:.1f}h{w:.1f}")
        gy += step
    return f'<path d="{" ".join(lines)}" stroke="{C["grid"]}" stroke-width="1" fill="none"/>'


def icon(kind, x, y, col="#C9D3E3"):
    """Tiny 20px tool glyphs for the palette and toolbar."""
    s = f'stroke="{col}" stroke-width="1.6" fill="none" stroke-linecap="round" stroke-linejoin="round"'
    t = f'transform="translate({x} {y})"'
    body = {
        "select": '<path d="M5 3l10 6-4.5 1.2L8.5 15z"/>',
        "line": '<path d="M4 16L16 4"/><rect x="2.5" y="14.5" width="3" height="3"/><rect x="14.5" y="2.5" width="3" height="3"/>',
        "pline": '<path d="M3 16l4-9 6 6 4-10"/>',
        "circle": '<circle cx="10" cy="10" r="6.5"/><path d="M10 10h6.5"/>',
        "arc": '<path d="M3.5 15A8 8 0 0 1 16.5 8"/>',
        "rect": '<rect x="3.5" y="5" width="13" height="10"/>',
        "text": '<path d="M5 5h10M10 5v11"/>',
        "hatch": '<rect x="3.5" y="3.5" width="13" height="13"/><path d="M3.5 10L10 3.5M3.5 16.5L16.5 3.5M10 16.5l6.5-6.5"/>',
        "dim": '<path d="M3 13h14M3 9v7M17 9v7M5 13l2-2M15 13l-2 2"/>',
        "move": '<path d="M10 3v14M3 10h14M10 3l-2 2M10 3l2 2M10 17l-2-2M10 17l2-2M3 10l2-2M3 10l2 2M17 10l-2-2M17 10l-2 2"/>',
        "copy": '<rect x="3.5" y="6.5" width="9" height="9"/><path d="M7.5 6.5V3.5h9v9h-4"/>',
        "rotate": '<path d="M15.5 10A5.5 5.5 0 1 1 13 5.4"/><path d="M13 2.5v3h3"/>',
        "trim": '<path d="M4 4l12 12M4 16l5-5"/><path d="M12 8l4-4" stroke-dasharray="2 2"/>',
        "offset": '<path d="M4 15L15 4M7 17L17 7"/>',
        "fillet": '<path d="M4 16V9a5 5 0 0 1 5-5h7"/>',
        "array": '<rect x="3" y="3" width="5" height="5"/><rect x="12" y="3" width="5" height="5"/><rect x="3" y="12" width="5" height="5"/><rect x="12" y="12" width="5" height="5"/>',
        "open": '<path d="M3 6h5l2 2h7v8H3z"/>',
        "save": '<path d="M4 4h10l2 2v10H4z"/><path d="M7 4v4h6V4M7 16v-5h6v5"/>',
        "undo": '<path d="M7 5L3.5 8.5 7 12"/><path d="M3.5 8.5H12a4.5 4.5 0 0 1 0 9H8"/>',
        "redo": '<path d="M13 5l3.5 3.5L13 12"/><path d="M16.5 8.5H8a4.5 4.5 0 0 0 0 9h4"/>',
        "extents": '<path d="M3 7V3h4M13 3h4v4M17 13v4h-4M7 17H3v-4"/><rect x="7" y="7" width="6" height="6"/>',
        "measure": '<rect x="2.5" y="7" width="15" height="6" rx="1"/><path d="M6 7v3M9 7v2M12 7v3M15 7v2"/>',
        "info": '<circle cx="10" cy="10" r="7"/><path d="M10 9v5M10 6.5v.1"/>',
        "eye": '<path d="M2.5 10s3-5 7.5-5 7.5 5 7.5 5-3 5-7.5 5-7.5-5-7.5-5z"/><circle cx="10" cy="10" r="2.2"/>',
        "lock": '<rect x="5" y="9" width="10" height="8" rx="1"/><path d="M7 9V6.5a3 3 0 0 1 6 0V9"/>',
        "pencil": '<path d="M4 16l1-4 8-8 3 3-8 8z"/>',
        "kbd": '<rect x="2.5" y="5" width="15" height="10" rx="1.5"/><path d="M6 12h8M6 8.5h.1M9 8.5h.1M12 8.5h.1M15 8.5h.1"/>',
        "menu": '<path d="M4 6h12M4 10h12M4 14h12"/>',
        "layers": '<path d="M10 3l7 4-7 4-7-4z"/><path d="M3 11l7 4 7-4"/>',
    }[kind]
    return f'<g {t} {s}>{body}</g>'


# ---------------------------------------------------------------- desktop

def desktop():
    W, H = 1200, 760
    TB, TOOL = 34, 44                  # title bar, toolbar heights
    PAL = 52                           # tool palette width
    PANEL = 236                        # side panel width
    CMD, STAT = 74, 34                 # command line, status bar heights
    cx0, cy0 = PAL, TB + TOOL
    cx1, cy1 = W - PANEL, H - CMD - STAT
    cw, ch = cx1 - cx0, cy1 - cy0
    o = []
    o.append(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" '
             f'role="img" aria-label="Illustration of the DartCAD app with a floor plan open">')
    o.append(f"<defs>{HATCH_DEFS}<clipPath id=\"cv\"><rect x=\"{cx0}\" y=\"{cy0}\" width=\"{cw}\" height=\"{ch}\"/></clipPath></defs>")
    o.append(f'<rect width="{W}" height="{H}" fill="#181C23"/>')
    # Title bar.
    o.append(f'<rect width="{W}" height="{TB}" fill="#20252E"/>')
    for i, col in enumerate(("#FF5F57", "#FEBC2E", "#28C840")):
        o.append(f'<circle cx="{18 + i * 20}" cy="{TB / 2}" r="6" fill="{col}"/>')
    o.append(f'<text x="{W / 2}" y="{TB / 2 + 5}" text-anchor="middle" font-family="{SANS}" font-size="13" '
             f'fill="#AEB8C8" font-weight="500">house-plan.dxf  •  DartCAD</text>')
    # Toolbar.
    o.append(f'<rect y="{TB}" width="{W}" height="{TOOL}" fill="#1C2129"/>')
    o.append(f'<line x1="0" y1="{TB + TOOL - .5}" x2="{W}" y2="{TB + TOOL - .5}" stroke="#2C3340"/>')
    x = 14
    for k in ("open", "save", None, "undo", "redo", None, "extents", "measure", "info"):
        if k is None:
            o.append(f'<line x1="{x + 4}" y1="{TB + 12}" x2="{x + 4}" y2="{TB + TOOL - 12}" stroke="#343C4A"/>')
            x += 16
            continue
        o.append(icon(k, x, TB + 12))
        x += 36
    o.append(f'<rect x="{W - PANEL - 196}" y="{TB + 9}" width="182" height="26" rx="13" fill="#262C37" stroke="#343C4A"/>')
    o.append(f'<text x="{W - PANEL - 105}" y="{TB + 26.5}" text-anchor="middle" font-family="{SANS}" font-size="12.5" '
             f'fill="#C9D3E3">Model  ·  1:100  ·  mm</text>')
    # Tool palette.
    o.append(f'<rect x="0" y="{cy0}" width="{PAL}" height="{H - cy0 - STAT}" fill="#1C2129"/>')
    o.append(f'<line x1="{PAL - .5}" y1="{cy0}" x2="{PAL - .5}" y2="{H - STAT}" stroke="#2C3340"/>')
    y = cy0 + 12
    for k in ("select", "line", "pline", "circle", "arc", "rect", "text", "hatch", "dim", None,
              "move", "copy", "rotate", "offset", "trim", "fillet", "array"):
        if k is None:
            o.append(f'<line x1="12" y1="{y + 2}" x2="{PAL - 12}" y2="{y + 2}" stroke="#343C4A"/>')
            y += 10
            continue
        if k == "line":
            o.append(f'<rect x="8" y="{y - 6}" width="{PAL - 16}" height="32" rx="7" fill="#24426F"/>')
        o.append(icon(k, 16, y, "#9DC2FF" if k == "line" else "#C9D3E3"))
        y += 33
    # Canvas.
    o.append(f'<rect x="{cx0}" y="{cy0}" width="{cw}" height="{ch}" fill="{C["canvas"]}"/>')
    o.append(f'<g clip-path="url(#cv)">{grid(cx0, cy0, cw, ch, 25)}')
    s = min(cw / 14800, ch / 11200)
    v = View(cx0 + (cw - 12000 * s) / 2 + 300 * s, cy0 + (ch + 8000 * s) / 2 - 100 * s, s)
    o.append(plan(v))
    # UCS icon.
    ux, uy = cx0 + 22, cy1 - 20
    o.append(f'<g stroke="#E6EBF2" stroke-width="1.4" fill="none"><path d="M{ux} {uy}h34M{ux} {uy}v-34"/>'
             f'<path d="M{ux + 34} {uy}l-6 -3v6zM{ux} {uy - 34}l-3 6h6z" fill="#E6EBF2"/></g>'
             f'<g font-family="{SANS}" font-size="11" fill="#E6EBF2"><text x="{ux + 38}" y="{uy + 4}">X</text>'
             f'<text x="{ux - 4}" y="{uy - 39}">Y</text></g>')
    o.append("</g>")
    # Side panel.
    px = W - PANEL
    o.append(f'<rect x="{px}" y="{cy0}" width="{PANEL}" height="{H - cy0 - STAT}" fill="#1C2129"/>')
    o.append(f'<line x1="{px + .5}" y1="{cy0}" x2="{px + .5}" y2="{H - STAT}" stroke="#2C3340"/>')
    o.append(f'<text x="{px + 18}" y="{cy0 + 30}" font-family="{SANS}" font-size="13" font-weight="600" fill="#E6EBF2">Layers</text>')
    o.append(f'<line x1="{px + 18}" y1="{cy0 + 40}" x2="{px + 64}" y2="{cy0 + 40}" stroke="#6EA4FF" stroke-width="2"/>')
    o.append(f'<text x="{px + 92}" y="{cy0 + 30}" font-family="{SANS}" font-size="13" fill="#8A96A8">Properties</text>')
    o.append(f'<rect x="{px + 14}" y="{cy0 + 54}" width="{PANEL - 28}" height="28" rx="6" fill="#232934" stroke="#323A48"/>')
    o.append(f'<text x="{px + 26}" y="{cy0 + 72}" font-family="{SANS}" font-size="12" fill="#6F7B8E">Filter layers</text>')
    layers = [("0", "#E6EBF2"), ("DIMENSIONS", C["dims"]), ("DOORS", C["doors"]), ("FURNITURE", C["furn"]),
              ("TEXT", C["text"]), ("WALLS", C["walls"]), ("WINDOWS", C["windows"])]
    y = cy0 + 98
    for name, col in layers:
        cur = name == "WALLS"
        if cur:
            o.append(f'<rect x="{px + 8}" y="{y - 4}" width="{PANEL - 16}" height="30" rx="6" fill="#24426F"/>')
        o.append(icon("eye", px + 16, y + 1, "#AEB8C8"))
        o.append(f'<rect x="{px + 46}" y="{y + 5}" width="12" height="12" rx="2.5" fill="{col}"/>')
        o.append(f'<text x="{px + 68}" y="{y + 15.5}" font-family="{SANS}" font-size="12.5" '
                 f'fill="{"#FFFFFF" if cur else "#C9D3E3"}" font-weight="{600 if cur else 400}">{name}</text>')
        if cur:
            o.append(f'<text x="{px + PANEL - 22}" y="{y + 15.5}" text-anchor="end" font-family="{SANS}" font-size="10.5" fill="#9DC2FF">current</text>')
        if name == "DIMENSIONS":
            o.append(icon("lock", px + PANEL - 40, y + 1, "#6F7B8E"))
        y += 34
    o.append(f'<line x1="{px + 14}" y1="{y + 6}" x2="{W - 14}" y2="{y + 6}" stroke="#2C3340"/>')
    o.append(f'<text x="{px + 18}" y="{y + 32}" font-family="{SANS}" font-size="12" fill="#8A96A8">Selection</text>')
    rows = [("Type", "Circle"), ("Layer", "FURNITURE"), ("Center", "4900, 2500"), ("Radius", "650")]
    for i, (k, val) in enumerate(rows):
        yy = y + 58 + i * 26
        o.append(f'<text x="{px + 18}" y="{yy}" font-family="{SANS}" font-size="12" fill="#8A96A8">{k}</text>')
        o.append(f'<text x="{px + 96}" y="{yy}" font-family="{MONO}" font-size="12" fill="#E6EBF2">{val}</text>')
    # Command line.
    cy = H - STAT - CMD
    o.append(f'<rect x="{PAL}" y="{cy}" width="{W - PAL - PANEL}" height="{CMD}" fill="#14181F"/>')
    o.append(f'<line x1="{PAL}" y1="{cy + .5}" x2="{W - PANEL}" y2="{cy + .5}" stroke="#2C3340"/>')
    hist = [("Command: ", "LINE"), ("Specify first point: ", "7600,4355")]
    for i, (a, b) in enumerate(hist):
        o.append(f'<text x="{PAL + 14}" y="{cy + 20 + i * 18}" font-family="{MONO}" font-size="12" fill="#6F7B8E">'
                 f'{a}<tspan fill="#AEB8C8">{b}</tspan></text>')
    o.append(f'<rect x="{PAL + 8}" y="{cy + 44}" width="{W - PAL - PANEL - 16}" height="24" rx="5" fill="#1E242E" stroke="#3A4659"/>')
    o.append(f'<text x="{PAL + 16}" y="{cy + 60.5}" font-family="{MONO}" font-size="12.5" fill="#E6EBF2">'
             f'<tspan fill="#FFB547" font-weight="600">LINE</tspan> Specify next point: '
             f'<tspan fill="#FFFFFF">@2400&lt;90</tspan><tspan fill="#FFB547">▌</tspan></text>')
    # Status bar.
    sy = H - STAT
    o.append(f'<rect y="{sy}" width="{W}" height="{STAT}" fill="#1C2129"/>')
    o.append(f'<line x1="0" y1="{sy + .5}" x2="{W}" y2="{sy + .5}" stroke="#2C3340"/>')
    x = 12
    for name, on in (("Model", True), ("Layout1", False), ("Layout2", False)):
        w = 12 + len(name) * 7.4
        o.append(f'<rect x="{x}" y="{sy + 6}" width="{w}" height="22" rx="5" fill="{"#24426F" if on else "none"}"/>')
        o.append(f'<text x="{x + w / 2}" y="{sy + 21.5}" text-anchor="middle" font-family="{SANS}" font-size="12" '
                 f'fill="{"#FFFFFF" if on else "#8A96A8"}">{name}</text>')
        x += w + 6
    x = W - 14
    for name, on in reversed((("GRID", False), ("SNAP", False), ("ORTHO", True), ("POLAR", False), ("OSNAP", True))):
        w = 12 + len(name) * 7.6
        x -= w
        o.append(f'<rect x="{x}" y="{sy + 6}" width="{w}" height="22" rx="5" '
                 f'fill="{"#3A2A10" if on else "none"}" stroke="{"#8A5A12" if on else "#323A48"}"/>')
        o.append(f'<text x="{x + w / 2}" y="{sy + 21.5}" text-anchor="middle" font-family="{MONO}" font-size="11.5" '
                 f'fill="{"#FFB547" if on else "#6F7B8E"}" font-weight="600">{name}</text>')
        x -= 6
    o.append(f'<text x="{x - 10}" y="{sy + 21.5}" text-anchor="end" font-family="{MONO}" font-size="12" fill="#AEB8C8">7600, 6755</text>')
    o.append("</svg>")
    return "\n".join(o)


# ---------------------------------------------------------------- phone

def phone():
    W, H = 390, 844
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}" '
         f'role="img" aria-label="Illustration of DartCAD on a phone">',
         f"<defs>{HATCH_DEFS}</defs>",
         f'<rect width="{W}" height="{H}" fill="{C["canvas"]}"/>',
         grid(0, 0, W, H, 26)]
    # Plan, zoomed in on the living side.
    s = 0.054
    v = View(18, 440 + 8000 * s / 2, s)
    o.append(f'<g>{plan(v, stroke_scale=.8, cursor=False, dims=False)}</g>')
    # Status bar and command prompt.
    o.append(f'<rect width="{W}" height="132" fill="#181C23"/>')
    o.append(f'<text x="34" y="34" font-family="{SANS}" font-size="16" font-weight="600" fill="#fff">9:41</text>')
    o.append(f'<rect x="{W - 64}" y="22" width="30" height="14" rx="4" fill="none" stroke="#fff" stroke-opacity=".6"/>'
             f'<rect x="{W - 62}" y="24" width="22" height="10" rx="2" fill="#fff"/>')
    o.append(f'<rect x="14" y="56" width="{W - 28}" height="62" rx="14" fill="#232934" stroke="#323A48"/>')
    o.append(f'<text x="30" y="82" font-family="{MONO}" font-size="13" fill="#E6EBF2"><tspan fill="#FFB547" '
             f'font-weight="600">CIRCLE</tspan> Specify radius</text>')
    bx = 30
    for label, primary in (("Enter", True), ("Cancel", False)):
        w = 64 if primary else 66
        o.append(f'<rect x="{bx}" y="91" width="{w}" height="20" rx="10" fill="{"#2F6FDE" if primary else "none"}" '
                 f'stroke="{"none" if primary else "#4A5568"}"/>')
        o.append(f'<text x="{bx + w / 2}" y="105" text-anchor="middle" font-family="{SANS}" font-size="11.5" '
                 f'fill="#fff" font-weight="600">{label}</text>')
        bx += w + 8
    o.append(icon("kbd", W - 52, 74, "#C9D3E3"))
    # A circle being drawn, cursor lifted above the finger.
    (cx, cy), r = v.p(2900, 3550), 620 * s
    o.append(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{C["accent"]}" stroke-width="1.6"/>'
             f'<line x1="{cx}" y1="{cy}" x2="{cx + r}" y2="{cy}" stroke="{C["accent"]}" stroke-width="1.2" stroke-dasharray="4 3"/>'
             f'<g stroke="#fff" stroke-width="1"><path d="M{cx + r - 26} {cy}h22M{cx + r + 4} {cy}h22M{cx + r} {cy - 26}v22M{cx + r} {cy + 4}v22"/>'
             f'<rect x="{cx + r - 4}" y="{cy - 4}" width="8" height="8" fill="none"/></g>'
             f'<circle cx="{cx + r}" cy="{cy + 64}" r="20" fill="#fff" fill-opacity=".14" stroke="#fff" stroke-opacity=".35"/>')
    # Bottom bar.
    o.append(f'<rect y="{H - 96}" width="{W}" height="96" fill="#181C23"/>')
    x = 18
    for name, on in (("Model", True), ("Layout1", False)):
        w = 16 + len(name) * 8
        o.append(f'<rect x="{x}" y="{H - 82}" width="{w}" height="28" rx="8" fill="{"#24426F" if on else "none"}"/>'
                 f'<text x="{x + w / 2}" y="{H - 63}" text-anchor="middle" font-family="{SANS}" font-size="13" '
                 f'fill="{"#fff" if on else "#8A96A8"}">{name}</text>')
        x += w + 6
    o.append(icon("layers", W - 128, H - 78, "#C9D3E3"))
    o.append(f'<circle cx="{W - 48}" cy="{H - 68}" r="24" fill="#2F6FDE"/>' + icon("pencil", W - 58, H - 78, "#fff"))
    o.append(f'<rect x="{W / 2 - 67}" y="{H - 14}" width="134" height="5" rx="2.5" fill="#fff" fill-opacity=".7"/>')
    o.append("</svg>")
    return "\n".join(o)


# ---------------------------------------------------------------- og image

def og():
    W, H = 1200, 630
    o = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">',
         """<defs>
    <linearGradient id="og-bg" x1="0" y1="0" x2="1200" y2="630" gradientUnits="userSpaceOnUse">
      <stop stop-color="#0C2C6B"/><stop offset="1" stop-color="#123F94"/></linearGradient>
    <pattern id="og-minor" width="24" height="24" patternUnits="userSpaceOnUse">
      <path d="M24 0H0V24" fill="none" stroke="#fff" stroke-opacity=".06"/></pattern>
    <pattern id="og-major" width="120" height="120" patternUnits="userSpaceOnUse">
      <path d="M120 0H0V120" fill="none" stroke="#fff" stroke-opacity=".11"/></pattern>
    <pattern id="ansi31" width="7" height="7" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">
      <line x1="0" y1="0" x2="0" y2="7" stroke="#DCE8FF" stroke-width="1"/></pattern>
  </defs>""",
         f'<rect width="{W}" height="{H}" fill="url(#og-bg)"/>',
         f'<rect width="{W}" height="{H}" fill="url(#og-minor)"/><rect width="{W}" height="{H}" fill="url(#og-major)"/>']
    # Plan in blueprint white on the right.
    s = 0.043
    v = View(650, 520, s)
    saved = dict(C)
    C.update(canvas="#113A88", walls="#DCE8FF", doors="#FFC35C", windows="#9FD8FF", furn="#9FB8E8",
             dims="#FFC35C", text="#DCE8FF", sel="#FFC35C", grip="#FFB547")
    body = plan(v, stroke_scale=.9, cursor=False)
    C.clear()
    C.update(saved)
    o.append(f'<g opacity=".95">{body.replace("#596273", "#2A5BB8")}</g>')
    # Wordmark.
    logo_inner = LOGO.split("\n", 1)[1].rsplit("</svg>", 1)[0]
    o.append(f'<g transform="translate(72 74) scale(2.3)">{logo_inner}</g>')
    o.append(f'<text x="160" y="128" font-family="{SANS}" font-size="50" font-weight="700" fill="#fff" '
             f'letter-spacing="-1">DartCAD</text>')
    o.append(f'<text font-family="{SANS}" font-size="46" font-weight="700" fill="#fff" letter-spacing="-1">'
             f'<tspan x="72" y="246">Open and edit</tspan><tspan x="72" y="302">DWG, DXF and DGN</tspan>'
             f'<tspan x="72" y="358" fill="#FFC35C">on any device.</tspan></text>')
    x = 72
    for label in ("DWG  R13–2018", "DXF  R12–2018", "DGN  V7 · V8"):
        w = 18 + len(label) * 10.4
        o.append(f'<rect x="{x}" y="404" width="{w}" height="38" rx="9" fill="#fff" fill-opacity=".1" stroke="#fff" stroke-opacity=".28"/>'
                 f'<text x="{x + w / 2}" y="429" text-anchor="middle" font-family="{MONO}" font-size="17" fill="#fff" '
                 f'font-weight="600">{label}</text>')
        x += w + 12
    o.append(f'<text x="72" y="540" font-family="{SANS}" font-size="22" fill="#fff" fill-opacity=".8">'
             f'Free · Open source · Your drawings stay on your device</text>')
    o.append(f'<text x="72" y="578" font-family="{MONO}" font-size="20" fill="#FFC35C">dart-cad.com</text>')
    o.append("</svg>")
    return "\n".join(o)


def main():
    ASSETS.mkdir(parents=True, exist_ok=True)
    files = {
        "logo.svg": LOGO,
        "favicon.svg": LOGO,
        "hero-desktop.svg": desktop(),
        "hero-phone.svg": phone(),
        "og-image.svg": og(),
    }
    for name, text in files.items():
        (ASSETS / name).write_text(text, encoding="utf-8")
        print("wrote", name)
    rsvg = shutil.which("rsvg-convert")
    if not rsvg:
        print("rsvg-convert not found; skipped PNGs")
        return
    pngs = [("favicon.svg", "favicon-16.png", 16), ("favicon.svg", "favicon-32.png", 32),
            ("favicon.svg", "favicon-48.png", 48), ("favicon.svg", "apple-touch-icon.png", 180),
            ("favicon.svg", "icon-192.png", 192), ("favicon.svg", "icon-512.png", 512),
            ("og-image.svg", "og-image.png", 1200)]
    for src, dst, w in pngs:
        subprocess.run([rsvg, "-w", str(w), "-o", str(ASSETS / dst), str(ASSETS / src)], check=True)
        print("wrote", dst)
    magick = shutil.which("magick")
    if magick:
        subprocess.run([magick, str(ASSETS / "favicon-16.png"), str(ASSETS / "favicon-32.png"),
                        str(ASSETS / "favicon-48.png"), str(ASSETS.parent / "favicon.ico")], check=True)
        (ASSETS / "favicon-48.png").unlink()
        print("wrote favicon.ico")


if __name__ == "__main__":
    main()
