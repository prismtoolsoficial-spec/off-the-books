"""Generates the original textures used by OFF THE BOOKS (no external assets).
Run: python3 tools/gen_textures.py  (writes assets/textures/*.png)"""
import os, random
from PIL import Image, ImageDraw, ImageFilter, ImageFont
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
os.makedirs(OUT, exist_ok=True)
random.seed(7)
def font(sz, bold=True):
    for p in ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
              "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"]:
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
def speckle(img, amt=8, n=6000):
    px = img.load(); w, h = img.size
    for _ in range(n):
        x, y = random.randrange(w), random.randrange(h); c = px[x, y]
        d = random.randint(-amt, amt); px[x, y] = tuple(max(0, min(255, v + d)) for v in c[:3])
    return img

# Vinyl floor tiles (2x2 tiles per texture, off-white with grey alternating)
S = 512; img = Image.new("RGB", (S, S)); d = ImageDraw.Draw(img)
for i in range(2):
    for j in range(2):
        c = (214, 210, 200) if (i + j) % 2 == 0 else (168, 172, 170)
        d.rectangle([i * 256, j * 256, i * 256 + 255, j * 256 + 255], fill=c)
speckle(img, 10, 30000); d = ImageDraw.Draw(img)
for k in range(3): d.line([(0, k * 256), (S, k * 256)], fill=(120, 120, 118), width=3); d.line([(k * 256, 0), (k * 256, S)], fill=(120, 120, 118), width=3)
img.filter(ImageFilter.GaussianBlur(0.6)).save(f"{OUT}/floor_tile.png")
# Ceiling tile
img = Image.new("RGB", (S, S), (222, 222, 216)); speckle(img, 14, 40000); d = ImageDraw.Draw(img)
d.rectangle([0, 0, S - 1, S - 1], outline=(150, 150, 148), width=6)
img.filter(ImageFilter.GaussianBlur(0.8)).save(f"{OUT}/ceiling_tile.png")
# Brick
img = Image.new("RGB", (S, S), (90, 86, 80)); d = ImageDraw.Draw(img)
bh, bw = 32, 96
for row in range(S // bh):
    off = (row % 2) * bw // 2
    for col in range(-1, S // bw + 1):
        x = col * bw + off; base = random.randint(-14, 14)
        c = (128 + base, 62 + base // 2, 48 + base // 2)
        d.rectangle([x + 3, row * bh + 3, x + bw - 3, row * bh + bh - 3], fill=c)
speckle(img, 12, 40000); img.filter(ImageFilter.GaussianBlur(0.7)).save(f"{OUT}/brick.png")
# Asphalt
img = Image.new("RGB", (S, S), (46, 47, 50)); speckle(img, 22, 120000)
img.filter(ImageFilter.GaussianBlur(0.5)).save(f"{OUT}/asphalt.png")
# Concrete sidewalk slab
img = Image.new("RGB", (S, S), (140, 138, 132)); speckle(img, 16, 90000); d = ImageDraw.Draw(img)
d.line([(0, 0), (S, 0)], fill=(95, 95, 92), width=5); d.line([(0, 0), (0, S)], fill=(95, 95, 92), width=5)
img.filter(ImageFilter.GaussianBlur(0.9)).save(f"{OUT}/concrete.png")
# Wall paint (subtle) + wainscot stripe handled in engine
img = Image.new("RGB", (256, 256), (232, 228, 214)); speckle(img, 5, 12000)
img.filter(ImageFilter.GaussianBlur(1.2)).save(f"{OUT}/wall_paint.png")
# Product label atlas: 4x4 cells, each 128x128, original fictional brands
brands = ["CRUNCHOS", "FIZZ UP", "MOOVE", "BOLT", "SUNNY O's", "NACHO KING", "GOLD BEAN", "PURE H2O",
          "ZAPPZ", "MAPLE JOE", "CHOC-A-LOT", "RED ROCKET", "SALTY SAM", "KIWI KICK", "DR. BUBBLE", "LUCKY 7"]
cols = [(214, 58, 40), (40, 150, 70), (240, 240, 235), (30, 40, 60), (250, 200, 30), (230, 120, 20), (120, 70, 40), (60, 150, 220),
        (150, 40, 160), (190, 120, 60), (90, 50, 30), (200, 30, 50), (40, 90, 170), (120, 190, 40), (130, 20, 30), (20, 20, 20)]
atlas = Image.new("RGB", (512, 512)); d = ImageDraw.Draw(atlas); f = font(17); fs = font(11, False)
for i, (b, c) in enumerate(zip(brands, cols)):
    x, y = (i % 4) * 128, (i // 4) * 128
    d.rectangle([x, y, x + 127, y + 127], fill=c)
    acc = tuple(255 - v for v in c)
    d.rectangle([x, y + 40, x + 127, y + 84], fill=acc if sum(c) < 300 else (30, 30, 30))
    tc = c if sum(c) < 300 else (250, 250, 250)
    tw = d.textlength(b, font=f); d.text((x + 64 - tw / 2, y + 52), b, fill=tc, font=f)
    d.ellipse([x + 44, y + 92, x + 84, y + 122], outline=acc, width=3)
    d.text((x + 6, y + 8), "NET WT 12oz" if i % 2 else "NEW!", fill=acc, font=fs)
atlas.save(f"{OUT}/products_atlas.png")
# Posters
def poster(name, bg, lines, fg=(255, 255, 255), w=256, h=384):
    im = Image.new("RGB", (w, h), bg); dd = ImageDraw.Draw(im)
    dd.rectangle([8, 8, w - 9, h - 9], outline=fg, width=4); y = 40
    for txt, sz in lines:
        ff = font(sz); tw = dd.textlength(txt, font=ff); dd.text(((w - tw) / 2, y), txt, fill=fg, font=ff); y += sz + 18
    im.save(f"{OUT}/{name}.png")
poster("poster_sale", (200, 30, 40), [("HOT", 64), ("DEAL", 64), ("2 FOR", 40), ("$5", 90)])
poster("poster_coffee", (40, 28, 22), [("FRESH", 40), ("COFFEE", 46), ("ANY SIZE", 26), ("$1.29", 70), ("24/7", 40)], (240, 200, 120))
poster("poster_lotto", (20, 60, 140), [("LUCKY", 46), ("STAR", 56), ("LOTTO", 46), ("PLAY", 28), ("TODAY", 28)], (255, 220, 40))
poster("poster_ice", (30, 140, 200), [("ICE", 80), ("COLD", 46), ("DRINKS", 46), ("INSIDE", 30)])
poster("sign_staff", (245, 245, 240), [("STAFF", 50), ("ONLY", 50), ("", 10), ("NO", 30), ("ENTRY", 30)], (180, 20, 20), 256, 320)
poster("sign_hours", (20, 20, 22), [("OPEN", 60), ("24", 90), ("HOURS", 40)], (60, 230, 120), 256, 320)
print(sorted(os.listdir(OUT)))
