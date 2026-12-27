"""書き出し後のPCMを検査。python3.11 hakaru7.py out"""
from itertools import combinations
from pathlib import Path
import sys
import wave
import numpy as np

SR = 44100
HOP = 2205
NAMES = 'katana zanbato doku makimono gofu efude ken'.split()
EDGES = (40,200,800,3000,8000,14000)


def check(ok, message):
    if not ok:
        raise ValueError(message)


def db(p):
    return 10*np.log10(np.maximum(p,1e-16))


def power(x):
    f = np.fft.rfftfreq(len(x), 1/SR)
    p = 2*abs(np.fft.rfft(x)/len(x))**2
    p[0] *= .5
    if len(x)%2 == 0:
        p[-1] *= .5
    return f,p


def bands(f,p):
    return np.array([p[(f>=lo)&(f<hi)].sum() for lo,hi in zip(EDGES,EDGES[1:])])


def weighting(f):
    # K特性の2段の周波数応答。全長の重み付き平均電力で相対差を測る。
    z = np.exp(-2j*np.pi*f/SR)
    def stage(hz, q, high=1, mid=1, highpass=False):
        k = np.tan(np.pi*hz/SR)
        a,b,c = (1-z)**2, (1-z*z)*k/q, (1+z)**2*k*k
        num = a*(1+k/q+k*k) if highpass else high*a+mid*b+c
        return abs(num/(a+b+c))**2
    h = 10**(3.99984385/20)
    return stage(1681.97445,.70717524,h,h**.49966677)*stage(38.13547,.50032704,highpass=True)


def read(path, seconds):
    with wave.open(str(path),'rb') as w:
        check(w.getparams()[:4]==(1,2,SR,round(seconds*SR)),f'{path} WAV形式・長さ')
        q = np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(np.int64)
    check(len(q)==round(seconds*SR) and q[0]==q[-1]==q.sum()==0,f'{path} 長さ・端・DC')
    check(abs(q).max()==round(32768*10**(-3/20)),f'{path} ピーク')
    return q/32768


def measure(path):
    x = read(path,.66)
    peak = np.argmax(abs(x))
    check(peak==SR//2,f'{path} 山の時刻')
    f,p = power(x)
    hp = f>=300
    w = weighting(f)
    levels = db([p.sum(),p[hp].sum(),p@w,p[hp]@w[hp]])
    losses = levels[::2]-levels[1::2]
    center = np.average(f,weights=p)
    print(f'\n{path.name} 山 {peak/SR:.6f}s {db(x[peak]**2):.3f} dBFS  重心 {center:.0f} Hz')
    print('全長 RMS / 300Hz以上 / K特性 / K特性300Hz以上',levels.round(3),'dB  低下',losses.round(3))
    check(max(losses)<=1.5,f'{path} 300Hz以上')
    check(db(p[f>=9000].sum()/p.sum()) < -32,f'{path} 9kHz以上')
    print('開始ms  40-200 200-800 800-3k   3-8k  8-14k   全体 dBFS')
    for j in range(0,len(x),HOP):
        a,b = power(x[j:j+HOP])
        print(f'{j*1000/SR:5.0f} ',*(f'{v:6.1f}' for v in db(bands(a,b))),f'{db(b.sum()):6.1f}')
    sums = np.cumsum(np.r_[0.,x*x])
    def rolling(n):
        return db((sums[n:]-sums[:-n])/n)
    short = rolling(441)
    rel = short-short[peak-220]
    rise = rel[np.rint(np.array([.15,.30,.45])*SR).astype(int)-220]
    tail = rel[round(.53*SR)-220:].max()
    # 任意の50～250msスキップ後に遭遇する全ての隣接50ms窓を1標本刻みで比較
    block = rolling(HOP)
    step = (block[HOP:]-block[:-HOP])[HOP:peak-2*HOP+1].min()
    print(f'山比 150/300/450ms {rise.round(2)} 530ms以降最大 {tail:.2f} 50ms最小増分 {step:+.2f} dB')
    check(max(abs(rise-[-20,-11,-3]))<=1,f'{path} 上昇カーブ')
    check(tail<=-14 and step>0,f'{path} 余韻・途中再生')
    return levels, center, bands(f,p)/p.sum(), rise, tail, step


def main(folder):
    results = {name:[measure(folder/f'tame_{name}_{i}.wav') for i in (1,2)] for name in NAMES}
    rows = [r for pair in results.values() for r in pair]
    spread = np.ptp([r[0] for r in rows],axis=0)
    print('全14本の最大差 RMS / 300Hz以上 / K特性 / K特性300Hz以上',spread.round(3),'dB')
    check(max(spread)<=1.5,'14本の音量差')
    print('各2本平均の5帯域構成差（左−右、百分率ポイント）と重心差')
    for left,right in combinations(NAMES,2):
        def mean(name,i):
            return np.mean([r[i] for r in results[name]],axis=0)
        delta = 100*(mean(left,2)-mean(right,2))
        gap = abs(mean(left,1)-mean(right,1))
        print(f'{left:9} {right:9}', delta.round(1),f'{gap:.0f} Hz')
        check(max(abs(delta))>=5 and gap>=100,f'{left}/{right} 帯域差不足')
    demo = read(folder/'tameshi.wav',8.4)
    for name,part in zip(NAMES,np.split(demo,7)):
        check(abs(part).argmax()==round(.38*SR),f'試聴版 {name} 山')
    print('武器 重心Hz RMS 300Hz低下 150/300/450ms 余韻上限 最小増分')
    for name,pair in results.items():
        for levels,center,_,rise,tail,step in pair:
            print(name,round(center),*(f'{v:.2f}' for v in [levels[0],levels[0]-levels[1],*rise,tail,step]))
    print('14本・試聴版 OK')


if __name__ == '__main__':
    main(Path(sys.argv[1] if len(sys.argv)>1 else 'out'))
