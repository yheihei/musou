"""攻撃が敵に当たった音 9 本（MeichuOto.luau）。素材を使わず計算で作る。Codex（gpt-6.3-astra）が作った。

狙いは「ザンッ」。一太刀のノイズ「ザ」と、180〜450Hz の詰まった共鳴「ン」を重ね、尾を短く切る。
使い方: python3.11 atari.py <出力フォルダ>（測るのは hakaru.py <出力フォルダ>）。NumPy と標準ライブラリだけを使う。
聞き比べの kurabe.wav は、A = 登録した音、B = 共鳴を太く低く、C = 頭を鋭く短く。
"""
import sys
import wave
from pathlib import Path
import numpy as np

SR = 44100
PEAK = round(32768 * 10**(-3/20))


def attack(t, ms):
    return np.clip((t + 1/SR*1000)/ms, 0, 1)**.72


def hit(kind, i, variant='A'):
    heavy = kind == 'omoi'
    blunt = kind == 'karui_uchi'
    thick, sharp = variant == 'B', variant == 'C'
    rng = np.random.default_rng((1200 if heavy else 910 if blunt else 600)+i)
    length = ([360, 340, 380] if heavy else [162, 150, 174])[i]
    t = np.arange(round(SR*length/1000))*1000/SR
    tune = [1., 1.055, .95][i]
    u = t*tune

    def band(lo, hi):
        # 滑らかな肩の帯域雑音。局所的な音量の偏りを緩める
        n = 1 << (len(t)+4095).bit_length()
        f = np.fft.rfftfreq(n, 1/SR)/tune
        filt = (1-np.exp(-(f/lo)**8))*np.exp(-(f/hi)**6)
        z = np.fft.irfft(np.fft.rfft(rng.normal(size=n))*filt)
        w = min(2048, round(SR*max(.004, 1.8/lo)))
        s = np.cumsum(np.r_[0., z*z])
        j = np.arange(len(t))+2048
        return z[j]/np.sqrt(.85*(s[j+w]-s[j-w])/(2*w)+.15*z.var())

    def env(rise, span):
        # 前半は密度を残し、終端で急に絞る
        a = np.maximum(0, (u-rise)/span)
        return attack(u, rise)*np.exp(-1.6*a-0.76*a**6)

    # 刃先と切り口は同じ山。細かな粒はノイズ同士の積で作る
    rise = 5 if heavy else 3.6 if blunt else 2.6
    span = 52 if heavy else 24 if sharp else 33
    grain = 1+[.29,.36,.24][i]*np.tanh(band(320, 1050))
    edge = band(1150 if heavy else 1350, 4800 if blunt else 5100 if heavy else 6850 if sharp else 5950)
    bite = band(720, 2130)
    brightness = .99 if blunt else 1.4 if sharp else 1.12 if heavy else 1.21
    head = (brightness*edge*grain+.69*bite)*env(rise, span)

    # 帯域雑音の芯に、ごく短い非整数倍の揺らぎを混ぜる
    center = 234 if heavy else 262 if blunt else 249 if thick else 316
    freq = center*tune*(1+.12*np.exp(-u/15)+.055*band(16, 71))
    phase = np.cumsum(freq)*2*np.pi/SR
    modes = sum(np.sin(r*phase+rng.uniform(-np.pi,np.pi)) for r in (1,1.31,1.89))
    body = band((.89 if kind == "karui_kiri" and not thick else .80)*center,1.48*center)+.18*modes+.34*band(405,725)
    weight = 1.26 if thick else .80 if blunt else .83
    x = head+weight*body*env(rise+1, 166 if heavy else 81)
    if heavy:
        x += 1.12*band(67, 143)*env(6, 106)
    else:
        x += .14*band(98, 174)*env(3, 43)

    # 柔らかくピークを抑え、終端をゼロへ
    limit = .55+.45*env(rise, 70 if heavy else 15 if blunt else 21)
    y = limit*np.tanh(([.62,.52,.60] if heavy else [.60,.63,.58])[i]*x/limit)
    fade = np.sin(np.pi/2*np.clip((t[-1]-t)/24, 0, 1))**2
    y *= fade
    w = env(rise, 110 if heavy else 60)*fade
    y -= w*(y.sum()/w.sum())
    a = np.rint(y*(PEAK/np.max(abs(y)))).astype(np.int32)
    # 量子化で生じる端数も分配して補正
    err = int(a.sum())
    idx = np.flatnonzero((abs(a)>16) & (abs(a)<PEAK))
    if err:
        a[idx[np.linspace(0, len(idx)-1, abs(err), dtype=int)]] -= np.sign(err)
    assert a[0] and a[-1] == 0 and a.sum() == 0
    return a.astype('<i2')


def write(path, data):
    with wave.open(str(path), 'wb') as w:
        w.setparams((1, 2, SR, 0, 'NONE', ''))
        w.writeframes(data.astype('<i2').tobytes())


def main(folder):
    folder.mkdir(parents=True, exist_ok=True)
    bank = {}
    for name in ('karui_kiri', 'karui_uchi', 'omoi'):
        bank[name] = [hit(name, i) for i in range(3)]
        for i, a in enumerate(bank[name], 1):
            write(folder/f'{name}_{i}.wav', a)
    parts = []
    for j, (name, step, order) in enumerate([
            ('karui_kiri', .28, [0,1,2,1,0]),
            ('karui_uchi', .28, [1,0,2,0,1]),
            ('karui_kiri', .11, [2,0,1,0,2,1,2,0,2,1])]):
        n = round(SR*step)
        last = bank['omoi'][j]
        mix = np.zeros(len(order)*n+len(last), dtype=np.int32)
        for p, idx in enumerate(order):
            a = bank[name][idx]
            mix[p*n:p*n+len(a)] += a
        mix[-len(last):] += last
        assert max(abs(mix)) < 32768
        if j:
            parts.append(np.zeros(round(.8*SR), dtype=np.int32))
        parts.append(mix)
    write(folder/'tameshi.wav', np.concatenate(parts))

    parts = []
    for variant in 'ABC':
        sounds = bank['karui_kiri'] if variant == 'A' else [
            hit('karui_kiri', i, variant) for i in range(3)]
        step = round(.28*SR)
        mix = np.zeros(3*step+len(sounds[0]), dtype='<i2')
        for p, idx in enumerate([0,1,2,0]):
            mix[p*step:p*step+len(sounds[idx])] = sounds[idx]
        if parts:
            parts.append(np.zeros(SR, dtype='<i2'))
        parts.append(mix)
    write(folder/'kurabe.wav', np.concatenate(parts))


if __name__ == '__main__':
    main(Path(sys.argv[1] if len(sys.argv)>1 else 'out'))
