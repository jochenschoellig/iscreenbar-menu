"""Writes the iScreenBar symbol, drawn after the lamp itself (no SF Symbol: the SF Symbols licence
forbids them in app icons, and the menu bar icon uses the same drawing):

- Sources/LampMenuUI/Resources/MenuBarIcon-<state>.svg for the menu bar, states bright, dim, off
- App/iScreenBar/AppIcon.icon/Assets/bar.svg and rays.svg, the app icon's symbol layers

The symbol is the lamp seen from the front: the bar with the mount rising at its centre, and the
light spreading out below it like Apple's light.max turned over (three rays when bright, three dots when
dim, none when off). Units: 100 = the point size, strokes 8.5 like SF Symbols in Regular weight.

Usage, from the repository root: python3 -I scripts/icon/make_symbol.py
"""
import math

STROKE = 8.5
WIDTH, HEIGHT = 128, 66
BAR = (4, 11, 124, 22)                     # x0, y0, x1, y1 of the bar, a capsule
MOUNT = (51, 4, 77, 13, 5)                 # x0, top, x1, bottom (inside the bar), corner radius
# The light spreads out from the middle of the bar like the rays of light.max turned over: each
# ray points away from CENTRE, starting at its distance (start radius) and running for its length.
CENTRE = (64, 16)
RAYS = [(angle, start, length) for angle, start, length in ((0, 20, 22), (-45, 28, 20), (45, 28, 20))]
RAYS = [(CENTRE[0] + math.sin(math.radians(a)) * r, CENTRE[1] + math.cos(math.radians(a)) * r, a, length)
        for a, r, length in RAYS]   # start x, start y, angle (0 = straight down), length


def shapes(scale=1.0, dx=0.0, dy=0.0):
    """The bar and mount as SVG elements, scaled and moved."""
    def p(x, y):
        return x * scale + dx, y * scale + dy
    (x0, y0), (x1, y1) = p(BAR[0], BAR[1]), p(BAR[2], BAR[3])
    (mx0, mtop), (mx1, mbottom) = p(MOUNT[0], MOUNT[1]), p(MOUNT[2], MOUNT[3])
    r, mr = (y1 - y0) / 2, MOUNT[4] * scale
    return (f'<rect x="{x0:g}" y="{y0:g}" width="{x1 - x0:g}" height="{y1 - y0:g}" rx="{r:g}"/>'
            f'<path d="M{mx0:g},{mbottom:g} V{mtop + mr:g} a{mr:g},{mr:g} 0 0 1 {mr:g},{-mr:g} '
            f'H{mx1 - mr:g} a{mr:g},{mr:g} 0 0 1 {mr:g},{mr:g} V{mbottom:g} Z"/>')


def rays(state, scale=1.0, dx=0.0, dy=0.0):
    """The light as SVG line elements: full rays when bright, dots (zero-length lines) when dim."""
    lines = []
    for x, y, angle, length in RAYS:
        if state == "off":
            break
        if state == "dim":
            length = 0
        x2 = x + math.sin(math.radians(angle)) * length
        y2 = y + math.cos(math.radians(angle)) * length
        lines.append(f'<line x1="{x * scale + dx:.2f}" y1="{y * scale + dy:.2f}" '
                     f'x2="{x2 * scale + dx:.2f}" y2="{y2 * scale + dy:.2f}"/>')
    return "".join(lines)


def svg(width, height, body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width:g}" height="{height:g}" '
            f'viewBox="0 0 {width:g} {height:g}">{body}</svg>\n')


def stroked(content, width):
    return (f'<g fill="none" stroke="#000000" stroke-width="{width:g}" stroke-linecap="round">'
            f'{content}</g>')


for state in ("bright", "dim", "off"):
    body = f'<g fill="#000000">{shapes()}</g>' + stroked(rays(state), STROKE)
    with open(f"Sources/LampMenuUI/Resources/MenuBarIcon-{state}.svg", "w") as f:
        f.write(svg(WIDTH, HEIGHT, body))

# The app icon: the symbol at 6.2 times, centred on the 1024 canvas, a little above the middle so
# that the light below it has room. Icon Composer colours the layers (icon.json).
SCALE = 6.2
DX, DY = 512 - WIDTH / 2 * SCALE, 512 - 34 * SCALE
with open("App/iScreenBar/AppIcon.icon/Assets/bar.svg", "w") as f:
    f.write(svg(1024, 1024, f'<g fill="#FFFFFF">{shapes(SCALE, DX, DY)}</g>'))
with open("App/iScreenBar/AppIcon.icon/Assets/rays.svg", "w") as f:
    f.write(svg(1024, 1024, stroked(rays("bright", SCALE, DX, DY), STROKE * SCALE).replace("#000000", "#FFFFFF")))
print("bar bottom on the icon canvas:", BAR[3] * SCALE + DY)
