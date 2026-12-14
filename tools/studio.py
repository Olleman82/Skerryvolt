"""Small offline instrument rack for the game. No sample files or MIDI imports."""
from pathlib import Path
import math, random, wave, subprocess
import numpy as np
from functools import lru_cache

ROOT=Path(__file__).resolve().parents[1]
S=44100
rng=np.random.default_rng(11611)
def times(d):return np.arange(int(d*S))/S
def hz(m):return 440.*(2.**((m-69)/12))
def adsr(t,s,a=.007,d=.08,v=.72,r=.08):
    return np.interp(t,[0.,a,a+d,s,s+r],[0.,1.,v,v,0.]) if s>a+d else np.interp(t,[0.,a,s,s+r],[0.,1.,v,0.])
def osc(phase,shape='sine'):
    phase=phase%1.
    if shape=='tri':return np.abs(phase-.5)*4-1.
    if shape=='pulse':return (phase<.26)*1.58-.41
    if shape=='square':return (phase<.5)*2.-1.
    if shape=='saw':return phase*2-1.
    return np.sin(phase*(2*math.pi))

def smooth(x,n):
    if n<=1:return x
    y=np.cumsum(x)
    return (y-np.concatenate([np.zeros(n),y[:-n]]))/n

@lru_cache(maxsize=1250)
def tone(key,inst,d):
    f=hz(key)
    release={'brass':.13,'bells':.52,'pad':.42,'marimba':.196,'lead':.055,'keys':.264}.get(inst,.069)
    t=times(d+release)
    vibrato=.004*osc(t*5.61)*np.maximum(0.,np.minimum(t-.075,.32))
    p=(t+vibrato*.116)*f
    if inst=='lead':
        wobble=.015*osc(4*t)+.21
        p+=.045*osc(6*t)*np.minimum(.69,t)
        y=((p%1.<wobble)*1.5-.44)*.484+osc(p)*.456+osc(2*p+.06)*.124
        y=smooth(y,6)*adsr(t,d,.003,.038,.74,.052)
    elif inst=='second':
        y=(osc(p,'tri')*.823+osc(p*1.003,'square')*.13)*adsr(t,d,.007,.051,.63,.064)
    elif inst=='bass':
        p+=.046*(1-np.exp(-84*t))
        y=(.78*osc(p)+.453*osc(p,'tri')+.18*osc(p*2)+osc(p*3)*np.exp(-22*t)*.346)
        y*=adsr(t,d,.003,.081,.65,.065)
    elif inst=='marimba':
        q=math.pi*2*p
        y=(np.sin(q+1.946*np.exp(-25*t)*np.sin(q*2.016))+.31*np.sin(q*4.02)*np.exp(-17*t)+.17*np.sin(q*9.07)*np.exp(-35*t))
        y*=np.exp(-8.1*t)*adsr(t,d,.002,.06,.87,.185)
    elif inst=='bells':
        q=math.pi*2*p
        y=(np.sin(q)+.34*np.sin(q*2.022)*np.exp(-6*t)+.154*np.sin(q*3.812)*np.exp(-8*t)+.19*np.sin(q*6.44)*np.exp(-13*t))
        y*=np.exp(-4.2*t)*adsr(t,d,.002,.094,.92,.49)
    elif inst=='keys':
        q=math.pi*2*p
        y=np.sin(q+np.sin(q*3.005)*.72*np.exp(-6*t))+.32*np.sin(q*1.003)+.145*np.sin(q*2.004)
        y*=np.exp(-2.*t)*adsr(t,d,.003,.039,.77,.24)
    elif inst=='brass':
        # Two horns playing in unison, a scoop on the attack and a brighter bell at the peak.
        p+=.023*osc(5*t)-.098*(1-np.exp(-72*t))
        y=np.zeros_like(t)
        for k in range(1,10):
            harm=(.81*osc(p*k)+.66*osc(p*1.004*k+.04)+.33*osc(p*.997*k+.2))
            y+=harm*np.exp(-.238*k)/math.sqrt(k)*(.62+.52*np.exp(-18*t))
        y*=adsr(t,d,.022,.054,.691,.118)
    elif inst=='pad':
        y=sum(osc(p*k+.18*i,'saw') for i,k in enumerate([.9943,.998,1.,1.005,1.008]))*.4
        y=smooth(smooth(y,17),17)*adsr(t,d,.185,.12,.89,.41)
    elif inst=='twinkle':
        y=smooth(osc(p,'square'),6)*adsr(t,d,.002,.06,.5,.056)
    else:
        raise ValueError(inst)
    return y.astype('f')

