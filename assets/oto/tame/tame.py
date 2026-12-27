"""刃に集まる風と振り。外部入力なし。"""
import sys
import wave
from pathlib import Path
import numpy as np

SR = 44100
PEAK = round(32768 * 10 ** (-3 / 20))


def samples(sec):
    return round(sec * SR)


def smooth(x):
    u = np.clip(x, 0, 1)
    return u*u*(3-2*u)


def gain(db):
    return 10 ** (db / 20)


def even(x, ms):
    """短時間のパワーを三角窓で均し、風の粗いむらを抑える。"""
    p = x*x
    n = samples(ms/1000) | 1
    for _ in range(2):
        s = np.cumsum(np.pad(p, (n//2+1, n//2)))
        p = (s[n:] - s[:-n])/n
    return x / np.sqrt(np.maximum(p, 1e-14))


def wind(rng, t, bands):
    # 4重に重なる窓で独立な風の粒を混ぜる。各帯は中心、標準偏差、振幅。
    hop = 512
    size = hop*4
    f = np.fft.rfftfreq(size, 1/SR)
    w = np.hanning(size)
    out = np.zeros(len(t)+2*size)
    for start in range(0, len(t)+size, hop):
        i = np.clip(start-size//2, 0, len(t)-1)
        shape = sum(a*np.exp(-0.5*((f-c[i])/width)**2)
                    for c, width, a in bands)
        z = rng.standard_normal(len(f)) + 1j*rng.standard_normal(len(f))
        out[start:start+size] += w*np.fft.irfft(z*shape)
    return out[size:size+len(t)]


def charge(rng, t, pitch):
    u = np.minimum(t/.45, 1)
    flutter = np.interp(t, t[::850], rng.normal(0, .013, len(t[::850])))
    c = (1500 + 3500*u**1.15)*pitch*(1+flutter)
    air = wind(rng, t, [(c, 510, 1), (.79*c, 350, .48),
                         (1.19*c, 840, .47), (1.033*c, 180, .52)])
    # 金属のモードは上昇する風から独立させる
    m = (1+.45*flutter)*pitch
    steel = wind(rng, t, [(m*hz, width, a) for hz, width, a in
                           [(1280, 41, .8), (2035, 55, 1), (3190, 67, .68),
                            (4590, 85, .39)]])
    body = wind(rng, t, [((273+64*u)*m, 52, 1), ((353+21*u)*m, 29, .42)])
    air, steel, body = even(air, 5), even(steel, 14), even(body, 18)
    rise = gain(np.interp(t, [0, .10, .25, .40, .45], [-17, -12.5, -7, -2.2, 0]))
    d = np.maximum(t-.45, 0)
    cutoff = np.exp(-(d/.011)**2)
    return rise*((air+.294*body)*cutoff + .135*steel*np.exp(-d/.048))


def slash(rng, t, pitch):
    # 刃が通過すると芯が低く広がり、縁の風が一足先に引く
    c = pitch*np.interp(t, [0, .055, .08, .15, .4], [410, 720, 604, 416, 310])
    core = wind(rng, t, [(c, 205, 1), (.61*c, 115, .96), (1.55*c, 295, .57)])
    edge = wind(rng, t, [(5.7*c, 1180, 1), (3.8*c, 530, .75), (8*c, 1450, .42)])
    d = np.maximum(t-.07, 0)
    env = gain(np.interp(t, [0, .027, .054, .07], [-34, -15, -4, 0]))
    return env*(even(core, 9)*np.exp(-d/.058) + .79*even(edge, 6)*np.exp(-d/.033))


def make(kind, take, pitch):
    rng = np.random.default_rng(122700 + ((1, 5, 9)[take-1] if kind == charge else 10+take))
    length, peak = (.62, .45) if kind == charge else (.40, .07)
    t = np.arange(samples(length))/SR
    f = np.fft.rfftfreq(len(t), 1/SR)
    filt = smooth((f-(140 if kind == charge else 115))/90)*np.exp(-(f/9650)**8)
    fade = smooth(t/.009)*smooth((length-t)/.022)
    # 近い自然な波頭を選び、全体をサンプル単位で合わせる
    for _ in range(500):
        x = np.fft.irfft(np.fft.rfft(kind(rng, t, pitch)*fade)*filt)
        i = np.argmax(abs(x))
        shift = samples(peak)-i
        crest = abs(x[i])/(1.03 if kind == charge else 1.18)
        if abs(shift) <= samples(.001) and 3.05 < crest < 3.36:
            return np.roll(x, shift)*fade*np.sign(x[i])
    raise RuntimeError("波頭の条件を満たせません")


def save(path, x):
    w = np.sin(np.linspace(0, np.pi, len(x)))**2
    x = x - w*(x.sum()/w.sum())
    x = x*(PEAK/np.max(abs(x)))
    q = np.rint(x).astype(np.int64)
    q[0] = q[-1] = 0
    # 量子化後の総和もゼロにする。丸め境界に近い標本を優先。
    error = int(q.sum())
    if error:
        ix = np.where((abs(q)>2) & (abs(q)<PEAK-1))[0]
        order = np.argsort((x[ix]-q[ix])*np.sign(error))
        q[ix[order[:abs(error)]]] -= np.sign(error)
    assert q.sum() == 0 and max(abs(q)) == PEAK
    with wave.open(str(path), 'wb') as wav:
        wav.setparams((1, 2, SR, 0, 'NONE', 'NONE'))
        wav.writeframes(q.astype('<i2').tobytes())
    return q/32768


def main(out):
    out.mkdir(exist_ok=True)
    a = [save(out/f'tame_{i}.wav', make(charge, i, p))
         for i,p in enumerate((1., .967, 1.031), 1)]
    b = [save(out/f'hanatsu_{i}.wav', make(slash, i, p))
         for i,p in enumerate((1., .93), 1)]
    demo = np.zeros(samples(4*1.2))
    for k,(i,j) in enumerate([(0,0), (1,1), (2,0), (0,1)]):
        start = samples(k*1.2)
        part = a[i][samples(.1):].copy()
        part[:132] *= smooth(np.linspace(0, 1, 132))
        demo[start:start+len(part)] += part
        start += samples(.35-.07)
        demo[start:start+len(b[j])] += b[j]
    save(out/'tameshi.wav', demo)


if __name__ == '__main__':
    main(Path(sys.argv[1]))
