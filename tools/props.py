from sculpt import *

def bolt(pos,r=.04,dark='aa480e',light='743019'):
    x,y,z=pos
    ball(pos,(r*1.1,r*.45,r*1.1),dark,12)
    ball((x,y-.005,z),(r,.47*r,r),light,12)
    box((x,y-r*.56,z),(r*1.39,.008,.012),'532219',.003,(0,.68,0),1)

from characters import ink,foam,sea,amber,hot,slate,aqua,bolt as flash

def capacitors():
    # One domed end is instanced twice. The six cleats separate on discharge.
    for charged in (True,False):
        body,edge,lens=(sea,amber,aqua) if charged else (slate,'98a6ba','20314b')
        lathe((0,0,0),[(0,-.128),(.301,-.128),(.44,-.091),(.482,-.055),
              (.478,.015,body),(.359,.103,body),(.284,.119,edge),(.221,.119,edge),
              (.214,.092),(.159,.113,lens),(0,.127,lens)],ink,12)
        torus((0,0,-.074),.454,.031,edge,12)
        torus((0,0,-.125),.298,.022,lens,12)
        for i in range(6):
            with move(rot=(0,0,pi*i/3)):
                box((0,-.426,-.018),(.137,.088,.173),ink,.029,(.43,0,0),steps=1)
                box((0,-.468,-.017),(.058,.024,.094),lens,.01,(.43,0,0),steps=1)
        finish('PodLive' if charged else 'PodOff',.04)
    # Six offset facets and a tilted orbit give the core a legible spin.
    lathe((0,0,0),[(0,-.259),(.176,-.169,'ff6c30'),(.269,-.016,amber),
          (.272,.05,'fff484'),(.14,.193,foam),(0,.263,amber)],'fff982',6)
    torus((0,0,0),.339,.025,'faffd8',24,6,(.47,.36,0))
    for i in range(3):
        with move(rot=(0,0,2*pi*i/3)):
            tube([(0,-.063,-.183),(.048,-.27,-.036),(0,-.213,.13)],.024,'ff7732',6)
    finish('PodCore',.035)
    # A closed, unlit iris fills the space between the retracted ends.
    lathe((0,0,0),[(0,-.32),(.264,-.32),(.397,-.183),(.475,-.045,slate),
          (.475,.045,slate),(.397,.183),(.264,.32),(0,.32)],ink,12)
    torus((0,0,0),.469,.014,'182844',12)
    for i in range(6):
        with move(rot=(0,0,pi*i/3)):
            box((0,-.429,0),(.081,.091,.147),'798697',.017,steps=1)
    finish('PodIris',.045)
    # Hollow breakable supports have no luminous cell.
    lathe((0,0,0),[(.282,-.49),(.446,-.49),(.509,-.4),(.348,-.16),
          (.348,.16),(.509,.4),(.446,.49),(.282,.49),(.282,-.49)],'813f4c',6)
    for sign in (-1,1):
        torus((0,0,sign*.383),.468,.043,'ffa05a',6)
    for i in range(6):
        with move(rot=(0,0,i*pi/3)):
            tube([(0,-.407,-.34),(.122,-.343,0),(0,-.407,.34)],.052,'eb8958',6)
    finish('StrutDrum',.044)

def blocks():
    capacitors()
    box((0,0,0),(.995,.995,.995),ink,.088,steps=2)
    box((0,0,0),(.963,.963,1.001),'589aae',.054,steps=1)
    for j in range(4):
        with move(rot=(0,0,pi*j/2)):
            box((0,-.483,0),(.805,.047,.785),'589aae',.022,bottom=slate,steps=1)
            box((0,-.5,.238),(.82,.034,.086),aqua,.01,steps=1)
    finish('Step',.061)
    box((0,0,0),(.43,.221,.245),'c06b61',.032)
    finish('Chunk')

def docks():
    for h in [2,3,4]:
        lathe((0,0,0),[(0,-.06),(1,-.06),(1,.19),(.877,.31),(.794,h-.09),(.734,h),(.712,h-.1),(.712,.1),(0,.1)],ink,8)
        for i in range(8):
            with move(rot=(0,0,i*pi/4)):
                box((0,-.811,h*.5),(.547,.17,h-.082),slate,.056,bottom=ink)
                box((0,-.909,h*.5),(.113,.041,h-.55),aqua,.02)
                for j in [-1,1]:
                    box((j*.26,-.871,h-.356),(.09,.13,.61),amber,.041,(0,j*.24,0))
        for z,r,c in [(.2,.94,sea),(h-.4,.89,sea),(h-.072,.91,amber),(h-.028,.78,aqua)]:
            torus((0,0,z),r,.05,c,8)
        finish('Dock'+str(h),.125)
    lathe((0,0,0),[(0,0),(.835,0),(.87,10),(0,10)],slate,8)
    for j in range(9):torus((0,0,j+.39),.851,.036,sea,8)
    finish('DockShaft')

