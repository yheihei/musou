"""ougi.py が作った音の検査。python3.11 hakaru.py <出力フォルダ>。帯域は全体のエネルギーに対する割合、K は 400ms 換算の聞こえの大きさ。"""
import sys
sys.dont_write_bytecode = True
from pathlib import Path
from itertools import combinations
import wave
import numpy as np
import importlib.util

spec = importlib.util.spec_from_file_location("ougi",Path(__file__).resolve().with_name("ougi.py"))
ougi = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ougi)
HITS,DUR,FURI,SR,n,PEAK = ougi.HITS,ougi.DUR,ougi.FURI,ougi.SR,ougi.n,ougi.PEAK

# 変更前の全帯域RMSと、1kHz超の目標範囲（dBFS）
PHONE = dict(ougi_kyubi=(-17.7955,-27,-25),ougi_hyakutoso=(-20.3528,-28,-26),
             ougi_riri=(-18.1688,-27,-25),furi_ken=(-16.3896,-25,-23),
             furi_ken_c=(-17.5779,-26,-24))

EDGES = [40,180,700,2500,9000,22051]
DOKU_WINDOWS = {'furi_doku':(45,60),'furi_doku_c':(90,110)}


def read(path):
    with wave.open(str(path),'rb') as w:
        if w.getparams()[:3]!=(1,2,SR):
            raise ValueError(f'{path} 形式')
        return np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)


def db(p):
    return 10*np.log10(np.maximum(p,1e-30))


def measure(x):
    f = np.fft.rfftfreq(len(x),1/SR)
    p = abs(np.fft.rfft(x))**2*2/len(x)
    p[0] *= .5
    if len(x)%2==0:
        p[-1] *= .5
    pct = 100*np.array([p[(f>=a)&(f<b)].sum() for a,b in zip(EDGES,EDGES[1:])])/p.sum()
    # 見本と同じ38Hz HPと1682Hz付近の+4dBシェルフ
    w = np.tan(np.pi*f/SR)
    hp = (w/np.tan(np.pi*38.14/SR))**2
    sh = (w/np.tan(np.pi*1682/SR))**4
    k = (hp/(1+hp))**2*(1+10**.4*sh)/(1+sh)
    rms = [db(p[f>hz].sum()/len(x)) for hz in (300,1000,4000)]
    return pct,db(np.sum(p*k)/(.4*SR)),rms,np.sum(p*f)/p.sum()


def smooth(p,width):
    h = n(width)//2
    s = np.cumsum(np.pad(p,(h+1,h)))
    return np.maximum(0,s[2*h+1:]-s[:-2*h-1])/(2*h+1)


def peaks(key,e,errors):
    # 20ms と 16ms の移動平均を重ねた包絡。各山の両側に1dB以上の谷。
    hits = HITS[key]
    pts = []
    for a in hits:
        i = n(a-.04)
        j = i+np.argmax(e[i:n(a+.04)+1])
        pts.append(j)
        if not (e[j]>=e[j-1] and e[j]>=e[j+1] and e[j]>.01*e.max()):
            errors.append(key+f' {a}秒に山なし')
    for l,j,r in zip([0]+pts,pts,pts[1:]+[len(e)]):
        if db(e[j])-db(max(e[l:j].min(),e[j:r].min()))<1:
            errors.append(key+f' {j/SR:.3f}秒の谷が浅い')
    if e[pts[-1]]!=e.max() or max(e[pts[:-1]])>=e[pts[-1]]:
        errors.append(key+' 最後が最大でない')
    print('  山のずれms',*[round((j/SR-a)*1000) for j,a in zip(pts,hits)],
          ' 各山dB',*(f'{v:.1f}' for v in db(e[pts]/e.max())))


