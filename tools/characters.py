"""K-7, skimmers and energy pickups. Forward is local -Y."""
from sculpt import *
ink='102840'
rubber='152034'
foam='f4ffe4'
sea='00bca9'
aqua='61fff2'
amber='ffaf21'
hot='ff5948'
slate='36597a'

def bolt(r,depth,c,lip=.012):
    polygon([(x*r,z*r) for x,z in [(.41,1),(-.78,-.13),(-.1,-.13),(-.43,-1),(.78,.15),(.1,.15)]],depth,c,lip)

def cell(z,r,h,c):
    lathe((0,0,z),[(0,-h),(.76*r,-h),(.98*r,-h*.75),(r,.57*h),(.8*r,h),(0,h)],c,8)
    for s in [-1,1]:
        torus((0,0,z+s*h*.7),r,.027,ink,8)
        torus((0,0,z+s*h*.49),r,.014,foam,8)

def pickups():
    for model,c in [('Shield',sea),('Spare',hot),('Pulse',amber),('Surge','ad54ff')]:
        if model=='Surge':
            ball((0,0,.49),.295,'7325b9',16)
            for a in [-.65,.65]:
                torus((0,0,.49),.43,.04,aqua,28,8,(pi*.5,a,0))
            with move((0,-.303,.5)):bolt(.25, .079,foam)
        elif model=='Shield':
            for j in [0,pi]:
                with move((0,0,.45),(0,0,j)):
                    polygon([(-.43,.29),(0,.48),(.43,.29),(.34,-.16),(0,-.43),(-.34,-.16)],.28,ink,.044)
                    with move((0,-.13,0),scale=(.8,1,.8)):
                        polygon([(-.43,.29),(0,.48),(.43,.29),(.34,-.16),(0,-.43),(-.34,-.16)],.135,sea,.029)
                    with move((0,-.2,0)):bolt(.25,.06,foam)
        else:
            cell(.485,.35,.404,c)
            box((0,0,.927),(.23,.2,.11),ink)
            for j in [0,pi]:
                with move((0,0,.49),(0,0,j)):
                    if model=='Spare':
                        for a in [0,pi*.5]:box((0,-.334,0),(.39,.058,.123),foam,.016,(0,a,0))
                    else:
                        with move((0,-.34,0)):bolt(.211,.075,ink)
        finish(model,.092)
    for size,name,c in [(.344,'Coin',amber),(.667,'Medallion',aqua)]:
        with move(scale=(size,)*3):
            polygon([(0,1.16),(.808,0),(0,-1.16),(-.808,0)],.43,c,.09)
            for a in [0,pi]:
                with move((0,0,0),(0,0,a)):
                    with move((0,-.216,0)):
                        polygon([(0,.87),(.58,0),(0,-.87),(-.58,0)],.062,'006282' if name=='Medallion' else 'ff720f',.02)
                    with move((0,-.252,0)):bolt(.575,.077,foam)
        finish(name,.042)

def bots():
    for name,c in [('Shoe',hot),('Strut',amber)]:
        box((0,0,.095),(.266,.46,.18),ink,.074)
        box((0,-.054,.155),(.233,.377,.155),c,.067)
        finish(name,.04)
    box((0,0,.506),(.866,.608,.623),'8c3684',.162,bottom='411358')
    box((0,-.26,.531),(.76,.234,.389),rubber,.105)
    for s in [-1,1]:
        box((s*.139,-.381,.55),(.198,.04,.087),amber,.035,(0,s*-.34,0))
        tube([(s*.377,0,.384),(s*.594,-.02,.37),(s*.63,-.16,.562)],.065,ink,9)
        ball((s*.628,-.151,.606),(.146,.178,.14),hot,14)
        for i in [-1,1]:
            lathe((s*.625,-.16+i*.081,.648),[(0,0),(.088,0),(.042,.18),(0,.23)],hot,9,(i*.18,0,0))
        tube([(s*.14,.05,.789),(s*.227,.05,.958)],.019,ink)
        ball((s*.227,.05,.958),.056,amber,12)
    finish('Pincer',.088)
    for s in [-1,1]:
        box((s*.151,0,.34),(.128,.16,.51),slate,.056)
        box((s*.43,0,1.133),(.146,.28,.395),hot,.065,(0,s*.422,0))
    cell(.733,.31,.294,hot)
    box((0,0,1.164),(.783,.652,.492),ink,.153)
    for r,y,c in [(.22,-.286,amber),(.166,-.324,rubber),(.112,-.356,aqua)]:
        ball((0,y,1.17),(r,.087,r),c,20)
    finish('Cycler',.11)
    lathe((0,0,0),[(0,0),(.34,0),(.499,.12),(.512,.218),(.42,.302),(.255,.402),(0,.423)],ink,12)
    for z in [.141,.203]:torus((0,0,z),.504,.022,aqua,12)
    for i in range(6):
        with move(rot=(0,0,i*pi/3)):
            box((.321,0,.342),(.227,.13,.06),hot,.025,(0,.495,0))
    ball((0,0,.39),(.188,.188,.09),amber)
    finish('Rotor',.073)

