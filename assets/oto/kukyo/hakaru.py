"""WAVを読み戻して検査。/opt/homebrew/bin/python3.11 hakaru.py out"""
import sys
sys.dont_write_bytecode = True
from pathlib import Path
import wave
import numpy as np
import kukyo as k

SR = 44100
RANGES = dict(hashi_doukasen=(2200, 2200), hashi_bakuhatsu=(1900, 2200),
              hashi_oreru=(1100, 1400), hashi_mizu=(1400, 1700),
              hajiku_1=(280, 360), hajiku_2=(280, 360), kanmon_hiraku=(1200, 1400),
              toki_no_koe=(3200, 3800), kyoteki_deru=(1400, 1700))
EDGES = (40, 180, 700, 2500, 9000, 22051)


def n(s):
    return round(s*SR)


def read(path):
    with wave.open(str(path), 'rb') as w:
        if (w.getframerate(), w.getsampwidth(), w.getnchannels()) != (SR, 2, 1):
            raise ValueError(f'{path} 形式')
        a = np.frombuffer(w.readframes(w.getnframes()), '<i2')
        if not len(a) or len(a) != w.getnframes() or not a.any():
            raise ValueError(f'{path} 空・破損・無音')
        return a/32768.


def db(power):
    return 10*np.log10(np.maximum(power, 1.e-30))


def spectrum(x):
    f = np.fft.rfftfreq(len(x), 1/SR)
    p = abs(np.fft.rfft(x))**2*2/len(x)
    p[0] *= .5
    if len(x)%2 == 0:
        p[-1] *= .5
    return f, p


def share(x, low, high):
    f, p = spectrum(x)
    return 100*p[(f>=low) & (f<high)].sum()/max(p.sum(), 1.e-30)


def filtered(x, low, high):
    z = np.pad(x, 512)
    f = np.fft.rfftfreq(len(z), 1/SR)
    h = (1-np.exp(-(f/low)**8))*np.exp(-(f/high)**6)
    return np.fft.irfft(np.fft.rfft(z)*h, len(z))[512:-512]


def stft(x, width=4096):
    frames = np.lib.stride_tricks.sliding_window_view(x, width)[::220]
    p = abs(np.fft.rfft(frames*np.hanning(width)))**2
    return (np.arange(len(p))*220+width/2)/SR, np.fft.rfftfreq(width, 1/SR), p


def centroid(spec, start, stop, low=0, high=22051):
    t, f, p = spec
    band = (f>=low) & (f<high)
    y = p[(t>=start) & (t<stop)][:, band].sum(0)
    return (y @ f[band])/max(y.sum(), 1.e-30)


def moving(x, ms=10):
    w = n(ms/1000)
    s = np.cumsum(np.r_[0., x*x])
    return (s[w:]-s[:-w])/w


def decay(x, ms=10):
    power = moving(x, ms)
    return (np.flatnonzero(power>=power.max()*.01)[-1]+n(ms/1000)/2)*1000/SR


def maxima(power, distance):
    # 強い局所最大から選ぶ。予定時刻は入力しない。
    idx = np.r_[0, np.flatnonzero((power[1:-1]>power[:-2]) & (power[1:-1]>=power[2:]))+1]
    found = []
    for i in idx[np.argsort(-power[idx])]:
        if all(abs(i-j)>=distance for j in found):
            found.append(i)
    return np.sort(found)


def measure(x):
    f, p = spectrum(x)
    pct = [100*p[(f>=a) & (f<b)].sum()/p.sum() for a, b in zip(EDGES, EDGES[1:])]
    # 前作と共通のK特性近似、38 Hz HPと1682 Hz付近の+4 dBシェルフ。
    # 全エネルギーを400ms換算。ゲート付きLUFSではない。
    w = np.tan(np.pi*f/SR)
    hp = (w/np.tan(np.pi*38.14/SR))**2
    sh = (w/np.tan(np.pi*1682/SR))**4
    weight = (hp/(1+hp))**2*(1+10**.4*sh)/(1+sh)
    return pct, decay(x), db((p*weight).sum()/(.4*SR))