def terrain():
    for i,c in enumerate(['95c5be','bbded0','afcec4','a5cdc9']):
        box((0,0,-.128),(.993,.993,.25),c,.035,bottom='4d7485',steps=1)
        for j in [-1,1]:
            box((.399*j,.399*j,-.006),(.06,.06,.02),'4c7891',.006,steps=1)
        finish('Tile'+str(i))
    box((0,0,-.507),(.994,.999,.995),'40728e',.052,steps=1,bottom='193658')
    finish('Rock')
    box((0,0,-.245),(.996,.996,.493),'236092',.026,steps=1,bottom='163257')
    finish('Slate')
    for i,c in enumerate(['4ba79c','4186a6','4caf89']):
        # Basalt pinnacles with grassy caps.
        for j in [-1,0,1]:
            h=1-abs(j)*.34
            lathe((j*.52,j*.16,0),[(0,-.26),(.614,-.26),(.482,h*.76,c),(.463,h*.92,c),(.48,h*.95,'6db875'),(.438,h,'c8e982'),(0,h,'a9db7a')],'224461',7)
        finish('Hill'+str(i))
    for variant in range(2):
        for j in range(12):
            x=random.uniform(-.75,.75);y=random.uniform(-.45,.45)
            s=random.uniform(.38,.6)
            ball((x,y,.14+(.8-abs(x))*.49),(s,s*.89,s),random.choice(['65ce28','99dc2f','62bd15','79df37']) if variant==0 else random.choice(['39ac25','119d48','48c53b']),12,base='027043')
        finish('Bush'+str(variant))
    for i in range(2):
        # Topiary silhouette with groups of new leaves
        lathe((0,0,0),[(0,0),(.28,0),(.21,.41),(.162,2.1),(0,2.2)],'aa5928',12)
        cl=('64c619','30b745')[i]
        for j in range(7):
            a=j*tau/7
            ball((.591*cos(a),.613*sin(a),1.96+random.uniform(-.1,.12)),(.688,.694,.773),cl,16,base='07814a')
        ball((0,0,2.61),(1.05,1.008,1.07),'92d625' if not i else '5bcf35',20,base='118948')
        for j in range(12):
            with move(rot=(0,0,j*tau/12)):
                ball((1.21,.073,2.21),(.086,.048,.155),'b9e936',10,(0,-.14,.28))
                ball((1.194,-.026,2.151),(.066,.038,.142),'89ef48',10,(.46,-.14,-.27))
        finish('Topiary'+str(i))
    for i in range(3):
        for j in range(10):
            x=random.uniform(-.12,.12);y=random.uniform(-.13,.13)
            h=random.uniform(.068,.206)
            with move((x,y,-.018),(0,0,j*2.39)):
                last=None
                for d,z,w in ((0,0,.028),(.024,h*.64,.021),(.089,h,.001)):
                    cp=mix('2d8e10',random.choice(['dbe639','9adc21','88d827']),min(1,z/h))
                    row=[pt((d+t,w*a,z),cp) for a,t in [(-1,0),(0,.014),(1,0)]]
                    if last:join(last,row,False)
                    last=row
        finish('Grass'+str(i))
    for j,c in enumerate(('fffbe4','ffb80c','ff4973','60c8fc')):
        tube([(0,0,0),(.026,0,.2),(0,0,.314)],.009,'43aa1c',6)
        for s in (-1,1):ball((s*.055,0,.127),(.094,.026,.034),'8fdc16',8,(0,-s*.59,0))
        with move((0,0,.309),(-.58,0,0)):
            for k in range(6):
                with move(rot=(0,k*tau/6,0)):
                    ball((0,0,.069),(.039,.025,.05),c,9)
            ball((0,-.02,0),(.058,.038,.058),'ff9416' if j==1 else 'ffdc0f',12)
        finish('Daisy'+str(j))
    for v in range(3):
        # Puffy toy clouds with a broad, softly shaded base
        for k in range(7):
            x=(k-3)*.65
            r=random.uniform(.69,1.04)+(.36 if k in (2,3,4) else 0)
            ball((x,random.uniform(-.29,.29),r*.63),(.975*r,r,r*.75),'fffffe',16,base='c5e0ff')
        ball((-.18,.12,1.28+v*.19),(1.26+v*.13,1.26,1.04+v*.18),'fffefa',20,base='e4f2ff')
        ball((.04,.02,.356),(2.522,1.233,.537),'fffefe',20,base='bfdafa')
        finish('Cloud'+str(v))
    box((0,0,-.22),(1.05,1.02,.37),'84d325',.128,steps=2,bottom='18993a')
    finish('Lawn')
    # A hanging cutaway edge, thick with leafy runners.
    for j in range(5):
        h=random.uniform(.21,.85)
        with move((0,-.4+j*.204,0)):
            tube([(0,0,0),(.043,0,-h)],.01,'1f7627',5)
            for k in range(int(h*9)):
                s=(-1)**k
                ball((.032,s*.04,-.075-k*.102),(.041,.094,.109),'63ba12' if j%2 else '4eba31',8,(-s*.46,.19,0))
    finish('Ivy')


