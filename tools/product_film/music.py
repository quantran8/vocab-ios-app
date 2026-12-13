"""Synthesizes the film's soundtrack: 120 BPM, D major; every section starts on a cut of film.html.

Run through film.py (needs numpy and ffmpeg)."""
import subprocess, sys, wave
from pathlib import Path
import numpy as np
OUT=Path(sys.argv[1])
sr=48000; L=68.5; n=int(sr*L); rng=np.random.default_rng(7); t_=np.arange(n)/sr
bus={k:np.zeros((n,2)) for k in('pad','arp','bass','dr','fx','lead')}
f=lambda m:440*2**((m-69)/12)
def add(b,t,x,g=1,pan=0):
    i=int(t*sr); 
    if i>=n: return
    x=x[:n-i]; l=np.cos((pan+1)*np.pi/4)*1.2; r=np.sin((pan+1)*np.pi/4)*1.2
    bus[b][i:i+len(x),0]+=x*g*l; bus[b][i:i+len(x),1]+=x*g*r
def env(N,a,d,s=0,rl=.05):
    t=np.arange(N)/sr; e=np.minimum(t/a,1)*(s+(1-s)*np.exp(-np.maximum(t-a,0)/d)); k=int(rl*sr); e[-k:]*=np.linspace(1,0,k); return e
def lp(x,fc):
    X=np.fft.rfft(x,axis=0); fr=np.fft.rfftfreq(len(x),1/sr); g=1/(1+(fr/fc)**4); return np.fft.irfft(X*(g if x.ndim==1 else g[:,None]),len(x),axis=0)
def hp(x,fc): return x-lp(x,fc)
def saw(fr,N,h=14):
    t=np.arange(N)/sr; return sum(np.sin(2*np.pi*fr*k*t+k*fr)/k*np.exp(-k/6) for k in range(1,h) if fr*k<16000)
# D major: D A/C# Bm G
CH=[[50,57,62,66,69],[49,57,61,64,69],[47,54,62,66,69],[43,55,59,62,66]]; BA=[38,37,35,31]
def chord(i): return CH[i%4],BA[i%4]
def pad(t,d,ch,g,fc=1800):
    N=int((d+.5)*sr); x=np.zeros((N,2))
    for m in ch:
        for c,dt in((0,-.06),(1,.06)): x[:,c]+=saw(f(m+dt),N,10)
    e=np.minimum(np.arange(N)/sr/.25,1)*np.minimum((N-np.arange(N))/sr/.5,1); x=lp(x*e[:,None],fc); i=int(t*sr); x=x[:n-i]; bus['pad'][i:i+len(x)]+=x*g
def pluck(t,m,g,pan=0,d=.22,b='arp'):
    N=int(.9*sr); tt=np.arange(N)/sr; x=(np.sin(2*np.pi*f(m)*tt)+.45*np.sin(4*np.pi*f(m)*tt)*np.exp(-tt/.08)+.2*np.sin(2*np.pi*f(m)*4.01*tt)*np.exp(-tt/.03))*env(N,.003,d); add(b,t,x,g,pan)
kN=int(.35*sr); kt=np.arange(kN)/sr; KICK=np.sin(2*np.pi*(48*kt+ (130-48)*.028*(1-np.exp(-kt/.028))))*np.exp(-kt/.13)*np.minimum((kN-np.arange(kN))/800,1)
cN=int(.22*sr); ct=np.arange(cN)/sr; CLAP=hp(lp(rng.standard_normal(cN),7000),900)*(np.exp(-ct/.05)+.6*np.exp(-((ct-.012)/.004)**2)); CLAP/=abs(CLAP).max()
hN=int(.07*sr); HAT=hp(rng.standard_normal(hN),8000)*np.exp(-np.arange(hN)/sr/.016); HAT/=abs(HAT).max()
def riser(t,d,g):
    N=int(d*sr); u=np.arange(N)/N; x=rng.standard_normal(N); y=lp(x,900)*(1-u)+hp(lp(x,7000),1200)*u; add('fx',t,y*u**2.5,g)
def boom(t,g=1):
    N=int(2.2*sr); tt=np.arange(N)/sr; x=np.sin(2*np.pi*(38*tt+60*.06*(1-np.exp(-tt/.06))))*np.exp(-tt/.6); add('fx',t,x,g); z=lp(rng.standard_normal(N),3500)*np.exp(-tt/.5); add('fx',t,z,g*.14)
def whoosh(t,g=.12):
    N=int(.6*sr); u=np.arange(N)/N; x=hp(lp(rng.standard_normal(N),4500),500)*np.sin(np.pi*u)**3; add('fx',t-.3,x,g)
