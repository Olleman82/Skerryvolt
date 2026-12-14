"""Paired, beat-locked arrangements for the three new courses."""
from studio import Mix, np
from score8 import Chiptune

# The bass line and chord extensions share a tonal center. Each part uses
# the same sixteenth-note grid in its full and four-voice arrangements.
PROGRAMS = {
    'works': (126, [33, 38, 41, 40, 33, 36, 38, 40], [
        [76, 72, 69, 71, 76, 79], [77, 74, 69, 72, 74, 76],
        [81, 76, 77, 72, 76, 69], [68, 71, 76, 80, 83, 80],
        [81, 79, 76, 72, 76, 71], [79, 72, 76, 79, 83, 81],
        [77, 76, 74, 72, 69, 65], [68, 71, 80, 76, 71, 68]],
        [0, 3, 5, 8, 10, 14], ['marimba','keys','twinkle']),
    'orchard': (152, [38, 35, 31, 33, 38, 30, 31, 33], [
        [74, 81, 78, 76, 78, 81, 86], [83, 81, 78, 74, 71, 74, 76],
        [79, 83, 81, 79, 74, 76, 79], [76, 73, 71, 69, 73, 76, 81],
        [86, 81, 78, 74, 69, 74, 78], [81, 85, 81, 78, 73, 76, 78],
        [79, 83, 86, 83, 81, 79, 76], [73, 76, 81, 79, 76, 73, 69]],
        [0, 2, 4, 7, 9, 12, 14], ['lead','bells','marimba']),
    'keep': (139, [38, 38, 34, 33, 38, 36, 34, 33], [
        [62, 69, 65, 64, 62], [65, 69, 74, 76, 77],
        [77, 74, 70, 65, 62], [64, 69, 73, 70, 69],
        [74, 69, 77, 76, 74], [72, 67, 75, 74, 72],
        [70, 65, 74, 77, 81], [85, 81, 76, 73, 69]],
        [0, 3, 6, 10, 12], ['brass','second','keys'])
}

def compose(name):
    tempo, roots, phrases, grid, voices = PROGRAMS[name]
    music = Mix(64, tempo, True)
    chip = Chiptune(16, tempo)
    for i, root in enumerate(roots * 2):
        t = i * 4
        pedal = name == 'keep'
        bells = name == 'works'
        minor = root in {'works': (33,38), 'orchard': (30,35), 'keep': (38,36)}[name]
        third = 3 if minor else 4
        chord = (0, third, 7, 10 if minor else 9, 12, 12+third)
        melody = phrases[i%8]
        for j, (step, key) in enumerate(zip(grid, melody)):
            begin = t + step/4 + (step%2)*(.032 if bells else .012)
            length = ((grid+[16])[j+1]-step)*.208
            gain = .258 if not pedal else .226
            music.note(begin, key, length, voices[0], gain, -.104, .36)
            music.note(begin+.021, key-12, length*.92, voices[1], .126, .187, .26)
            if i>=8:
                music.note(begin+.016, key+12 if not pedal else key, length*.76, 'bells', .068, -.32, .48)
                if j%2==1:
                    music.note(begin+.031, root+24+chord[j%4], length*.67, 'second', .135, .37, .31)
            chip.tone(begin, key, length, 0, .9, .125 if bells else .5 if pedal else .25)
        for j, degree in enumerate([0,2,4,1,2,5,4,2] if not pedal else [0,2,0,1,0,2,0,4]):
            k = root+24+chord[degree]
            b = t+j*.5+.025*(j%2)
            music.note(b+.127, k, .208, voices[2], .092 if not bells else .052, (-1)**j*.39, .38)
            chip.tone(b+.127, k+12*(i>=8 and j%2), .18, 1, .75, .125)
            if j%2 or pedal:
                music.note(b, root+12+chord[degree], .175, 'marimba', .177, .23, .24)
            music.kit(b, 'H' if j!=7 else 'O', .116 if j%2 else .072, .318 if j%2 else -.366)
        for at,offset in ([(0,0),(.75,12),(1.5,0),(2,0),(2.75,7),(3.5,12)] if pedal else
                          [(0,0),(1,7),(1.64,12),(2,0),(2.72,7),(3.5,12)]):
            duration = .42 if at%1==0 else .229
            music.note(t+at, root+offset, duration, 'bass', .427, 0., .078)
            chip.tone(t+at, root+offset+12, duration, 2)
        for at in ([0.,.75,2.,2.75,3.5] if pedal else [0.,1.5,2.52]):
            music.kit(t+at, 'K', .503 if pedal else .422)
        for at in (1,3):
            music.kit(t+at, 'R' if bells else 'S', .241 if bells else .404)
        if i%4==3:
            for j in range(4):music.kit(t+3+j*.25, 'T' if j%2 else 'R', .226+j*.024, .317-.163*j)
        if i%4==0:music.kit(t, 'C', .203, -.276)
        chip.drums(t,i,.016)
    music.save(name,-15.2,.945,True)
    chip.save(name+'8',-16.5,.948,True)
    assert chip.n == music.n

