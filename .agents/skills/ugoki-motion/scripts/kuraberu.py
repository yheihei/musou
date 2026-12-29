"""前後の動きを、太さのある棒の体で横と後ろから並べる（Skill の ugoki-motion。Studio は要らない。ImageMagick を使う）。

使い方:
  python3 -B .agents/skills/ugoki-motion/scripts/kuraberu.py <直す前のリポジトリ> <直した後のリポジトリ> <出力の場所> 人物 [動き …]

- 直す前のリポジトリは、直す前の commit を git worktree か git archive で別の場所に出したもの
- 上から 前 横・後 横・前 後ろから・後 後ろから。青が左、橙が右の手足。★は当たる瞬間。横の絵の目盛りは地面で、体が進むと流れる
"""
import sys,os,json,subprocess
class SVG:
    """描く命令を SVG にためる（Pillow が無いので ImageMagick で png にする）"""
    def __init__(s,w,h): s.w,s.h,s.o=w,h,[]
    def c(s,x): return "rgb(%d,%d,%d)"%x
    def line(s,p,fill,width=1):
        (a,b),(c,d)=(p if len(p)==2 else (p[:2],p[2:])); s.o.append(f'<line x1="{a:.1f}" y1="{b:.1f}" x2="{c:.1f}" y2="{d:.1f}" stroke="{s.c(fill)}" stroke-width="{width}" stroke-linecap="round"/>')
    def ellipse(s,b,fill): s.o.append(f'<circle cx="{(b[0]+b[2])/2:.1f}" cy="{(b[1]+b[3])/2:.1f}" r="{(b[2]-b[0])/2:.1f}" fill="{s.c(fill)}"/>')
    def text(s,p,t,font=None,fill=(0,0,0)): s.o.append(f'<text x="{p[0]:.1f}" y="{p[1]+13:.1f}" font-size="14" font-family="Hiragino Sans" fill="{s.c(fill)}">{t}</text>')
    def save(s,f):
        open(f[:-3]+"svg","w").write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{s.w}" height="{s.h}"><rect width="100%" height="100%" fill="rgb(246,244,238)"/>'+"".join(s.o)+"</svg>")
        subprocess.run(["magick",f[:-3]+"svg",f],check=True); os.remove(f[:-3]+"svg")
MAE,ATO=map(os.path.abspath,sys.argv[1:3])
DUMP='''
import sys,json; W,name=sys.argv[1:3]; sys.argv=sys.argv[:1]; sys.path.insert(0,W+"/kensho/meshy-rig/tools/ugoki")
import hito_clips as H, hakaru; from hito_kata import kata_of
rig,cs,bk=H.solve(name); sc=1/hakaru.stud_of(H.SOSA[name][0] if name in H.SOSA else name); from hito import Hito; h=Hito(rig); o={}
for c in cs:
    k=(kata_of(c.name) or dict(fumikomi=0))["fumikomi"]; u=[] if c.utsu is None else list(c.utsu) if isinstance(c.utsu,(list,tuple)) else [c.utsu]
    f=(lambda t:c.susumi(t)*h.leg*sc) if c.adv else (lambda t:sum(k*max(0,min(1,(t-x+.095)/.14)) for x in u))
    b=rig.rest_pos; te={s:rig.rest_rot[s+"Hand"] for s in("Left","Right")}
    from rig import qrot
    P=[]
    for i,(p,w) in enumerate(zip(bk[c.name]["pos"],bk[c.name]["world"])):
        q={j:[v*sc for v in p[j]] for j in p}
        for s in("Left","Right"):
            y=qrot(w[s+"Hand"],(0,1,0)); q[s+"Saki"]=[p[s+"Hand"][a]*sc+y[a]*0.35 for a in range(3)]
        y=qrot(w["Head"],(0,1,0)); z=qrot(w["Head"],(0,0,1)); q["Kao"]=[p["Head"][a]*sc+y[a]*.55+z[a]*.6 for a in range(3)]; q["Atama"]=[p["Head"][a]*sc+y[a]*.55 for a in range(3)]
        for a in q.values(): a[2]+=f(i/60)
        P.append(q)
    o[c.name]=dict(u=u,L=c.length,P=P)
print(json.dumps(o))
'''
def dump(w,name): return json.loads(subprocess.run([sys.executable,"-B","-c",DUMP,w,name],capture_output=True,text=True,check=True).stdout.splitlines()[-1])
HONE=[("Hips","Spine",.62),("LeftUpLeg","LeftLeg",.42),("LeftLeg","LeftFoot",.34),("LeftFoot","LeftToeBase",.3),("RightUpLeg","RightLeg",.42),("RightLeg","RightFoot",.34),("RightFoot","RightToeBase",.3),
 ("LeftArm","LeftForeArm",.28),("LeftForeArm","LeftHand",.24),("LeftHand","LeftSaki",.2),("RightArm","RightForeArm",.28),("RightForeArm","RightHand",.24),("RightHand","RightSaki",.2),("Spine","Head",.5)]
