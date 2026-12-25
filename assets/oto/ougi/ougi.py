"""人物ごとの奥義の音 8 本と、武器種ごとの振り・チャージの音 12 本（Sounds.luau。#638・酉花の doku は #646）。素材を使わず計算で作る。Codex（gpt-6.3-astra）が作った。

使い方: python3.11 ougi.py <出力フォルダ>（測るのは hakaru.py <出力フォルダ>）。NumPy と標準ライブラリだけを使う。
HITS は奥義の当たりの時刻（Config.luau の Ougi 節の Timelines）。型の時刻を変えたら、ここも直して作り直す。
試聴（tameshi_*.wav・kurabe_*.wav）に重ねる当たりの音は、このフォルダの mihon/ に置く: ../meichu/atari.py の karui_kiri_1・karui_uchi_1・
omoi_1.wav と、../miseba/miseba.py の ougi_shime.wav。
"""
import sys
import wave
from pathlib import Path
import numpy as np

# 秒。末尾が締め。大典太の切れ目と各演出も該当する山に追従する。
HITS = dict(
    katon=[.25,.40,.55,.70,.85,1.,1.25],
    dokushuriken=[.20,.50,.80],
    odenta=[.20,.33,.44,.55,.66,.77,.88,.99,1.10,1.21,1.40],
    kinton=[.60,.75,.90,1.05,1.40],
    hyakutoso=[.60,.80,1.,1.20,1.50],
    kyubi=[.95,1.27,1.63],
    doshoku=[.70,1.30,1.75],
    riri=[.75,.95,1.15,1.95])
DUR = dict(zip(HITS,[1.9,1.5,2.1,2.1,2.1,2.3,2.5,2.7]))
FURI = dict(makimono=.28,makimono_c=.60,gofu=.22,gofu_c=.60,
            efude=.30,efude_c=.65,ken=.24,ken_c=.55)
FIRST_SWINGS = tuple(FURI)
FURI.update(shuriken=.20,katana_c=.60)
FURI.update(doku=.21,doku_c=.45)
DRAW_TIMES = (6*.32,6*.32+.80)
DOKU_TIMES = np.cumsum([0,.25,.25,.28,.30,.33])
SR = 44100
PEAK = round(32768*10**(-3/20))
REF = Path(__file__).resolve().parent/'mihon'


def n(sec):
    return round(SR*sec)


def ramp(u):
    return np.sin(np.clip(u,0,1)*np.pi/2)**2


