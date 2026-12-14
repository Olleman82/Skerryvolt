"""Relay promenade / Cistern swing / Starlight run. Original game score."""
from studio import *

# Chord tones voiced an octave above bass. The lead phrases use sixteen
# semiquaver slots per bar, with a little forward push on the upbeats.
C=(36,[60,64,67,71,74])
G=(31,[59,62,65,69,74])
Am=(33,[57,60,64,67,71])
F=(29,[57,60,64,65,69])
Em=(28,[55,59,62,64,67])
Dm=(38,[57,60,62,65,69])
Bb=(34,[58,62,65,69,72])
D=(38,[57,60,62,66,69])
A=(33,[57,61,64,67,71])
Ab=(32,[56,60,63,67,70])
E=(40,[56,59,62,64,68])
Fm=(29,[56,60,62,65,68])

# (start tick, pitch, length in sixteenths)
HEAD=[
 [(0,72,2),(3,76,1),(4,79,2),(6,81,3),(10,79,1),(12,76,1),(14,74,1)],
 [(0,71,2),(3,74,1),(4,77,2),(7,76,1),(8,74,3),(12,67,1),(14,71,1)],
 [(0,72,3),(4,76,1),(6,81,2),(8,84,1),(10,83,2),(12,79,1),(14,76,1)],
 [(0,77,2),(3,76,1),(4,74,2),(7,72,1),(8,69,4),(14,72,1)],
 [(0,71,2),(2,72,1),(4,76,3),(8,79,2),(11,83,1),(12,86,3)],
 [(0,85,2),(3,81,1),(4,79,2),(6,76,3),(10,73,2),(13,69,1),(14,71,1)],
 [(0,74,2),(3,77,1),(4,81,2),(6,79,1),(8,77,2),(10,76,2),(12,74,2),(14,72,1)],
 [(0,71,3),(4,67,2),(6,74,2),(9,76,2),(12,77,2),(15,71,1)]
]
BRIDGE=[
 [(0,81,3),(4,77,2),(7,76,2),(10,72,2),(12,69,3)],
 [(0,70,2),(3,74,1),(4,77,2),(7,81,1),(8,82,5),(14,77,1)],
 [(0,79,2),(3,76,1),(4,72,3),(7,67,1),(8,71,2),(11,72,1),(13,76,2)],
 [(0,75,3),(4,72,2),(6,68,2),(8,67,5),(14,72,1)],
 [(0,74,2),(2,72,2),(4,69,2),(7,65,1),(8,69,2),(10,72,2),(12,77,3)],
 [(0,76,2),(3,74,1),(4,71,3),(8,68,2),(11,71,1),(12,76,3)],
 [(0,81,3),(4,84,3),(8,83,2),(10,81,2),(12,79,2),(14,76,1)],
 [(0,74,4),(5,71,2),(8,67,3),(12,79,1),(13,77,1),(14,74,1),(15,71,1)]
]
def walk(edition='overworld'):
    main=edition=='overworld'
    bars=([C,G,Am,F,Em,A,Dm,G]*2+[F,Bb,C,Ab,Dm,E,Am,G]+[C,G,Am,F,Em,A,Dm,G] if main else [C,G,Am,F,Em,A,Dm,G])
    music=Mix(len(bars)*4,148 if main else 132,True)
    rr=random.Random(44)
    for i,(bass,chord) in enumerate(bars):
        b=4*i
        fill=i%8==7
        chorus=i>=24 or (i>=8 and i<16)
        bridge=16<=i<24
        pattern=(BRIDGE if bridge else HEAD)[i%8]
        for j,(step,m,d) in enumerate(pattern):
            t=b+step*.25+(.024 if step%2==1 else 0)
            vol=.86 if j%3==1 else 1.
            music.note(t,m,.224*d,'lead' if main and not bridge else 'marimba',.257*vol,-.075,.325)
            music.note(t+.012,m-12,d*.20,'second' if not chorus else 'brass',.159*vol,.126,.31)
            if chorus and j%2==0:
                music.note(t+.018,m+12,d*.206,'bells',.069,-.368,.44)
            if bridge or not main:
                music.note(t+.016,m,d*.218,'lead',.112,.33,.31)
            if chorus and step%4==0:
                harmony=max([v-12 for v in chord]+[v for v in chord if v<m-1])
                music.note(t+.021,harmony,.197*d,'second',.16,-.291,.241)
        # Horn stabs, spaced across the stereo field
        for frac in [1.507,2.77,3.54] if not bridge else [.53,2.54]:
            for j,k in enumerate(chord[:4]):
                music.note(b+frac+j*.009,k,.205 if frac<3 else .316,'brass' if main else 'keys',.093 if main else .151,(j-1.6)*.324)
        for j,k in enumerate(chord[0:4]):
            music.note(b+.012+j*.013,k-(12 if j==0 else 0),3.765,'pad',.087 if not bridge else .162,(j-1.65)*.442,.353)
        for j in range(8):
            music.note(b+j*.5+.057,chord[[0,2,4,3,1,3,2,4][j]]+(12 if j in [3,7] else 0),.243,'marimba',.088 if not bridge else .043,.573-.171*(j%3),.31)
        nb=bars[(i+1)%len(bars)][0]
        for frac,off,d in [(0,0,.775),(.884,12,.126),(1.5,7,.362),(2.,0,.505),(2.776,12,.23),(3.026,7,.386),(3.539,nb-bass+(-1 if nb>=bass else 1),.333)]:
            music.note(b+frac,bass+off,d,'bass',.47 if frac==0. else .408,.0,.042)
        if main or i%2==0:
            for j in range(8):
                music.kit(b+.5*j+.039*(j%2),'O' if j in [3,7] else 'H',.187 if j%2 else .117,.273 if j%2 else -.374)
        for x in ([0.,1.54,2.,2.783,3.514] if chorus else [0.,1.54,2.55]):
            music.kit(b+x,'K',.466)
        for x in [1.009,3.01]:
            music.kit(b+x,'S' if main else 'R',.46 if main else .244)
        if i%4==0:music.kit(b,'C',.238,-.376)
        if fill:
            for j in range(5):music.kit(b+2.748+j*.25,'T' if j>1 else 'S',.194+j*.031,.525-.239*j)
        elif i%2:
            music.kit(b+.76,'R',.211,-.4)
    music.save(edition,-14.5,.952,True)

