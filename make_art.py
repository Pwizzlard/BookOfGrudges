import numpy as np
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

rng = np.random.default_rng(7)
RED = np.array([58, 9, 3])
here = Path(__file__).parent
out, art = here / "Media", here / "art"
out.mkdir(exist_ok=True)


def noise(h, w, scales=(4, 16, 64, 256), weights=(0.45, 0.3, 0.17, 0.08)):
    acc = np.zeros((h, w))
    for s, wt in zip(scales, weights):
        small = rng.random((max(2, h * s // 1024), max(2, w * s // 1024)))
        acc += wt * np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255
    return (acc - acc.min()) / (acc.max() - acc.min())


def rgba(rgb, alpha):
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 255)]).astype(np.uint8), "RGBA")


def mask(size, draw):
    m = Image.new("L", size, 0)
    draw(ImageDraw.Draw(m))
    return np.asarray(m) / 255


def slash():
    W, H = 512, 256
    img = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(img)
    t = np.linspace(0, 1, 120)
    cx, cy = 28 + 456 * t, 214 - 172 * t - 22 * np.sin(np.pi * t)
    half = 4 + 26 * np.sin(np.pi * t ** 0.8) ** 0.7
    d.polygon(list(zip(cx, cy - half)) + list(zip(cx[::-1], (cy + half)[::-1])), fill=235)
    for _ in range(60):
        off, start, stop = rng.uniform(-0.9, 0.9), rng.uniform(0, 0.45), rng.uniform(0.6, 1)
        sel = (t >= start) & (t <= stop)
        d.line(list(zip(cx[sel], cy[sel] + off * half[sel])), fill=int(rng.choice([60, 170, 210, 255])), width=int(rng.integers(1, 3)))
    for _ in range(14):
        off, start = rng.uniform(-1.1, 1.1), rng.uniform(0.05, 0.85)
        sel = (t >= start) & (t <= start + rng.uniform(0.05, 0.2))
        d.line(list(zip(cx[sel], cy[sel] + off * half[sel])), fill=220, width=2)
    a = np.asarray(img.filter(ImageFilter.GaussianBlur(1.2))).astype(float)
    a *= 0.7 + 0.5 * noise(H, W, (64, 256), (0.5, 0.5))
    rgb = RED * (0.9 + 0.7 * noise(H, W)[..., None])
    rgba(rgb, np.clip(a * 1.25, 0, 235)).save(out / "Slash.png")


def divider():
    W, H = 512, 32
    m = mask((W, H), lambda d: (d.line((8, 16, 238, 16), fill=255, width=2), d.line((274, 16, 504, 16), fill=255, width=2),
                                d.polygon([(256, 4), (270, 16), (256, 28), (242, 16)], outline=255, width=2),
                                d.polygon([(256, 10), (263, 16), (256, 22), (249, 16)], fill=255)))
    rgba(np.full((H, W, 3), (92, 30, 18)), m * 230).save(out / "Divider.png")


def pip():
    W = 32
    m = mask((W, W), lambda d: d.polygon([(16, 2), (30, 16), (16, 30), (2, 16)], fill=255))
    ring = mask((W, W), lambda d: d.polygon([(16, 2), (30, 16), (16, 30), (2, 16)], outline=255, width=2))
    rgb = np.full((W, W, 3), 255.0) * (1 - ring[..., None]) + np.array([60, 20, 12]) * ring[..., None]
    rgba(rgb, m * 255).save(out / "Pip.png")


def chip():
    W, H = 256, 64
    body = mask((W, H), lambda d: d.rectangle((0, 0, W - 1, H - 1), fill=255))
    border = mask((W, H), lambda d: d.rectangle((1, 1, W - 2, H - 2), outline=255, width=3))
    rgb = RED * (0.9 + 0.6 * noise(H, W)[..., None])
    rgb = rgb * (1 - border[..., None]) + np.array([182, 134, 74]) * border[..., None]
    rgba(rgb, body * 255).save(out / "Chip.png")


def cutout(img, holes=False):
    rgb = img.convert("RGB")
    fill = rgb.copy()
    w, h = fill.size
    corners = ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1))
    for xy in corners:
        ImageDraw.floodfill(fill, xy, (255, 0, 255), thresh=40)
    bg = Image.fromarray(np.all(np.asarray(fill) == (255, 0, 255), axis=2).astype(np.uint8) * 255)
    bg = bg.filter(ImageFilter.MinFilter(7)).filter(ImageFilter.MaxFilter(7))
    for xy in corners:
        if bg.getpixel(xy) == 255:
            ImageDraw.floodfill(bg, xy, 128)
    bg = np.asarray(bg) == 128
    if holes:
        bg |= np.asarray(rgb).max(axis=2) < 22
    rgb.putalpha(Image.fromarray(np.where(bg, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)))
    return rgb.crop(rgb.getbbox())


