"""python3.11 hakaru.py out で書き出したPCMを検査する。"""
import sys
import wave
from pathlib import Path
import numpy as np

SR = 44100
BANDS = [40, 200, 800, 3000, 8000, 14000]


def db(p):
    return 10*np.log10(max(float(p), 1e-16))


def power(x):
    # 片側スペクトル。表は矩形窓で、区間全体の平均二乗に一致。
    f = np.fft.rfftfreq(len(x), 1/SR)
    p = 2*abs(np.fft.rfft(x)/len(x))**2
    p[0] *= .5
    if len(x)%2 == 0:
        p[-1] *= .5
    return f, p


def band(f, p, lo, hi=SR):
    return db(p[(f>=lo)&(f<hi)].sum())


def around(x, ms, size=441):
    i = round(ms*SR/1000)-size//2
    return x[i:i+size]


def level(x, ms):
    return db(np.mean(around(x, ms)**2))


def report(path, duration, peak):
    with wave.open(str(path), 'rb') as w:
        assert (w.getframerate(), w.getsampwidth(), w.getnchannels()) == (SR,2,1)
        q = np.frombuffer(w.readframes(w.getnframes()), '<i2')
    assert len(q)==round(duration*SR) and q[0]==q[-1]==q.sum()==0
    x = q/32768.
    i = np.argmax(abs(x))
    assert abs(db(x[i]**2)+3)<.001
    if peak:
        assert i == round(peak*SR)
    f,p = power(x)
    rms = db(p.sum())
    hp = band(f,p,300)
    print(f'\n{path.name}  {duration:.2f}s  peak {i/SR:.6f}s {db(x[i]**2):.3f}dBFS  RMS {rms:.2f}  300Hz以上 {hp:.2f} (差 {hp-rms:+.2f}dB)  DC {q.sum()}')
    if not peak:
        return
    print('開始ms   40-200 200-800 800-3k   3-8k  8-14k   全帯域 RMS dBFS')
    for j in range(0,len(x),2205):
        f,p = power(x[j:j+2205])
        print(f'{j*1000/SR:5.0f}  ',*(f'{band(f,p,l,h):6.1f}' for l,h in zip(BANDS,BANDS[1:])),f'{db(p.sum()):7.1f}')
    if peak == .45:
        top = level(x,450)
        rise = [level(x,t)-top for t in (100,250,400)]
        centers = []
        for t in (10,445):
            y = around(x,t,882)*np.hanning(882)
            f,p = power(y)
            centers.append(round(np.average(f[f>=800], weights=p[f>=800])))
        def high(t):
            return band(*power(around(x,t)),3000,8000)
        low = band(*power(around(x,433,1470)),220,420)-top
        tail = max(level(x,t) for t in range(485,616))-top
        drop = high(480)-high(450)
        print('10ms RMS 山比 100/250/400ms', *np.round(rise,2), 'dB  上帯重心(Hz)',*centers,
              f'  低音 {low:.1f}dB  30ms後の高域 {drop:.1f}dB  480ms以降の余韻 {tail:.1f}dB')
        assert np.max(abs(np.array(rise)-[-12,-6.8,-2])) < 1
        assert abs(low+12)<1.5 and tail<=-14 and drop<-20
        # 50〜200msの全開始サンプルで、連続する50ms窓を比較
        energy = np.cumsum(np.r_[0., x*x])
        blocks = energy[2205:] - energy[:-2205]
        step = 10*np.log10(blocks[4410:17641]/blocks[2205:15436])
        print(f'頭を50〜200ms省略後、山までの50msごとの最小増分 {step.min():+.2f}dB')
        assert step.min()>0
    return rms,hp


if __name__ == '__main__':
    folder = Path(sys.argv[1] if len(sys.argv)>1 else 'out')
    for name,n,dur,peak in [('tame',3,.62,.45),('hanatsu',2,.4,.07)]:
        values = [report(folder/f'{name}_{i}.wav',dur,peak) for i in range(1,n+1)]
        spread = np.ptp(values,axis=0)
        print(name,'最大差 全帯域/300Hz以上', *np.round(spread,2),'dB')
        assert max(spread)<=1.5
    report(folder/'tameshi.wav',4.8,None)
