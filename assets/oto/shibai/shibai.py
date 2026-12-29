"""夜の川岸の芝居用フォーリー。python3.11 shibai.py out
時刻・長さはミリ秒、周波数は Hz。外部の音声入力は使わない。
"""
import sys
import wave
from pathlib import Path

import numpy as np

SR = 44100
PEAK = round(32768 * 10**(-3 / 20))


def samples(ms):
    return round(SR * ms / 1000)


class Contact:
    def __init__(self, ms, seed):
        self.t = np.arange(samples(ms)) * (1000 / SR)
        self.rng = np.random.default_rng(122900 + seed)

    def band(self, low, high):
        # 帯域の両肩を丸める。狭い帯域でも偶然のうねりに支配されないようにする。
        m = 1 << (len(self.t) + 4095).bit_length()
        f = np.fft.rfftfreq(m, 1 / SR)
        h = -np.expm1(-(f / low)**6) * np.exp(-(f / high)**6)
        z = np.fft.irfft(np.fft.rfft(self.rng.standard_normal(m)) * h)
        j = np.arange(len(self.t)) + 2048
        w = min(2048, samples(max(4, 1500 / low)))
        s = np.cumsum(np.r_[0., z*z])
        power = (s[j+w] - s[j-w]) / (2*w)
        return z[j] / np.sqrt(.65*power + .35*z.var())

    def env(self, start, rise, fall, slope=1.2):
        u = self.t - start + 1000 / SR
        a = np.clip(u / rise, 0, 1)
        d = np.maximum(0, (u - rise) / fall)
        return np.sin(a * np.pi/2)**1.3 * np.exp(-slope*d - 1.1*d**4)

    def grains(self, start, span, count):
        # 踏まれて動く砂粒と草の束。短い滑りを不揃いな間隔・大きさで重ねる。
        g = np.zeros_like(self.t)
        for at in self.rng.uniform(start, start+span, count):
            width = self.rng.uniform(.45, 3.4)
            i = samples(at)
            u = np.arange(min(len(g)-i, samples(5*width))) * (1000 / SR / width)
            g[i:i+len(u)] += self.rng.uniform(.28, 1.3) * u * np.exp(1-u)
        return g / (.85 + count*4 / span)

    def soil(self, start, span, tune=1.):
        # 湿った土の粒が先にずれ、草の繊維が少し遅れて引っ掛かる。
        b, e = self.band, self.env
        grit = self.grains(start, span, round(span*.37))
        clumps = 1 + .46*np.tanh(b(24, 94))
        sand = b(510*tune, 1520*tune) * (.53 + .81*grit)
        grass = b(1270*tune, 3090*tune) * (.22 + 1.12*grit)
        roll = b(325*tune, 800*tune)
        return clumps * (
            (sand + .53*roll)*e(start, .19*span, .81*span, .7)
            + .72*grass*e(start+.08*span, .32*span, .60*span, .56)
            + .36*roll*e(start+.43*span, .15*span, .55*span))

    def sole(self, at, rise, span, tune=1.):
        b = self.band
        return ((b(127*tune, 361*tune) + .43*b(300*tune, 625*tune))
                * self.env(at, rise, span))


def quiet(other):
    v = Contact(264 if other else 248, int(other))
    if other:
        x = .74*v.sole(0, 8, 42, 1.04) + .48*v.sole(49, 14, 66, .97)
        x += .75*v.soil(14, 129, .96)
    else:
        x = v.sole(0, 6, 49) + .42*v.sole(37, 11, 64)
        x += .63*v.soil(21, 111)
    return x


def rush():
    # 三人それぞれの着地。走りの最後の一歩から足裏を滑らせて制動する。
    paths = [
        (0, 214, 438, 650, 882, 1110, 1350),
        (107, 351, 566, 800, 1033, 1251, 1500),
        (53, 247, 461, 697, 917, 1146, 1398, 1650),
    ]
    mix = np.zeros(samples(2000))
    for person, path in enumerate(paths):
        for j, at in enumerate(path):
            stop = at == path[-1]
            v = Contact(246 if stop else 139, 100 + 10*person + j)
            tune = (.94, 1.08, 1.)[person] * v.rng.uniform(.961, 1.04)
            near = (at / path[-1])**1.6
            if stop:
                y = v.sole(0, 4, 53, tune) + .53*v.sole(31, 8, 47, tune)
                y += 1.04*v.soil(1, (110, 102, 125)[person], tune)
                y += .52*v.band(490, 2080)*v.env(0, 4, 31)
                level = (.89, .94, 1.)[person]
            else:
                y = v.sole(0, 3.6, v.rng.uniform(31, 44), tune)
                y += (.32+.24*near)*v.band(405, 1280*tune)*v.env(0, 3, 22)
                y += (.29+.32*near)*v.soil(7, v.rng.uniform(48, 76), tune)
                level = (.105+.51*near)*v.rng.uniform(.83, 1.09)
            # 近づくほど足元の粒が立つ。各歩の短時間の音量をそろえてから配置。
            power = np.convolve(y*y, np.ones(samples(15))/samples(15), 'valid')
            i = samples(at)
            mix[i:i+len(y)] += level*y / np.sqrt(power.max())
    return mix


