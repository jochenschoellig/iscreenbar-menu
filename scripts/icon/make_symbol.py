"""Writes the iScreenBar menu bar symbol in all its states, from one geometry:

- App/iScreenBar/Assets.xcassets/iscreenbar.<state>.symbolset: custom SF Symbol templates
  (variable templates: Ultralight-S, Regular-S and Black-S, from which the system interpolates
  every weight and scale), for symbol images in the app, widgets and controls; the same in
  App/Controls/Assets.xcassets for the Control Center extension, which has its own bundle
- Sources/LampMenuUI/Resources/MenuBarIcon-<state>.svg: plain SVGs of the Regular weight, all in
  one frame so that the lamp never moves between states, for the menu bar
- App/iScreenBar/AppIcon.icon/Assets/bar.svg and rays.svg: the app icon's symbol layers, level 5
  in Regular on the 1024 canvas (Icon Composer colours them; make_glow.swift adds the light)

States: level.1 … level.5 (brightness 1–20 %, 21–40 %, 41–60 %, 61–80 %, 81–100 %) and off.

The symbol is the lamp seen from the front, the bar with its mount, and the light below it. No SF
Symbol is used (the SF Symbols licence forbids them in app icons). Its rules follow light.max and
light.min as measured at 100 pt, scale S:

- the rays have round caps and keep their stroke in every level: Regular 8 (light.max: 7.9),
  Ultralight 2.3, Black 13.5; level 5 rays are as long as light.max's (2.5 strokes in Regular)
- level 5: the rays radiate from the bar's centre and start on the circle through the bar's ends,
  at 0°, ±30° and ±60°
- towards level 1 the rays get shorter, down to a dot as wide as the stroke, and move up to the
  lamp: the circle keeps running through the bar's ends while its centre rises, so it gets larger
  and flatter; each ray keeps its place on the arc (middle, 1/3 and 2/3 of the way to the end)
- the centre rises until the dots keep GAP strokes of clear space from the bar
- level 1: the dots lie in a straight row, GAP strokes below the bar; the outer two where the arc
  puts them (further out where the dots would come closer than MIN_DOT_SPACE strokes, which
  only happens in the heaviest weights), the inner three evenly between them

All shapes are filled outlines of cubic Béziers with the same points in every weight, so the
templates interpolate.

Usage, from the repository root: python3 -I scripts/icon/make_symbol.py
"""
import json
import math
import pathlib

K = 0.5522847498                    # Bézier handle length for a quarter circle
HALF = 30.0                         # the bar's centre line runs from -HALF to +HALF
GAP = 0.6                           # strokes of clear space between bar and dots in level 1
MIN_DOT_SPACE = 0.5                 # strokes of clear space at least between the dots in level 1
FRACTIONS = [0, -1 / 3, 1 / 3, -2 / 3, 2 / 3]
STATES = ["level.1", "level.2", "level.3", "level.4", "level.5", "off"]

# Per weight: stroke, level 5 ray length (cap to cap), the symbol's vertical centre above the
# baseline (light.max's) and the template column's centre (the SF Symbols template's margins).
WEIGHTS = {
    "Ultralight": dict(s=2.3, full=16.7, centre_y=35.8, column=559.711),
    "Regular": dict(s=8.0, full=20.0, centre_y=36.25, column=1449.845),
    "Black": dict(s=13.5, full=27.5, centre_y=35.3, column=2933.4),
}


# MARK: Shapes (x right, y up, origin at the centre of the bar)

def capsule(p1, p2, r):
    """A stroke from p1 to p2 with round caps, as an outline; a dot when p1 == p2."""
    (x1, y1), (x2, y2) = p1, p2
    length = math.hypot(x2 - x1, y2 - y1)
    ux, uy = ((x2 - x1) / length, (y2 - y1) / length) if length > 1e-9 else (0.0, -1.0)
    nx, ny = -uy, ux

    def pt(cx, cy, a, b):
        return (cx + (ux * a + nx * b) * r, cy + (uy * a + ny * b) * r)
    return [("M", pt(x1, y1, 0, 1)), ("L", pt(x2, y2, 0, 1)),
            ("C", pt(x2, y2, K, 1), pt(x2, y2, 1, K), pt(x2, y2, 1, 0)),
            ("C", pt(x2, y2, 1, -K), pt(x2, y2, K, -1), pt(x2, y2, 0, -1)),
            ("L", pt(x1, y1, 0, -1)),
            ("C", pt(x1, y1, -K, -1), pt(x1, y1, -1, -K), pt(x1, y1, -1, 0)),
            ("C", pt(x1, y1, -1, K), pt(x1, y1, -K, 1), pt(x1, y1, 0, 1)), ("Z",)]


