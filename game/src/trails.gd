extends RefCounted

# Charts use (x, distance along the course). Each promenade rejoins its own
# stretch of dry land. A walk around an island never erases a main-course pit.
const NAMES=["Windmill Bay","Turbine Cay","Rainbow Falls","Signal Point"]
const BAYS=[
    [-14.,15.,8.55,7.5,23.5,1.15],
    [14.2,43.5,8.48,34.,53.,2.55],
    [-14.65,111.,8.75,100.,122.,3.18],
    [14.1,170.5,8.72,162.,178.,2.15]]
# Smaller connected meadows open the path on both sides from the first step.
const LAWNS=[
    [-3.45,3.8,4.35],[3.82,4.4,5.63],[3.44,11.4,4.36],
    [3.51,25.,3.44],[-3.4,35.,3.53],[-3.1,45.,3.7],[-3.2,56.,3.16],
    [3.2,61.2,4.06],[-3.25,79.,4.22],[3.1,78.,4.48],[3.6,94.,4.44],
    [3.1,109.,3.75],[3.7,124.,4.2],[-3.2,129.,3.55],[3.12,145.,3.36],
    [-3.22,167.,4.88],[-3.08,177.,3.55],[-3.,194.,3.35],[3.,195.,3.18]]
const HALF_BRIDGE=1.62
const EDGE=2.117
var islands=[]
var bridges=[]
var pads=[]
var landmarks=[]
var rings=[]
var trail_coins=[]
var slices={}
var centers=[]
var details=[]
var obstacles=[]

func _init():
    for g in LAWNS:
        var q=Vector2(g[0],g[1])
        add_isle(q,g[2],-1)
        if absf(q.x)<3.54 or q.y>10:
            tree(q+Vector2(signf(q.x)*.69*g[2],.15*g[2]),int(q.y)%2,.727)
    for i in BAYS.size():
        var info=BAYS[i]
        var c=Vector2(info[0],info[1])
        centers.append(c)
        var side=signf(c.x)
        add_isle(c,info[2],i)
        var pedestal=c-Vector2(1.34*side,0)
        var h=info[5]
        for j in 2:
            var direction=1. if j==1 else -1.
            var start=Vector2(side*1.73,info[3+j])
            var end=c+Vector2(-side*4.68,direction*4.43)
            var deck={"a":start,"b":end,"id":i,"exit":j==1}
            bridges.append(deck)
            index_patch(deck,minf(start.y,end.y)-2,maxf(start.y,end.y)+2)
            for k in 3:
                var loc=start.lerp(end,.195+.295*k)
                trail_coins.append({"p":world(loc,.91),"taken":false})
            var approach=c+Vector2(-side*1.76,direction*3.28)
            if i>0:add_pad(approach,1.27,h*.42,i)
            else:trail_coins.append({"p":world(approach,.82),"taken":false})
        add_pad(pedestal,1.74,h,i)
        rings.append({"p":world(pedestal,h+1.14),"taken":false})
        var tower=c+Vector2(side*4.29,0.)
        landmarks.append({"p":world(tower),"r":[1.85,1.56,1.61,1.5][i],"height":[7.7,6.12,6.87,9.34][i],"id":i})
        for end in [-1,1]:
            var grove=c+Vector2(side*1.74,end*5.63)
            if i==1:
                for j in 3:
                    var size=[1.461,.62,.885][j]
                    var p=grove+Vector2(side*(j-1)*1.48,end*1.38*sin(j*3.75))
                    fungus(world(p),size,size*1.57,(j+int(end>0))%3,-side)
                var axis=Vector3(-end*2.1,0.,.122).rotated(Vector3.UP,-side*1.34)
                fungus(world(tower)+axis,1.88,3.52+end*.48,1+int(end>0),-side*1.34)
            else:
                tree(grove,int(end>0),.95)
        for j in 6:
            var a=-1.24+j*.495
            var point=c+Vector2(side*cos(a),sin(a))*7.39
            trail_coins.append({"p":world(point,.86),"taken":false})

static func world(q:Vector2,h:=0.) -> Vector3:
    return Vector3(q.x,h,-q.y)

func tree(q,variant,s):
    details.append(["Topiary"+str(variant),world(q,-.04),-signf(q.x)*1.26,Vector3.ONE*s])
    obstacles.append([world(q),.233*s,2.4*s])

func fungus(p,r,h,type,angle):
    details.append(["RelayPad"+str(type),p,angle,Vector3(r,h,r)])
    obstacles.append([p,.448*r,.7*h])
    obstacles.append([p+Vector3.UP*.668*h,r,.332*h])

func index_patch(patch,first,last):
    for k in range(floori(first-.75),ceili(last+.75)+1):
        if not slices.has(k):slices[k]=[]
        slices[k].append(patch)

func add_pad(q,r,h,i):
    pads.append({"p":world(q),"r":r,"height":h,"id":i})

func add_isle(q,r,id):
    var isle={"c":q,"r":r,"id":id}
    islands.append(isle)
    index_patch(isle,q.y-r,q.y+r)

func solid(v:Vector3,margin:float) -> bool:
    var q=Vector2(v.x,-v.z)
    for region in slices.get(floori(q.y),[]):
        if region.has("c"):
            if q.distance_squared_to(region.c)<=(region.r+margin)**2:return true
        else:
            var axis:Vector2=region.b-region.a
            var line=q-region.a
            var t=line.dot(axis)/axis.length_squared()
            if t>=-.02 and t<=1.02 and absf(line.cross(axis))<=(HALF_BRIDGE+margin)*axis.length():return true
    return false

func in_bay(q:Vector3) -> int:
    if absf(q.x)<2.06:return -1
    for i in BAYS.size():
        var b=BAYS[i]
        if q.x*b[0]>0 and -q.z>=b[3]-2.13 and -q.z<=b[4]+2.13:return i
    return -1

func avoid(q:Vector2,r:float) -> bool:
    for patch in islands:
        if q.distance_to(patch.c)<patch.r+r+.42:return true
    for deck in bridges:
        if q.distance_to(Geometry2D.get_closest_point_to_segment(q,deck.a,deck.b))<HALF_BRIDGE+r+.32:return true
    return false

func reset():
    for token in trail_coins:token.taken=false
    for token in rings:token.taken=false
