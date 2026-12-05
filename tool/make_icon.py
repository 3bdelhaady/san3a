"""Draws the launcher icon: a crossed wrench and screwdriver, flat, white on
black. Writes assets/icon/icon.png (full icon) and icon_foreground.png
(transparent, sized for the Android adaptive icon).
Run: python3 tool/make_icon.py   (needs Pillow)"""
from PIL import Image, ImageDraw, ImageFilter

S = 2048          # draw large, then shrink for smooth edges
K = S / 1024


def u(v):
    return int(round(v * K))


def wrench():
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    cx = 512
    # handle
    d.rounded_rectangle([u(cx - 38), u(250), u(cx + 38), u(905)], u(38), fill=255)
    # round head with an open jaw
    d.ellipse([u(cx - 150), u(110), u(cx + 150), u(410)], fill=255)
    d.rectangle([u(cx - 62), u(60), u(cx + 62), u(265)], fill=0)
    # round the jaw corners
    return m


def screwdriver():
    m = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(m)
    cx = 512
    # handle
    d.rounded_rectangle([u(cx - 78), u(640), u(cx + 78), u(925)], u(52), fill=255)
    # collar
    d.rectangle([u(cx - 46), u(600), u(cx + 46), u(650)], fill=255)
    # shaft
    d.rectangle([u(cx - 22), u(250), u(cx + 22), u(610)], fill=255)
    # flat tip
    d.polygon([(u(cx - 22), u(250)), (u(cx + 22), u(250)),
               (u(cx + 40), u(130)), (u(cx - 40), u(130))], fill=255)
    return m


def glyph():
    """White tools on transparent, crossed, with a gap where they overlap."""
    w = wrench().rotate(45, resample=Image.BICUBIC, center=(S // 2, S // 2))
    s = screwdriver().rotate(-45, resample=Image.BICUBIC, center=(S // 2, S // 2))
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    white = Image.new("RGBA", (S, S), (255, 255, 255, 255))
    out.paste(white, mask=w)
    # cut a black gap around the screwdriver so the crossing reads clearly
    # (blur then threshold grows the shape; much faster than a max filter)
    gap = s.filter(ImageFilter.GaussianBlur(u(11))).point(lambda v: 255 if v > 12 else 0)
    out.paste(Image.new("RGBA", (S, S), (0, 0, 0, 255)), mask=gap)
    out.paste(white, mask=s)
    return out


def centered(g, share):
    """The art scaled so its longest side is `share` of the canvas, centered."""
    art = g.crop(g.getbbox())
    ratio = S * share / max(art.size)
    art = art.resize((int(art.width * ratio), int(art.height * ratio)), Image.LANCZOS)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.alpha_composite(art, ((S - art.width) // 2, (S - art.height) // 2))
    return out


def main():
    g = glyph()
    full = Image.new("RGBA", (S, S), (0, 0, 0, 255))
    full.alpha_composite(centered(g, 0.74))
    full.resize((1024, 1024), Image.LANCZOS).convert("RGB").save("assets/icon/icon.png")
    # adaptive foreground: flutter_launcher_icons insets it by 16%, so the art fills the canvas and lands inside the 66% safe zone
    fg = centered(g, 0.90)
    fg.resize((1024, 1024), Image.LANCZOS).save("assets/icon/icon_foreground.png")


main()
