"""国境の川。/opt/homebrew/bin/python3.11 kukyo.py out"""
from pathlib import Path
import sys
import wave
import numpy as np

SR, SEED = 44100, 122712
# 尺・動き・発音時刻（秒）。各イベントの時刻はその音の先頭から。
LENGTH = dict(hashi_doukasen=2.20, hashi_bakuhatsu=2.02, hashi_oreru=1.29,
              hashi_mizu=1.56, hajiku_1=.30, hajiku_2=.32, kanmon_hiraku=1.35,
              toki_no_koe=3.56, kyoteki_deru=1.51)
RUN, HUSH = 1.70, .12
SPARKS = (.17, .48, .535, .85, 1.06, 1.117, 1.30, 1.41, 1.44,
          1.55, 1.63, 1.71, 1.762, 1.793, 1.892, 1.933, 1.962, 2.008)
BLASTS = ((0., 1.), (.25, .83), (.45, .75))
RIP, PUSH, GUST = .025, .29, .35
DEBRIS = (.36, 1.57)
SPLITS = (0., .029, .148, .212, .245, .304, .395, .422, .478, .511,
          .603, .718, .753, .83, .897, .923, 1.034)
WATER_HIT, SPRAY, DROPS = .127, (.109, .74), (.293, 1.389)
METAL_HEAD, RINGS = .008, (.146, .161)
BOLT, HINGE, STOP = .047, (.08, .8), .9
MEN, RALLY, CREST = 84, .5, 1.6
FLAME, COLD, CHILL = .50, .764, .50
BRIDGE = [(0., 'hashi_doukasen', .30), (2.2, 'hashi_bakuhatsu', 1.),
          (2.5, 'hashi_oreru', .51), (3.1, 'hashi_mizu', .54), (4.4, 'toki_no_koe', .46)]
STEP, GAP, DEFLECTS, CUTS = .22, 1., 8, 4
REFERENCE = Path(__file__).resolve().parent.parent/'oto-1225/v2/out/karui_kiri_1.wav'


def n(s):
    return round(SR*s)


def unit(x):
    return x/np.max(abs(x))


def add(x, at, y, gain=1.):
    start = n(at)
    if 0 <= start < len(x):
        x[start:start+len(y)] += gain*y[:len(x)-start]


def ramp(u):
    return .5-.5*np.cos(np.pi*np.clip(u, 0., 1.))


class Sound:
    def __init__(self, duration, rng):
        self.t = np.arange(n(duration))/SR
        self.r = rng

    def piece(self, duration):
        return Sound(duration, self.r)

    def band(self, low, high):
        # atari / miseba と同じ肩の雑音。局所的なパワーの偏りを軽く抑える。
        size = 1 << (len(self.t)+4095).bit_length()
        f = np.fft.rfftfreq(size, 1/SR)
        h = (1-np.exp(-(f/low)**8))*np.exp(-(f/high)**6)
        z = np.fft.irfft(np.fft.rfft(self.r.normal(size=size))*h)
        w = min(2048, n(max(.004, 1.8/low)))
        s = np.cumsum(np.r_[0., z*z])
        j = np.arange(len(self.t))+2048
        return z[j]/np.sqrt(.85*(s[j+w]-s[j-w])/(2*w)+.15*z.var())

    def env(self, rise, span, decay=1.6):
        u = np.maximum(0., (self.t-rise)/span)
        return np.minimum(1., (self.t+1/SR)/rise)**.72*np.exp(-decay*u-.76*u**6)

    def rough(self, low, high, depth):
        return 1+depth*np.tanh(self.band(low, high))

    def modes(self, freqs, shake):
        p = 2*np.pi*np.cumsum(1+shake*self.band(16, 76))/SR
        return sum(np.sin(f*p+self.r.uniform(-np.pi, np.pi)) for f in freqs)

    def morph(self, bands, pos):
        u = np.clip(pos, 0., 1.)*(len(bands)-1)
        return sum(self.band(*b)*np.cos(np.minimum(1, abs(u-i))*np.pi/2)
                   for i, b in enumerate(bands))

    def timber(self, f, span):
        core = self.band(.78*f, 1.47*f)+.45*self.modes([f, 1.43*f, 1.94*f], .017)
        return (core*self.env(.0012, span, 1.45)
                +.83*self.band(2.7*f, 8.7*f)*self.env(.00034, .016))


