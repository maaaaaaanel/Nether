#!/usr/bin/env python3
# SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0
"""Draws Nether's artwork over Rivulet's: app icons, Top Shelf, the launch splash's N and its arrival map.

    pip install pillow numpy && python3 Scripts/nether/brand.py

The N is one thin line of light with round turns: up, across, up. The launch splash draws it along LINE,
so this script also writes LINE into RivuletCore/Launch/LaunchSplashStroke.swift.
"""
import functools
import pathlib
import re

import numpy as np
from PIL import Image, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[2]
ART = (772, 658)
LEFT, RIGHT, TOP, BOTTOM, WEIGHT = 118, 654, 44, 614, 78
TURN = 46  # radius of the turns, along the middle of the line


def path(step=4.0):
    """The middle of the line: three straight runs joined by arcs, fitted to the box above."""
    corners = np.array([(0, 1), (0, 0), (1, 1), (1, 0)], float) * (RIGHT - LEFT - WEIGHT, 800)
    points = [corners[0]]
    for i in (1, 2):
        into, out = corners[i - 1] - corners[i], corners[i + 1] - corners[i]
        into, out = into / np.hypot(*into), out / np.hypot(*out)
        half = np.arccos(into @ out) / 2
        middle = corners[i] + (into + out) / np.hypot(*(into + out)) * TURN / np.sin(half)
        start = corners[i] + into * TURN / np.tan(half) - middle
        end = corners[i] + out * TURN / np.tan(half) - middle
        sweep = np.arctan2(start[0] * end[1] - start[1] * end[0], start @ end)
        for t in np.linspace(0, 1, 40):
            c, s = np.cos(sweep * t), np.sin(sweep * t)
            points.append(middle + (c * start[0] - s * start[1], s * start[0] + c * start[1]))
    points = np.array(points + [corners[3]])
    low, high = points[:, 1].min(), points[:, 1].max()
    points[:, 1] = (points[:, 1] - low) / (high - low) * (BOTTOM - TOP - WEIGHT)
    points += (LEFT + WEIGHT / 2, TOP + WEIGHT / 2)
    lengths = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(points, axis=0).T))])
    at = np.arange(0, lengths[-1] + step, step).clip(max=lengths[-1])
    return np.stack([np.interp(at, lengths, points[:, k]) for k in (0, 1)], -1), at / lengths[-1]


# What the splash interpolates between: close enough together to follow the turns.
LINE = [tuple(np.round(p).tolist()) for p in path()[0][np.linspace(0, len(path()[0]) - 1, 25).astype(int)]]
STOPS = [(0.0, (78, 40, 214)), (0.28, (150, 58, 240)), (0.42, (222, 62, 206)), (0.56, (255, 82, 122)),
         (0.70, (255, 122, 62)), (0.84, (255, 164, 74)), (1.0, (255, 222, 150))]


def ramp(t):
    xs = [s[0] for s in STOPS]
    return np.stack([np.interp(t, xs, [s[1][c] for s in STOPS]) for c in range(3)], -1) / 255


def smooth(edge0, edge1, x):
    t = np.clip((x - edge0) / (edge1 - edge0), 0, 1)
    return t * t * (3 - 2 * t)


def nearest(X, Y):
    """For every pixel: distance to the middle of the line, and how far along it that is."""
    best, at = np.full(X.shape, 1e9, np.float32), np.zeros(X.shape, np.float32)
    for (x, y), t in zip(*path()):
        reach = np.s_[max(int((y - 90) * len(X) / ART[1]), 0):int((y + 90) * len(X) / ART[1]) + 1,
                      max(int((x - 90) * X.shape[1] / ART[0]), 0):int((x + 90) * X.shape[1] / ART[0]) + 1]
        distance = np.hypot(X[reach] - x, Y[reach] - y)
        closer = distance < best[reach]
        best[reach] = np.where(closer, distance, best[reach])
        at[reach] = np.where(closer, t, at[reach])
    return best, at


