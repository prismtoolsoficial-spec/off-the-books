"""Generates the bank-level and blood textures for OFF THE BOOKS (original, no external assets).
Run: python3 tools/gen_bank_assets.py  (writes assets/textures/*.png)"""
import os, random, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(42)
random.seed(42)


def font(sz, bold=True):
    for p in ["/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
              "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"]:
        if os.path.exists(p):
            return ImageFont.truetype(p, sz)
    return ImageFont.load_default()


# ------------------------------------------------------------------ blood --
def metaballs(size, balls):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    f = np.zeros((size, size), np.float32)
    for (cx, cy, r, sx, sy) in balls:
        dx = (x - cx) / sx
        dy = (y - cy) / sy
        f += (r * r) / (dx * dx + dy * dy + 1.0)
    return f


def blood_image(field, thresh, size, dark=0.0):
    a = np.clip((field - thresh) / (thresh * 0.25), 0.0, 1.0)
    # wet look: darker in the thick middle, brighter red at thin edges
    thick = np.clip((field - thresh) / (thresh * 3.0), 0.0, 1.0)
    noise = rng.normal(0, 1, (size, size)).astype(np.float32)
    noise = np.array(Image.fromarray(((noise * 20 + 128).clip(0, 255)).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2)), np.float32) / 255.0
    r = (0.42 - 0.22 * thick - dark + (noise - 0.5) * 0.08) * 255
    g = (0.015 + (noise - 0.5) * 0.01) * 255
    b = (0.02) * 255
    img = np.stack([np.clip(r, 0, 255), np.full_like(r, g.mean() if np.ndim(g) else g), np.full_like(r, b), a * 255], -1).astype(np.uint8)
    return Image.fromarray(img, "RGBA")


def splat(seed, size=256):
    r = np.random.default_rng(seed)
    c = size / 2
    balls = [(c, c, 26, 1.0, 1.0)]
    for _ in range(14):
        ang = r.uniform(0, math.tau)
        d = r.uniform(10, 45)
        balls.append((c + math.cos(ang) * d, c + math.sin(ang) * d, r.uniform(8, 16), 1, 1))
    # streaks + flung droplets in one dominant direction (impact spray)
    main = r.uniform(0, math.tau)
    for _ in range(22):
        ang = main + r.normal(0, 0.55)
        d = r.uniform(40, 118)
        rad = r.uniform(1.5, 6.0) * (1.2 - d / 140)
        stretch = 1.0 + r.uniform(0.3, 1.6)
        cs, sn = math.cos(ang), math.sin(ang)
        balls.append((c + cs * d, c + sn * d, rad, 1 + abs(cs) * (stretch - 1), 1 + abs(sn) * (stretch - 1)))
    for _ in range(30):
        ang = r.uniform(0, math.tau)
        d = r.uniform(30, 120)
        balls.append((c + math.cos(ang) * d, c + math.sin(ang) * d, r.uniform(0.8, 2.6), 1, 1))
    return blood_image(metaballs(size, balls), 1.0, size)


def pool(size=256):
    c = size / 2
    balls = [(c, c, 60, 1.0, 1.0)]
    r = np.random.default_rng(9)
    for _ in range(12):
        ang = r.uniform(0, math.tau)
        d = r.uniform(30, 70)
        balls.append((c + math.cos(ang) * d, c + math.sin(ang) * d, r.uniform(18, 32), 1, 1))
    return blood_image(metaballs(size, balls), 1.6, size, dark=0.08)


def drops(size=256):
    r = np.random.default_rng(3)
    balls = []
    for _ in range(26):
        balls.append((r.uniform(20, size - 20), r.uniform(20, size - 20), r.uniform(1.5, 7.5), 1, 1))
    return blood_image(metaballs(size, balls), 1.0, size)


for i in range(3):
    splat(100 + i).save(f"{OUT}/blood_splat_{i}.png")
pool().save(f"{OUT}/blood_pool.png")
drops().save(f"{OUT}/blood_drops.png")


# ------------------------------------------------------------- bank level --
def speckle(img, amt=8, n=6000):
    px = img.load(); w, h = img.size
    for _ in range(n):
        x, y = random.randrange(w), random.randrange(h); c = px[x, y]
        d = random.randint(-amt, amt); px[x, y] = tuple(max(0, min(255, v + d)) for v in c[:3])
    return img


S = 512
# Polished marble floor tiles (cream with grey veins, 2x2 tiles)
img = Image.new("RGB", (S, S), (226, 220, 206))
d = ImageDraw.Draw(img)
for i in range(2):
    for j in range(2):
        base = (228, 222, 208) if (i + j) % 2 == 0 else (196, 190, 178)
        d.rectangle([i * 256, j * 256, i * 256 + 255, j * 256 + 255], fill=base)
for _ in range(40):
    x, y = random.randrange(S), random.randrange(S)
    pts = [(x, y)]
    for k in range(18):
        x += random.randint(-14, 14); y += random.randint(4, 18)
        pts.append((x, y))
    d.line(pts, fill=(150, 146, 140), width=random.choice([1, 1, 2]))