class Scene:
    def __init__(self, seconds, seed):
        self.x = np.zeros(n(seconds))
        self.t = np.arange(len(self.x))/SR
        self.r = np.random.default_rng(251225+seed)

    # 見本と同じ丸い肩と局所パワー補正。低速の変調にも使う。
    def noise(self, size, lo, hi):
        m = 1 << (size+4095).bit_length()
        f = np.fft.rfftfreq(m,1/SR)
        h = (1-np.exp(-(f/lo)**8))*np.exp(-(f/hi)**6)
        z = np.fft.irfft(np.fft.rfft(self.r.normal(size=m))*h)
        w = min(2048,n(max(.004,1.8/lo)))
        s = np.cumsum(np.r_[0.,z*z])
        j = np.arange(size)+2048
        return z[j]/np.sqrt(.85*(s[j+w]-s[j-w])/(2*w)+.15*z.var())

    def puff(self, at, up, down, gain, bands, flutter=None, modes=(), shake=.025):
        """山の左右の幅は約 -10dB 点。隣接帯域を等パワーで渡る。"""
        i,j = max(0,n(at-2.7*up)), min(len(self.x),n(at+2.7*down))
        if j<=i:
            return
        t = self.t[i:j]-at
        u = t/np.where(t<0,up,down)
        b = lambda l,h: self.noise(len(t),l,h)
        pos = np.clip(.5+.42*u,0,1)*(len(bands)-1)
        z = sum(b(l,h)*np.cos(np.minimum(1,abs(pos-k))*np.pi/2)
                for k,(l,h) in enumerate(bands))
        if len(modes):
            ph = 2*np.pi*np.cumsum(1+shake*b(16,76))/SR
            z += .36*sum(np.sin(ph*f+self.r.uniform(-np.pi,np.pi)) for f in modes)
        if flutter:
            l,h,depth = flutter
            z *= 1+depth*np.tanh(b(l,h))
        self.x[i:j] += gain*z*np.exp(-1.16*u*u)

    def scatter(self, at, span, count, gain, low, high, width):
        r = self.r.uniform
        for _ in range(count):
            q = r(.78,1.23)
            dt = r(0,1)
            self.puff(at+span*dt,.0009,width*r(.5,1.5),gain*r(.5,1.2)*(1-.54*dt),
                      [(low*q,high*q)])

    def brush(self, a, size, g):
        p = self.puff
        p(a,.066*size,.094*size,g,[(280,760),(490,1770),(1090,3370)],(82,390,.42))
        p(a,.047*size,.085*size,g*.96,[(135,420),(180,540),(112,330)])
        self.scatter(a-.024*size,.139*size,21,g*.34,1160,4460,.009)

    def wing(self, a, g, size):
        p = self.puff
        p(a,.041*size,.062*size,g,[(120,320),(215,690),(125,410)],(34,95,.3))
        for d in [-.014,.007,.022]:
            p(a+d*size,.008*size,.032*size,g*.42,[(530,2280),(470,1120)],(140,460,.5))

    def blade(self, a, g, q):
        # 指から離れる細い縁。擦れに非整数倍の響きを薄く混ぜる。
        self.puff(a,.0018,.007,g,[(2070*q,3570*q),(1380*q,2900*q)],
                  None,np.array([1673,2441,3127])*q,.008)

    def drop(self, a, g, q):
        # 液がちぎれる短い粒と、遅れて丸くほどける下側。
        self.puff(a,.001,.0035,g*.77,[(970*q,1710*q)])
        self.puff(a+.002,.002,.009,g,[(690*q,1340*q),(560*q,910*q)])