def valley(x, rng, gain):
    # 谷壁からの拡散反射。異なる距離の反射ごとに高域を減らす。
    size = 1 << (len(x)+n(.68)).bit_length()
    f = np.fft.rfftfreq(size, 1/SR)
    taps = np.zeros(n(.68))
    for delay, level, width in [(.081, 1., .019), (.143, .74, .055),
                                (.229, .55, .09), (.369, .34, .12), (.49, .14, .18)]:
        noise = rng.normal(size=n(width))*np.hanning(n(width))
        add(taps, delay, noise, level/np.linalg.norm(noise))
    response = np.fft.rfft(taps, size)*(1-np.exp(-(f/146)**4))/(1+(f/1340)**2)
    return x+gain*np.fft.irfft(np.fft.rfft(x, size)*response)[:len(x)]


def fuse(v):
    t, r = v.t, v.r
    u = np.minimum(t/RUN, 1.)
    hiss = v.morph([(870, 2700), (1030, 3610), (1280, 4790)], u)
    hiss += .63*v.band(856, 1640)
    x = (.17+.16*u)*hiss*v.rough(7, 25, .31)*v.rough(63, 343, .27)
    x *= (.27+.73*ramp(t/.067))*(1-.25*ramp((t-RUN)/.27))
    for i, at in enumerate(SPARKS):
        q = v.piece(.085)
        f = r.uniform(820, 1320)*(1+.15*at/RUN)
        y = (q.band(f, 2.1*f)*q.env(.00031, r.uniform(.009, .023))
             +1.32*q.band(2320, 5300)*q.env(.0001, .004)
             +.45*q.band(490, 1180)*q.env(.001, .026))
        add(x, at, unit(y), 3.45 if i in (1, 9, 14, 17) else r.uniform(1.42, 2.65))
    return np.tanh(.34*x)*ramp((t[-1]-HUSH-t)/.054)


def explosion(v):
    x = np.zeros_like(v.t)
    r = v.r
    for at, gain in BLASTS:
        q = v.piece(1.32)
        t, b, e = q.t, q.band, q.env
        # 近接の破断面、急な圧力変化、広い帯の乱流を別々に落とす。
        click = 2.15*b(530, 9450)*e(.00012, .0028)
        tear = 1.36*b(1010, 4220)*q.rough(120, 620, .36)*e(.0007, RIP, 1.18)
        pitch = 45+64*np.exp(-t/.081)+4.7*b(11, 38)
        shock = np.sin(2*np.pi*np.cumsum(pitch)/SR)
        low = q.morph([(67, 123), (47, 91), (39, 73)], t/PUSH)
        body = (1.05*shock+.91*low)*e(.005, PUSH, .94)
        gust = q.morph([(147, 961), (119, 623), (103, 395)], t/GUST)
        wind = gust*q.rough(17, 86, .23)*e(.003, GUST, 1.26)*ramp((GUST+.024-t)/.06)
        smoke = (.28*b(70, 145)+.38*b(157, 420))*e(.105, .81, 3.37)
        y = np.tanh(.54*(click+tear+body+1.14*wind+.41*smoke))
        # 直前の圧が重なって次の破裂を隠さないよう、その瞬間だけ沈める。
        x *= 1-.80*ramp((v.t-at+.039)/.031)*ramp((at+.111-v.t)/.103)
        add(x, at, y*(.71+.29*e(.001, .033)), gain)
    for i in range(78):
        at = r.uniform(*DEBRIS)
        q = v.piece(.132)
        if i % 5:
            y = q.band(560, r.uniform(1490, 4460))*q.env(.0006, r.uniform(.005, .024))
        else:
            y = q.timber(r.uniform(236, 496), .072)
        add(x, at, unit(y), r.uniform(.047, .245)*np.exp(-2.6*(at-DEBRIS[0])))
    return valley(x, r, .074)


