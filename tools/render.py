"""Draws a GuildBankshui window from tools/snapshot.lua's JSON with the game's own art.

Textures come from the client's extracted MPQs (Data_Unpacked) and the addon's Images folder, fonts from the
Friz Quadrata / Arial Narrow files Turtle uses. Pillow reads BLP.

    python tools/render.py <snapshot.json> <background.png> <out.png> [--crop]
"""
import json
import os
import re
import sys
from functools import lru_cache

from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.dirname(HERE)
ADDONS = os.path.dirname(ADDON)
GAME = os.path.dirname(os.path.dirname(ADDONS))
MPQS = os.path.join(GAME, "Data_Unpacked", "mpqeditor_en", "Win32", "Work")
FONT_DIR = os.path.join(ADDONS, "dialogUI", "src", "assets", "font")

# later archives win, like the client's patch order
MPQ_ORDER = ["interface.MPQ extracted", "patch.MPQ extracted", "patch-4.MPQ extracted", "patch-9.mpq extracted"]


def build_index():
    index = {}
    for mpq in MPQ_ORDER:
        root = os.path.join(MPQS, mpq)
        for dirpath, _, files in os.walk(root):
            for name in files:
                if name.lower().endswith((".blp", ".tga")):
                    full = os.path.join(dirpath, name)
                    key = os.path.relpath(full, root).replace("\\", "/").lower().rsplit(".", 1)[0]
                    index[key] = full
    images = os.path.join(ADDON, "Images")
    for name in os.listdir(images):
        index["interface/addons/guildbankshui/images/" + name.lower().rsplit(".", 1)[0]] = os.path.join(images, name)
    return index


INDEX = build_index()
missing = set()


@lru_cache(maxsize=None)
def load_texture(path):
    key = path.replace("\\", "/").lower()
    key = re.sub(r"\.(blp|tga)$", "", key)
    file = INDEX.get(key)
    if not file:
        missing.add(path)
        return None
    return Image.open(file).convert("RGBA")


FONTS = {
    "friz": os.path.join(FONT_DIR, "frizqt__.ttf"),
    "arialn": os.path.join(FONT_DIR, "ARIALN.ttf"),
}

# font, size, default color, outline
TEMPLATES = {
    "GameFontNormal": ("friz", 12, (1, 0.82, 0), False),
    "GameFontNormalSmall": ("friz", 10, (1, 0.82, 0), False),
    "GameFontHighlightSmall": ("friz", 10, (1, 1, 1), False),
    "GameFontDisable": ("friz", 12, (0.5, 0.5, 0.5), False),
    "GameFontDisableSmall": ("friz", 10, (0.5, 0.5, 0.5), False),
    "NumberFontNormal": ("arialn", 14, (1, 1, 1), True),
}


class Canvas:
    def __init__(self, background, screen):
        self.img = background.convert("RGBA")
        self.scale = self.img.height / screen[1]
        self.screen_h = screen[1]

    def box(self, rect):
        left, bottom, right, top = rect
        s = self.scale
        return (round(left * s), round((self.screen_h - top) * s), round(right * s), round((self.screen_h - bottom) * s))

    def paste(self, tile, x, y, additive=False):
        if tile.width <= 0 or tile.height <= 0:
            return
        if additive:
            region = self.img.crop((x, y, x + tile.width, y + tile.height))
            a = tile.getchannel("A")
            rgb = Image.merge("RGB", [ImageChops.multiply(c, a) for c in tile.split()[:3]])
            summed = ImageChops.add(region.convert("RGB"), rgb)
            summed.putalpha(region.getchannel("A"))
            self.img.paste(summed, (x, y))
        else:
            self.img.alpha_composite(tile, (x, y))


def tint(img, color, alpha=1.0):
    r, g, b = color[0], color[1], color[2]
    a = (color[3] if len(color) > 3 else 1) * alpha
    channels = img.split()
    out = [channels[0].point(lambda v: v * r), channels[1].point(lambda v: v * g), channels[2].point(lambda v: v * b),
           channels[3].point(lambda v: v * a)]
    return Image.merge("RGBA", out)


def draw_texture(canvas, item):
    x0, y0, x1, y1 = canvas.box(item["rect"])
    w, h = x1 - x0, y1 - y0
    if w <= 0 or h <= 0:
        return
    if item.get("color"):
        c = item["color"]
        tile = Image.new("RGBA", (w, h), tuple(int(v * 255) for v in c[:3]) + (int(c[3] * 255 * item["alpha"]),))
        canvas.paste(tile, x0, y0)
        return
    tex = load_texture(item["texture"])
    if tex is None:
        return
    if item.get("texCoord"):
        l, r, t, b = item["texCoord"]
        tex = tex.crop((round(l * tex.width), round(t * tex.height), round(r * tex.width), round(b * tex.height)))
    tex = tex.resize((w, h), Image.LANCZOS)
    if item.get("desaturated"):
        gray = ImageOps.grayscale(tex.convert("RGB"))
        tex = Image.merge("RGBA", (gray, gray, gray, tex.getchannel("A")))
    tex = tint(tex, item.get("vertex") or (1, 1, 1, 1), item["alpha"])
    canvas.paste(tex, x0, y0, additive=item.get("blend") == "ADD")