def lamp(s):
    """The bar, as thick as the stroke, with the mount on top. The mount grows less than the
    stroke, so that it stays a detail in Black."""
    r = s / 2
    mw = (17 + 0.6 * (s - 8)) / 2
    top = r + 4.6 + 0.35 * (s - 8)
    mr = 2.6 + 0.3 * (s - 8)
    return [("M", (-HALF, r)), ("L", (-mw, r)), ("L", (-mw, top - mr)),
            ("C", (-mw, top - mr + K * mr), (-mw + mr - K * mr, top), (-mw + mr, top)),
            ("L", (mw - mr, top)),
            ("C", (mw - mr + K * mr, top), (mw, top - mr + K * mr), (mw, top - mr)),
            ("L", (mw, r)), ("L", (HALF, r)),
            ("C", (HALF + K * r, r), (HALF + r, K * r), (HALF + r, 0)),
            ("C", (HALF + r, -K * r), (HALF + K * r, -r), (HALF, -r)),
            ("L", (-HALF, -r)),
            ("C", (-HALF - K * r, -r), (-HALF - r, -K * r), (-HALF - r, 0)),
            ("C", (-HALF - r, K * r), (-HALF - K * r, r), (-HALF, r)), ("Z",)]


def segment_distance(p1, p2, q1, q2):
    def to_segment(p, a, b):
        dx, dy = b[0] - a[0], b[1] - a[1]
        length2 = dx * dx + dy * dy
        t = 0 if length2 == 0 else max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / length2))
        return math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy)
    return min(to_segment(p1, q1, q2), to_segment(p2, q1, q2), to_segment(q1, p1, p2), to_segment(q2, p1, p2))


def rays_on_arc(s, centre, length):
    """The rays' centre lines on the circle through the bar's ends, its centre `centre` above the
    bar's centre line."""
    h = HALF + s / 2
    radius = math.hypot(h, centre)
    half_angle = math.atan2(h, centre)
    axes = []
    for f in FRACTIONS:
        ux, uy = math.sin(f * half_angle), -math.cos(f * half_angle)
        start, end = radius + s / 2, radius + length - s / 2
        axes.append(((ux * start, centre + uy * start), (ux * end, centre + uy * end)))
    return axes


def space_to_bar(s, axes):
    """The clear space between the bar and the nearest ray, in strokes."""
    return min(segment_distance(a, b, (-HALF, 0), (HALF, 0)) - s for a, b in axes) / s


def level_axes(weight):
    """The rays' centre lines for levels 1–5 of a weight."""
    s, full = WEIGHTS[weight]["s"], WEIGHTS[weight]["full"]
    top = 0.0
    while space_to_bar(s, rays_on_arc(s, top + 0.01, s)) >= GAP:
        top += 0.01
    levels = {}
    for level in range(5, 1, -1):
        t = (5 - level) / 4
        levels[level] = rays_on_arc(s, top * t, full + (s - full) * t)
    outer = max(max(abs(a[0]) for a, _ in rays_on_arc(s, top, s)), 2 * (1 + MIN_DOT_SPACE) * s)
    y = -(s / 2 + GAP * s) - s / 2
    levels[1] = [((f * 1.5 * outer, y), (f * 1.5 * outer, y)) for f in FRACTIONS]
    return levels


def shapes(weight, state):
    s = WEIGHTS[weight]["s"]
    paths = [lamp(s)]
    if state != "off":
        paths += [capsule(a, b, s / 2) for a, b in level_axes(weight)[int(state[-1])]]
    return paths


def bounds(paths):
    points = [p for path in paths for seg in path for p in seg[1:]]
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    return min(xs), min(ys), max(xs), max(ys)