def breaking(v):
    x = np.zeros_like(v.t)
    for i, at in enumerate(SPLITS):
        q = v.piece(.27)
        last = i == len(SPLITS)-1
        f = 182 if last else v.r.uniform(216, 354)
        span = .151 if last else v.r.uniform(.046, .093)
        y = q.timber(f, span)
        y += .64*q.band(610, 2430)*q.rough(76, 489, .53)*q.env(.00055, .027)
        # 繊維の裂けが本体より数ms遅れる
        add(y, v.r.uniform(.004, .014), .61*q.band(333, 1520)*q.env(.0003, .023))
        if last:
            y += .93*q.band(90, 209)*q.env(.003, .163)
        gain = 1. if last else (.86 if i in (0, 5, 11, 14) else v.r.uniform(.29, .68))
        add(x, at, unit(np.tanh(.56*y)), gain)
    return x


def splash(v):
    t, r = v.t, v.r
    x = (v.band(79, 248)+.61*v.band(140, 395))*v.env(.006, WATER_HIT, .89)
    x += .49*v.band(413, 1470)*v.env(.0016, .071)
    rise, span = SPRAY
    foam = v.morph([(387, 1400), (522, 3210), (403, 1730)], t/span)
    x += (.67*foam+.43*v.band(358, 859))*v.rough(6, 31, .31)*v.rough(46, 195, .23)*v.env(rise, span, 1.74)
    # 水柱の崩れと大小の気泡。小さな泡ほど短く、高く、少しだけ上ずる。
    for i in range(159):
        at = r.uniform(*DROPS)
        q = v.piece(.094)
        f = r.uniform(445, 1960)
        width = .016*(1060/f)**.6
        phase = 2*np.pi*f*(q.t+.057*q.t**2/width)
        y = (np.sin(phase)+.73*q.band(.71*f, 1.76*f))*q.env(.001, width)
        y += q.band(723, 3440)*q.env(.00043, .004)
        add(x, at, unit(y), r.uniform(.057, .45)*ramp((DROPS[1]-at)/.69))
    return np.tanh(.56*x)


def deflect(v, index):
    # 共振の始まりをわずかに散らし、上の部分音ほど先に止める。
    freqs = [(986, 1591, 2317, 3283, 4741), (874, 1417, 1982, 3059, 4133)][index]
    x = (1.49*v.band(704, 1820)*v.env(.00049, .033)
         +1.46*v.band(2960, 6220)*v.env(.00016, METAL_HEAD, 1.06)
         +.84*v.band(305, 735)*v.env(.0011, .043))
    ring = np.zeros_like(x)
    for j, (f, amp) in enumerate(zip(freqs, (.47, .62, .58, .48, .29))):
        ring += amp*v.modes([f], .0042)*v.env(.0016-.00024*j, RINGS[index]*(1-.072*j), 1.76)
    x += ring+.46*v.band(1250, 3670)*v.env(.002, .084)
    x *= ramp((RINGS[index]-v.t)/.029)
    return np.tanh(.64*x)*(.75+.25*v.env(.0005, .019))


def gate(v):
    x = v.timber(296, .089)
    add(x, BOLT, v.timber(219, .102)+.56*v.band(88, 184)*v.env(.003, .11), .83)
    start, end = HINGE
    q = v.piece(end-start)
    t = q.t
    # 重い扉の引っ掛かり。滑る間に木の低い摩擦が残る。
    friction = q.morph([(93, 263), (151, 429), (102, 346)], t/t[-1])
    friction *= q.rough(3, 9, .69)*q.rough(20, 69, .56)
    for at in (.033, .103, .152, .19, .227, .317, .444, .482, .541, .58, .617, .66):
        z = v.piece(.128)
        add(friction, at, z.band(166, 419)*z.env(.002, .071), 1.25)
    # 軸が細かく滑って止まる。滑りの速さと強さを独立に変える。
    speed = 58+22*np.tanh(q.band(3, 15))+12*q.band(23, 94)
    slips = np.flatnonzero(np.diff(np.floor(np.cumsum(speed)/SR)))
    for j in slips:
        z = v.piece(.046)
        snap = z.band(142, 397)+.27*z.band(349, 749)
        add(friction, j/SR, snap*z.env(.0007, .024), v.r.uniform(.35, 1.53))
    add(x, start, friction*ramp(t/.041)*ramp((t[-1]-t)/.074), .235)
    stop = (v.timber(173, .168)+1.27*v.band(65, 157)*v.env(.004, .225, 1.21)
            +.52*v.band(526, 1841)*v.env(.0007, .037))
    add(x, STOP, stop)
    return np.tanh(.49*x)


