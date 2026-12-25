"""見せ場の音 12 本（奥義・討ち取り・結果の画面・疾走。Sounds.luau）。素材を使わず計算で作る。Codex（gpt-6.3-astra）が作った。

使い方: python3.11 miseba.py <出力フォルダ>（測るのは hakaru.py <出力フォルダ>）。NumPy と標準ライブラリだけを使う。
先に ../meichu/atari.py で当たりの音を作り、omoi_1.wav をこのフォルダに置く（試聴の tameshi_ougi.wav に重ねる）。
時刻は画面の演出とそろえてある: ISSEN と TOME は討ち取りの一閃と見出し、KAZOE_BYO は数え上げの秒（Config.luau の Kekka 節）。
聞き比べの kurabe.wav は、奥義の締め 3 案・評価の印 2 案・討ち取り 2 案の順で、それぞれ始めの案を登録した。
"""
import sys
import wave
from pathlib import Path
import numpy as np

SR = 44100
SEED = 122500
# 時刻・長さは秒
ISSEN, TOME = .30, .44
TSUBA, NUKI = .052, .152
KAZOE_BYO, KAZOE_LAST = .80, .74
HARAI, JIKU, KIN, DASH = .20, .15, .03, .12
OSHI, KAZE_BYO, DAI = .27, .35, .12
LENGTH = dict(ougi_tama=.26, ougi_mantan=1., ougi_shime=.90, uchitori=1.16,
              kekka_maku=.34, kekka_kazoe=KAZOE_BYO+.04, kekka_tome=.52,
              kekka_komoku=.13, kekka_hanko=.64, kekka_fuda=.37,
              shissou_hajime=.47, shissou_kaze=4.)
KEKKA = [(0,'maku',.57),(.40,'kazoe',.26),(.40+KAZOE_BYO,'tome',.70),
         (1.27,'komoku',.31),(1.57,'komoku',.31),(1.92,'hanko',1.),(2.12,'fuda',.44)]
INTERVAL, GAP1, GAP2, COMPARE = .90, 1., 1.2, 1.2
ORDER = 'ougi_shime ougi_shime_B ougi_shime_C kekka_hanko kekka_hanko_B uchitori uchitori_B'.split()
OMOI = Path(__file__).resolve().parent/'omoi_1.wav'


def n(s):
    return round(s*SR)


def unit(x):
    return x/np.max(abs(x))


def add(x, at, y, gain=1.):
    i = n(at)
    x[i:i+len(y)] += gain*y[:len(x)-i]


class Voice:
    def __init__(self, seconds, seed):
        self.t = np.arange(n(seconds))/SR
        self.r = np.random.default_rng(SEED+seed)

    def band(self, lo, hi):
        # atari.py と同型の肩と局所パワー補正
        m = 1 << (len(self.t)+4095).bit_length()
        f = np.fft.rfftfreq(m, 1/SR)
        h = (1-np.exp(-(f/lo)**8))*np.exp(-(f/hi)**6)
        z = np.fft.irfft(np.fft.rfft(self.r.normal(size=m))*h)
        w = min(2048,n(max(.004,1.8/lo)))
        s = np.cumsum(np.r_[0.,z*z])
        j = np.arange(len(self.t))+2048
        return z[j]/np.sqrt(.85*(s[j+w]-s[j-w])/(2*w)+.15*z.var())

    def env(self, rise, span, decay=1.6):
        a = np.maximum(0,(self.t-rise)/span)
        return np.minimum(1,(self.t+1/SR)/rise)**.72*np.exp(-decay*a-.76*a**6)

    def modes(self, freqs, shake=.02):
        p = 2*np.pi*np.cumsum(1+shake*self.band(16,76))/SR
        return sum(np.sin(p*f+self.r.uniform(-np.pi,np.pi)) for f in freqs)

    def pressure(self, lo, hi, span, rise=.005):
        return (self.band(lo,hi)+.14*self.modes([lo*1.06,lo*1.37,hi*.97],.064))*self.env(rise,span,.95)

    def sweep(self, bands, pos):
        # 相関のない隣接帯域を等パワーで渡る
        u = np.clip(pos,0,1)*(len(bands)-1)
        return sum(self.band(*b)*np.cos(np.minimum(1,abs(u-i))*np.pi/2)
                   for i,b in enumerate(bands))

    def wood(self, f, span):
        b = self.band
        return ((b(.76*f,1.44*f)+.56*self.modes([f,1.38*f,1.93*f],.011))*self.env(.0008,span)
                +.72*b(1.6*f,4.1*f)*self.env(.00045,.014))

    def blade(self, long=False):
        b = self.band
        edge = b(1150,5300)*(1+.29*np.tanh(b(320,1050)))
        x = (1.18*edge+.69*b(720,2130))*self.env(.003,.087 if long else .056)
        x += .96*self.pressure(234,482,.145 if long else .104)
        ring = self.modes([1873,2587,3328,4161],.0014)
        return x+(.41 if long else .22)*ring*self.env(.004,.37 if long else .255,2.15)

    def brush(self, span):
        u = self.t/span
        grain = 1+.36*np.tanh(self.band(80,460))
        z = self.sweep([(320,1080),(520,2380),(890,4250)],u)
        return (grain*z+.67*self.band(235,720))*self.env(.55*span,.45*span,.36)


