# 出撃の幕の音（#605）。素材を使わず、弦・皮・木の鳴り方を計算して作る。
# 使い方: python3.11 oto.py <出力フォルダ>  → shutsujin.wav（ドン→ベベン）・shoji_shimaru.wav・shoji_hiraku.wav
import sys, wave
import numpy as np
SR = 44100
rng = np.random.default_rng(605)

def t_of(sec): return np.arange(int(SR * sec)) / SR
def bp(x, lo, hi):  # 帯域を通す（なめらかな縁）
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (lo / np.maximum(f, 1e-6)) ** 4) / (1 + (f / hi) ** 4)
    return np.fft.irfft(X * g, len(x))
def oku(out, x, at, vol=1.0):
    i = int(at * SR); n = min(len(x), len(out) - i); out[i:i + n] += x[:n] * vol
def modes(sec, table):  # (周波数, 大きさ, 半減の秒)
    t = t_of(sec); y = np.zeros_like(t)
    for f, a, h in table: y += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * 0.5 ** (t / h)
    return y

def gen(f0, sec, hiroi=0.11, akaru=0.86, han=0.25, sawari=0.0):
    """撥で弾いた 1 本の弦（遅延線を回す形）。hiroi は駒からの弾く場所、han は音が半分になる秒、sawari は棹に触れて鳴るびりつき"""
    nagasa = 0.5 ** (1 / (f0 * han)); n = int(SR * sec); P = SR / f0; N = int(P - 0.5); frac = P - 0.5 - N
    exc = rng.uniform(-1, 1, N)
    exc = np.convolve(np.concatenate([exc, exc]), [0.25, 0.5, 0.25], 'same')[:N]
    d = max(1, int(N * hiroi)); exc = exc - np.roll(exc, d)
    exc /= np.max(np.abs(exc))
    buf = list(exc) + [0.0, 0.0]; L = N + 2
    y = np.empty(n); p = 0; lp = 0.0; ap_x = 0.0; ap_y = 0.0; c = (1 - frac) / (1 + frac)
    for i in range(n):
        v = buf[p]; y[i] = v
        s = nagasa * (akaru * v + (1 - akaru) * lp); lp = v
        if sawari and s > 0.10: s = 0.10 + (s - 0.10) * (1 - sawari)  # 片側だけ当たって、高い倍音へ移る
        a = c * s + ap_x - c * ap_y; ap_x = s; ap_y = a
        buf[(p + N) % L] = a
        p = (p + 1) % L
    return y - np.mean(y)

def kawa(tsuyosa):  # 撥が胴の皮を打つ「タッ」
    n = t_of(0.16)
    k = bp(rng.normal(0, 1, len(n)), 500, 4200) * np.exp(-n / 0.009) * 1.6
    return tsuyosa * (k + modes(0.16, [(236, .9, .022), (372, .6, .016), (540, .45, .012), (815, .3, .009), (1240, .2, .006)]))
def dou(x):  # 胴の鳴り（箱の共鳴を足して、低い所を細くする）
    y = bp(x, 130, 7000)
    return y * 0.55 + bp(x, 330, 620) * 0.8 + bp(x, 900, 1500) * 0.7 + bp(x, 2300, 3400) * 0.5
def fade(x, sec):
    n = int(SR * sec); x[-n:] *= np.linspace(1, 0, n) ** 2; return x
def heya(x, sec=0.9, wet=0.16):  # 広い座敷の響き
    n = t_of(sec); ir = bp(rng.normal(0, 1, len(n)), 200, 5000) * np.exp(-n / (sec / 5)); ir[:int(.012 * SR)] = 0
    ir /= np.sqrt(np.sum(ir ** 2)); m = len(x) + len(ir)
    return x + wet * np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)[:len(x)]
def shiage(x, peak=0.89, drive=1.4):
    x = np.tanh(x / np.max(np.abs(x)) * drive); return x / np.max(np.abs(x)) * peak
def kaku(path, x):
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())

def shutsujin():
    out = np.zeros(int(SR * 2.7))
    # ドン（大太鼓）。小さいスピーカーでも聞こえるよう、胴の中ほどの音を足す
    t = t_of(1.1); f = 62 + 46 * np.exp(-t / 0.045)
    don = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.5 ** (t / 0.16) * 1.2
    don += np.concatenate([modes(0.5, [(148, .55, .09), (205, .4, .06), (296, .3, .035), (430, .18, .02)]), np.zeros(len(t) - int(SR * .5))])
    don += bp(rng.normal(0, 1, len(t)), 120, 2600) * np.exp(-t / 0.014) * 0.9
    oku(out, don, 0, 1.0)
    # ベ（一の糸を短く）・ベン（一の糸と二の糸を続けて弾き下ろし、鳴らし切る）。二上りの B・F#・B
    B, F, H = 123.47, 185.0, 246.94
    be = gen(B, 0.19, akaru=.86, han=.16, sawari=.35); be *= np.minimum(1, (len(be) - np.arange(len(be))) / (SR * .03))
    s = np.zeros_like(out)
    oku(s, dou(be), .50, .85); oku(s, kawa(.55), .50)
    oku(s, dou(gen(B, 1.9, akaru=.9, han=.24, sawari=.4)), .68, 1.0)
    oku(s, dou(gen(F, 1.9, akaru=.91, han=.19, sawari=.2)), .689, .8)
    oku(s, dou(gen(H, 1.9, akaru=.92, han=.16, sawari=.2)), .697, .62)
    oku(s, kawa(.95), .68)
    s = s / np.max(np.abs(s))
    out = out / np.max(np.abs(out)) * 0.72 + s * 1.1
    return fade(shiage(heya(out)), .5)

def suberi(sec, katachi):  # 敷居を滑る木の音（こすれと、細かい当たり）
    n = int(SR * sec); t = np.arange(n) / n
    env = katachi(t)
    y = bp(rng.normal(0, 1, n), 260, 2300) * 0.55 * env
    k = 0.0
    while k < sec:
        i = int(k * SR); m = modes(0.03, [(rng.uniform(420, 700), 1, .006), (rng.uniform(1100, 1900), .6, .004)])
        j = min(n, i + len(m)); y[i:j] += m[:j - i] * env[i] * rng.uniform(.15, .6)
        k += rng.uniform(.012, .034)
    return y
def ki(tsuyosa):  # 框どうしが当たる「タン」
    n = t_of(0.35)
    return tsuyosa * (modes(0.35, [(188, .9, .05), (342, 1, .038), (655, .8, .026), (1180, .7, .016), (2150, .5, .009), (3400, .35, .006)])
        + bp(rng.normal(0, 1, len(n)), 700, 7000) * np.exp(-n / .006) * 1.8)
def shimaru():
    out = np.zeros(int(SR * 1.2))
    oku(out, suberi(.40, lambda t: .12 + .88 * t ** 1.6), 0, .5)
    oku(out, ki(1.0), .40); oku(out, ki(.22), .452); oku(out, ki(.08), .489)
    return fade(shiage(heya(out, .7, .14)), .25)
def hiraku():
    out = np.zeros(int(SR * 1.2))
    oku(out, suberi(.72, lambda t: np.sin(np.pi * np.minimum(1, t * 1.02) ** .7) ** 1.2), 0, .6)
    oku(out, ki(.16), .70)
    return fade(shiage(heya(out, .7, .12), .6, 1.1), .25)

if __name__ == "__main__":
    o = sys.argv[1]
    kaku(f"{o}/shutsujin.wav", shutsujin()); kaku(f"{o}/shoji_shimaru.wav", shimaru()); kaku(f"{o}/shoji_hiraku.wav", hiraku())
