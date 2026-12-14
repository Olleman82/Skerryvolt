extends RefCounted

# Distances are measured along -Z. The same objects are used for collisions,
# first-person scenery, the side view and the recording player.
static func build(c):
    match c.stage:
        2:works(c)
        3:orchard(c)
        4:keep(c)

static func deck(c,start,stop,y=0.,x=0.,width=6.,kind="Rock"):
    return c.solid(kind,x,(start+stop)*.5,-8.,width,stop-start,8.+y)

static func pipe(c,x,s,base,h,route="",to=Vector3.ZERO):
    c.solid("Dock",x,s,base,2.94,2.94,h)
    if route!="":
        c.gates.append({"p":Vector3(x,base+h,-s),"name":route,"to":to})

static func line(c,a,b,count):
    for i in count:
        var p=a.lerp(b,float(i)/maxi(1,count-1))
        c.prize_at(p.x,p.z,p.y)

static func stairs(c,s,heights):
    for i in heights.size():
        c.solid("Step",0,s+.5+i,0,4.4,1,heights[i])

static func works(c):
    c.spawns=[[18.6,-.4,0.],[25.4,.35,0.],[38.,.1,0.,"Cycler"],[49.,.6,0.],
        [64.5,-.4,0.],[70.,.4,0.],[82.,0.,0.,"Cycler"],[94.8,.24,0.],
        [123.,-.3,0.],[125.,.85,0.],[135.,-.2,0.,"Cycler"],[151.,-.72,0.]]
    c.limit=263.
    c.checkpoint_s=93.
    c.respawn_at=Vector3(0,0,-94.)
    c.open_exit=Vector3(0,2,-88.)
    deck(c,-5,28)
    deck(c,31.5,56)
    deck(c,59.5,77,0.,0.,7.)
    deck(c,80,100)
    deck(c,111,137)
    deck(c,145,162)
    deck(c,171,215,0.,0.,7.,"Meadow")
    c.row(9,3,["coin","power","coin"],.64)
    c.row(20,3,["","multi",""],-.45)
    c.block(25,3,"Spare",1.33)
    stairs(c,34,[1,2,2])
    c.row(41,3,["","power",""],.47)
    c.row(42,7,["","","coin","",""],0)
    # A side gallery can be reached from either end of the first ledge.
    deck(c,19,25,1.56,5.75,3.8)
    c.prize_at(5.75,22,2.8,true)
    line(c,Vector3(1.7,.76,17),Vector3(5.44,2.63,20),4)
    line(c,Vector3(.0,1.1,26),Vector3(0,3.47,30),4)
    pipe(c,0,53,0,2,"Spark vault")
    c.row(61,3,["coin","Surge",""],-.3)
    deck(c,64,72,0.,-5.,4.)
    pipe(c,-5.,68,0,2,"Blue grotto",Vector3(0,2,-233))
    line(c,Vector3(-1.,1.,65),Vector3(-4.2,2.91,67.48),4)
    pipe(c,0,73,0,3)
    c.spawns.append([73.,0.,3.,"Vent"])
    c.block(82,3,"power",-.58)
    # A breakable skylight gives access to the upper walkway without a lift.
    c.solid("Catwalk",2.5,84.8,2.88,2.5,5.6,.52)
    for lane in [1.5,2.5,3.5]:
        for s in range(84,88):c.block(s,6.64,"",lane)
    c.solid("Catwalk",2.5,93.25,7.12,3.9,10.5,.52)
    c.solid("Catwalk",4.45,105.5,6.94,3.16,7.4,.52)
    c.block(91,10.64,"Spare",2.5)
    line(c,Vector3(2.5,8.64,89.),Vector3(2.5,8.64,97.),6)
    line(c,Vector3(4.45,8.46,103.),Vector3(4.45,8.46,108.),4)
    pipe(c,0,88,0,2)
    c.prize_at(0,88,4.38,true)
    # Two lifts also serve as entrances to the high maintenance walk.
    c.platform(0,105.5,1.68,5.4,5.2,Vector3(0,2.04,0),1.25,-.6)
    c.solid("Catwalk",2.4,116,6.45,5.1,14.4,.52)
    c.solid("Catwalk",1.3,129,6.45,5.,7.7,.52)
    c.solid("Catwalk",-.5,137,6.45,4.6,4.4,.52)
    c.row(115,3,["","power","coin",""],-.45)
    pipe(c,0,129,0,2)
    c.spawns.append([129.,0.,2.,"Vent"])
    c.platform(0,141.,1.61,5.,4.,Vector3(0,2.1,0),1.21,1.7)
    line(c,Vector3(1.25,8.,111.),Vector3(1.25,8.,119.),6)
    c.prize_at(1.4,129,8.35,true)
    c.solid("Catwalk",0,152.755,6.45,5.8,18.41,.52)
    line(c,Vector3(0,8.,145),Vector3(0,8.,157),7)
    c.solid("Catwalk",0,166.78,6.45,14.2,9.64,.52)
    c.solid("Wall",0,162.,-7,14.2,2.5,13.45)
    c.solid("Wall",0,172.5,-7.,20.,1.61,23.)
    pipe(c,0,157,0,2,"Daylight",Vector3(0,2,-175))
    pipe(c,-4.55,166.,6.97,2,"S4  Ember Keep")
    pipe(c,0,166.,6.97,2,"S3  Cloud Orchard")
    pipe(c,4.55,166.,6.97,2,"Blue grotto",Vector3(0,2,-233))
    pipe(c,0,175,0,2)
    c.block(179,3,"coin",.7)
    stairs(c,183,[2,2,2,2,3,5,5,5,5])
    line(c,Vector3(0,8.34,191.),Vector3(0,10.36,195),4)
    # An optional flooded passage rejoins the daylight exit. No dead ends.
    deck(c,228,269,0.,0.,7.,"Reef")
    pipe(c,0,233,0,2)
    c.solid("Reef",0,242,0,7,2,3.2)
    c.solid("Reef",0,251,3.45,7,2,6)
    line(c,Vector3(0,3,236.),Vector3(0,5,242),5)
    line(c,Vector3(0,5,244.),Vector3(0,1.56,251),6)
    c.pearl=Vector3(0,5.68,-242.)
    c.prize_at(0,255,1.51,true)
    deck(c,256,266,0.,-5.,3.,"Reef")
    pipe(c,-4.7,261,0,2,"Loop",Vector3(0,2,-233))
    pipe(c,0,261,0,2,"Daylight",Vector3(0,2,-175))

