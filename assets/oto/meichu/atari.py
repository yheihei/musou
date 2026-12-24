"""攻撃が敵に当たった音 9 本（MeichuOto.luau）。素材を使わず計算で作る。Codex（gpt-6.3-astra）が作った。

使い方: python3.11 atari.py <出力フォルダ>（測るのは hakaru.py <出力フォルダ>）。
"""
import sys
import wave
from pathlib import Path
import numpy as np

SR = 44100
PEAK = round(32768 * 10**(-3/20))


def attack(t, ms):
    return np.clip((t + 1/SR*1000)/ms, 0, 1)**.72


def burst(t, start, fall, rise=.4):
    u = t-start
    return attack(u, rise)*np.exp(-np.maximum(u-rise, 0)/fall)


def finish(x, t, heavy, drive):
    # 包絡の山を打点に置き、飽和は立ち上がり付近を中心にかける
    p = 9 if heavy else 5
    edge = np.minimum(attack(t, p), np.exp(-np.maximum(t-p, 0)/(39 if heavy else 17)))
    end = np.sin(np.pi/2*np.clip((t[-1]-t)/(42 if heavy else 12), 0, 1))**2
    level = .28+.72*edge
    y = level*np.tanh(drive*x/level)*end
    # 両端に段差を作らず平均をゼロにする
    w = end*edge
    y -= w*(y.sum()/w.sum())
    a = np.rint(y*(PEAK/np.max(abs(y)))).astype(np.int32)
    # 量子化で生じる端数も分配して補正
    err = int(a.sum())
    idx = np.flatnonzero((abs(a)>16) & (abs(a)<PEAK))
    if err:
        a[idx[np.linspace(0, len(idx)-1, abs(err), dtype=int)]] -= np.sign(err)
    assert a[0] and a[-1] == 0 and a.sum() == 0
    return a.astype('<i2')


def hit(kind, i):
    h = kind == 'omoi'
    k = kind == 'karui_kiri'
    rng = np.random.default_rng((331 if k else 823 if h else 513)+i)
    length = ([490, 465, 515] if h else [152, 138, 164] if k else [144, 132, 157])[i]
    t = np.arange(round(SR*length/1000))*1000/SR
    tune = [1., 1.075, .94][i]
    u = t*tune

    def band(lo, hi):
        # 余白付きの乱数列から、両肩が滑らかな帯域を切り出す
        n = len(t)+4096
        f = np.fft.rfftfreq(n, 1/SR)/tune
        filt = (1-np.exp(-(f/lo)**6))*np.exp(-(f/hi)**4)
        z = np.fft.irfft(np.fft.rfft(rng.normal(size=n))*filt, n)[2048:-2048]
        return z/np.std(z)

    def grains(count, a, b, width):
        env = np.zeros_like(t)
        for pos in rng.uniform(a, b, count):
            env += rng.uniform(.3, 1)*burst(u, pos, width*rng.uniform(.55, 1.5), .25)
        return env

    if k:
        # 刃先、切り口の擦れ、遅れて潰れる芯
        tip = .53*band(2450, 5300)*burst(u, 0, 8, 4)
        rub = np.exp(-u/29)
        scrape = (rub*band(1650, 4250)+(1-rub)*band(790, 2470))
        cloth = scrape*(.48+.24*grains(17, 3, 62, 2.5))*burst(u, 1, 26, 5)
        flesh = .48*band(475, 990)*burst(u, 3, 23, 4)
        x = tip+cloth+flesh
    elif not h:
        palm = .39*band(1830, 4530)*burst(u, 0, 9, 4)
        crack = band(720, 1850)*(.32+.18*grains(10, 2, 38, 2))*burst(u, 1, 18, 4)
        body = .60*band(275, 620)*burst(u, 0, 24, 5)
        x = palm+crack+body+.16*band(155, 340)*burst(u, 4, 21, 3)
    else:
        snap = .59*band(1460, 4300)*burst(u, 0, 6, 5)*np.clip((24-u)/7, 0, 1)
        crush = (.53*band(185, 417)+.31*band(465, 1300))*burst(u, 0, 48, 8)*np.clip((145-u)/40, 0, 1)
        gravel = .23*band(740, 3450)*grains(27, 6, 146, 4)*np.exp(-u/68)
        # 低い共鳴を複数重ね、位相と周波数を揺らす
        freq = (65+55*np.exp(-u/118))*tune*(1+.032*band(7, 35))
        phase = np.cumsum(freq)*2*np.pi/SR
        low = sum(amp*np.sin(r*phase+rng.uniform(-2, 2)) for r, amp in
                  [(1,.59), (1.093,.24), (2.04,.23), (2.93,.19)])
        bass = (.55*low+.31*band(68, 146)+.15*band(184, 380))*burst(u, 0, [118,111,98][i], 10)
        x = snap+crush+gravel+bass
    return finish(x, t, h, [1.02,1.39,1.32][i] if h else 1.2 if k else 1.36)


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


if __name__ == '__main__':
    main(Path(sys.argv[1] if len(sys.argv)>1 else 'out'))
