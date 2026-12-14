"""An alternate, bar-aligned four-voice arrangement for the side view."""
from score import (C, G, Am, F, Em, A, Dm, Bb, D, Ab, E, HEAD, BRIDGE)
from studio import np, times, hz, Mix, smooth, S


class Chiptune(Mix):
    def __init__(self, bars, tempo):
        super().__init__(bars*4, tempo, True)
        self.rng = np.random.default_rng(41329)

    def tone(self, beat, key, length, voice=0, amp=1., duty=.25):
        t = times(length*self.beat)
        phase = hz(key)*t
        if voice == 0:
            phase += .065*np.sin(34*t)*np.minimum(1, t*4)**2
        if voice == 2:
            wave = np.round((abs((phase % 1.) - .5)*4-1.)*7.5)/7.5
            gain = .69
        else:
            wave = ((phase % 1. < duty).astype(float)-duty)*1.6
            wave = smooth(smooth(wave, 4), 3)
            gain = .312 if voice == 0 else .173
        envelope = np.minimum(1.,np.minimum(t, length*self.beat-t)*540.)
        envelope *= np.round((.676+.324*np.exp(-14*t))*15)/15.
        self.add(beat, wave*envelope, amp*gain, [.051,-.125,0][voice])

    def noise8(self, beat, kick):
        t = times(.116 if kick else .05)
        n = self.rng.choice([-1.,1.],len(t))
        n = np.repeat(n, 6 if kick else 2)[:len(t)]
        w = smooth(n, 5)*np.exp(-t*(36. if kick else 68.))
        if kick:
            w += .806*np.sin(6.283*(t*73+1.71*(1.-np.exp(-44*t))))*np.exp(-t*27)
        self.add(beat, w, .278 if kick else .137)

    def drums(self, start, n, swing=0.):
        for j in range(8):
            self.noise8(start+j*.5+swing*(j%2), j in [2,6] or (j==0 and n%2==0))
        if n%4==3:
            for j in (1,3):
                self.noise8(start+3+j*.25, j==1)


def world():
    bars = [C,G,Am,F,Em,A,Dm,G]*2+[F,Bb,C,Ab,Dm,E,Am,G]+[C,G,Am,F,Em,A,Dm,G]
    m = Chiptune(len(bars),148)
    for i,(bass,chord) in enumerate(bars):
        b = i*4
        for j,(step,k,d) in enumerate((BRIDGE if 16 <= i < 24 else HEAD)[i%8]):
            m.tone(b+step*.25+.024*(step%2),k,.221*d,0,.92 if j%2 else 1.,.5 if 16 <= i < 24 else .25)
        for j in range(8):
            k = chord[[0,2,4,3,1,3,2,4][j]]
            m.tone(b+j*.5+.057,k+(12 if j in [3,7] else 0),.216,1,.92,.125)
        for frac,off,d in [(0,0,.775),(.884,12,.126),(1.5,7,.362),(2.,0,.505),(2.776,12,.23),(3.026,7,.386),(3.539,bars[(i+1)%len(bars)][0]-bass,.333)]:
            m.tone(b+frac,bass+off+12,d,2)
        m.drums(b,i,.039)
    m.save('overworld8',-16.5,.96,True)


def vault():
    m = Chiptune(16,118)
    for i,bass in enumerate([38,38,34,33,38,38,40,33]*2):
        t = i*4
        chord = [0,3,7,10,14] if bass==38 else [0,4,7,10,12]
        for j,offset in enumerate([0,2,1,4,3,1,2,1]):
            start = t+.5*j+.073*(j%2)
            if j not in [3,6] or i%2:
                m.tone(start,bass+12+chord[offset],.252,0,1.08,.5)
            if i%2 or i>=8:
                melody = [14,12,10,7,10,7,3,0] if bass==38 else [12,16,19,16,12,10,7,4]
                if j not in (2,5):
                    m.tone(start,bass+melody[j]+24,.372,1,1.16,.25)
            else:
                m.tone(start+.247,bass+24+chord[4-offset],.154,1,.48,.125)
        for j,ofs in enumerate([0,12,7,0]):
            m.tone(t+j+.087*(j%2),bass+ofs,.455 if j!=3 else .85,2)
        m.drums(t,i,.073)
    m.save('vault8',-16.5,.96,True)


def star():
    m = Chiptune(8,182)
    for i,(root,notes) in enumerate([C,F,Dm,G,Am,F,D,G]):
        b = i*4
        for j in range(16):
            k = notes[[0,1,3,2,4,3,2,1][j%8]]+12
            m.tone(b+j*.25,k,.183,0,.8 if j%2 else 1.,.125 if j%2 else .25)
            if j%4==0:
                m.tone(b+j*.25,k-12,.462,1,1.08,.5)
            if j%2==0:
                m.tone(b+j*.25,root+12+12*((j//2)%2),.358,2)
        m.drums(b,i)
    m.save('star8',-16.5,.96,True)


if __name__ == '__main__':
    world()
    vault()
    star()
