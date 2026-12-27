"""合成は外部音源不要。試聴版の振りだけを mihon から読む。"""
import sys
import wave
from pathlib import Path
import numpy as np

SR = 44100
N = round(.66*SR)
TOP = SR//2
PEAK = round(32768*10**(-3/20))
NAMES = 'katana zanbato doku makimono gofu efude ken'.split()
T = np.arange(N)/SR
U = np.minimum(T*2, 1)
D = np.maximum(T-.5, 0)


def smooth(x):
    u = np.clip(x, 0, 1)
    return u*u*(3-2*u)


def average(x, n):
    n |= 1
    s = np.cumsum(np.pad(x, (n//2+1, n//2), mode='edge'))
    return (s[n:]-s[:-n])/n


def even(x, ms):
    n = round(SR*ms/1000)
    return x/np.sqrt(average(average(x*x, n), n)+1e-16)


def material(k, take, seed):
    rng = np.random.default_rng(122770+10*k+take+seed*100)
    pitch = (1., .966, 1.037)[take]
    t, u = T, U
    def drift(ms):
        n = round(SR*ms/1000)
        knots = np.arange(0, N+n, n)
        return np.interp(t, knots/SR, rng.normal(size=len(knots)))

    # 窓を重ねて摩擦音の共鳴帯を移動。幅は標準偏差、重みは振幅。
    size = 2048
    pos = np.arange(0, N+size, 512)
    ix = np.clip(pos-size//2, 0, N-1)
    freq = np.fft.rfftfreq(size, 1/SR)
    def wind(rate, modes, ms=10):
        c = (pitch*rate)[ix,None]
        shape = sum(a*np.exp(-.5*((freq-hz*c)/width)**2)
                    for hz,width,a in modes)
        z = rng.standard_normal(shape.shape)+1j*rng.standard_normal(shape.shape)
        frames = np.fft.irfft(z*shape)*np.hanning(size)
        x = np.zeros(N+2*size)
        for j, frame in zip(pos, frames):
            x[j:j+size] += frame
        return even(x[size:size+N], ms)

    # 不規則な短い共鳴群。泡は上にほどけ、火の粉は急にしぼむ。
    def grains(count, hz, length, bend):
        x = np.zeros(N)
        for start in rng.integers(0, TOP, count):
            n = int(SR*length*rng.uniform(.6,1.4))
            a = np.arange(n)/n
            f = hz*pitch*rng.uniform(.73,1.35)
            phase = 2*np.pi*f*n/SR*(a+.5*bend*a*a)
            pulse = np.sin(phase)+.46*np.sin(1.37*phase+.6)
            x[start:start+n] += pulse*np.sin(np.pi*a)**2*rng.uniform(.35,1)
        return x/np.std(x[:TOP])

    j = drift(24)
    lift = (.66+.34*u**1.18)*(1+.019*j)
    core = wind(.85+.15*u+.02*j, [(455,99,1),(685,123,.46)], 15)
    if k == 0:  # 鞘の静かな鋼と細い風
        residue = wind(1+.004*j, [(972,32,.64),(1760,44,1),(2830,57,.8),(4170,81,.38)], 17)
        main = wind(.63+.37*u+.006*j, [(3010,248,1),(3570,316,.48),(2240,164,.6)], 6)
        body = .72*core + .54*residue
    elif k == 1:  # 鉄のたわみ。重心を小型スピーカーでも残す
        residue = wind(1+.025*j, [(383,37,1),(592,31,.69),(942,48,.52),(1465,62,.29)], 18)
        strain = np.sin(2*np.pi*(12*t+13*t*t)+.4*j)
        main = wind(.79+.21*u+.024*j, [(425,91,1),(540,98,.44),(285,67,.43)], 13)
        body = (.67+.27*strain)*residue + (.46-.11*strain)*wind(lift, [(1480,246,1),(2710,420,.58)])
    elif k == 2:  # 湿った渦の中で泡の径が変わる
        swirl = np.sin(2*np.pi*(6*t+6*t*t)+.35*j)
        residue = wind(lift+.115*swirl, [(1630,178,1),(2250,245,.56)])
        main = (.83+.24*swirl)*residue + .32*grains(62,1310,.016,.38)
        body = (.75-.18*swirl)*core + .31*wind(lift, [(3440,584,1)])
    elif k == 3:  # 巻き重なる間隔を縮め、紙の縁と布を交替
        fold = (.5+.5*np.cos(2*np.pi*(14*t+35*t*t)+.4*drift(10)))**2
        residue = wind(lift, [(1220,218,1),(1840,368,.56)], 7)
        main = (.52+1.22*fold)*wind(lift, [(3890,678,1),(5490,947,.76),(6750,735,.33)], 4)
        body = (.79-.35*fold)*residue + .32*core
    elif k == 4:  # 炎の吸気、札のばたつきと小さな火の粉
        flap = np.sin(2*np.pi*(29*t+11*t*t)+.75*drift(11))
        residue = wind(lift, [(884,140,1),(1100,181,.58)])
        main = (.84+.19*flap)*wind(lift, [(2610,498,1),(3460,755,.51)])
        body = (.9-.22*flap)*residue + .29*grains(128,4540,.004,-.34)
    elif k == 5:  # 墨を含んだ太い毛束の摩擦と水分
        residue = wind(.73+.27*u+.048*drift(51), [(1140,127,1),(1370,116,.55)], 14)
        main = residue + .28*grains(45,697,.027,-.28)
        body = .45*core + (.4+.09*drift(32))*wind(lift, [(1570,233,1),(1910,396,.31)])
    else:  # ゆっくりした荷重、呼吸と袖
        residue = wind(.92+.08*u+.018*j, [(315,75,1),(456,105,.81)], 16)
        breath = wind(lift, [(645,144,1),(1340,312,.53)], 12)
        sleeve = wind(lift, [(2310,550,1),(3750,824,.37)], 7)
        main = breath + (.44+.1*drift(40))*sleeve
        body = (.57+.28*smooth((u-.55)/.45))*residue
    return even(main+body, 7), residue


def make(k, take):
    f = np.fft.rfftfreq(N, 1/SR)
    filt = smooth((f-125)/110)*np.exp(-(f/9450)**8)
    def clean(y):
        return np.fft.irfft(np.fft.rfft(y)*filt)

    rise = 10**(np.interp(T,[0,.05,.15,.30,.45,.5],[-31,-27,-20,-11,-3,0])/20)
    fade = smooth(T/.009)*smooth((T[-1]-T)/.024)
    # せり上がりを固定し、最大振幅が山の近くに来る乱数列を選ぶ
    env = rise*np.exp(-(D/.013)**2)
    for seed in range(300):
        x, tail = material(k, take, seed)
        x = even(clean(x), 5)
        shift = TOP-np.argmax(abs(x*env))
        if abs(shift)>90:
            continue
        y = np.roll(x,shift)*env + .105*tail*smooth(D/.014)*np.exp(-D/.044)
        target = [ -21.10,-19.67,-20.55,-21.09,-20.87,-19.84,-19.78 ][k]
        lo, hi = 0., .39
        for _ in range(10):
            strength = (lo+hi)/2
            z = clean(np.tanh(y*strength)/strength*fade)
            i = np.argmax(abs(z))
            rms = 20*np.log10(np.std(z)/abs(z[i]))-3
            if rms < target:
                lo = strength
            else:
                hi = strength
        if abs(i-TOP)>40 or abs(rms-target)>.07:
            continue
        z = np.roll(z,TOP-i)*fade*np.sign(z[i])
        def level(ms):
            j = round(ms*SR/1000)
            return 10*np.log10(np.mean(z[j-220:j+221]**2))
        error = [level(m)-level(500)-db for m,db in [(150,-20),(300,-11),(450,-3)]]
        if max(map(abs,error))<.65:
            return z
    raise ValueError((k,take))


def save(path, x):
    w = np.sin(np.linspace(0,np.pi,len(x)))**2
    x = x-w*(x.sum()/w.sum())
    x *= PEAK/max(abs(x))
    q = np.rint(x).astype(np.int64)
    q[0] = q[-1] = 0
    err = int(q.sum())
    if err:
        ix = np.flatnonzero((abs(q)>2)&(abs(q)<PEAK-1))
        order = np.argsort((x[ix]-q[ix])*np.sign(err))
        q[ix[order[:abs(err)]]] -= np.sign(err)
    with wave.open(str(path),'wb') as w:
        w.setparams((1,2,SR,0,'NONE','NONE'))
        w.writeframes(q.astype('<i2').tobytes())
    return q/32768


def main(out):
    out.mkdir(exist_ok=True)
    demo = np.zeros(round(8.4*SR))
    for k,name in enumerate(NAMES):
        first, _ = [save(out/f'tame_{name}_{i}.wav',make(k,i)) for i in (1,2)]
        start = round(k*1.2*SR)
        part = first[round(.12*SR):].copy()
        part[:132] *= smooth(np.linspace(0,1,132))
        demo[start:start+len(part)] += part
        if name != 'zanbato':
            with wave.open(str(Path(__file__).parent/'mihon'/f'furi_{name}_c.wav')) as w:
                swing = np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768
            peak = np.argmax(abs(swing))
            start += round(.38*SR)-peak
            demo[start:start+len(swing)] += swing*np.sign(swing[peak])
    save(out/'tameshi.wav',demo)


if __name__ == '__main__':
    main(Path(sys.argv[1]))