def grasp():
    v = Contact(200, 3)
    b, e = v.band, v.env
    # 手のひらが当たってから指が閉じる。布の折り目の滑りは途中で詰まる。
    palm = (.69*b(160, 425) + .48*b(325, 620))*e(0, 11, 43, .9)
    fingers = (.84*b(185, 480) + .48*b(460, 800))*e(17, 8, 50)
    folds = (.61 + .78*v.grains(0, 58, 27)) * (1 + .4*np.tanh(b(65, 195)))
    cloth = (.63*b(820, 1710) + .43*b(1470, 3030))*folds
    return palm + fingers + cloth*(.79*e(0, 7, 32) + e(21, 10, 27, .68))


def guard():
    v = Contact(220, 4)
    b, e = v.band, v.env
    # 柄の遊びで鍔が二度触れる。振動は握った手ですぐに減衰する。
    x = .50*b(420, 1140)*e(0, 5, 59) + .24*b(1010, 2590)*e(0, 12, 53)
    for at, strength in [(2, .63), (24, 1.)]:
        tap = (.73*b(690, 1720) + .65*b(1900, 4930))*e(at, .75, 17)
        tap += .55*b(350, 760)*e(at, 1.6, 30)
        for f, gain, life in [(927,.31,54), (1531,.43,67), (2354,.36,58),
                              (3362,.32,47), (4187,.21,34), (5693,.13,27)]:
            phase = 2*np.pi*f*v.t/1000 + v.rng.uniform(-np.pi, np.pi)
            tap += gain*np.sin(phase)*e(at, 1.1, life, 2.25)
        x += strength*tap
    return x


def pcm(x):
    # 軽く頭を丸め、非線形処理で増えた高域も含めて滑らかに落とす。
    y = np.tanh(.39*x)
    z = np.pad(y, 2048)
    f = np.fft.rfftfreq(len(z), 1/SR)
    h = -np.expm1(-(f/45)**6) * np.exp(-(f/9100)**8)
    y = np.fft.irfft(np.fft.rfft(z)*h, len(z))[2048:-2048]
    y *= np.sin(np.clip(np.arange(len(y))[::-1]/samples(16), 0, 1)*np.pi/2)**2
    w = y*y
    y -= w * (y.sum()/w.sum())
    exact = y * (PEAK / np.max(np.abs(y)))
    a = np.rint(exact).astype(np.int32)
    # 丸め誤差の大きい順に 1 LSB ずつ戻し、整数でも DC をゼロにする。
    err = int(a.sum())
    if err:
        idx = np.flatnonzero((np.abs(a)>8) & (np.abs(a)<PEAK-1))
        order = np.argsort((exact[idx]-a[idx])*np.sign(err), kind='stable')
        a[idx[order[:abs(err)]]] -= np.sign(err)
    assert a.sum() == 0 and a[0] and a[-1] == 0 and np.max(abs(a)) == PEAK
    return a.astype('<i2')


def main(root):
    root.mkdir(parents=True, exist_ok=True)
    sounds = {'ashi_shizuka_1': quiet(False), 'ashi_shizuka_2': quiet(True),
              'ashi_kakekomi': rush(), 'tsukamu': grasp(), 'katana_sageru': guard()}
    for name, x in sounds.items():
        data = pcm(x)
        with wave.open(str(root / (name + '.wav')), 'wb') as out:
            out.setparams((1, 2, SR, 0, 'NONE', ''))
            out.writeframes(data.tobytes())


if __name__ == '__main__':
    main(Path(sys.argv[1] if len(sys.argv)>1 else 'out'))