@functools.cache
def master(flat, white):
    width, height = ART[0] * 2, ART[1] * 2
    Y, X = np.mgrid[0:height, 0:width].astype(np.float32)
    distance, at = nearest((X + 0.5) / 2, (Y + 0.5) / 2)
    alpha = smooth(WEIGHT / 2 + 0.5, WEIGHT / 2 - 0.5, distance)
    colour = np.ones(X.shape + (3,)) if white else ramp(at)
    if not flat and not white:
        # A hot middle that cools towards the edge, like a lit tube.
        heat = np.exp(-((distance / (WEIGHT * 0.20)) ** 2))[..., None]
        rim = smooth(WEIGHT * 0.22, WEIGHT * 0.5, distance)[..., None]
        colour = colour * (1 - 0.28 * rim)
        colour = colour + (1 - colour) * 0.62 * heat
    pixels = np.dstack([np.clip(colour, 0, 1), alpha])
    return Image.fromarray((pixels * 255 + 0.5).astype(np.uint8), "RGBA")


def mark(width, height=None, flat=False, white=False):
    """The N `width` px wide, on ART's canvas."""
    height = height or round(width * ART[1] / ART[0])
    return master(flat, white).convert("RGBa").resize((width, height), Image.LANCZOS).convert("RGBA")


def glow(image, radius, strength):
    pad = Image.new("RGBA", image.size, (0, 0, 0, 0))
    pad.alpha_composite(image)
    data = np.asarray(pad.convert("RGBa").filter(ImageFilter.GaussianBlur(radius)).convert("RGBA")).copy()
    data[..., 3] = (data[..., 3] * strength).astype(np.uint8)
    return Image.fromarray(data, "RGBA")


@functools.cache
def sky(width, height, stars=True):
    if width > 2400:
        return sky(width // 2, height // 2).resize((width, height), Image.BICUBIC)
    Y, X = np.mgrid[0:height, 0:width].astype(np.float32)
    x, y = (X / width - 0.5) * width / height, Y / height
    base = np.array([9, 6, 24]) + np.array([20, 12, 44]) * smooth(0.0, 1.0, y)[..., None]
    ember = np.exp(-(((x) / 0.95) ** 2 + ((y - 1.18) / 0.42) ** 2))[..., None]
    violet = np.exp(-(((x + 0.25) / 0.7) ** 2 + ((y - 0.42) / 0.5) ** 2))[..., None]
    rgb = base + ember * np.array([150, 44, 34]) + violet * np.array([30, 12, 62])
    rng = np.random.default_rng(7)
    if stars:
        for _ in range(110):
            sx, sy = rng.random() * width, (rng.random() ** 1.5) * height * 0.85
            size, light = (0.6 + 1.1 * rng.random() ** 3) * height / 576, 40 + 130 * rng.random() ** 2
            r = int(size * 4) + 2
            x0, x1, y0, y1 = max(int(sx) - r, 0), int(sx) + r, max(int(sy) - r, 0), int(sy) + r
            d = (X[y0:y1, x0:x1] - sx) ** 2 + (Y[y0:y1, x0:x1] - sy) ** 2
            rgb[y0:y1, x0:x1] += (light * np.exp(-d / (2 * size * size)))[..., None] * np.array([1, 0.9, 1])
    rgb += rng.random((height, width, 1)) - 0.5  # hides banding
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")


def placed(width, height, share, **style):
    """The N centred on a clear canvas, `share` of its height tall."""
    canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    tall = height * share * ART[1] / (BOTTOM - TOP)
    n = mark(round(tall * ART[0] / ART[1]), round(tall), **style)
    canvas.alpha_composite(n, ((width - n.width) // 2, (height - n.height) // 2))
    return canvas


def composed(width, height, share, **style):
    n = placed(width, height, share, **style)
    back = sky(width, height).convert("RGBA")
    back.alpha_composite(glow(n, height * 0.055, 0.55))
    back.alpha_composite(n)
    return back.convert("RGB")


def pixelated(width, height, share):
    small = placed(round(width / height * 30), 30, share, flat=True)
    data = np.asarray(small).copy()
    data[..., 3] = np.where(data[..., 3] > 110, 255, 0)
    return Image.fromarray(data, "RGBA").resize((width, height), Image.NEAREST)


def on(colour, front):
    back = Image.new("RGBA", front.size, colour + (255,))
    back.alpha_composite(front)
    return back.convert("RGB")


def save(image, path):
    target = ROOT / path
    if not target.exists():
        raise SystemExit(f"Rivulet no longer has {path}: check the new artwork's place first")
    image.save(target, compress_level=6)


def curve():
    """LINE as LaunchSplashStroke.polyline draws it: (points, length so far, length at each anchor)."""
    p = np.array(LINE, float)
    points, anchors = [p[0]], [0]
    for i in range(len(p) - 1):
        p0, p1, p2, p3 = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
        c1, c2 = p1 + (p2 - p0) / 6, p2 - (p3 - p1) / 6
        for step in range(1, 21):
            t = step / 20
            u = 1 - t
            points.append(u**3 * p1 + 3 * u * u * t * c1 + 3 * u * t * t * c2 + t**3 * p2)
        anchors.append(len(points) - 1)
    points = np.array(points)
    lengths = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(points, axis=0).T))])
    return points, lengths, lengths[anchors]