def draw_backdrop(canvas, item):
    x0, y0, x1, y1 = canvas.box(item["rect"])
    s = canvas.scale
    bd = item["backdrop"]
    inset = round((bd.get("inset") or 0) * s)
    alpha = item["alpha"]
    if bd.get("bgFile") and item.get("bg"):
        c = item["bg"]
        fill = Image.new("RGBA", (max(1, x1 - x0 - 2 * inset), max(1, y1 - y0 - 2 * inset)),
                         tuple(int(v * 255) for v in c[:3]) + (int(c[3] * 255 * alpha),))
        canvas.paste(fill, x0 + inset, y0 + inset)
    edge = bd.get("edgeFile")
    if not edge:
        return
    border = item.get("border") or (1, 1, 1, 1)
    size = max(1, round((bd.get("edgeSize") or 16) * s))
    if "white8x8" in edge.lower():
        layer = Image.new("RGBA", canvas.img.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).rectangle((x0, y0, x1 - 1, y1 - 1), outline=tuple(int(v * 255) for v in border[:3]) + (int(border[3] * 255 * alpha),), width=size)
        canvas.img.alpha_composite(layer)
        return
    tex = load_texture(edge)
    if tex is None:
        return
    seg = tex.width // 8
    pieces = [tex.crop((i * seg, 0, (i + 1) * seg, tex.height)).resize((size, size), Image.LANCZOS) for i in range(8)]
    pieces = [tint(p, border, alpha) for p in pieces]
    left, right, top, bottom, tl, tr, bl, br = pieces
    # top and bottom edges are stored as vertical strips
    top = top.transpose(Image.ROTATE_270)
    bottom = bottom.transpose(Image.ROTATE_270)
    w, h = x1 - x0, y1 - y0
    for y in range(y0 + size, y1 - size, size):
        hh = min(size, y1 - size - y)
        canvas.paste(left.crop((0, 0, size, hh)), x0, y)
        canvas.paste(right.crop((0, 0, size, hh)), x1 - size, y)
    for x in range(x0 + size, x1 - size, size):
        ww = min(size, x1 - size - x)
        canvas.paste(top.crop((0, 0, ww, size)), x, y0)
        canvas.paste(bottom.crop((0, 0, ww, size)), x, y1 - size)
    canvas.paste(tl, x0, y0)
    canvas.paste(tr, x1 - size, y0)
    canvas.paste(bl, x0, y1 - size)
    canvas.paste(br, x1 - size, y1 - size)


def parse_colored(text, default):
    """Split '|cffRRGGBB...|r' markup into (text, rgb) runs."""
    runs, color = [], default
    pos = 0
    for m in re.finditer(r"\|c[0-9a-fA-F]{2}([0-9a-fA-F]{6})|\|r", text):
        if m.start() > pos:
            runs.append((text[pos:m.start()], color))
        if m.group(0) == "|r":
            color = default
        else:
            hexrgb = m.group(1)
            color = tuple(int(hexrgb[i:i + 2], 16) / 255 for i in (0, 2, 4))
        pos = m.end()
    if pos < len(text):
        runs.append((text[pos:], color))
    return runs


@lru_cache(maxsize=None)
def font(name, size):
    return ImageFont.truetype(FONTS[name], size)