def loop():
    overlap = .48
    size = n(LENGTH['shissou_kaze'])
    v = Voice(LENGTH['shissou_kaze']+overlap,95)
    t = v.t
    a = 2*np.pi*1.25*t
    swell = 1+.21*np.sin(a)+.105*np.sin(1.4*a+.6)
    x = (v.band(183,560)+.57*v.band(445,1320)+.19*v.band(115,226))*swell
    w = np.linspace(0,np.pi/2,n(overlap))
    x[:len(w)] = x[size:]*np.cos(w)+x[:len(w)]*np.sin(w)
    return np.roll(x[:size],-n(.18))


def synth(name, variant='A'):
    if name=='shissou_kaze':
        return loop()
    length = LENGTH[name]
    v = Voice(length, list(LENGTH).index(name))
    t,b,e = v.t,v.band,v.env
    x = np.zeros_like(t)
    B = variant=='B'
    if name in ('ougi_tama','ougi_mantan'):
        for i, at in enumerate([0,TSUBA]):
            q = Voice(.18,30+i)
            metal = q.modes([823,1196,2607,3743,4919] if not i else [1072,1447,3029,4226,5383],.004)
            tap = (q.band(720,1580)+.47*metal)*q.env(.0007,.062 if not i else .09,2.4)
            tap += (1.12*q.band(2510,6050)+.55*q.band(395,825))*q.env(.001,.029)
            add(x,at,unit(tap),.78 if not i else 1.)
        if name=='ougi_mantan':
            scrape = v.sweep([(665,1780),(1410,3880),(2220,5200)],t/.14)*e(.064,.125,1.)
            ring = sum(g*v.modes([f],.00085)*e(.048,d,2.55)
                       for f,g,d in [(1851,.53,.76),(2186,.42,.68),(2853,.38,.64),
                                     (3581,.29,.56),(4727,.18,.42)])
            add(x,NUKI,unit(scrape+ring),.78)
        return x
    if name=='ougi_shime':
        p = v.pressure(38 if B else 46,72 if B else 98,.335 if B else OSHI,.017)
        wind = v.sweep([(1070,2240),(635,1530),(357,880),(332,637)],t/KAZE_BYO)
        return (.49 if variant=='C' else 1.42)*p+wind*e(.106,.448,1.52)
    if name=='uchitori':
        add(x,0,unit(v.brush(.136)),.24)
        add(x,ISSEN,unit(np.tanh(.56*v.blade(B))))
        stamp = v.wood(294,.137)+.93*v.pressure(82,166,.131)+.49*b(650,1820)*e(.001,.033)
        x *= 1-.54*np.clip((t-TOME+.01)/.01,0,1)
        add(x,TOME,unit(np.tanh(.53*stamp)*(.69+.31*e(.003,.018))),.79)
        return x
    if name=='kekka_maku':
        return v.brush(HARAI)
    if name=='kekka_kazoe':
        # 直線的に遅くなる打数の積分を反転
        count = round(KAZOE_LAST*24)
        for i,u in enumerate(np.linspace(0,1,count+1)):
            a = (34-np.sqrt(34**2-960*u))/20
            q = Voice(.093,50+i)
            f = (668+392*a)*v.r.uniform(.96,1.04)
            y = q.wood(f,.032)+.47*q.band(347,685)*q.env(.001,.024)
            add(x,KAZOE_LAST*a,unit(y),.46+.54*a)
        return x
    if name=='kekka_tome':
        y = v.wood(1056,.162)+.82*v.pressure(190,350,.067)
        for delay,g in [(.022,.116),(.037,.089),(.061,.061),(.096,.036),(.142,.021)]:
            add(x,delay,y,g)
        return x+y
    if name=='kekka_komoku':
        return v.wood(588,.054)+.64*v.pressure(243,455,.046)
    if name=='kekka_hanko':
        y = v.wood(286 if B else 366,.164 if B else .131)*(1.24 if B else 1.)
        y += .88*v.pressure(70,132,DAI*.88)+.81*b(2000,5100)*e(.001,.025)
        x = unit(np.tanh(.55*y))
        dust = (b(1800,4890)+.24*v.modes([2221,3184,4493],.003))*(1+.6*np.tanh(b(31,85)))
        add(x,KIN,unit(dust*e(.024,.33,1.82)),.08)
        return x
    if name=='kekka_fuda':
        x = .67*unit(v.brush(JIKU)+.43*b(1850,4750)*e(.025,.105))
        add(x,JIKU,unit(v.wood(703,.048)))
        add(x,JIKU+.036,unit(v.wood(493,.058)),.58)
        return x
    if name=='shissou_hajime':
        wind = v.sweep([(240,657),(578,1925),(1210,3520)],t/DASH)
        return .42*v.pressure(90,222,.085)+wind*e(DASH,.134,1.8)**2.3
    raise KeyError(name)