img = img.filter(ImageFilter.GaussianBlur(1.1))
speckle(img, 6, 20000)
d = ImageDraw.Draw(img)
for k in range(3):
    d.line([(0, k * 256), (S, k * 256)], fill=(120, 112, 100), width=2)
    d.line([(k * 256, 0), (k * 256, S)], fill=(120, 112, 100), width=2)
img.save(f"{OUT}/marble.png")

# Office carpet (dark blue, fine noise)
a = (rng.normal(0, 1, (S, S)) * 10).astype(np.float32)
img = np.stack([np.clip(38 + a, 0, 255), np.clip(48 + a, 0, 255), np.clip(72 + a * 1.2, 0, 255)], -1).astype(np.uint8)
Image.fromarray(img).filter(ImageFilter.GaussianBlur(0.5)).save(f"{OUT}/carpet.png")

# Wood wall panelling (vertical boards)
img = Image.new("RGB", (S, S), (110, 72, 44))
d = ImageDraw.Draw(img)
for i in range(8):
    x0 = i * 64
    tone = random.randint(-10, 10)
    d.rectangle([x0, 0, x0 + 63, S], fill=(112 + tone, 74 + tone, 45 + tone // 2))
    for _ in range(30):
        x = x0 + random.randint(3, 60)
        d.line([(x, 0), (x + random.randint(-4, 4), S)], fill=(92 + tone, 60 + tone, 36), width=1)
    d.line([(x0, 0), (x0, S)], fill=(60, 38, 22), width=3)
img.filter(ImageFilter.GaussianBlur(0.6)).save(f"{OUT}/wood_panel.png")

# Bank logo (original): "HARBORLINE SAVINGS" with an anchor-like H mark
W, H = 1024, 256
img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.ellipse([20, 28, 220, 228], outline=(214, 180, 96, 255), width=14)
d.text((120, 128), "H", font=font(130), fill=(214, 180, 96, 255), anchor="mm")
d.text((250, 92), "HARBORLINE", font=font(104), fill=(240, 236, 226, 255), anchor="lm")
d.text((254, 190), "SAVINGS  &  TRUST   ·   EST. 1961", font=font(44, False), fill=(214, 180, 96, 255), anchor="lm")
img.save(f"{OUT}/bank_logo.png")

# Rate board poster
img = Image.new("RGB", (300, 420), (20, 34, 52))
d = ImageDraw.Draw(img)
d.text((150, 40), "TODAY'S RATES", font=font(30), fill=(214, 180, 96), anchor="mm")
rows = [("SAVINGS", "2.10%"), ("12-MO CD", "4.35%"), ("24-MO CD", "4.05%"), ("AUTO LOAN", "6.49%"), ("MORTGAGE", "6.875%")]
for i, (k, v) in enumerate(rows):
    y = 100 + i * 60
    d.text((24, y), k, font=font(22, False), fill=(230, 230, 230), anchor="lm")
    d.text((276, y), v, font=font(26), fill=(120, 220, 160), anchor="rm")
    d.line([(20, y + 28), (280, y + 28)], fill=(60, 80, 100), width=1)
img.save(f"{OUT}/poster_rates.png")

# Vault door face (radial brushed steel with bolts)
S2 = 512
y, x = np.mgrid[0:S2, 0:S2].astype(np.float32)
cx = cy = S2 / 2
rr = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
ang = np.arctan2(y - cy, x - cx)
brushed = 150 + 25 * np.sin(rr * 0.9) * 0.3 + rng.normal(0, 6, (S2, S2))
ring = ((rr > 210) & (rr < 236)) * -40 + ((rr > 120) & (rr < 128)) * -50
v = np.clip(brushed + ring, 0, 255)
img = Image.fromarray(np.stack([v, v * 1.01, v * 1.03], -1).clip(0, 255).astype(np.uint8))
d = ImageDraw.Draw(img)
for k in range(16):
    a2 = k / 16 * math.tau
    px, py = cx + math.cos(a2) * 180, cy + math.sin(a2) * 180
    d.ellipse([px - 9, py - 9, px + 9, py + 9], fill=(90, 92, 96), outline=(200, 200, 205))
d.text((cx, cy + 70), "MERIDIAN VAULT CO.", font=font(22), fill=(60, 60, 64), anchor="mm")
img.save(f"{OUT}/vault_face.png")

# Sign: STAFF ONLY / VAULT
for name, text, col in [("sign_vault", "VAULT\nAUTHORIZED ONLY", (160, 30, 30)), ("sign_security", "SECURITY", (30, 50, 90))]:
    img = Image.new("RGB", (320, 160), col)
    d = ImageDraw.Draw(img)
    d.multiline_text((160, 80), text, font=font(34), fill=(240, 240, 240), anchor="mm", align="center", spacing=6)
    img.save(f"{OUT}/{name}.png")
print("ok")
