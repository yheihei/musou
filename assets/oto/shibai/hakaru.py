"""python3.11 hakaru.py out  /  生成側に依存せず、完成した WAV を検査する。"""
import sys
import wave
from pathlib import Path

import numpy as np

SR = 44100
# ファイル長の下限・上限と、短い余韻を保つための独自の -20 dB 到達期限 (ms)
LIMITS = {
    'ashi_shizuka_1': (220, 320, 190),
    'ashi_shizuka_2': (220, 320, 190),
    'ashi_kakekomi': (2000, 2200, 1840),
    'tsukamu': (180, 280, 110),
    'katana_sageru': (200, 300, 130),
}


def read(path):
    with wave.open(str(path), 'rb') as w:
        if (w.getframerate(), w.getsampwidth(), w.getnchannels(), w.getcomptype()) != (
                SR, 2, 1, 'NONE'):
            raise ValueError('44100 Hz / 16 bit / mono PCM が必要')
        size = w.getnframes()
        raw = w.readframes(size)
    if len(raw) != 2*size or size < SR//100:
        raise ValueError('データが短すぎるか、欠損あり')
    return np.frombuffer(raw, '<i2').astype(np.float64)


def power_ms(x):
    # 1 ms = 44.1 サンプル。境界ごとに丸めて時刻のずれを防ぐ。
    edges = np.rint(np.arange(int(len(x)*1000/SR)+1)*SR/1000).astype(int)
    s = np.cumsum(np.r_[0., x*x])
    return np.diff(s[edges]) / np.diff(edges)


def envelope(power):
    # 窓の中心時刻を採用。RMS の比 -20 dB は平均二乗値の比 1/100。
    return np.convolve(np.pad(power, (5, 5)), np.ones(10)/10, 'valid')


def stop_times(power):
    # 全編を走査。8 ms の谷を基準に 10 dB 以上の立ち上がりを探す。
    # 直後の強さと後半の持続も確認して、短い走り足から分離する。
    p = power / envelope(power).max()
    found = []
    for t in range(8, len(p)-89):
        if found and t-found[-1] < 8:
            continue
        before = p[t-8:t]
        if before.max() >= 10**(-24/10) or p[t] <= 10*before.mean():
            continue
        if p[t:t+8].mean() > .05 and p[t:t+90].mean() > .16 and p[t+40:t+90].mean() > .10:
            found.append(t)
    return found


def band_percent(x, edges):
    # 片側スペクトルの DC と Nyquist だけは 2 倍しない。
    f = np.fft.rfftfreq(len(x), 1/SR)
    energy = abs(np.fft.rfft(x))**2
    energy[0] *= .5
    if len(x) % 2 == 0:
        energy[-1] *= .5
    return np.histogram(f, bins=edges, weights=energy)[0] * 100 / energy.sum()


def friction_ms(x):
    # かかとや掌の低域を避け、こすれの共通帯域で -20 dB 以上の最初から最後まで。
    z = np.pad(x, 1024)
    f = np.fft.rfftfreq(len(z), 1/SR)
    h = -np.expm1(-(f/800)**12) * np.exp(-(f/3000)**12)
    y = np.fft.irfft(np.fft.rfft(z)*h, len(z))[1024:-1024]
    rms2 = envelope(power_ms(y))
    on = np.flatnonzero(rms2 > rms2.max()*.01)
    return int(on[-1]-on[0]+1) if len(on) else 0


def check(name, x):
    errors = []
    low, high, deadline = LIMITS[name]
    ms = len(x)*1000/SR
    peak = np.max(abs(x))
    if not peak:
        raise ValueError('全体が無音')
    db = 20*np.log10(peak/32768)
    head = int(np.flatnonzero(x)[0])
    dc = int(x.sum())
    power = power_ms(x)
    rms2 = envelope(power)
    if not rms2.max():
        raise ValueError('有効な音がない')
    end = int(np.flatnonzero(rms2 >= rms2.max()*.01)[-1]+1)
    decay = end - int(rms2.argmax())
    bands = band_percent(x, [0, 120, 500, 3000, 9000, SR/2])
    detail = ''
    if not low <= ms <= high:
        errors.append('長さ')
    if peak != round(32768*10**(-3/20)):
        errors.append('ピーク')
    if head:
        errors.append('頭の無音')
    if x[-1]:
        errors.append('末尾')
    if dc:
        errors.append('DC')
    if bands[-1] > .01:
        errors.append('9 kHz 以上のエネルギーが 0.01% 超')
    if end > deadline:
        errors.append('余韻が長い')

    if name == 'ashi_kakekomi':
        times = stop_times(power)
        detail = '踏ん張り開始 (ms) ' + ', '.join(map(str, times))
        if len(times) != 3 or any(abs(a-b)>5 for a,b in zip(times, [1350,1500,1650])):
            errors.append('踏ん張りの数または時刻 (許容 ±5 ms)')
        levels = [power[i:i+450].mean() for i in (0,450,900,1350)]
        if not all(a < b for a,b in zip(levels, levels[1:])):
            errors.append('接近による音量増加')
    elif name.startswith('ashi_shizuka'):
        duration = friction_ms(x)
        detail = f'こすれ {duration} ms'
        if not 90 <= duration <= 140:
            errors.append('こすれの長さ')
        if band_percent(x[:round(.020*SR)], [120,350])[0] < 35 or bands[2] < 35:
            errors.append('かかと・こすれの帯域')
    elif name == 'tsukamu':
        duration = friction_ms(x)
        detail = f'布 {duration} ms'
        if abs(duration-60)>10:
            errors.append('布の長さ')
        parts = band_percent(x, [150,600,800,3000])
        if min(parts[0], parts[2]) < 25:
            errors.append('掌・布の帯域')

    ratios = ' '.join(f'{a:6.2f}' for a in bands[:-1]) + f' {bands[-1]:9.6f}'
    print(f'{name:16} {ms:6.1f} {db:6.3f} {head:4} {x[-1]:4.0f} {dc:5} '
          f'{ratios} {end:5} {decay:5}  {detail}')
    return errors


def main(folder):
    print('長さ・時刻は ms、ピークは dBFS、頭は無音サンプル数、末尾は最終値、DC は標本の総和')
    print('帯域は Hz 別のエネルギー比 (%)。-20 は最大10 ms RMSから20 dB下がり再び超えない時刻、減衰は最大時からの経過')
    print('名前              長さ   peak   頭  末尾   DC   <120 120–500 500–3k  3–9k      ≥9k   -20  減衰')
    errors = []
    for name in LIMITS:
        try:
            issues = check(name, read(folder / (name+'.wav')))
        except (OSError, EOFError, ValueError, wave.Error) as exc:
            issues = [str(exc) or 'WAV読み込み失敗']
        if issues:
            errors.append(name + '  ' + '、'.join(issues))
    for msg in errors:
        print('NG  ' + msg, file=sys.stderr)
    if not errors:
        print('全5本 OK')
    return int(bool(errors))


if __name__ == '__main__':
    sys.exit(main(Path(sys.argv[1] if len(sys.argv)>1 else 'out')))
