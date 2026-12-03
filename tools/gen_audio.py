"""Generates every sound effect used by OFF THE BOOKS procedurally.
All audio is original, synthesized from scratch (no samples) -> no licensing issues.
Run: python3 tools/gen_audio.py   (writes assets/audio/*.wav)"""
import numpy as np, wave, os
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1234)

def t(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def env(n, a, d_):  # attack then exp decay
    x = np.arange(n) / SR
    e = np.minimum(1.0, x / max(a, 1e-4)) * np.exp(-x / d_)
    return e
def fft_filter(x, lo=0, hi=SR / 2):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    X[(f < lo) | (f > hi)] = 0
    return np.fft.irfft(X, len(x))
def tone(freq, d, kind="sine"):
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(freq, (int(SR * d),)) / SR)
    if kind == "sine": return np.sin(ph)
    if kind == "square": return np.sign(np.sin(ph))
    if kind == "saw": return 2 * ((ph / (2 * np.pi)) % 1) - 1
def mix(*parts):
    n = max(len(p) for p in parts); o = np.zeros(n)
    for p in parts: o[:len(p)] += p
    return o
def place(base, part, at):
    i = int(at * SR); n = min(len(part), len(base) - i)
    if n > 0: base[i:i + n] += part[:n]
    return base
def reverb(x, amt=0.3, d=0.6):
    tail = noise(d) * env(int(SR * d), 0.001, d / 4)
    tail = fft_filter(tail, 200, 5000)
    y = np.convolve(x, tail)[:len(x) + int(SR * d)] * amt / max(1, np.abs(tail).sum() / 50)
    return mix(x, y)