def ultimate(key):
    hits = HITS[key]
    start,end = hits[0], hits[-1]
    s = Scene(DUR[key],list(HITS).index(key))
    p,d,r,t = s.puff,s.scatter,s.r.uniform,s.t
    p(.82*start,.52*start,.19*start,.21,[(850,1850),(395,1070),(184,462)],(9,27,.18))
    if key=='katon':
        flick = 1+.38*np.tanh(s.noise(len(t),20,60))
        for i,a in enumerate(hits):
            last = a==end
            g = 1.53 if last else .58+.085*i
            w = .211 if last else .083
            p(a,.079 if last else .052,w,g,[(135,480),(93,355),(66,228)])
            p(a,.039,w*.86,.62*g,[(720,2010),(410,1280),(270,750)],(55,174,.38))
            d(a-.02,w*1.55,7,.31*g,1700,5800,.006)
        s.x *= flick*(1+.46*np.exp(-((t-end)/.031)**2))
    elif key=='dokushuriken':
        for a in hits:
            big = a==end
            g = 1.52 if big else .88
            p(a,.043,.092 if big else .057,g,[(320,1150),(480,1540),(240,705)])
            for dt in np.linspace(-.031,.034,10 if big else 7):
                q = r(.82,1.23)
                p(a+dt,.009,.047 if big else .026,.47*g,
                  [(1810*q,5630*q),(1020*q,3400*q)],None,
                  np.array([1743,2695,3972,5167])*q,.004)
            p(a+.064,.06,.169 if big else .085,.29*g,[(590,2830)],(110,490,.79))
            d(a+.024,.19,23,.24*g,550,1820,.012)
    elif key=='odenta':
        for i,a in enumerate(hits[:-1]):
            q = 1.31 if i%2 else .81
            p(a,.029,.034,.89,[(680*q,1850*q),(1050*q,3580*q),(455*q,980*q)])
            p(a,.016,.027,.56,[(251,634)])
        p(end,.013,.139,1.58,[(910,3840),(610,2140),(235,741)],(98,415,.28))
        p(end,.012,.082,1.29,[(177,452)])
        p(end+.009,.016,.202,.36,[(1590,4500)],None,[1873,2587,3328,4161],.0019)
    elif key=='kinton':
        p(start-.04,.31,.25,.34,[(71,174)],(18,47,.45))
        for a in hits:
            big = a==end
            q = .84 if big else r(.97,1.04)
            g = 1.59 if big else .96
            p(a,.034,.154 if big else .064,g,[(64*q,183*q)],(21,68,.32))
            p(a,.009,.091 if big else .049,g,[(215*q,671*q)],(51,136,.34),
              np.array([221,307,459,604,842])*q,.057)
            d(a-.013,.23 if big else .089,39 if big else 18,.54*g,641,2640,.014)
    elif key=='hyakutoso':
        # 別の乱数列で足ごとの土を作り、元の足運びはそのまま残す。
        soil = Scene(DUR[key],51)
        def paw(a,g,q):
            soil.puff(a+.004,.0015,soil.r.uniform(.0045,.0105),.91*g,
                      [(1080,2970),(1000,2110)])
            p(a,.006,.019,g,[(195*q,480*q)],(48,124,.27))
            p(a+.007,.004,.013,g*.52,[(516,1410)])
        for i,a in enumerate(hits[:-1]):
            for _ in range(4+4*i):
                b = a+r(-.16,.046)
                paw(b,r(.09,.27),r(.93,1.52))
                paw(b+.036,r(.09,.19),r(.89,1.34))
            for dt in [-.025,0,.009]:
                paw(a+dt,.55+i*.094,r(.83,1.14))
        p(end,.033,.064,1.63,[(110,306),(132,374)],(33,96,.23))
        p(end,.021,.055,1.05,[(310,831)])
        p(end+.103,.022,.051,.63,[(161,483)])
        p(end+.047,.047,.188,.41,[(544,1690),(325,998)],(60,182,.5))
    elif key=='kyubi':
        for i in range(9):
            p(start-.52+.051*i,.16,.088,.118,[(198,500),(410,1210)],(24,48,.56))
        for i,a in enumerate(hits):
            g = [.81,.95,1.44][i]
            for dt in [-.036,0,.026]:
                p(a+dt,.127,.068,g*.59,[(337,729),(92,246),(58,151)],(17,46,.28))
            p(a,.044,.12,g,[(58,145)],(24,61,.21))
            p(a,.065,.08,g*.51,[(530,1550),(221,711)],(42,112,.42))
        for i in range(3):
            p(end+.164+.128*i,.015,.05,.61-.115*i,[(157,466),(80,218)],(25,63,.38))
    elif key=='doshoku':
        for a,g in zip(hits,[.81,.93,1.27]):
            s.brush(a,1.23,g)
        for i in range(7):
            p(start+.063+.041*i,.034,.061,.41-.042*i,[(828,3690),(420,1550)],(96,363,.52))
        b = hits[1]
        d(b+.018,.215,54,.41,1160,4970,.013)
        for i in range(4):
            s.wing(b+.084+.069*i,.48,.62)
        s.wing(end,1.43,1.63)
        s.wing(end+.177,1.07,2.04)
        for dt in [.09,.18,.26,.31]:
            p(end+dt,.014,.123,.084,[(2710,5150)],None,[2491*r(.9,1.1),3406,4737],.002)
    elif key=='riri':
        p(start-.146,.056,.063,.54,[(350,970),(140,406)])
        roll = ramp((t-start+.06)/.09)*ramp((hits[-2]+.226-t)/.077)
        s.x += roll*(.39+.18*np.cos(2*np.pi*(t-start)/.12))*(
            s.noise(len(t),55,169)+1.28*s.noise(len(t),210,566))
        d(start,.61,96,.24,437,1680,.018)
        for a in hits[:-1]:
            p(a,.030,.033,1.02,[(111,331)],(26,70,.32))
        p(end-.574,.061,.041,.51,[(310,680),(512,1350)],(64,191,.78))
        p(end-.51,.024,.055,.68,[(150,480),(284,660)],(41,81,.39))
        p(end-.11,.269,.094,.51,[(905,2110),(509,1310),(224,651),(122,330)])
        p(end,.026,.059,1.98,[(52,139)],(19,47,.27))
        p(end,.021,.065,1.9,[(204,457)],(34,91,.33))
        p(end+.05,.053,.201,.49,[(430,1270),(227,780)],(68,197,.41))
        d(end,.24,34,.31,486,1940,.017)
    # 残り火、返る風、土煙など。主動作から離れるほど密度を落とす。
    tails = dict(katon=(115,506,.32),dokushuriken=(538,2020,.22),
                 odenta=(330,985,.26),kinton=(77,204,.32),
                 hyakutoso=(232,870,.27),kyubi=(95,322,.18),
                 doshoku=(805,2460,.21),riri=(181,525,.33))
    lo,hi,g = tails[key]
    tail_width = .262 if key in ("doshoku","riri","kyubi") else .232
    p(end+.149,.092,tail_width,g,[(lo,hi),(.66*lo,.61*hi)],(19,78,.39))
    # 元の全レイヤーを作った後に、動きと同期した中域を重ねる。
    if key=='kyubi':
        for a,g in zip(hits,[.82,.96,1.36]):
            p(a,.115,.113,.82*g,[(540,1040),(398,915),(339,753)],(20,60,.31))
            p(a,.085,.108,.533*g,[(990,3450),(830,2530),(800,1640)],(20,60,.46))
            d(a-.028,.158,6,.37*g,1620,3130,.006)
        for i in range(3):
            p(end+.164+.128*i,.004,.035,.62-.097*i,[(1150,2900),(980,1920)],(27,55,.3))
    elif key=='hyakutoso':
        s.x += soil.x
        for i,a in enumerate(hits[:-1]):
            p(a,.112,.089,.132+.028*i,[(709,1460),(996,2150),(524,1400)],(47,153,.46))
        d(end-.006,.154,40,.48,1190,2640,.009)
    elif key=='riri':
        for i in range(5):
            a = start+.12*i
            d(a-.019,.082,13,.43,1160,2630,.009)
            p(a,.032,.052,.273,[(608,1440),(940,2010)],(58,182,.49))
        p(end-.148,.207,.132,.32,[(1150,2010),(813,1780),(600,1220)])
        d(end-.005,.206,55,.5,1160,2660,.012)
        p(end+.036,.045,.135,.36,[(682,1920),(419,1180)],(51,155,.45))
    return s