def inspect(key, x, stop, check, notes):
    def part(a, b):
        return x[n(a):n(b)]

    def level(a, b):
        return db(np.mean(part(a, b)**2))

    if key == 'hashi_doukasen':
        spec = stft(x)
        early, late = centroid(spec, 0, .4), centroid(spec, 1.63, 2.)
        check(share(x, 900, 5000)>80 and late>early*1.15, '燃焼の帯域・上昇')
        check(not x[-n(.12):].any() and 2000<stop<=2085, '最後の間')
        sparks = [a for a in k.SPARKS if abs(part(a, a+.01)).max()**2 >
                  12*np.mean(part(a-.05, a)**2)]
        check(sum(a>1.5 for a in sparks)>sum(a<.75 for a in sparks)>=2, '火の粉の加速')
        notes.append(f'導火線の重心 {early:.0f} → {late:.0f} Hz、火の粉 {len(sparks)}粒')
    elif key == 'hashi_bakuhatsu':
        p = moving(x)
        peaks = maxima(p, n(.17))
        hits = np.sort(peaks[np.argsort(-p[peaks])[:3]])
        times = (hits+n(.010)/2)/SR
        notes.append('爆発の山 ms ' + str((times*1000).round(2)) + '、10ms RMS dBFS ' +
                     str(db(p[hits]).round(2)))
        check(len(times)==3 and np.all(abs(times-[0, .25, .45])<.016)
              and np.all(np.diff(p[hits])<0), '三つの山・強さ')
        spec = stft(x)
        for a in (0, .25, .45):
            check(share(part(a, a+.025), 1000, 4000)>12, f'{a}s 破裂')
            high = centroid(spec, a+.042, a+.082, 40, 110)
            low = centroid(spec, a+.138, a+.178, 40, 110)
            check(high>low+3, f'{a}s 圧の下降')
        tail = decay(filtered(x, 40, 110)[n(.45):], 25)
        check(200<=tail<=350 and share(x, 40, 110)>25, '圧の長さ・重さ')
        check(share(part(.48, .78), 120, 900)>22 and share(part(.83, 1.32), 600, 3000)>2
              and stop<1200, '爆風・飛散・反射')
        notes.append(f'3発目の低圧 −20dB {tail:.0f} ms（40–110 Hz、25ms RMS）')
    elif key == 'hashi_oreru':
        hits = [part(a, a+.012) for a in k.SPLITS]
        check(14<=len(hits)<=20 and all(share(y, 600, 2500)>10 and share(y, 150, 500)>18
                                       for y in hits), '木の割れの頭と胴')
        check(abs(moving(x).argmax()/SR-k.SPLITS[-1])<.04 and
              share(x[n(k.SPLITS[-1]):], 85, 300)>45, '最後の太い一本')
    elif key == 'hashi_mizu':
        check(share(part(0, .1), 80, 250)>35 and share(part(.14, .64), 400, 3500)>75,
              '水面と水柱')
        check(share(part(.9, 1.29), 400, 3500)>65 and level(.85, 1.2)>-48
              and 810<stop<1350, '滴と尾')
    elif key.startswith('hajiku'):
        head = part(0, .008)
        check(share(head, 700, 1800)>25 and share(head, 3000, 6000)>15, '金属の当たり')
        y = part(.015, .125)
        f, p = spectrum(y*np.hanning(len(y)))
        idx = maxima(p, 12)
        modes = f[idx[p[idx]>.05*p.max()]]
        notes.append(key+' 部分音 Hz '+str(modes.round().astype(int)))
        check(4<=len(modes)<=5 and np.sum(abs(modes/modes[0]-np.rint(modes/modes[0]))>.09)>=3,
              '非整数倍の鳴り')
        end = np.flatnonzero(x)[-1]/SR
        check(.12<=end<=.18 and stop<155, '鳴りの尾')
        return modes
    elif key == 'kanmon_hiraku':
        check(share(part(0, .07), 150, 650)>50 and level(0, .06)>-20, '閂')
        rub = part(.135, .795)
        check(share(rub, 90, 400)>75 and level(.15, .78)>-31 and
              level(.82, .88)<level(.6, .75)-14, 'きしみと間')
        check(.9<=moving(x).argmax()/SR<.94 and share(part(.9, 1.1), 60, 250)>56, '扉の止め')
    elif key == 'toki_no_koe':
        spec = stft(x)
        p = spec[2]
        active = p[p.sum(1)>.005*p.sum(1).max()]
        concentration = np.percentile(active.max(1)/active.sum(1), 95)
        top = moving(x, 150).argmax()/SR+.075
        check(60<=k.MEN<=90 and 1.4<top<1.8 and level(.4, .6)>level(0, .2)+12
              and level(2.65, 2.9)<level(1.4, 1.7)-8 and stop>2700, '鬨の人数・起伏')
        check(share(x, 95, 190)>3 and share(x, 345, 560)>29 and share(x, 720, 1020)>15
              and share(x, 2100, 2800)<3 and concentration<.21, 'オの母音・単音への集中')
        formants = [[centroid(spec, a, b, lo, hi) for a, b in ((.3, 1.1), (1.15, 1.85), (2, 2.8))]
                    for lo, hi in ((300, 600), (710, 1020))]
        check(all(mid>start+10 and mid>end for start, mid, end in formants), '母音の開閉')
        notes.append(f'鬨の山 {top:.3f} s（150ms RMS）、単一ビン集中率の95%点 {100*concentration:.1f}%')
        notes.append('母音の重心 Hz '+str(np.round(formants).astype(int).tolist()))
    elif key == 'kyoteki_deru':
        check(share(part(.03, .48), 60, 160)>75 and .5<=moving(x).argmax()/SR<.60
              and share(part(.54, .84), 150, 1500)>70, '低いうねり・火の圧')
        check(share(part(1.12, 1.24), 1500, 3000)>42 and
              -64<level(1.12, 1.24)<level(.53, .67)-20 and stop<1200, '冷たい鳴り')