def draw_text(canvas, rect, text, template, color=None, justify=None, alpha=1.0, clip=False):
    name, size, default, outline = TEMPLATES.get(template, TEMPLATES["GameFontHighlightSmall"])
    if color:
        default = tuple(color[:3])
        alpha *= color[3] if len(color) > 3 else 1
    f = font(name, round(size * canvas.scale))
    runs = parse_colored(text, default)
    x0, y0, x1, y1 = canvas.box(rect)
    if clip:
        # a FontString with a fixed width cuts off what doesn't fit, like the game
        kept, used = [], 0
        for run, c in runs:
            while run and used + f.getlength(run) > x1 - x0:
                run = run[:-1]
            if run:
                kept.append((run, c))
                used += f.getlength(run)
        runs = kept
    total = sum(f.getlength(t) for t, _ in runs)
    if justify == "RIGHT":
        x = x1 - total
    elif justify == "CENTER":
        x = (x0 + x1 - total) / 2
    else:
        x = x0
    ascent, descent = f.getmetrics()
    y = (y0 + y1) / 2 - (ascent + descent) / 2
    layer = Image.new("RGBA", canvas.img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    a = int(255 * alpha)
    for run, c in runs:
        fill = tuple(int(v * 255) for v in c) + (a,)
        if outline:
            d.text((x, y), run, font=f, fill=fill, stroke_width=max(1, round(canvas.scale)), stroke_fill=(0, 0, 0, a))
        else:
            d.text((x + round(canvas.scale), y + round(canvas.scale)), run, font=f, fill=(0, 0, 0, a))
            d.text((x, y), run, font=f, fill=fill)
        x += f.getlength(run)
    canvas.img.alpha_composite(layer)


def draw_money(canvas, item):
    money = item.get("money") or 0
    gold, silver, copper = money // 10000, (money // 100) % 100, money % 100
    x0, y0, x1, y1 = canvas.box(item["rect"])
    s = canvas.scale
    f = font("friz", round(10 * s))
    icon_size = round(13 * s)
    x = x1 - round(12 * s)
    coins = load_texture("Interface\\MoneyFrame\\UI-MoneyIcons")
    for value, column in ((copper, 2), (silver, 1), (gold, 0)):
        x -= icon_size
        if coins is not None:
            q = coins.width // 4
            icon = coins.crop((column * q, 0, (column + 1) * q, coins.height)).resize((icon_size, icon_size), Image.LANCZOS)
            canvas.paste(icon, round(x), y0 + (y1 - y0 - icon_size) // 2)
        text = str(value)
        x -= f.getlength(text) + round(2 * s)
        layer = Image.new("RGBA", canvas.img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        ty = (y0 + y1) / 2 - sum(f.getmetrics()) / 2
        d.text((x + round(s), ty + round(s)), text, font=f, fill=(0, 0, 0, 255))
        d.text((x, ty), text, font=f, fill=(255, 255, 255, 255))
        canvas.img.alpha_composite(layer)
        x -= round(6 * s)


def draw_panel_button(canvas, item):
    x0, y0, x1, y1 = canvas.box(item["rect"])
    tex = load_texture("Interface\\Buttons\\UI-Panel-Button-Up")
    if tex is not None:
        tex = tex.crop((0, 0, round(0.625 * tex.width), round(0.6875 * tex.height)))
        cap = tex.width // 8
        h = y1 - y0
        capw = max(1, round(cap * h / tex.height))
        left = tex.crop((0, 0, cap, tex.height)).resize((capw, h), Image.LANCZOS)
        right = tex.crop((tex.width - cap, 0, tex.width, tex.height)).resize((capw, h), Image.LANCZOS)
        mid = tex.crop((cap, 0, tex.width - cap, tex.height)).resize((max(1, x1 - x0 - 2 * capw), h), Image.LANCZOS)
        canvas.paste(left, x0, y0)
        canvas.paste(mid, x0 + capw, y0)
        canvas.paste(right, x1 - capw, y0)
    if item.get("text"):
        draw_text(canvas, item["rect"], item["text"], "GameFontNormalSmall", justify="CENTER")


def main():
    snap_path, bg_path, out_path = sys.argv[1:4]
    crop = "--crop" in sys.argv
    snap = json.load(open(snap_path, encoding="utf-8"))
    canvas = Canvas(Image.open(bg_path), snap["screen"])

    items = sorted(snap["items"], key=lambda e: (e["level"], e["layer"], e["index"]))
    for item in items:
        kind = item["kind"]
        if kind == "Texture":
            draw_texture(canvas, item)
        elif kind == "FontString":
            draw_text(canvas, item["rect"], item["text"], item.get("template"), item.get("textColor"),
                      item.get("justifyH"), item["alpha"], clip=item.get("fixedWidth"))
        else:
            if item.get("backdrop"):
                draw_backdrop(canvas, item)
            if "money" in item:
                draw_money(canvas, item)
            if item.get("panelButton"):
                draw_panel_button(canvas, item)

    img = canvas.img.convert("RGB")
    if crop:
        frames = [e for e in snap["items"] if e.get("backdrop") and e["level"] == min(i["level"] for i in snap["items"])]
        x0, y0, x1, y1 = canvas.box(frames[0]["rect"])
        m = round(40 * canvas.scale)
        img = img.crop((max(0, x0 - m), max(0, y0 - m), min(img.width, x1 + m), min(img.height, y1 + m)))
    img.save(out_path)
    print("saved", out_path, img.size)
    if missing:
        print("missing textures:", ", ".join(sorted(missing)))


if __name__ == "__main__":
    main()
