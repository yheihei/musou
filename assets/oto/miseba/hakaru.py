"""python3.11 hakaru.py out  時間はms、帯域は全エネルギー比。"""
import sys
sys.dont_write_bytecode = True
from pathlib import Path
import wave
import numpy as np
import miseba as m

SR = 44100
RANGES = dict(ougi_tama=(220,320),ougi_mantan=(900,1100),ougi_shime=(800,1000),
              uchitori=(1100,1300),kekka_maku=(300,400),kekka_kazoe=(800,860),
              kekka_tome=(450,600),kekka_komoku=(100,160),kekka_hanko=(550,750),
              kekka_fuda=(300,400),shissou_hajime=(400,550),shissou_kaze=(4000,4000))
EDGES = [40,180,700,2500,9000,22051]


def read(path):
    with wave.open(str(path),'rb') as w:
        if (w.getframerate(),w.getsampwidth(),w.getnchannels())!=(SR,2,1):
            raise ValueError(f'{path} 形式')
        return np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768.


def db(p):
    return 10*np.log10(np.maximum(p,1e-30))


def spectrum(x):
    f = np.fft.rfftfreq(len(x),1/SR)
    p = abs(np.fft.rfft(x))**2*2/len(x)
    p[0] *= .5
    if len(x)%2==0:
        p[-1] *= .5
    return f,p


def bands(f,p):
    return np.array([p[(f>=a)&(f<b)].sum() for a,b in zip(EDGES,EDGES[1:])])


def moving(x,ms=10):
    s = np.cumsum(np.r_[0.,x*x])
    w = round(ms*44.1)
    return (s[w:]-s[:-w])/w


def specgram(x,width=2048):
    frames = np.lib.stride_tricks.sliding_window_view(x,width)[::220]
    p = abs(np.fft.rfft(frames*np.hanning(width)))**2
    return (np.arange(len(p))*220+width/2)/SR,np.fft.rfftfreq(width,1/SR),p


def measure(x):
    f,p = spectrum(x)
    # 38Hz HP と 1682Hz 付近の +4dB シェルフ。基準音と共通の400ms換算
    w = np.tan(np.pi*f/SR)
    hp = (w/np.tan(np.pi*38.14/SR))**2
    sh = (w/np.tan(np.pi*1682/SR))**4
    k = (hp/(1+hp))**2*(1+10**.4*sh)/(1+sh)
    rms = moving(x)
    stop = (np.flatnonzero(rms>=.01*rms.max())[-1]+220)/44.1
    return 100*bands(f,p)/p.sum(),stop,db(np.sum(p*k)/(.4*SR))