def drum(instrument):
    t=times(.59)
    n=rng.normal(size=len(t))
    if instrument=='K':
        return (osc(t*50+2.404*(1-np.exp(-49*t)))*np.exp(-t*11.83)*1.261+n*.235*np.exp(-t*177))*np.minimum(t*1347,1.)
    if instrument=='S':
        return (osc(t*183+.281*(1-np.exp(-56*t)))*np.exp(-35*t)*.61+(n-smooth(n,8))*.312*np.exp(-t*16)+smooth(n,4)*.68*np.exp(-17.4*t))
    if instrument=='R':
        return .625*osc(t*654+.1)*np.exp(-96*t)+n*.116*np.exp(-52*t)
    if instrument=='T':
        return (osc(108*t+.715*(1.-np.exp(-t*27.)))+.155*n*np.exp(-38*t))*np.exp(-t*12.1)
    if instrument=='C':
        return (n-smooth(n,8))*.289*np.exp(-t*7.9)*(.953+.331*osc(50*t))
    return (n-smooth(n,4))*np.exp(-t*(23.5 if instrument=='O' else 68.3))*.34
DRUMS={name:drum(name) for name in 'KSRTCOH'}

class Mix:
    def __init__(self,length,tempo=60,loops=False):
        self.beat=60./tempo
        self.n=round(S*length*self.beat)
        self.data=np.zeros((self.n,2),dtype='f')
        self.wet=np.zeros_like(self.data)
        self.loop=loops
    def add(self,start,data,gain,pan=0,send=.0):
        i=round(start*S*self.beat)
        buf=data[:,None]*np.array([np.sqrt(.5-.5*pan),np.sqrt(.5+.5*pan)],dtype='f')*gain
        if not self.loop:
            if i>=self.n:return
            if i<0:buf=buf[-i:];i=0
        i%=self.n
        n=min(self.n-i,len(buf))
        self.data[i:i+n]+=buf[:n]
        if send:self.wet[i:i+n]+=buf[:n]*send
        if self.loop and n<len(buf):
            self.data[:len(buf)-n]+=buf[n:]
            if send:self.wet[:len(buf)-n]+=buf[n:]*send
    def note(self,b,key,d,inst='lead',gain=.28,pan=0,send=.21):
        if key<=0:return
        self.add(b,tone(key,inst,round(d*self.beat,4)),gain,pan,send)
    def kit(self,at,s,vol,pan=0):
        self.add(at,DRUMS[s],vol,pan,.121 if s!='K' else .032)
    def sweep(self,at,secs,notes,shape,vol,pan=.0,send=.112,decay=1.,steps=0):
        t=times(secs)
        u=t/secs
        m=np.interp(u,np.linspace(0,1,len(notes)),notes)
        if steps>0:m=np.round(m*steps)/steps
        wave=osc(np.cumsum(hz(m))/S,shape)*(1.-u)**decay*np.minimum(np.minimum(t*675,1.),(secs-t)*198)
        self.add(at,smooth(wave,6),vol,pan,send)
    def noise(self,at,secs,volume,lo=4,decay=2.1,pan=0):
        t=times(secs)
        x=smooth(rng.standard_normal(len(t)),lo)*math.sqrt(lo)
        self.add(at,x*(1.-t/secs)**decay*np.minimum(1,t*407),volume,pan,.065)
    def save(self,name,target=-16.,peak=.9,vorbis=False):
        signal=self.data
        # Stereo early reflections with an asymmetric late tail.
        wet=self.wet
        for offset,amp in [(.037,.331),(.059,.298),(.092,.251),(.142,.29),(.203,.215),(.291,.178),(.329,.147),(.508,.119),(.647,.075)]:
            k=round(offset*S)
            for ch in [0,1]:
                n=k+ch*173
                if n>=self.n:continue
                signal[n:,ch]+=wet[:-n,1-ch]*amp
                if self.loop:signal[:n,ch]+=wet[-n:,1-ch]*amp
        signal-=signal.mean(axis=0)
        if not self.loop:
            signal[-min(2600,self.n):]*=np.linspace(1.,0.,min(2600,self.n))[:,None]
        rms=math.sqrt(np.mean(signal**2))
        source_gain=10**(target/20)/max(.0001,rms)
        signal*=min(source_gain,1.71/max(.001,np.max(np.abs(signal))))
        signal=np.tanh(signal)*peak
        filename=(ROOT/'work' if vorbis else ROOT/'game/sounds')/(name+'.wav')
        with wave.open(str(filename),'wb') as out:
            out.setparams((2,2,S,0,'NONE','not compressed'))
            out.writeframes((signal*32766).astype('<i2').tobytes())
        if vorbis:
            subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(filename),'-c:a','libvorbis','-q:a','6',str(ROOT/'game/sounds'/(name+'.ogg'))],check=True)
        print(name,round(self.n/S,3),'s',round(10*np.log10(np.mean(signal**2)),1),'dB RMS',flush=True)