def main(root):
    errors,profiles = [],{}
    specs = {'ougi_'+k:n(v) for k,v in DUR.items()}
    specs.update({'furi_'+k:n(v) for k,v in FURI.items()})
    specs.update({'tameshi_ougi_'+k:max(n(DUR[k]),n(v[-1])+n(.9)) for k,v in HITS.items()})
    specs['kurabe_furi'] = n(10.5)+n(FURI[ougi.FIRST_SWINGS[-1]])
    specs['kurabe_furi2'] = n(ougi.DRAW_TIMES[-1])+n(FURI['katana_c'])
    heavy = len(read(ougi.REF/'omoi_1.wav'))
    six = n(ougi.DOKU_TIMES[-1]+.06+.60)+heavy
    specs['kurabe_furi3'] = 2*six+n(.80)+max(n(FURI['doku_c']),n(.12)+heavy)
    print('名前                       ms  peak 頭 末   40–180 180–700 700–2500 2500–9k 9k+  -20ms  K400  山ms RMS>300Hz RMS>1kHz')
    for name,size in specs.items():
        a = read(root/(name+'.wav'))
        x = a/32768
        pct,k,(mid,high,air),center = measure(x)
        pk = abs(a).max()
        head = np.argmax(a!=0)
        short = smooth(x*x,.010)
        stop = np.flatnonzero(short>=.01*short.max())[-1]/44.1
        env = smooth(smooth(x*x,.020),.016)
        at = env.argmax()/44.1
        print(f'{name:25} {len(a)/44.1:5.0f} {db((pk/32768)**2):5.2f} {head:2} {int(a[-1]):2}',
              ' '.join(f'{v:7.3f}' for v in pct),f'{stop:6.0f} {k:6.2f} {at:5.0f} {mid:9.2f} {high:8.2f}')
        if name in PHONE:
            before,lo,hi = PHONE[name]
            if mid<=before-4 or mid<=db(np.mean(x*x))-4:
                errors.append(name+' 300Hz超の減衰が4dB以上')
            if not lo<=high<=hi:
                errors.append(name+' 1kHz超のRMSが目標外')
            if air>high-20:
                errors.append(name+' 4kHz超が強い')
        if len(a)!=size or pk!=PEAK or not a[0] or a[-1] or a.sum() or pct[-1]>=.5:
            errors.append(name+' 長さ・ピーク・端・DC・高域')
        if name.startswith('ougi_'):
            key = name[5:]
            profiles[key] = pct
            peaks(key,env,errors)
            if key=='odenta':
                end = HITS[key][-1]
                if a[n(end-.1):n(end-.02)].any():
                    errors.append('大典太 無音')
        if name.startswith('furi_'):
            windows = {'furi_shuriken':(45,70),'furi_katana_c':(90,120),**DOKU_WINDOWS}
            lo,hi = windows.get(name,(60,110))
            if name in windows and mid<=db(np.mean(x*x))-4:
                errors.append(name+' 300Hz超の減衰が4dB以上')
            if name in ('furi_shuriken','furi_doku','furi_doku_c'):
                if air>high-20:
                    errors.append(name+' 4kHz超が強い')
                if db(np.mean(x[:n(.008)]**2)/short.max()) < -25:
                    errors.append(name+' 立ち上がりが弱い')
            if name in DOKU_WINDOWS:
                # スペクトルと時間の重心はどちらもエネルギーで重み付け。
                t = np.average(np.arange(len(x)),weights=x*x)/44.1
                print(f'  重心 {center:.0f}Hz / {t:.1f}ms  300Hz超−全体 {mid-db(np.mean(x*x)):.2f}dB'
                      f'  4kHz超−1kHz超 {air-high:.2f}dB')
                if name=='furi_doku':
                    if not (950<=center<=1150 and 42<=pct[1]<=52 and pct[3:].sum()<=5):
                        errors.append(name+' 重心・帯域が範囲外')
                    if not 200<=len(x)/44.1<=220 or stop-at>110:
                        errors.append(name+' 長さ・−20dBまで')
                else:
                    if not (750<=center<=950 and 6<=pct[0]<=12 and
                            48<=pct[1]<=58 and pct[3:].sum()<=3):
                        errors.append(name+' 重心・帯域が範囲外')
                    if not 420<=len(x)/44.1<=480 or stop>300:
                        errors.append(name+' 長さ・−20dBまで')
                    # 最初のしぶきの直前から、払いの余韻も含めて測る。
                    splash = db(short[n(.200):].max()/short.max())
                    print(f'  しぶき／払い（10ms RMS） {splash:.2f}dB')
                    if splash>-12:
                        errors.append(name+' しぶきが強い')
            if not lo<=at<=hi:
                errors.append(name+' 山の時刻')
    # 総変動距離。帯域間で最低5ポイント分の移動が必要。
    distances = [(.5*abs(profiles[a]-profiles[b]).sum(),a,b)
                 for a,b in combinations(profiles,2)]
    print('帯域差 最小 %.2fポイント %s / %s'%min(distances))
    for v,a,b in distances:
        if v<5:
            errors.append(a+' / '+b+' 帯域差不足')
    if errors:
        sys.exit('\n'.join(errors))
    print('全検査OK')


if __name__=='__main__':
    main(Path(sys.argv[1] if len(sys.argv)>1 else 'out'))