def arrivals():
    """How far along the line each part of the N is reached. Format: tools/launch-splash/main.swift."""
    width, height = -(-ART[0] // 4), -(-ART[1] // 4)
    points, lengths, anchors = curve()
    Y, X = np.mgrid[0:height, 0:width].astype(float)
    X, Y = (X + 0.5) * 4, (Y + 0.5) * 4
    best, at = np.full(X.shape, 1e9), np.zeros(X.shape)
    for (x, y), length in zip(points, lengths):
        distance = np.hypot(X - x, Y - y)
        closer = distance < best
        best[closer], at[closer] = distance[closer], length
    solid = best < WEIGHT / 2 + 5
    value = (at + best * 0.2) / lengths[-1]
    low, high = value[solid].min(), value[solid].max()
    out = np.full(X.shape, 255, np.uint8)
    out[solid] = np.clip((value[solid] - low) / (high - low) * 254, 0, 254).astype(np.uint8)
    header = bytes([width & 255, width >> 8, height & 255, height >> 8])
    (ROOT / "RivuletCore/Launch/LaunchRiverArrivals.bin").write_bytes(header + out.tobytes())
    return {int(v) * 64 // 255 for v in np.unique(out[solid])}


def stroke():
    path = ROOT / "RivuletCore/Launch/LaunchSplashStroke.swift"
    text = path.read_text()

    def replace(pattern, new):
        nonlocal text
        text, count = re.subn(pattern, lambda _: new, text, flags=re.S)
        if count != 1:
            raise SystemExit(f"LaunchSplashStroke.swift changed: {pattern}")

    def rows(points):
        cells = [f"CGPoint(x: {x:g}, y: {y:g})" for x, y in points]
        return "".join("        " + ", ".join(cells[i:i + 4]) + ",\n" for i in range(0, len(cells), 4))

    replace(r"static let line: \[CGPoint\] = \[.*?\n    \]", "static let line: [CGPoint] = [\n" + rows(LINE) + "    ]")
    replace(r"static let widths: [^\n]*", f"static let widths: [(from: Int, width: CGFloat)] = [(0, {WEIGHT + 20})]")
    replace(r"static let fan: \[CGPoint\] = \[.*?\n    \]", "static let fan: [CGPoint] = [\n" + rows(LINE[-2:]) + "    ]")
    replace(r"static let fanFrom = \d+", f"static let fanFrom = {len(LINE) - 2}")
    replace(r"static let fanWidth: CGFloat = \d+", f"static let fanWidth: CGFloat = {WEIGHT}")
    replace(r"/// The line that draws the launch splash's \w[: ].*?\nenum LaunchSplashStroke",
            "/// The line that draws the launch splash's N along its middle: up, across, up.\n"
            "/// Written by `Scripts/nether/brand.py`, which also draws the art and its arrival map. An N has no strands\n"
            "/// that fan out like Rivulet's R, so `fan` only repeats the line's end.\nenum LaunchSplashStroke")
    path.write_text(text)


def main():
    tv = "Rivulet/Assets.xcassets/"
    brand = tv + "App Icon & Top Shelf Image.brandassets/"
    clear = lambda w, h: Image.new("RGBA", (w, h), (0, 0, 0, 0))  # noqa: E731
    for stack, sizes in (("App Icon", (1, 2)), ("App Icon - App Store", (1,))):
        for scale in sizes:
            w, h = (400 * scale, 240 * scale) if stack == "App Icon" else (1280, 768)
            n = placed(w, h, 0.60)
            layer = lambda name: f"{brand}{stack}.imagestack/{name.capitalize()}.imagestacklayer/Content.imageset/{name}@{scale}x.png"  # noqa: E731
            save(sky(w, h), layer("back"))
            save(glow(n, h * 0.055, 0.6), layer("middle"))
            save(n, layer("front"))
    for name, w, h in (("Top Shelf Image Wide.imageset/topbar.png", 4640, 1440),
                       ("Top Shelf Image Wide.imageset/topbar small.png", 2320, 720),
                       ("Top Shelf Image.imageset/topshelf-3840x1440.png", 3840, 1440),
                       ("Top Shelf Image.imageset/topshelf-1920x720.png", 1920, 720)):
        save(composed(w, h, 0.42), brand + name)

    variants = {
        "AppIconSimpleColor": ((12, 9, 28), lambda w, h, s: placed(w, h, s, flat=True)),
        "AppIconSimpleWhite": ((12, 9, 28), lambda w, h, s: placed(w, h, s, white=True)),
        "AppIconPixel": ((24, 14, 52), pixelated),
    }
    for name, (colour, draw) in variants.items():
        for scale in (1, 2):
            w, h = 400 * scale, 240 * scale
            save(draw(w, h, 0.58), f"{tv}{name}.imagestack/Front.imagestacklayer/Content.imageset/front@{scale}x.png")
            save(on(colour, clear(w, h)), f"{tv}{name}.imagestack/Back.imagestacklayer/Content.imageset/back@{scale}x.png")
        save(on(colour, draw(1024, 1024, 0.52)), f"RivuletiOS/Assets.xcassets/{name}.appiconset/icon-1024.png")
    for art, name in (("simpleColour", "AppIconSimpleColor"), ("simpleWhite", "AppIconSimpleWhite"), ("pixel", "AppIconPixel")):
        colour, draw = variants[name]
        save(on(colour, draw(800, 480, 0.58)), f"{tv}AppIconArt-{art}.imageset/art@2x.png")
    save(composed(800, 480, 0.60), tv + "AppIconArt-standard.imageset/art@2x.png")
    save(composed(1024, 1024, 0.54), "RivuletiOS/Assets.xcassets/AppIcon.appiconset/Rivulet-iOS-1024.png")

    save(sky(960, 576), "RivuletCore/Launch/Launch.xcassets/WelcomeStars.imageset/back.png")
    save(mark(*ART), "RivuletCore/Launch/Launch.xcassets/LaunchRiver.imageset/river.png")
    stroke()
    slices = arrivals()
    if len(slices) < 64:
        raise SystemExit(f"The arrival map fills only {len(slices)} of the splash's 64 slices")
    print("Drew Nether's artwork")


if __name__ == "__main__":
    main()