static func orchard(c):
    c.spawns=[[24.,.15,1.2,"Cycler"],[47.,-.2,1.8,"Glider"],[64.,-.65,2.35],
        [87.,.5,1.9,"Glider"],[115.,0.,1.35,"Cycler"],[135.,.2,2.1,"Glider"],
        [158.,.27,.55],[163.,-.3,.55],[178.,.25,1.5,"Glider"]]
    c.checkpoint_s=95.
    c.respawn_at=Vector3(0,0,-97.)
    # Each crown has a distinct silhouette and a flat, readable landing.
    for a in [[-6,14,0,0,7.6],[18,26,1.2,-.55,5.8],[29,36,2.6,.65,5.2],
        [40,51,.4,0,6.4],[55,66,2.35,-1,6.2],[80,91,.62,.75,6.6],
        [94,105,0,0,7.3],[109,118,1.35,.86,6.],[122,128,2.77,-.32,5.1],
        [131,140,.18,-.69,5.8],[154,165,.55,.3,6.],[169,176,2.,-.62,5.3],
        [180,191,0,0,6.]]:
        deck(c,a[0],a[1],a[2],a[3],a[4],"Crown")
    deck(c,194,215,0.,0.,9.,"Meadow")
    c.platform(0,73,1.38,4.9,5.2,Vector3(0,1.34,-1.23),1.12,-.67)
    c.platform(0,147,1.29,5.3,5.55,Vector3(1.38,1.22,-1.15),1.36,.42)
    # Optional crooks of the branches provide alternative landing sequences.
    for a in [[13,21,2.2,5.8,3.7],[51,58,3.1,-6.,4.],[66,72,3.7,-5.7,4.],
        [75,81,2,-4.8,3.8],[111,120,4.2,6.87,4.2],[138,145,2.63,5.2,3.3],
        [149,156,3.3,5.9,4.]]:
        deck(c,a[0],a[1],a[2],a[3],a[4],"Crown")
    for pos in [[5.8,17,3.42],[-5.7,69,4.96],[6.87,115,5.44],[5.9,153,4.6]]:
        c.prize_at(pos[0],pos[1],pos[2],true)
    c.block(8,3,"power")
    c.row(44,3.4,["","power",""],.45)
    c.block(101,3,"power",-.33)
    c.block(134,3.18,"Spare",1.)
    # 23 free coins form a second, independent challenge.
    for a in [[11,13,1.,2],[20,24,2.2,3],[30,34,3.6,3],[59,63,3.35,3],
        [82,86,1.62,3],[110,114,2.35,3],[123,126,3.77,2],[156,159,1.55,2],[171,174,3.,2]]:
        line(c,Vector3(.0,a[2],a[0]),Vector3(.0,a[2],a[1]),a[3])
    stairs(c,183,[2,2,2,3,5,5,5,5])

static func rotor(c,x,s,y,rate,offset,n,cross=true):
    var sparks=[]
    sparks.resize(n)
    c.rotors.append({"p":Vector3(x,y,-s),"points":sparks,"rate":rate,"offset":offset,"cross":cross})

static func keep(c):
    c.spawns=[]
    c.checkpoint_s=88.
    c.respawn_at=Vector3(0,0,-90.)
    c.limit=184.12
    for a in [[-5,17],[20.6,34],[38,54],[57,79],[82,103],[107,120],[124,139],[142.7,161],[181,207]]:
        deck(c,a[0],a[1],0,0,6.85,"Keep")
    c.block(9,3,"power")
    c.block(45,3,"power",-.96)
    c.block(96,3,"power",.38)
    c.block(150,3,"power",.0)
    for s in [26,67,113,134]:
        c.solid("Pivot",0,s,0,1.08,1.08,1.18)
    rotor(c,0,26,1.21,1.76,.3,6)
    rotor(c,-2.62,49,.62,-1.85,.44,8)
    rotor(c,0,67,1.21,-1.68,.37,6,false)
    rotor(c,0,113,1.21,-1.93,2.6,6)
    rotor(c,0,134,1.21,1.59,1.7,6,false)
    rotor(c,2.79,155,.53,1.82,.1,8)
    # Alternate lane above the furnace and a row of hidden chimes below.
    deck(c,55,64,1.7,5.8,3.75,"Keep")
    c.solid("Catwalk",4.4,77.,3.65,3.9,19,.49)
    for i in 6:c.block(84+i*2,3.,"hidden",1.3)
    for pos in [[-2.28,31,1.25],[4.4,76,5.46],[1.3,91,5.26],[-2.25,135,1.37]]:
        c.prize_at(pos[0],pos[1],pos[2],true)
    for i in 20:
        c.bridge.append(c.solid("Bridge",0,161.5+i,-.43,5.8,1,.43))
    c.solid("Catwalk",1.7,166.,3.32,2.27,5.,.45)