IRO={"L":(90,150,230),"R":(235,120,70),"-":(150,150,160)}
def egaku(d,p,ox,oy,s,view,z0):
    if view=="yoko": pr=lambda v:(ox+(v[2]-z0)*s,oy-v[1]*s,v[0])
    else: pr=lambda v:(ox-v[0]*s,oy-v[1]*s,-v[2])
    L=[]
    for a,b,w in HONE:
        A,B=pr(p[a]),pr(p[b]); L.append(((A[2]+B[2])/2,A,B,w*s,IRO["L" if a.startswith("Left") else "R" if a.startswith("Right") else "-"]))
    K=pr(p["Atama"]); L.append((K[2],K,K,1.5*s,(200,190,180)))
    for z,A,B,w,c in sorted(L,key=lambda x:x[0]):
        if view=="yoko": pass
        f=.65+.35*max(0,min(1,(z+1)/2)); c=tuple(int(x*f) for x in c); r=w/2
        d.line([A[:2],B[:2]],fill=c,width=max(1,int(w)))
        for q in(A,B): d.ellipse([q[0]-r,q[1]-r,q[0]+r,q[1]+r],fill=c)
    k=pr(p["Kao"]); 
    if view=="yoko": d.ellipse([k[0]-2,k[1]-2,k[0]+2,k[1]+2],fill=(20,20,20))
def main():
    out,name,*M=sys.argv[3:]; os.makedirs(out,exist_ok=True)
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(2) as x: A,B=x.map(lambda w:dump(w,name),(MAE,ATO))
    fo=None
    for m in M or [k for k in B if k!="Kamae"]:
        L=B[m]["L"]; u=B[m]["u"]; N=14; S=26; CW=150; CH=190
        if u and len(u)==1:
            a,b=max(0,u[0]-.3),min(L,u[0]+.35); T=[a+(b-a)*i/(N-3) for i in range(N-2)]; T=[u[0] if abs(x-u[0])==min(abs(y-u[0]) for y in T) else x for x in T]; T=[0]+T+[L] if a>.05 else T+[(b+L)/2,L]  # 当たるコマを必ず入れる
        else: T=[L*i/(N-1) for i in range(N)]
        d=im=SVG(CW*N,CH*4+20)
        for r,(X,v,t) in enumerate(((A,"yoko","前 横"),(B,"yoko","後 横"),(A,"ushiro","前 後ろから"),(B,"ushiro","後 後ろから"))):
            y=20+CH*(r+1)-14; d.line([0,y,CW*N,y],fill=(170,160,150)); d.text((4,y-CH+16),t,font=fo,fill=(0,0,0))
            for i,tt in enumerate(T):
                p=X[m]["P"][min(len(X[m]["P"])-1,int(round(tt*60)))]; c=CW*i+CW/2
                if v=="yoko":
                    # 地面の目盛りを体の進みに合わせてずらし、足の滑りを見えるようにする
                    z0=p["Hips"][2]*.0+(X[m]["P"][min(len(X[m]["P"])-1,int(round(tt*60)))]["Hips"][2])
                    for g in range(-3,14):
                        gx=c+(g-z0)*S
                        if CW*i<gx<CW*(i+1): d.line([gx,y,gx,y+5],fill=(120,110,100))
                    egaku(d,p,c,y,S,v,z0)
                else: egaku(d,p,c,y,S,v,0)
                if r==0: d.text((CW*i+60,2),f"{tt:.2f}"+("★" if any(abs(tt-x)<.02 for x in u) else ""),font=fo,fill=(160,0,0))
        im.save(f"{out}/{name}_{m}.png")
if __name__=="__main__": main()