def swing(key):
    s = Scene(FURI[key],20+list(FURI).index(key))
    p,d = s.puff,s.scatter
    c = key.endswith('_c')
    if key=='shuriken':
        # 大典太の連斬を圧縮。短い鋼の擦過を風の山に溶かす。
        p(.009,.008,.026,.20,[(651,1520),(873,2190)])
        p(.055,.024,.027,.96,[(740,1910),(1080,3230),(491,1170)])
        p(.057,.014,.024,.49,[(283,713)])
        p(.052,.011,.021,.17,[(1530,3260)],None,[1721,2359,3026],.007)
        return s
    if key=='doku':
        # 湿った布の重みを先に乗せ、端が返る瞬間だけ短く鋭く抜く。
        s.blade(.006,.14,.88)
        p(.047,.036,.029,.87,[(435,1040),(245,647),(196,478)])
        p(.051,.024,.023,.80,[(1120,2440),(930,2690),(604,1280)],(83,216,.33))
        p(.055,.004,.011,.75,[(1680,3280),(1040,2380)],(145,350,.45))
        p(.072,.013,.022,.24,[(490,1190),(360,820)],(93,280,.52))
        return s
    if key=='doku_c':
        # 脚や腕が大きく回る風圧。低い帯域ほど少し遅れて通り過ぎる。
        s.blade(.006,.16,.86)
        p(.091,.058,.068,.92,[(1050,2800),(908,2630),(590,1310)],(39,88,.20))
        p(.098,.054,.069,1.09,[(355,806),(215,607),(153,416)])
        p(.106,.044,.067,.49,[(105,227),(89,181)])
        for a,g,q in [(.211,.15,1.03),(.234,.11,.94),(.269,.07,.98)]:
            s.drop(a,g,q)
        return s
    if key=='katana_c':
        # 鞘の擦れから一閃へ。刃鳴りのみ薄く残す。
        p(.011,.010,.020,.54,[(753,1980),(1520,4080),(952,2530)],
          (167,410,.33),[1387,2136,3211],.005)
        p(.102,.049,.136,1.12,[(912,3120),(620,2250),(304,946)],(84,270,.21))
        p(.105,.029,.094,.96,[(192,529),(181,456),(140,359)])
        p(.109,.013,.137,.16,[(1680,3750)],None,[1873,2587,3328,4161],.0019)
        return s
    p(.026,.023,.027,.18,[(401,1120),(231,693)])
    if key.startswith('makimono'):
        a = .18 if c else .078
        if c:
            p(.092,.052,.041,1.32,[(488,940),(630,2110),(524,1200)],(37,66,.54))
        s.wing(a,.85 if c else .98,1.61 if c else .92)
        for dt in [-.013,.009]:
            p(a+dt,.002,.019,.89 if c else .99,[(801,3930),(480,1650)],(181,530,.37))
    elif key.startswith('gofu'):
        for i in range(5 if c else 1):
            a = .019+.025*i if c else .072
            g = [.67,.78,.84,1.,.76][i] if c else 1.
            p(a,.002,.012,g,[(1300,4780),(641,2190)])
            p(a,.009,.016,.83*g,[(357,969)])
            p(a+.006,.026,.031,.54*g,[(771,1680),(1560,3810),(682,1270)])
        if c:
            p(.185,.022,.076,.68,[(183,504),(105,310)],(22,59,.44))
            d(.169,.085,9,.18,1600,4700,.006)
    elif key.startswith('efude'):
        s.brush(.079 if c else .081,1.32 if c else .82,.91)
        if c:
            p(.082,.024,.037,1.07,[(147,511)])
            p(.239,.012,.035,.56,[(650,2060),(1410,4310)],(150,540,.52))
            d(.239,.098,33,.34,841,4390,.011)
    else:
        p(.045,.026,.032,.49,[(341,823),(511,1420)],(53,128,.55))
        p(.089 if c else .084,.041 if c else .025,.073 if c else .043,1.21,
          [(196,478),(83,279) if c else (143,398),(96,260)],(19,52,.17))
        p(.090,.017,.058 if c else .027,.62,[(241,780),(480,1340)])
        if c:
            s.x *= 1+.53*np.exp(-((s.t-.083)/.024)**2)
            s.wing(.163,.31,1.09)
            p(.083,.054,.081,.68,[(960,2470),(706,1910),(704,1370)],(23,65,.22))
            for a,g in [(.054,.39),(.086,.55),(.153,.39)]:
                p(a,.005,.022,g,[(1170,2640),(816,1830)],(76,170,.44))
        else:
            p(.069,.004,.016,1.18,[(1220,2980),(1240,2250)],(79,204,.29))
    return s