def station():
    # Energy substation with a rotating lens above the entrance.
    box((0,0,1.77),(5.4,3.54,3.52),slate,.337,bottom=ink)
    box((0,0,3.459),(6.1,4.163,.42),sea,.134)
    box((0,-1.806,1.246),(2.09,.331,2.52),ink,.132)
    for s in [-1,1]:
        box((s*1.04,-1.927,1.34),(.137,.11,2.68),aqua,.043)
        for j in range(3):
            box((s*1.928,-1.768,1.55+j*.413),(.991,.106,.217),amber,.042)
    box((0,-1.946,2.72),(2.2,.1,.132),aqua,.044)
    lathe((0,0,3.57),[(0,0),(2.52,0),(1.691,.526),(1.433,1.72),(2.004,2.19),(2.004,2.52),(0,2.52)],sea,12)
    for i in range(12):
        with move(rot=(0,0,pi*i/6)):box((0,-1.378,6.879),(.132,.137,2.1),ink,.037)
    ball((0,0,6.89),(1.32,1.32,1.011),amber)
    for z in [6.025,7.708]:torus((0,0,z),1.69,.13,slate,12)
    lathe((0,0,7.709),[(0,0),(1.92,0),(1.94,.214),(.637,.87),(0,.87)],ink,12)
    finish('Station',.151)
    # A miniature arrow sign
    box((0,0,.393),(.143,.132,.804),'974722',.031,steps=1)
    with move((0,-.07,.766)):
        polygon([(-.56,-.223),(-.56,.225),(.19,.225),(.19,.339),(.638,0),(.19,-.339),(.19,-.223)],.131,'d78945',.019)
        with move((0,-.07,0)):
            polygon([(-.382,-.072),(-.382,.072),(.079,.072),(.079,.171),(.39,0),(.079,-.171),(.079,-.072)],.04,'fff5ca',.007)
        for i in (-1,1):bolt((-.448,-.071,.144*i),.029)
    finish('Sign',.08)
    for s in (-1,1):box((s*.43,0,.283),(.088,.098,.68),'db8546',.018,steps=1)
    for z in (.24,.484):box((0,-.068,z),(1,.08,.113),'ffc06b',.016,steps=1)
    finish('Fence')

def butterflies():
    # Wings share a hinge at x = 0. Godot animates the vertices of each side.
    for j,(hue,edge,spot) in enumerate([('fff057','ef7204','fffce1'),('22dfff','18339a','ecffff'),('ff637e','aa184f','ffefd5')]):
        ball((0,0,0),(.012,.077,.014),'3a2133',10)
        ball((0,-.061,.012),(.021,.022,.021),'3a2133',10)
        for s in (-1,1):
            for x,y,w,d,a in [(.084,-.041,.086,.061,.55),(.068,.041,.067,.051,-.517)]:
                ball((s*x,y,.0),(w,d,.007),edge,12,(0,0,-s*a))
                ball((s*x*.936,y*.93,0),(w*.864,d*.85,.009),hue,12,(0,0,-s*a))
                ball((s*x*1.29,y*1.32,0),(.019,.016,.012),spot,10)
        finish('Flutter'+str(j))


def build():
    blocks()
    docks()
    terrain()
    station()
    butterflies()