def pilot():
    # Pilot body, ball joints, watertight boots and articulated arms.
    box((0,0,.694),(.575,.426,.634),sea,.148,bottom='026885')
    box((0,.229,.768),(.48,.263,.61),ink,.072)
    box((0,-.205,.716),(.307,.084,.307),ink,.06,(0,pi/4,0))
    with move((0,-.253,.717)):bolt(.146,.053,amber)
    torus((0,0,.969),.306,.092,amber,32,12,xy=(1,.837))
    finish('Chassis',.091)
    box((0,0,1.389),(.992,.795,.771),sea,.255,steps=6,bottom='037b92')
    box((0,-.227,1.386),(.934,.437,.608),foam,.197,steps=5)
    box((0,-.269,1.388),(.892,.411,.561),rubber,.196,steps=5)
    for s in [-1,1]:
        box((s*.161,-.476,1.421),(.09,.052,.214),aqua,.026,steps=4)
        box((s*.278,-.459,1.302),(.071,.028,.027),hot,.014)
        ball((s*.475,.007,1.381),(.115,.186,.193),ink)
        ball((s*.53,0,1.38),(.086,.126,.136),amber)
        box((s*.468,.129,1.631),(.135,.144,.492),hot,.069,(.32,s*.49,0))
    arc((-.074,-.473,1.309),(0,-.487,1.247),(.074,-.473,1.309),.012,aqua,9)
    tube([(0,.08,1.742),(.123,.14,1.989)],.031,ink,14)
    ball((.123,.14,1.989),.098,amber,20)
    finish('Hero',.111)
    ball((0,0,0),.122,ink)
    box((0,0,-.174),(.203,.229,.349),sea,.092)
    torus((0,0,-.277),.109,.032,amber)
    box((0,0,-.42),(.234,.24,.244),slate,.09)
    ball((0,-.118,-.379),.077,ink)
    finish('HeroArm',.06)
    box((0,0,-.123),(.176,.206,.323),ink,.067)
    box((0,-.057,-.294),(.264,.41,.207),amber,.083)
    box((0,-.057,-.37),(.274,.414,.082),rubber,.038)
    finish('HeroLeg',.065)
    # First-person gauntlet. Hinges point along local X.
    box((0,.066,.013),(.315,.303,.264),rubber,.075)
    for j in range(4):
        x=(j-1.5)*.081
        box((x,.193-abs(x)*.167,.013),(.078,.173,.231),slate,.033,(-.27,0,0))
        box((x,.177-abs(x)*.167,.121),(.068,.102,.056),sea,.021)
    box((-.147,.085,-.032),(.124,.209,.154),ink,.046,(0,.4,.32))
    box((0,.024,.137),(.23,.158,.062),sea,.027)
    for j in range(3):box(((j-1)*.056,.03,.17),(.03,.085,.008),aqua,.003,(0,0,-.27))
    finish('Gauntlet',.077)
    lathe((0,0,0),[(0,-.775),(.216,-.755),(.169,-.3),(.147,-.163),(.15,-.132,ink),(.15,-.068,ink),(0,-.067)],sea,12,(-pi/2,0,0))
    for j,c in [(-.261,ink),(-.201,amber),(-.155,amber),(-.086,aqua)]:
        torus((0,j,0),.158,.026,c,16,8,(pi/2,0,0))
    finish('Sleeve',.058)

def build():
    pickups()
    bots()
    pilot()