def cave():
    mus=Mix(64,118,True)
    for i,bass in enumerate([38,38,34,33,38,38,40,33]*2):
        t=i*4
        chord=[0,3,7,10,14] if bass==38 else [0,4,7,10,12]
        for j,offset in enumerate([0,2,1,4,3,1,2,1]):
            start=t+.5*j+.073*(j%2)
            if j not in [3,6] or i%2:
                mus.note(start,bass+12+chord[offset],.252,'marimba',.393,(j%4-2)*.27,.91)
            mus.note(start+.247,bass+24+chord[4-offset],.154,'twinkle',.042,-.13,.572)
            mus.kit(start,'H',.111,.233)
        for j,ofs in enumerate([0,12,7,0]):
            mus.note(t+j+.087*(j%2),bass+ofs,.455 if j!=3 else .85,'bass',.354,0,.186)
        for offset in chord[1:4]:
            mus.note(t,bass+offset+12,3.682,'pad',.117,(-1.)**offset*.45,.491)
        if i%2 or i>=8:
            melody=[14,12,10,7,10,7,3,0] if bass==38 else [12,16,19,16,12,10,7,4]
            for j,k in enumerate(melody):
                if j==2 or j==5:continue
                mus.note(t+j*.5+.08*(j%2),bass+k+24,.48,'bells',.133,.156,.797)
        mus.kit(t,'K',.397)
        mus.kit(t+2.57,'K',.247)
        mus.kit(t+1.09,'R',.248,-.44)
        mus.kit(t+3.09,'S',.218,.17)
    mus.save('vault',-15.,.921,True)

def star():
    m=Mix(32,182,True)
    for i,(root,notes) in enumerate([C,F,Dm,G,Am,F,D,G]):
        b=i*4
        for j in range(16):
            k=notes[[0,1,3,2,4,3,2,1][j%8]]+12
            m.note(b+j*.25,k,.183,'lead' if j%2==0 else 'second',.177 if j%2 else .232,(-1)**j*.208)
            if j%4==0:
                m.note(b+j*.25,k-12,.462,'brass',.192)
                m.kit(b+j*.25,'K',.454)
            if j%2==0:
                m.note(b+j*.25,root+12*((j//2)%2),.358,'bass',.431)
                m.kit(b+j*.25+.03,'O',.164,.4)
        for t in (1.,3.):m.kit(b+t,'S',.432)
    m.save('star',-14.4,.935,True)

def ending():
    m=Mix(17,154)
    for j,(base,chord) in enumerate([C,Bb,F,C]):
        b=4*j
        for k in chord[:4]:
            m.note(b,k,3.66,'pad',.146)
            m.note(b,k,1.56,'brass',.147)
            if j!=3:m.note(b+2.66,k,.547,'brass',.145)
        m.note(b,base,3.46,'bass',.438)
        m.kit(b,'K',.582)
        m.kit(b,'C',.376)
        if j<3:
            for i in range(8):
                m.note(b+i*.5,chord[(i+2)%5]+12,.35,'bells',.148,i*.138-.46)
                m.kit(b+i*.5,'S',.355 if i%4==0 else .109)
    for t,k,d in [(0,67,.63),(.7,72,.72),(1.48,76,.405),(2,79,1.43),(3.5,81,.397),(4,82,1.667),(6,77,.61),(6.66,74,.6),(7.33,70,.51),(8,69,.452),(8.56,72,.365),(9,77,.732),(10,81,.611),(11.01,79,.715),(12,84,3.44)]:
        m.note(t,k,d,'brass',.296,-.07,.426)
        m.note(t,k,d,'lead',.177,.09)
        m.note(t,k-12,d,'second',.173,-.32)
    m.save('victory',-14.6,.94,True)

def ambiance():
    m=Mix(22,60,True)
    for k in range(2):
        for i in range(5):
            n=int((.8+1.6*i)*S)
            t=np.arange(n)*22./n
            data=smooth(rng.standard_normal(n),12)
            data=np.interp(times(22),t,data)
            data*=.464+.346*np.sin(2*math.pi*(i+3)/22*times(22)+i*2.7)
            m.add(k*3.4,data,.034,-.78 if not k else .78)
    for t,k,p in [(1.116,94,.66),(6.57,86,-.537),(12.748,89,-.754),(18.355,90,.63)]:
        m.sweep(t,.182,[k,k+6,k+3],'sine',.009,p,.423)
        m.sweep(t+.236,.23,[k+2,k+9,k-3],'sine',.013,p,.456)
        m.sweep(t+.572,.116,[k+4,k+8,k+4],'sine',.006,p,.403)
    m.save('wind',-24.,.96,True)

if __name__=='__main__':
    walk();walk('title');cave();star();ending();ambiance()