TABS = [((134, 169, 331, 237), [(153, 169), (331, 169), (331, 237), (153, 237), (134, 221), (134, 186)]),
        ((105, 280, 301, 348), [(121, 280), (301, 280), (301, 346), (121, 346), (105, 329), (105, 297)]),
        ((105, 388, 301, 456), [(121, 388), (301, 388), (301, 455), (121, 455), (105, 439), (105, 405)])]


def tab(src, box, poly, length=380):
    m = Image.new("L", src.size, 0)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    t = src.convert("RGBA")
    t.putalpha(m.filter(ImageFilter.GaussianBlur(0.7)))
    t = t.crop(box)
    w, h = t.size
    res = Image.new("RGBA", (length, h))
    res.paste(t.crop((0, 0, 90, h)), (0, 0))
    res.paste(t.crop((90, 0, w, h)).resize((length - 90, h), Image.BICUBIC), (90, 0))
    return res


def recolor(t, shift):
    h, s, v = [np.asarray(c).astype(int) for c in t.convert("RGB").convert("HSV").split()]
    red = ((h < 20) | (h > 235)) & (s > 90)
    h, s, v = np.where(red, (h + shift) % 256, h), np.where(red, s * 0.75, s), np.where(red, v * 0.8, v)
    res = Image.merge("HSV", [Image.fromarray(c.astype(np.uint8)) for c in (h, s, v)]).convert("RGB")
    res.putalpha(t.getchannel("A"))
    return res


def inside():
    src = Image.open(art / "inside.jpg").convert("RGB")
    o = np.asarray(src)
    a = o.copy()
    for y in range(162, 462):
        a[y, 96:262] = o[246 + (y - 162) % 30, 96:262]
    a[162:480, 262:372] = o[470:788, 262:372]
    t = np.linspace(0, 1, 16)[:, None, None]
    a[480:496, 262:372] = (o[788:804, 262:372] * (1 - t) + o[480:496, 262:372] * t).astype(np.uint8)
    canvas = Image.new("RGBA", (2048, 1024))
    canvas.paste(cutout(Image.fromarray(a)), (0, 0))
    full = np.asarray(canvas)
    plain = full.copy()
    for x in range(437, 1131):
        plain[:56, x] = full[:56, 110 + (x - 110) % 327 if x < 783 else 1131 + (x - 783) % 318]
    book = Image.fromarray(plain)
    book.paste(Image.fromarray(full[:56, 437:1131]).resize((421, 34), Image.LANCZOS), (1627, 0))
    book.save(out / "Book.png")
    tabs = [tab(src, b, p) for b, p in TABS]
    tabs.append(recolor(tabs[1], 85))
    atlas = Image.new("RGBA", (512, 1024))
    for i, t in enumerate(tabs):
        atlas.paste(t, (0, i * 128))
        notched = t.copy()
        w, h = notched.size
        cut = Image.new("L", (w, h), 255)
        ImageDraw.Draw(cut).polygon([(w, 0), (w - 18, h / 2), (w, h)], fill=0)
        notched.putalpha(Image.fromarray(np.minimum(np.asarray(notched.getchannel("A")), np.asarray(cut))))
        atlas.paste(notched, (0, (i + 4) * 128))
    atlas.save(out / "Tabs.png")


def cover():
    c = cutout(Image.open(art / "cover.jpg"))
    c = c.resize((round(c.width * 1024 / c.height), 1024), Image.LANCZOS)
    canvas = Image.new("RGBA", (1024, 1024))
    canvas.paste(c, (0, 0))
    canvas.save(out / "Cover.png")


def holders():
    src = Image.open(art / "holders.jpg").convert("RGB")
    lum = np.asarray(src).max(axis=2)
    d = ImageDraw.Draw(src)
    for cx, cy, c in ((1000, 525, 0), (1000, 925, 16)):
        row, col = lum[cy], lum[:, cx]
        x0 = max(x for x in range(cx) if row[x] < 90) + 2
        x1 = min(x for x in range(cx, len(row)) if row[x] < 90) - 2
        y0 = max(y for y in range(cy) if col[y] < 90) + 2
        y1 = min(y for y in range(cy, len(col)) if col[y] < 90) - 2
        d.polygon([(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)], fill=(0, 0, 0))
    for name, box, width in (("HolderLarge", (0, 300, 2000, 745), 1024), ("HolderSmall", (515, 748, 1490, 1110), 512)):
        h = cutout(src.crop(box), True)
        h = h.resize((width, round(h.height * width / h.width)), Image.LANCZOS)
        canvas = Image.new("RGBA", (width, 256))
        canvas.paste(h, (0, 0))
        canvas.save(out / f"{name}.png")


def icon():
    face = Image.open(art / "cover.jpg").convert("RGB").crop((310, 540, 1210, 1440)).resize((64, 64), Image.LANCZOS)
    face.save(out / "Face.png")
    m = Image.new("L", (256, 256), 0)
    ImageDraw.Draw(m).ellipse((2, 2, 253, 253), fill=255)
    face.putalpha(m.resize((64, 64), Image.LANCZOS))
    face.save(out / "Icon.png")


for f in (slash, divider, pip, chip, inside, cover, holders, icon):
    f()