def main(root):
    errors = []
    def check(ok,what):
        if not ok:
            errors.append((key,what))

    print('名前                ms   peak 頭samples 末尾    40    180    700   2500   9000+  -20ms   K近似')
    for key in list(RANGES)+[k for k in m.ORDER if k not in RANGES]+['tameshi_kekka','tameshi_ougi','kurabe']:
        alt = key.endswith(('_B','_C'))
        name = key[:-2] if alt else key
        loop = name=='shissou_kaze'
        x = read((root/'betsu' if alt else root)/(key+'.wav'))
        head = np.argmax(x!=0)
        peak = db(abs(x).max()**2)
        ms = len(x)/44.1
        pct,stop,k = measure(x)
        print(f'{key:18} {ms:4.0f} {peak:6.2f} {head:4} {int(x[-1]*32768):6}',
              ' '.join(f'{v:6.2f}' for v in pct),f'{"loop" if loop else round(stop):>6} {k:7.2f}')
        check(abs(peak-(-12 if loop else -3))<.002,'peak')
        check(x[0]!=0 and (loop or x[-1]==0) and x.sum()==0,'始端・終端・DC')
        check(pct[-1]<.5,'9kHz以上')
        if name not in RANGES:
            expected = {'kurabe':m.n((len(m.ORDER)-1)*m.COMPARE)+m.n(m.LENGTH['uchitori']),
                        'tameshi_kekka':max(m.n(at)+m.n(m.LENGTH['kekka_'+k]) for at,k,g in m.KEKKA),
                        'tameshi_ougi':m.n(3*m.INTERVAL+m.LENGTH['ougi_mantan']+m.GAP1+
                                           max(m.LENGTH['ougi_shime'],len(read(m.OMOI))/SR)+m.GAP2)+m.n(m.LENGTH['uchitori'])}
            check(len(x)==expected[key],'試聴長')
            continue
        lo,hi = RANGES[name]
        check(round(lo*44.1)<=len(x)<=round(hi*44.1) and len(x)==m.n(m.LENGTH[name]),'長さ')
        def part(a,b):
            return x[m.n(a):m.n(b)]
        def top(a,b):
            return (m.n(a)+abs(part(a,b)).argmax())/SR
        def share(lo,hi,y=x):
            f,p = spectrum(y)
            return 100*p[(f>=lo)&(f<hi)].sum()/max(p.sum(),1e-20)
        if name in ('ougi_shime','kekka_hanko'):
            z = np.pad(x,4096)
            f = np.fft.rfftfreq(len(z),1/SR)
            low = np.fft.irfft(np.fft.rfft(z)*np.exp(-(f/175)**10),len(z))[4096:-4096]
            r = moving(low,25)
            tail = (np.flatnonzero(r>=.01*r.max())[-1]+551)/44.1
            print('  圧 -20dB ms',round(tail))
            if name=='kekka_hanko':
                check(95<=tail<=150 and share(70,130)>18 and share(250,700)>30,'台・判')
                check(share(2000,5000,part(0,.025))>1 and stop<240,'紙・余韻')
            else:
                check(220<=tail<=(430 if alt else 320) and share(45,95)>(5 if alt else 30),'圧')
        if name=='kekka_maku':
            check(175<=stop<=235,'払い')
        if name=='kekka_tome':
            check(share(900,1600)>40 and share(180,350)>7 and stop<300,'拍子木')
        if name=='kekka_komoku':
            check(stop<100 and pct[1]>35,'駒')
        if name=='kekka_fuda':
            check(abs(top(0,1)-m.JIKU)<.015 and stop<300,'軸')
        if name=='uchitori':
            check(share(200,500,part(m.TOME,1))>25,'木の芯')
            peaks = [top(a-.02,a+.08) for a in (m.ISSEN,m.TOME)]
            print('  一閃・止め ms',np.round(np.array(peaks)*1000,2))
            check(all(abs(u-a)<.012 for u,a in zip(peaks,(m.ISSEN,m.TOME))),'二山')
            check(.18<abs(part(0,.23)).max()/abs(x).max()<.31 and abs(top(0,2)-m.ISSEN)<.012,'帯・最大')
            check(stop<m.TOME*1000+500,'余韻')
        if loop:
            diff = abs(x[0]-x[-1])
            w = np.hanning(m.n(.25))
            power = [bands(*spectrum(z*w)) for z in (x[:len(w)],x[-len(w):])]
            delta = abs(db(power[0])-db(power[1]))
            print('  継ぎ目 LSB',round(diff*32768),'通常差分RMS比',round(diff/np.std(np.diff(x)),2),
                  '前後250ms 帯域差dB',delta.round(2))
            check(0<abs(x[-1]) and diff<3*np.std(np.diff(x)),'段差')
            check(max(delta[:2])<4 and delta[2]<4,'風の帯域差')
            check(pct[1]+pct[2]>80 and pct[3]<1,'風の帯域')
        if name=='ougi_shime':
            t,f,p = specgram(x)
            mask = (f>300)&(f<2500)
            center = (p[:,mask]@f[mask])/np.maximum(1e-10,p[:,mask].sum(1))
            track = [round(np.median(center[(t>a)&(t<a+.05)])) for a in (.04,.14,.24,.34)]
            print('  風の重心Hz',track)
            check(stop<=600 and track[0]>track[-1]*1.7,'風圧・尾')
        if name=='shissou_hajime':
            check(abs((moving(x).argmax()+220)/SR-m.DASH)<.03,'走りの山')
        if name=='kekka_kazoe':
            r = moving(x,3)
            peaks = np.flatnonzero((r[1:-1]>r[:-2])&(r[1:-1]>=r[2:]))+1
            hits = []
            for i in peaks[np.argsort(-r[peaks])]:
                if r[i]>.055*r.max() and all(abs(i-j)>m.n(.027) for j in hits):
                    hits.append(i)
            hits.sort()
            times = (np.array(hits)+66)/SR
            rates = 1/np.diff(times)
            print('  珠',len(hits),'打 最初と最後 打/秒',rates[[0,-1]].round(1),'最終ms',round(times[-1]*1000))
            check(17<=len(hits)<=21 and 28<rates[0]<40 and 12<rates[-1]<18
                  and abs(times[-1]-m.KAZOE_LAST)<.008 and r[hits[-1]]>r[hits[0]],'珠の間隔・強さ')
            check(share(1000,2500,part(.63,.8))>share(1000,2500,part(0,.16)),'珠の高さ')
        if name in ('ougi_tama','ougi_mantan'):
            check(share(700,1500,part(0,.14))>25 and share(2500,6000,part(0,.14))>25,'鍔の芯')
            if name=='ougi_mantan':
                check(share(1800,5000,part(.25,1))>75 and 400<stop<850,'刃鳴り')
            else:
                check(stop<165,'鍔の余韻')
            check(.045<=top(.038,.11)-top(0,.038)<=.060,'鍔間隔')
    if errors:
        raise SystemExit(str(errors))
    print('全件合格')


if __name__=='__main__':
    main(Path(sys.argv[1] if len(sys.argv)>1 else 'out'))
