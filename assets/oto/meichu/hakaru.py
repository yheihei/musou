"""python3.11 hakaru.py out v1  現版だけを合否判定。時間はms。"""
from pathlib import Path
import sys
import wave
import numpy as np

SR = 44100
KINDS = ('karui_kiri', 'karui_uchi', 'omoi')


def db(power):
    return 10*np.log10(np.maximum(power, 1e-30))


def read(path):
    with wave.open(str(path), 'rb') as w:
        assert (w.getframerate(), w.getsampwidth(), w.getnchannels()) == (SR, 2, 1)
        return np.frombuffer(w.readframes(w.getnframes()), '<i2')/32768.


def moving(x):
    s = np.cumsum(np.r_[0., x*x])
    return (s[441:]-s[:-441])/441


def measure(x, heavy):
    n = len(x)
    peak = abs(x).max()
    # 同じ周波数刻み、前後に余白。片側スペクトルから帯域エネルギーを積算
    size = 65536
    f = np.fft.rfftfreq(size, 1/SR)
    spec = np.fft.rfft(np.pad(x, (8192, 0)), size)
    power = abs(spec)**2*2/size
    power[[0,-1]] *= .5
    bands = [power[(f>=a)&(f<b)].sum() for a,b in
             [(40,180),(180,700),(700,2500),(2500,9000),(9000,SR)]]
    pct = 100*np.array(bands)/power.sum()

    def duration(lo, hi):
        mask = (1-np.exp(-(f/lo)**12))*np.exp(-(f/hi)**10)
        filtered = np.fft.irfft(spec*mask)[8192:8192+n]
        rms2 = moving(filtered)
        return (np.flatnonzero(rms2 >= .01*rms2.max())[-1]+220)/44.1

    # K特性の近似。全音を同じ長さの窓で比較するため、無音込みの積算値を使う
    w = np.tan(np.pi*f/SR)
    hp = (w/np.tan(np.pi*38.14/SR))**2
    shelf = (w/np.tan(np.pi*1682/SR))**4
    k = (hp/(1+hp))**2*(1+10**.4*shelf)/(1+shelf)
    core = f[np.argmax(power*(f>=180))]
    head = duration(1000,5000) if heavy else duration(1200,6000)
    body = duration(130,380) if heavy else duration(180,450)
    return np.array([n/44.1, abs(x).argmax()/44.1, db(peak**2), head, body,
                     *pct, core, db(moving(x).max()), db(power@k/.4/SR),
                     bands[0], bands[0]/n])


def report(root, check):
    print(root, '  長さ   頂点  peak  ザ    ン   40-180 180-700 700-2500 2500-9k 9k+ (%) 芯Hz RMS10 K近似')
    rows, errors = [], []
    for kind in KINDS:
        h = kind == 'omoi'
        for i in range(1,4):
            name = f'{kind}_{i}'
            x = read(root/f'{name}.wav')
            r = measure(x,h)
            rows.append(r)
            print(f'{name:13}', ' '.join(f'{v:6.2f}' for v in r[:-2]))
            limits = {0:(320,430),1:(2,10),3:(40,70),4:(130,220),5:(25,45),6:(25,45),
                      10:(180,380)} if h else {
                      0:(140,190),1:(1,5),3:(25,45),4:(60,110),6:(40,60),8:(15,30),10:(180,450)}
            limits.update({2:(-3.01,-2.99),9:(0,1)})
            for col,(a,b) in limits.items():
                if not a<=r[col]<=b:
                    errors.append((name, col, round(r[col],2), (a,b)))
            if not (x[0] and x[-1]==0 and x.sum()==0 and r[5]>0):
                errors.append((name, '始端・終端・DC・低域'))
    rows = np.array(rows)
    spread = [np.ptp(g[:,j]) for j in (11,12) for g in (rows[:6],rows[6:])]
    gap = [db(rows[6:,j].min()/rows[:6,j].max()) for j in (13,14)]
    print('差(dB) RMS10 軽 %.2f 重 %.2f / K近似 軽 %.2f 重 %.2f / 低域 総量 %.2f 時間平均 %.2f'%tuple(spread+gap))
    if check:
        if errors or max(spread)>1.5 or min(gap)<8:
            print(errors)
            sys.exit('要調整')
        print('合格')


if __name__ == '__main__':
    old = Path(sys.argv[2] if len(sys.argv)>2 else 'v1')
    if old.exists():
        report(old, False)
    report(Path(sys.argv[1] if len(sys.argv)>1 else 'out'), True)