kicks=[]
def kick(t,g=.9): kicks.append(t); add('dr',t,KICK,g)
# intro 0-4: dark, sparse; 4-9.5: the word keeps coming back, remembered at 7
pad(0,2,[38,50,57,62],.05,700); pad(2,1.9,[35,47,54,62],.05,600)
for i,m in enumerate([74,69,78,76]): pluck(.35+i*.25,m,.16,(-1)**i*.4,.5)
for i,m in enumerate([74,71,66,62]): pluck(1.6+i*.25,m,.14,(-1)**i*.4,.5)
riser(2.6,1.38,.32); boom(4,.45)
def seg(a,b,dr=1,arp=1,bass=1,pg=.05,fc=2200,off=0):
    t=a;i=0
    while t<b-1e-6:
        ch,ba=chord(int((t-4)//2)+off); d=min(2-((t-4)%2),b-t); pad(t,d,ch,pg,fc)
        s=t
        while s<t+d-1e-6:
            q=round((s-4)*4); 
            if bass and q%2==0 and not(q%8==0): pass
            if bass and q%4 in(0,3): 
                N=int(.24*sr); tt=np.arange(N)/sr; add('bass',s,np.tanh(1.6*(np.sin(2*np.pi*f(ba)*tt)+.35*np.sin(4*np.pi*f(ba)*tt)))*env(N,.005,.25,.4),.34)
            if arp:
                pat=[0,2,4,3,1,4,2,3]; pluck(s,ch[pat[q%8]]+12,.10*arp,.5*(-1)**q); 
                if arp>1: pluck(s+.125,ch[pat[(q+3)%8]]+24,.045*arp,-.5*(-1)**q,.12)
            if dr:
                if q%2==0: kick(s,.8)
                if q%4==2 : add('dr',s,CLAP,.26)
                if q%2==1 and dr>.5: add('dr',s,HAT,.13,.2)
                if dr>1: add('dr',s+.125,HAT,.06,-.3)
            s+=.25
        t+=d
seg(4,7,0,.45,0,.045,700); riser(5.9,1.1,.22); boom(7,.35); seg(7,9.5,.6,1.2,0,.06,3000); riser(8.7,.8,.2)
boom(9.5,.75); seg(9.5,13.5,0,.8,0,.045,1500)
riser(12.5,1,.15); seg(13.5,17.5,.6,1,1)
seg(17.5,20.5,.6,1,1,.055,2200); seg(20.5,21.5,0,.6,0,.045,1000); riser(20.4,1.1,.2); boom(21.5,.45); seg(21.5,23.5,1,1.5,1,.06,3200)  # review: Correct! at 21.5
seg(23.5,28,1,1,1)
seg(28,32.5,1,1.3,1,.055,2600)
for i in range(3): pluck(29+i,[74,78,81][i],.16,(-1)**i*.5,.5)
seg(32.5,36.5,2,1.5,1,.055,3000)  # practice until it sticks
seg(36.5,42.5,1,1,1,.05); seg(42.5,44.5,0,.8,0,.05,1400); riser(43,1.5,.28); boom(44.5,.4); seg(44.5,46.5,2,2,1,.06,3500)
seg(46.5,51.5,2,1,1); seg(51.5,54.5,2,1.4,1); seg(54.5,55,0,0,0,.04,900); riser(54,1,.26); boom(55,.6)
seg(55,56,0,1.2,0,.055,1800); seg(56,57.75,0,1.6,0,.085,4200); boom(56.3,.45); riser(56.8,.95,.28)
boom(57.75,.6); seg(58,62.5,2,2,1,.07,4200); riser(62,1,.25)
boom(63,.8); pad(63,4.6,[38,50,57,62,66,69,74],.07,2600)
for i,m_ in enumerate([62,66,69,74,78,81,86]): pluck(63+i*.125,m_,.15,(-1)**i*.4,.6)
for i,m_ in enumerate([78,74,81]): pluck(65+i*.5,m_,.08,(-1)**i*.5,.8)
for w in(4,13.5,17.35,23.4,32.5,46.4,51.6,55.9,58.1): whoosh(w)
# sidechain
sc=np.ones(n)
for k in kicks:
    i=int(k*sr); m=min(int(.3*sr),n-i); sc[i:i+m]=np.minimum(sc[i:i+m],.35+.65*(np.arange(m)/(.3*sr))**.8)
for b in('pad','bass','arp'): bus[b]*=(sc if b!='arp' else .5+.5*sc)[:,None]
# reverb
rN=int(2.4*sr); ir=rng.standard_normal((rN,2))*np.exp(-np.arange(rN)/sr/.55)[:,None]; ir=hp(lp(ir,6000),250); ir/=np.sqrt((ir**2).sum(0))
def rev(x): 
    m=2**int(np.ceil(np.log2(n+rN))); return np.fft.irfft(np.fft.rfft(x,m,axis=0)*np.fft.rfft(ir,m,axis=0),m,axis=0)[:n]
wet=rev(bus['arp']*.9+bus['pad']*.35+bus['fx']*.25+bus['dr']*.05)
mix=sum(bus.values())+wet*.55
R=str(Path(__file__).resolve().parents[2]/'Syll/Resources/Sounds')+'/'
for at,nm,g in((21.5,'vocab_correct',.5),(34.4,'vocab_correct',.3),(36.75,'click2',.5),(41.15,'click2',.4),(44.55,'vocab_correct',.5),(55,'challenge_picture',.45),(58.35,'celebrate_swoopWind',.22)):
    raw=subprocess.run(['ffmpeg','-v','error','-i',R+nm+'.wav','-f','f32le','-ar','48000','-ac','2','-'],capture_output=True).stdout; x=np.frombuffer(raw,np.float32).reshape(-1,2); i=int(at*sr); mix[i:i+len(x)]+=x[:n-i]*g
mix=hp(mix,28); mix*=np.minimum(1,(L-t_)/2.2)[:,None]; mix=np.tanh(mix/np.percentile(abs(mix),99.7)*.85)
w=wave.open(str(OUT),'wb'); w.setnchannels(2);w.setsampwidth(2);w.setframerate(sr);w.writeframes((mix*.9*32767).astype('<i2').tobytes());w.close()
