"""WAVを読み戻し、10ms移動RMSと全長FFTで検査する。"""
import sys
import wave
from pathlib import Path
import numpy as np


def db(power):
    return 10*np.log10(np.maximum(power, 1e-30))


def measure(path):
    with wave.open(str(path), 'rb') as w:
        assert (w.getframerate(), w.getsampwidth(), w.getnchannels()) == (44100, 2, 1)
        x = np.frombuffer(w.readframes(w.getnframes()), '<i2')/32768.
    n = len(x)
    peak = abs(x).max()
    p = abs(x).argmax()/44.1
    s = np.cumsum(np.r_[0., x*x])
    rms2 = (s[441:]-s[:-441])/441
    decay = (np.flatnonzero(rms2 >= .01*rms2.max())[-1]+220)/44.1
    last = np.flatnonzero(abs(x)>=.1*peak)[-1]/44.1
    f = np.fft.rfftfreq(n, 1/44100)
    power = abs(np.fft.rfft(x))**2*2/n
    if n%2 == 0:
        power[-1] *= .5
    b = np.array([power[(f>=a)&(f<z)].sum() for a,z in
                  [(40,180),(180,700),(700,2500),(2500,9000)]])
    pct = 100*b/power.sum()
    # 重い音は低音を除いて中低域の芯を測る
    core = f[np.argmax(power*(f>=180))]
    low, high = (500,900) if 'kiri' in path.stem else (250,600) if 'uchi' in path.stem else (180,350)
    level = db(rms2.max())
    print(f'{path.stem:14} {n/44.1:5.1f} {p:5.2f} {decay:5.1f} {last:5.1f} {db(peak**2):6.2f}',
          ' '.join(f'{v:5.2f}' for v in pct), f'{level:6.2f} {core:5.0f}')
    length, rise, fall = ((400,600),(5,15),(220,330)) if path.stem.startswith('omoi') else ((100,180),(3,8),(50,90))
    ok = all(a<=v<=z for v,(a,z) in [(n/44.1,length),(p,rise),(decay,fall),(last,fall)])
    return level, b[0], b[0]/n, ok and low<=core<=high and abs(db(peak**2)+3)<.01 and x[0]!=0 and x[-1]==0 and x.sum()==0


if __name__ == '__main__':
    root = Path(sys.argv[1] if len(sys.argv)>1 else 'out')
    print('名前            長さ  頂点  -20dB 最終峰  peak  40-180 180-700 700-2500 2500-9000 (%) RMS 芯Hz')
    rows = [measure(root/f'{name}_{i}.wav') for name in ('karui_kiri','karui_uchi','omoi') for i in range(1,4)]
    levels, e, avg, passed = np.array(rows).T
    spread = [np.ptp(levels[:6]), np.ptp(levels[6:])]
    gap = [db(v[6:].min()/v[:6].max()) for v in (e,avg)]
    print('RMS差 軽い %.2f / 重い %.2f dB'%tuple(spread))
    print('低域差 合計 %.2f / 時間平均 %.2f dB'%tuple(gap))
    if not (passed.all() and max(spread)<=1.5 and min(gap)>=8):
        sys.exit('要調整')
    print('合格')