def frame(weight):
    """One frame for all states of a weight."""
    boxes = [bounds(shapes(weight, state)) for state in STATES]
    return (min(b[0] for b in boxes), min(b[1] for b in boxes),
            max(b[2] for b in boxes), max(b[3] for b in boxes))


def path_data(path, dx, dy):
    """SVG path data, moved by (dx, dy), with y flipped to SVG's downward axis."""
    out = []
    for seg in path:
        out.append("Z" if seg[0] == "Z" else
                   seg[0] + " ".join(f"{x + dx:.4f} {dy - y:.4f}" for x, y in seg[1:]))
    return "".join(out)


# MARK: Files

def menu_bar_svg(state):
    x0, y0, x1, y1 = frame("Regular")
    w, h = x1 - x0, y1 - y0
    body = "".join(f'<path d="{path_data(p, -x0, y1)}"/>' for p in shapes("Regular", state))
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:.2f}" height="{h:.2f}" '
            f'viewBox="0 0 {w:.4f} {h:.4f}"><g fill="#000000">{body}</g></svg>\n')


# The app icon: the symbol scaled so that the bar's ends lie on the lines of Apple's app icon grid
# (Icon Composer) a quarter in from either edge, x = 256 and 768, and the bar's lower edge on the
# grid line y = 384 (top-down), where the light begins. The rays then start on a circle of radius
# 256, the size of the grid's middle circle.
ICON_SCALE = 256 / (HALF + 8 / 2)
ICON_BAR_BOTTOM = 384


def app_icon_layers():
    x0, y0, x1, y1 = frame("Regular")
    paths = shapes("Regular", "level.5")
    s = WEIGHTS["Regular"]["s"]
    centre = ICON_BAR_BOTTOM - s / 2 * ICON_SCALE              # the rays' centre, top-down
    icon_centre = centre - (y0 + y1) / 2 * ICON_SCALE            # the frame's centre, top-down

    def svg(layer):
        body = "".join(f'<path d="{scaled(p)}"/>' for p in layer)
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">'
                f'<g fill="#FFFFFF">{body}</g></svg>\n')

    def scaled(path):
        out = []
        for seg in path:
            out.append("Z" if seg[0] == "Z" else seg[0] + " ".join(
                f"{512 + (x - (x0 + x1) / 2) * ICON_SCALE:.2f} {icon_centre - (y - (y0 + y1) / 2) * ICON_SCALE:.2f}"
                for x, y in seg[1:]))
        return "".join(out)
    ray_end = (HALF + s / 2 + WEIGHTS["Regular"]["full"]) * ICON_SCALE
    return svg(paths[:1]), svg(paths[1:]), centre, ray_end


BASELINES = {"S": 696, "M": 1126, "L": 1556}
CAP_HEIGHT = 70.459                 # SF Pro at 100 pt
TEXT = 'style="stroke:none;fill:black;font-family:sans-serif;font-size:13;'