def finish(x, cyclic=False):
    pad = 0 if cyclic else 512
    z = np.pad(x,pad)
    f = np.fft.rfftfreq(len(z),1/SR)
    h = (1-np.exp(-(f/31)**8))*np.exp(-(f/9140)**8)
    y = np.fft.irfft(np.fft.rfft(z)*h,len(z))[pad:pad+len(x)]
    if not cyclic:
        y *= np.sin(np.minimum(1,np.arange(len(y))[::-1]/n(.014))*np.pi/2)**2
        w = y*y
        y -= w*(y.sum()/w.sum())
    return y


def pcm(x, cyclic=False):
    peak = round(32768*10**((-12 if cyclic else -3)/20))
    a = np.rint(unit(x)*peak).astype(np.int32)
    err = int(a.sum())
    idx = np.flatnonzero((abs(a)>16)&(abs(a)<peak))
    if err:
        a[idx[np.linspace(0,len(idx)-1,abs(err),dtype=int)]] -= np.sign(err)
    assert a.sum()==0 and a[0] and (cyclic or a[-1]==0)
    return a.astype('<i2')


def write(path,a):
    with wave.open(str(path),'wb') as w:
        w.setparams((1,2,SR,0,'NONE',''))
        w.writeframes(a.tobytes())


def main(root):
    (root/'betsu').mkdir(parents=True,exist_ok=True)
    bank = {}
    for key in list(LENGTH)+[k for k in ORDER if k not in LENGTH]:
        alt = key not in LENGTH
        name,ver = key.rsplit('_',1) if alt else (key,'A')
        cyclic = name=='shissou_kaze'
        y = finish(synth(name,ver),cyclic)
        if cyclic:
            # 交差区間内の傾きがほぼゼロの点で切る
            i = 1+np.argmin(abs(np.diff(y[:n(.012)])))
            y = np.roll(y,-i)
        a = pcm(y,cyclic)
        bank[key] = a.astype(float)
        write((root/'betsu' if alt else root)/(key+'.wav'),a)

    def mix(name,events):
        x = np.zeros(max(n(at)+len(bank[k]) for at,k,g in events))
        for at,k,g in events:
            add(x,at,bank[k],g)
        write(root/(name+'.wav'),pcm(x))

    mix('tameshi_kekka',[(at,'kekka_'+k,g) for at,k,g in KEKKA])
    mix('kurabe',[(i*COMPARE,k,1.) for i,k in enumerate(ORDER)])
    with wave.open(str(OMOI),'rb') as w:
        assert (w.getframerate(),w.getnchannels(),w.getsampwidth())==(SR,1,2)
        bank['omoi'] = np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)
    end = 3*INTERVAL+LENGTH['ougi_mantan']+GAP1
    cut = end+max(LENGTH['ougi_shime'],len(bank['omoi'])/SR)+GAP2
    mix('tameshi_ougi',[(i*INTERVAL,'ougi_tama',.56) for i in range(3)]+[
        (3*INTERVAL,'ougi_mantan',.77),(end,'omoi',.83),(end,'ougi_shime',.92),(cut,'uchitori',1.)])


if __name__=='__main__':
    main(Path(sys.argv[1] if len(sys.argv)>1 else 'out'))