def finish(s,key):
    t = s.t
    # 緩く圧縮してから帯域を整え、端の循環を防ぐ
    y = 3*np.tanh(s.x/3)*ramp((t[-1]-t)/.035)
    m = len(y)+4096
    f = np.fft.rfftfreq(m,1/SR)
    h = (1-np.exp(-(f/43)**6))/np.sqrt(1+(f/8650)**12)
    y = np.fft.irfft(np.fft.rfft(y,m)*h,m)[:len(y)]
    y *= (.008+.992*ramp(t/.004))*ramp((t[-1]-t)/.018)
    if key=='odenta':
        a = HITS[key][-1]
        y *= ramp((a-.10-t)/.009)+ramp((t-a+.02)/.006)
        y[n(a-.10):n(a-.02)] = 0
    return pcm(y)


def pcm(y):
    # 直流補正は音のある部分だけに分散。試聴用も全体に一つのゲイン。
    w = abs(y)
    y = y-w*(y.sum()/w.sum())
    a = np.rint(y*(PEAK/max(abs(y)))).astype(np.int32)
    if not a[0]:
        a[0] = 1 if y[0]>=0 else -1
    err = int(a.sum())
    if err:
        idx = np.flatnonzero((abs(a)>16)&(abs(a)<PEAK))
        a[idx[np.linspace(0,len(idx)-1,abs(err),dtype=int)]] -= np.sign(err)
    assert a.sum()==0 and a[-1]==0 and a[0] and max(abs(a))==PEAK
    return a.astype('<i2')