def template_svg(name, state):
    """A variable template in the layout SF Symbols exports (template v.4.0)."""
    guides, symbols = [], []
    for scale, baseline in BASELINES.items():
        for guide, y in (("Baseline", baseline), ("Capline", baseline - CAP_HEIGHT)):
            guides.append(f'  <line id="{guide}-{scale}" style="fill:none;stroke:#27AAE1;opacity:1;'
                          f'stroke-width:0.5;" x1="263" x2="3036" y1="{y:.3f}" y2="{y:.3f}"/>')
    for weight in ("Ultralight", "Regular", "Black"):
        spec = WEIGHTS[weight]
        x0, y0, x1, y1 = frame(weight)
        left = spec["column"] - (x1 - x0) / 2
        lift = spec["centre_y"] - (y0 + y1) / 2       # moves the frame's centre to centre_y
        for side, x in (("left", left), ("right", left + x1 - x0)):
            guides.append(f'  <line id="{side}-margin-{weight}-S" style="fill:none;stroke:#00AEEF;'
                          f'stroke-width:0.5;opacity:1.0;" x1="{x:.3f}" x2="{x:.3f}" y1="600.785" y2="720.121"/>')
        body = "".join(f'\n   <path d="{path_data(p, -x0, -lift)}"/>' for p in shapes(weight, state))
        symbols.append(f'  <g id="{weight}-S" transform="matrix(1 0 0 1 {left:.3f} {BASELINES["S"]})">'
                       f'{body}\n  </g>')
    notes = [
        '<rect height="2200" id="artboard" style="fill:white;opacity:1" width="3300" x="0" y="0"/>',
        f'<text {TEXT}font-weight:bold;" transform="matrix(1 0 0 1 263 322)">Weight/Scale Variations</text>',
        f'<text {TEXT}text-anchor:middle;" transform="matrix(1 0 0 1 559.711 322)">Ultralight</text>',
        f'<text {TEXT}text-anchor:middle;" transform="matrix(1 0 0 1 1449.84 322)">Regular</text>',
        f'<text {TEXT}text-anchor:middle;" transform="matrix(1 0 0 1 2933.4 322)">Black</text>',
        f'<text {TEXT}" transform="matrix(1 0 0 1 263 726)">Small</text>',
        f'<text {TEXT}" transform="matrix(1 0 0 1 263 1156)">Medium</text>',
        f'<text {TEXT}" transform="matrix(1 0 0 1 263 1586)">Large</text>',
        f'<text id="template-version" {TEXT}text-anchor:end;" transform="matrix(1 0 0 1 3036 1933)">Template v.4.0</text>',
        f'<text {TEXT}text-anchor:end;" transform="matrix(1 0 0 1 3036 1951)">Requires Xcode 14 or greater</text>',
        f'<text id="descriptive-name" {TEXT}text-anchor:end;" transform="matrix(1 0 0 1 3036 1969)">{name}</text>',
        f'<text {TEXT}text-anchor:end;" transform="matrix(1 0 0 1 3036 1987)">Typeset at 100 points</text>',
    ]
    return ('<?xml version="1.0" encoding="UTF-8"?>\n'
            '<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">\n'
            '<!-- Written by scripts/icon/make_symbol.py: change the symbol there. -->\n'
            '<svg version="1.1" xmlns="http://www.w3.org/2000/svg" width="3300" height="2200">\n'
            ' <g id="Notes">\n' + "\n".join("  " + n for n in notes) + '\n </g>\n'
            ' <g id="Guides">\n' + "\n".join(guides) + '\n </g>\n'
            ' <g id="Symbols">\n' + "\n".join(symbols) + '\n </g>\n'
            '</svg>\n')


def main():
    info = {"info": {"author": "xcode", "version": 1}}
    for catalog in [pathlib.Path("App/iScreenBar/Assets.xcassets"), pathlib.Path("App/Controls/Assets.xcassets")]:
        catalog.mkdir(exist_ok=True)
        (catalog / "Contents.json").write_text(json.dumps(info, indent=2) + "\n")
        for state in STATES:
            name = f"iscreenbar.{state}"
            folder = catalog / f"{name}.symbolset"
            folder.mkdir(exist_ok=True)
            (folder / f"{name}.svg").write_text(template_svg(name, state))
            symbol = dict(info, symbols=[{"filename": f"{name}.svg", "idiom": "universal"}])
            (folder / "Contents.json").write_text(json.dumps(symbol, indent=2) + "\n")
    for state in STATES:
        resource = pathlib.Path(f"Sources/LampMenuUI/Resources/MenuBarIcon-{state.replace('.', '')}.svg")
        resource.write_text(menu_bar_svg(state))
    bar, rays, centre, ray_end = app_icon_layers()
    pathlib.Path("App/iScreenBar/AppIcon.icon/Assets/bar.svg").write_text(bar)
    pathlib.Path("App/iScreenBar/AppIcon.icon/Assets/rays.svg").write_text(rays)
    print(f"app icon: rays' centre at y {centre:.1f}, bar bottom at y {ICON_BAR_BOTTOM}, "
          f"rays end at radius {ray_end:.1f} (make_glow.swift)")
    for weight, spec in WEIGHTS.items():
        s = spec["s"]
        xs = sorted(a[0] for a, _ in level_axes(weight)[1])
        x0, y0, x1, y1 = frame(weight)
        print(f"{weight:10} stroke {s:4}  frame {x1 - x0:6.2f} x {y1 - y0:5.2f}  level 1: "
              f"{(min(b - a for a, b in zip(xs, xs[1:])) - s) / s:.2f} strokes between dots")


if __name__ == "__main__":
    main()