def save(name, x, vol=0.9, loop_fade=False):
    x = np.asarray(x, dtype=np.float64)
    if loop_fade:
        f = int(SR * 0.02); x[:f] *= np.linspace(0, 1, f) ** 0.5; x[-f:] *= np.linspace(1, 0, f) ** 0.5
    else:
        f = min(len(x) // 4, int(SR * 0.01)); x[-f:] *= np.linspace(1, 0, f)
    m = np.abs(x).max() or 1
    x = (x / m * vol * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(x.tobytes())

# --- weapon -------------------------------------------------------------
d = 0.9
crack = fft_filter(noise(d), 300, 9000) * env(int(SR * d), 0.0005, 0.03)
thump = tone(np.linspace(140, 45, int(SR * d)), d) * env(int(SR * d), 0.001, 0.08)
tail = fft_filter(noise(d), 100, 1800) * env(int(SR * d), 0.01, 0.25) * 0.35
save("gunshot", np.tanh(1.8 * mix(crack, thump * 1.2, tail)), 0.95)
save("dry_fire", fft_filter(noise(0.08), 1500, 8000) * env(int(SR * .08), 0.0005, 0.008))
r = np.zeros(int(SR * 0.9))
click = fft_filter(noise(0.06), 1200, 7000) * env(int(SR * .06), 0.0005, 0.01)
slide = fft_filter(noise(0.18), 800, 5000) * env(int(SR * .18), 0.02, 0.05)
place(r, click * 0.7, 0.05); place(r, click, 0.35); place(r, slide * 0.6, 0.6); place(r, click, 0.75)
save("reload", r, 0.6)
for i, (lo, hi) in enumerate([(200, 3000), (400, 6000), (150, 2000)]):
    imp = fft_filter(noise(0.25), lo, hi) * env(int(SR * .25), 0.0005, 0.03 + i * 0.01)
    save("impact_%d" % i, imp, 0.7)
ric = tone(np.linspace(3200, 1400, int(SR * .35)), .35) * env(int(SR * .35), 0.001, 0.09)
save("ricochet", mix(ric * 0.4, fft_filter(noise(.05), 800, 6000) * env(int(SR * .05), .0005, .01)), 0.6)

# --- footsteps ----------------------------------------------------------
for i in range(4):
    d = 0.16
    heel = fft_filter(noise(d), 60, 900 + i * 120) * env(int(SR * d), 0.002, 0.022)
    scuff = fft_filter(noise(d), 1500, 5000) * env(int(SR * d), 0.01, 0.02) * 0.15
    save("step_tile_%d" % i, mix(heel, scuff), 0.5)
    out = fft_filter(noise(d), 300, 4000) * env(int(SR * d), 0.004, 0.03)
    save("step_concrete_%d" % i, out, 0.45)

# --- doors / props ------------------------------------------------------
d = 0.7
creak_f = 380 + 60 * np.sin(2 * np.pi * 3.3 * t(d)) + rng.normal(0, 8, int(SR * d))
creak = fft_filter(tone(creak_f, d, "saw"), 300, 2500) * env(int(SR * d), 0.08, 0.35) * 0.35
latch = fft_filter(noise(.05), 1500, 6000) * env(int(SR * .05), .0005, .01)
save("door_open", place(np.concatenate([np.zeros(int(SR * 0.05)), creak]), latch, 0.0), 0.55)
thud = fft_filter(noise(.4), 40, 500) * env(int(SR * .4), 0.001, 0.07)
save("door_close", place(mix(thud), latch, 0.01), 0.7)
save("pickup", fft_filter(noise(.15), 800, 5000) * env(int(SR * .15), 0.01, 0.03), 0.4)
save("drop_thud", fft_filter(noise(.3), 50, 1200) * env(int(SR * .3), 0.001, 0.05), 0.6)
save("can_hit", mix(tone(1900, .3) * env(int(SR * .3), .0005, .04) * .4, tone(2730, .3) * env(int(SR * .3), .0005, .03) * .3,
                     fft_filter(noise(.1), 2000, 8000) * env(int(SR * .1), .0005, .008)), 0.45)
g = np.zeros(int(SR * 1.2))
for k in range(40):
    f0 = rng.uniform(2500, 7500); dd = rng.uniform(0.05, 0.25)
    place(g, tone(f0, dd) * env(int(SR * dd), .0005, dd / 4) * rng.uniform(.2, .6), rng.uniform(0, 0.6) ** 2)
g = mix(g, fft_filter(noise(.5), 2000, 9000) * env(int(SR * .5), 0.0005, 0.08))
save("glass_break", g, 0.75)
bell = mix(tone(2093, 1.0) * env(int(SR), .001, .25), tone(2637, 1.0) * env(int(SR), .001, .2) * .7, tone(3136, 1.) * env(int(SR), .001, .15) * .4)
drawer = fft_filter(noise(.35), 200, 2500) * env(int(SR * .35), 0.05, 0.1)
save("register_open", place(place(np.zeros(int(SR * 1.2)), drawer * .6, 0), bell * .8, 0.25), 0.6)
c = np.zeros(int(SR * .5))
for k in range(6): place(c, fft_filter(noise(.06), 2000, 8000) * env(int(SR * .06), .003, .015), k * 0.05 + rng.uniform(0, .02))
save("cash", c, 0.45)
clunk = mix(fft_filter(noise(.5), 60, 900) * env(int(SR * .5), .001, .08), tone(220, .5) * env(int(SR * .5), .001, .12) * .5, tone(331, .5) * env(int(SR * .5), .001, .1) * .3)
hinge = fft_filter(tone(260 + 40 * np.sin(2 * np.pi * 2 * t(1.0)), 1.0, "saw"), 200, 1800) * env(int(SR), .1, .4) * .3
save("safe_open", place(place(np.zeros(int(SR * 1.6)), clunk, 0), hinge, 0.45), 0.7)
save("key_pickup", mix(tone(3400, .25) * env(int(SR * .25), .0005, .03), tone(4300, .25) * env(int(SR * .25), .0005, .02)), 0.35)
save("bag_zip", fft_filter(noise(.45), 1500, 7000) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 38 * t(.45)))) * env(int(SR * .45), .02, .2), 0.4)
save("mask_on", fft_filter(noise(.5), 300, 3000) * env(int(SR * .5), .08, .12) * (1 + .5 * np.sin(2 * np.pi * 9 * t(.5))), 0.5)
save("body_fall", mix(fft_filter(noise(.6), 40, 700) * env(int(SR * .6), 0.002, 0.09), fft_filter(noise(.6), 200, 2500) * env(int(SR * .6), 0.08, 0.05) * .3), 0.7)
vd = mix(fft_filter(noise(.5), 40, 600) * env(int(SR * .5), .001, .06), latch)
save("van_door", vd, 0.7)
d = 2.5
rpm = np.linspace(35, 70, int(SR * d))
eng = fft_filter(tone(rpm, d, "saw") + 0.5 * tone(rpm * 2, d, "square") * 0.3 + noise(d) * 0.3, 30, 1200) * np.minimum(1, t(d) / 0.3)
save("van_start", eng * np.minimum(1, (d - t(d)) / 0.5), 0.8)

# --- loops --------------------------------------------------------------
d = 4.0
ph = np.arange(int(SR * d)) / SR
alarm = np.where((ph % 0.8) < 0.4, np.sign(np.sin(2 * np.pi * 950 * ph)), np.sign(np.sin(2 * np.pi * 700 * ph)))
save("alarm_loop", fft_filter(alarm, 300, 4000), 0.5, loop_fade=True)
f = 900 + 400 * np.sin(2 * np.pi * 0.5 * ph)
save("siren_loop", fft_filter(tone(f, d, "saw"), 300, 3000), 0.6, loop_fade=True)
d = 8.0
hum = tone(60, d) * 0.5 + tone(120, d) * 0.35 + tone(180, d) * 0.1
buzz = fft_filter(tone(120, d, "square"), 2000, 6000) * 0.02
air = fft_filter(noise(d), 80, 1200) * 0.18
save("ambient_store", mix(hum, buzz, air), 0.35, loop_fade=True)
night = fft_filter(noise(d), 60, 600) * 0.5 + fft_filter(noise(d), 2000, 6000) * 0.03
for k in range(8):  # distant crickets
    place(night, tone(4400, .05) * env(int(SR * .05), .005, .01) * .1, rng.uniform(0, d - .1))