def grotto():
    # A gentle 6/8 pulse for the submerged tunnel. Both mixes loop on the
    # same sample, even when the player switches views in mid-stroke.
    tempo=104
    m,chip=Mix(48,tempo,True),Chiptune(12,tempo)
    roots=[36,35,33,38,41,40,38,31]*2
    chords=[(60,64,67,71),(59,62,67,69),(57,60,64,67),(57,62,65,69),
            (60,65,69,72),(59,64,67,71),(57,62,65,69),(55,59,62,65)]
    tune=[(76,79,83),(81,79,74),(72,76,79),(77,74,72),
          (69,77,81),(79,76,71),(74,77,72),(71,69,67),
          (72,79,86),(86,83,81),(84,83,79),(77,81,84),
          (84,88,84),(83,79,76),(77,74,69),(71,74,79)]
    for i,root in enumerate(roots):
        t=i*3
        chord=chords[i%8]
        for j,k in enumerate(chord):
            m.note(t+j*.043,k,2.77,'pad',.091,(-1)**j*.48,.6)
        for j,index in enumerate([0,2,1,3,2,1]):
            at=t+.5*j
            k=chord[index]+(12 if i>7 else 0)
            m.note(at,k,.37,'marimba',.154 if j%3==0 else .094,(-1)**j*.54,.47)
            chip.tone(at,k,.21,1,.48,.125)
        for j,k in enumerate(tune[i]):
            at=t+[0.,1.5,2.5][j]
            length=[1.26,.79,.43][j]
            m.note(at,k,length,'keys',.261,-.08,.56)
            m.note(at+.02,k+12,length*.7,'twinkle',.061,.12,.64)
            chip.tone(at,k,length,0,.78,.5)
        for j in [0,1]:
            at=t+j*1.5
            k=root if j==0 else chord[2]-24
            m.note(at,k,.876,'bass',.312,0.,.24)
            chip.tone(at,k+12,.73,2,.75)
            if j or i%2==0:
                m.kit(at,'R',.115,.23)
                chip.noise8(at,False)
    m.save('grotto',-16.,.91,True)
    chip.save('grotto8',-17.,.92,True)
    assert m.n==chip.n

def foley():
    for name in ['alarm','bell','splash8','clink','furnace','rumble']:
        mix=Mix(1.46 if name=='alarm' else .74)
        if name=='alarm':
            for j in [0,.38,.76]:
                mix.note(j,41,.29,'brass',.41,0,.32)
                mix.note(j,48,.23,'brass',.27,.1,.36)
                mix.kit(j,'T',.39)
        if name=='bell':
            for i,k in enumerate([74,81,86]):mix.note(i*.115,k,.23,'bells',.32,0,.34)
        if name=='splash8':
            for i,k in enumerate([64,70,76]):
                mix.sweep(.044*i,.13,[k,k+3,k+9],'sine',.26,.1,.23)
        if name=='clink':
            mix.kit(0.,'R',.44)
            mix.kit(.013,'T',.36)
            mix.sweep(0,.27,[72,55,49],'tri',.32)
            mix.note(0,89,.17,'bells',.147)
        if name=='furnace':
            mix.noise(.0,.63,.36,13,2.86)
            mix.sweep(.012,.47,[36,53,28],'tri',.21)
        if name=='rumble':
            mix.noise(.0,.37,.31,19,2.4)
            mix.sweep(.0,.425,[46,24,17],'sine',.43)
            mix.kit(.01,'T',.24)
        mix.save(name,-19.,.9)

if __name__ == '__main__':
    for song in PROGRAMS:compose(song)
    grotto()
    foley()