def appear(v):
    t = v.t
    x = v.morph([(60, 111), (75, 165), (60, 116)], t/FLAME)*v.rough(4, 12, .32)
    x *= (.036+.47*ramp(t/FLAME))*ramp((FLAME+.258-t)/.28)
    fire = v.morph([(139, 403), (202, 1510), (153, 613)], t/.378)
    fire = (.94*fire+.58*v.band(149, 340))*v.rough(14, 55, .24)
    add(x, FLAME, fire*v.env(.042, .489, 1.77))
    glass = .3*v.modes([1661, 2147, 2839], .008)+v.band(1563, 2860)
    add(x, COLD, glass*v.env(.067, CHILL-.067, 1.37)*ramp((CHILL-t)/.105), .041)
    return np.tanh(.51*x)


def shout(q, at):
    """声門が閉じる周期ごとに揺らぎを与え、喉と口の共鳴を通す。"""
    t, r = q.t, q.r
    u = t/t[-1]
    base = r.uniform(106, 161)
    pitch = np.interp(u, [0, .19, .56, .77, 1],
                      [base-16, base+r.uniform(0, 18), base+r.uniform(-9, 14),
                       base+r.uniform(-19, 11), base-r.uniform(14, 38)])
    pitch += 6*q.band(2, 11)+4*q.band(24, 125)
    cycles = np.cumsum(np.clip(pitch, 95, 190))/SR+r.random()
    # 分数サンプルのパルス列。がなり・息漏れで周期の揃いすぎを崩す。
    j = np.flatnonzero(np.diff(np.floor(cycles)))
    a = (np.ceil(cycles[j])-cycles[j])/(cycles[j+1]-cycles[j])
    pulses = r.uniform(.55, 1.45, len(j))
    pulses[r.random(len(j)) < .084] *= .12
    source = r.normal(size=len(t))*.018
    source[j] += pulses*(1-a)
    source[j+1] += pulses*a
    size = 1 << (len(t)+1023).bit_length()
    f = np.fft.rfftfreq(size, 1/SR)
    excitation = np.fft.rfft(source, size)*(1-np.exp(-(f/82)**6))
    tract = r.uniform(.89, 1.065)

    def vowel(opening):
        def resonance(hz, width):
            return 1/(1+((f-hz*tract)/width)**2)
        h = (.36*np.exp(-(f/435)**2)+resonance(369+155*opening, 82)
             +.74*resonance(731+185*opening, 105)+.092*resonance(2490, 212))
        return np.fft.irfft(excitation*h)[:len(t)]

    # 声を張る山で「オ」が開く。先に叫び出す者と後から加わる者でずらす。
    effort_at = CREST+r.uniform(-.34, .34)
    open_group = np.exp(-((t+at-effort_at)/.68)**2)
    opening = np.clip(r.uniform(.02, .32)+.29*np.sin(np.pi*u)
                      +.57*open_group+.18*q.band(2, 8), 0, 1)
    voice = (1-opening)*vowel(0)+opening*vowel(1)
    # 拳を突き上げるような短い叫びと息の切れ目を声ごとに作る。
    effort = q.rough(4, 21, .51)
    voice *= effort*(1-.77*np.exp(-((u-r.uniform(.28, .74))/.047)**2))
    env = ramp(t/r.uniform(.051, .354))*ramp((t[-1]-t)/r.uniform(.2, .69))
    return voice*env/np.std(voice)