save("ambient_street", night, 0.3, loop_fade=True)
# muzak: soft electric-piano chord loop (original progression)
bpm = 92; beat = 60 / bpm; d = beat * 16
mz = np.zeros(int(SR * d) + SR)
chords = [[57, 60, 64, 67], [53, 57, 60, 64], [55, 59, 62, 65], [52, 55, 59, 62]]
for ci, ch in enumerate(chords):
    for b in range(4):
        st = (ci * 4 + b) * beat
        for nt in ch:
            fq = 440 * 2 ** ((nt - 69) / 12); dd = beat * 0.95
            v = (tone(fq, dd) + 0.3 * tone(fq * 2, dd) + 0.1 * tone(fq * 3, dd)) * env(int(SR * dd), 0.01, 0.35)
            place(mz, v * (0.6 if b else 1.0), st)
        bass = 440 * 2 ** ((ch[0] - 12 - 69) / 12)
        if b % 2 == 0: place(mz, tone(bass, beat) * env(int(SR * beat), .01, .3) * 1.2, st)
mel = [72, 0, 71, 69, 67, 0, 69, 71, 72, 74, 0, 72, 71, 0, 67, 0]
for i, nt in enumerate(mel):
    if nt: place(mz, tone(440 * 2 ** ((nt - 69) / 12), beat * .8) * env(int(SR * beat * .8), .005, .25) * .5, i * beat)
save("muzak_loop", mz[:int(SR * d)], 0.5, loop_fade=True)

# --- NPC vocal reactions (simple formant synthesis, no words) ----------
def voice(pitch_from, pitch_to, d, formants, breath=0.15):
    n = int(SR * d); p = np.linspace(pitch_from, pitch_to, n) * (1 + 0.02 * np.sin(2 * np.pi * 5.5 * t(d)))
    src = tone(p, d, "saw") + noise(d) * breath
    out = np.zeros(n)
    for f, bw, g in formants: out += fft_filter(src, f - bw, f + bw) * g
    return out * env(n, 0.03, d / 2.5)
A = [(800, 120, 1.0), (1200, 150, 0.6), (2600, 200, 0.25)]
E = [(500, 100, 1.0), (1800, 150, 0.5), (2600, 200, 0.25)]
O = [(500, 100, 1.0), (900, 120, 0.6), (2500, 200, 0.2)]
save("npc_gasp_m", voice(140, 190, 0.45, A, 0.6), 0.6)
save("npc_gasp_f", voice(230, 330, 0.45, A, 0.6), 0.6)
save("npc_scream_m", voice(180, 260, 0.9, A, 0.25), 0.7)
save("npc_scream_f", voice(320, 470, 0.9, E, 0.25), 0.7)
save("npc_plead_m", mix(voice(150, 120, 0.35, O), place(np.zeros(int(SR * .8)), voice(160, 125, 0.4, A), 0.4)), 0.55)
save("npc_plead_f", mix(voice(250, 210, 0.35, O), place(np.zeros(int(SR * .8)), voice(260, 215, 0.4, E), 0.4)), 0.55)
save("npc_hey", voice(160, 210, 0.3, E, 0.2), 0.6)

# --- UI -----------------------------------------------------------------
def notes(seq, dur, w=1.0):
    o = np.zeros(int(SR * (len(seq) * dur + 0.6)))
    for i, nt in enumerate(seq):
        fq = 440 * 2 ** ((nt - 69) / 12)
        place(o, (tone(fq, .6) + .25 * tone(fq * 2, .6)) * env(int(SR * .6), .003, .18) * w, i * dur)
    return o
save("ui_click", tone(1800, .05) * env(int(SR * .05), .0005, .01), 0.3)
save("objective", notes([76, 83], 0.11), 0.45)
save("objective_done", notes([72, 76, 79, 84], 0.08), 0.45)
save("mission_complete", notes([60, 64, 67, 72, 76, 79, 84], 0.12), 0.55)
save("mission_fail", notes([67, 63, 60, 55], 0.22), 0.5)
save("loot_secured", notes([79, 86], 0.07), 0.4)
print("audio files:", len(os.listdir(OUT)))