def write(path,a):
    with wave.open(str(path),'wb') as w:
        w.setparams((1,2,SR,0,'NONE',''))
        w.writeframes(a.tobytes())


def sample(key):
    with wave.open(str(REF/(key+'.wav')),'rb') as w:
        assert w.getparams()[:3]==(1,2,SR)
        return np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)


def mix(events):
    y = np.zeros(max(n(at)+len(a) for at,a,g in events))
    for at,a,g in events:
        y[n(at):n(at)+len(a)] += g*a
    return pcm(y)


def main(root):
    root.mkdir(exist_ok=True,parents=True)
    bank = {}
    for prefix,keys,make in [('ougi_',HITS,ultimate),('furi_',FURI,swing)]:
        for key in keys:
            bank[key] = finish(make(key),key)
            write(root/(prefix+key+'.wav'),bank[key])
    cut,heavy,wind,tap = map(sample,['karui_kiri_1','omoi_1','ougi_shime','karui_uchi_1'])
    for key,hits in HITS.items():
        events = [(0,bank[key],1.)]+[(a,cut,.6) for a in hits[:-1]]
        events += [(hits[-1],heavy,1.1),(hits[-1],wind,.75)]
        write(root/f'tameshi_ougi_{key}.wav',mix(events))
    events = [(.7*i,bank[k],1.) for i,k in enumerate(FIRST_SWINGS*2)]
    events += [(.7*i+.1,tap,.6) for i in range(8,16)]
    write(root/'kurabe_furi.wav',mix(events))
    events = [(.32*i,bank['shuriken'],1.) for i in range(6)]
    events += [(.32*i+.06,cut,.6) for i in (1,3,5)]
    for at in DRAW_TIMES:
        events.extend([(at,bank['katana_c'],1.),(at+.12,heavy,1.1)])
    write(root/'kurabe_furi2.wav',mix(events))
    # 振り 0.16 に対して当たり 0.18。六段目の当たりが終わってから 0.6 秒空ける。
    events = []
    start = 0.
    for key in ('doku','shuriken'):
        for i,at in enumerate(start+DOKU_TIMES):
            events.extend([(at,bank[key],.16),(at+.06,heavy if i==5 else cut,.18)])
        start += DOKU_TIMES[-1]+.06+len(heavy)/SR+.60
    for at in (start,start+.80):
        events.extend([(at,bank['doku_c'],.16),(at+.12,heavy,.18)])
    write(root/'kurabe_furi3.wav',mix(events))


if __name__=='__main__':
    main(Path(sys.argv[1] if len(sys.argv)>1 else 'out'))