def crowd(v):
    t, r = v.t, v.r
    x = np.zeros_like(t)
    for i in range(MEN):
        at = r.uniform(0, RALLY*.87) if i < MEN*.59 else r.uniform(RALLY*.76, CREST-.16)
        end = min(t[-1]-.19, r.uniform(max(at+.81, CREST-.26), t[-1]+.03))
        add(x, at, shout(v.piece(end-at), at), r.uniform(.4, 1.38))
    x /= np.std(x)
    air = (.58*v.band(147, 523)+.33*v.band(499, 1220)+.085*v.band(1310, 2610))
    mass = (x+.46*air)*v.rough(2, 6, .115)
    shape = np.interp(t, [0, RALLY, CREST-.31, CREST, CREST+.24, t[-1]-.47, t[-1]],
                      [.013, .61, .74, 1., .89, .21, 0.])
    return valley(mass*shape, r, .136)


def finish(x):
    # ゼロ位相で不要な超低域と高域を落とす。残った直流は発音中だけで補正。
    z = np.pad(x, 2048)
    f = np.fft.rfftfreq(len(z), 1/SR)
    h = (1-np.exp(-(f/31)**8))*np.exp(-(f/9140)**8)
    y = np.fft.irfft(np.fft.rfft(z)*h, len(z))[2048:-2048]
    y *= ramp(np.arange(len(y))[::-1]/n(.024))
    w = y*y
    return y-w*(y.sum()/w.sum())


def pcm(x, db=-3):
    peak = round(32768*10**(db/20))
    a = np.rint(unit(x)*peak).astype(np.int32)
    # 丸め残差を非ピークの発音中のサンプルへ 1 LSB ずつ分配
    err = int(a.sum())
    if err:
        idx = np.flatnonzero((abs(a)>16) & (abs(a)<peak))
        a[idx[np.linspace(0, len(idx)-1, abs(err), dtype=int)]] -= np.sign(err)
    assert a.sum() == 0 and a[0] and a[-1] == 0 and max(abs(a)) == peak
    return a.astype('<i2')


def synth(name):
    sounds = dict(hashi_doukasen=fuse, hashi_bakuhatsu=explosion, hashi_oreru=breaking,
                  hashi_mizu=splash, hajiku_1=lambda v: deflect(v, 0),
                  hajiku_2=lambda v: deflect(v, 1), kanmon_hiraku=gate,
                  toki_no_koe=crowd, kyoteki_deru=appear)
    v = Sound(LENGTH[name], np.random.default_rng(SEED+list(sounds).index(name)))
    return pcm(finish(sounds[name](v)), -6 if name == 'toki_no_koe' else -3)


def write(path, a):
    with wave.open(str(path), 'wb') as w:
        w.setparams((1, 2, SR, 0, 'NONE', ''))
        w.writeframes(a.tobytes())


def comparison():
    hits = [(i*STEP, 'hajiku_'+str(i%2+1), 1.) for i in range(DEFLECTS)]
    cut_at = hits[-1][0]+LENGTH[hits[-1][1]]+GAP
    return hits+[(cut_at+i*STEP, 'karui_kiri_1', 1.) for i in range(CUTS)]


def mix(bank, events):
    x = np.zeros(max(n(at)+len(bank[k]) for at, k, g in events))
    for at, k, g in events:
        add(x, at, bank[k], g)
    return pcm(x)


def main(root):
    root.mkdir(parents=True, exist_ok=True)
    bank = {}
    for name in LENGTH:
        a = synth(name)
        write(root/(name+'.wav'), a)
        bank[name] = a.astype(float)
    write(root/'tameshi_hashi.wav', mix(bank, BRIDGE))
    # 唯一の外部 WAV は聞き比べの後半のみ。
    with wave.open(str(REFERENCE), 'rb') as w:
        if (w.getframerate(), w.getnchannels(), w.getsampwidth()) != (SR, 1, 2):
            raise ValueError('斬撃の形式が異なります')
        bank['karui_kiri_1'] = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(float)
    write(root/'tameshi_hajiku.wav', mix(bank, comparison()))


if __name__ == '__main__':
    main(Path(sys.argv[1] if len(sys.argv)>1 else 'out'))