def check_mixes(bank, errors):
    # 合成側のイベント生成や mix を呼ばず、指定の秒数から独立に照合する。
    bridge = bank['tameshi_hashi']
    expected = np.zeros(n(4.40)+len(bank['toki_no_koe']))
    levels = {}
    events = [(0., 'hashi_doukasen'), (2.20, 'hashi_bakuhatsu'), (2.50, 'hashi_oreru'),
              (3.10, 'hashi_mizu'), (4.40, 'toki_no_koe')]
    gains = {key: g for _, key, g in k.BRIDGE}
    for at, key in events:
        y = gains[key]*bank[key]
        expected[n(at):n(at)+len(y)] += y
        levels[key] = moving(y).max()
    expected *= round(32768*10**(-3/20))/np.max(abs(expected))
    # 丸め 0.5 LSB と直流補正 1 LSB
    if len(bridge)!=len(expected) or np.max(abs(bridge-expected))>1.500001:
        errors.append('橋の長さ・配置・倍率')
    if max(levels, key=levels.get)!='hashi_bakuhatsu' or not 2.2<=moving(bridge).argmax()/SR<2.24:
        errors.append('橋の最大位置')

    ref = read(k.REFERENCE)*32768
    start = 7*n(.22)+len(bank['hajiku_2'])+n(1.)
    expected = np.zeros(start+3*n(.22)+len(ref))
    for i in range(8):
        y = bank['hajiku_1' if i%2==0 else 'hajiku_2']
        j = i*n(.22)
        expected[j:j+len(y)] += y
    for i in range(4):
        j = start+i*n(.22)
        expected[j:j+len(ref)] = ref
    if not np.array_equal(bank['tameshi_hajiku'], expected):
        errors.append('弾き8打・1秒の間・斬撃4打')


def main(root):
    errors, notes, bank, metal = [], [], {}, []
    print('名前                   ms   dBFS 頭sample 末尾  40–180 180–700 700–2500 2500–9k    9k+  −20ms    K近似')
    for key in [*RANGES, 'tameshi_hashi', 'tameshi_hajiku']:
        def check(ok, why):
            if not ok:
                errors.append(f'{key} {why}')
        x = read(root/(key+'.wav'))
        bank[key] = x*32768
        peak = db(np.max(abs(x))**2)
        head = np.flatnonzero(x)[0]
        if len(x)<n(.01):
            check(False, '短すぎる')
            continue
        pct, stop, loud = measure(x)
        print(f'{key:18} {len(x)*1000/SR:6.1f} {peak:6.2f} {head:5} {round(x[-1]*32768):5}',
              ' '.join(f'{v:7.3f}' for v in pct), f'{stop:7.1f} {loud:7.2f}')
        check(abs(peak-(-6 if key=='toki_no_koe' else -3))<.002, 'ピーク')
        check(head==0 and x[-1]==0 and x.sum()==0, '頭・末尾・DC')
        check(pct[-1]<.5, '9kHz以上')
        if key in RANGES:
            lo, hi = RANGES[key]
            valid = n(lo/1000)<=len(x)<=n(hi/1000) and len(x)==n(k.LENGTH[key])
            check(valid, '長さ')
            if valid:
                modes = inspect(key, x, stop, check, notes)
                if modes is not None:
                    metal.append(modes)
    if len(metal)==2 and all(len(m)>=4 for m in metal):
        a, b = (m[:4] for m in metal)
        if not (np.all(a>b) and np.max(abs(a/a[0]-b/b[0]))>.07):
            errors.append('弾き2の低さ・鳴りの比')
    if not errors:
        check_mixes(bank, errors)
    print(*notes, sep='\n')
    if errors:
        raise SystemExit('NG\n'+'\n'.join(errors))
    print('全11本合格')


if __name__ == '__main__':
    main(Path(sys.argv[1] if len(sys.argv)>1 else 'out'))
