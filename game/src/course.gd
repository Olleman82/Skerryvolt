extends RefCounted

# A tile is one unit. Course distance increases along -Z. Each interval is
# [start, end). Keeping collision and scenery on one plan prevents phantom floors.
const LAND = [[-3,28],[31,65],[68,87],[91,135],[138,155],[158,214]]
const PIPES = [[57,4],[147,2]]
const STAIRWAYS = [[36,[2,2,2]], [73,[1,1,1,1]], [79,[3,3,3]],
    [113,[2,2]], [126,[2,2,2]], [140,[1,1,1]], [183,[2,2,2]], [190,[4,4,4,4]]]
const END = 198.5
const STATION = 205.5
const ENTRANCE = 58.0
const OUTLET = 148.0
const VAULT_LIMIT = 1.64
const Trails = preload("res://src/trails.gd")
var trails=Trails.new()
const PIPE_R = 1.47
const FOES = [
    [24.,.29,0.], [47.,.41,0.,"Cycler"], [71.8,-.52,0.], [85.,.36,0.],
    [98.,.1,0.], [109.,-.65,0.,"Cycler"], [122.,.25,0.], [131.,.28,0.],
    [152.4,-.54,0.], [172.,-.38,0.,"Cycler"], [180.,.28,0.]
]

class Solid:
    var p: Vector3
    var w: float
    var d: float
    var bottom: float
    var top: float
    var kind: String
    var loot: String
    var gone := false
    var hidden := false
    var bump := 0.0
    var discharge := 0.0
    var hits := 0
    var deadline := -1.0
    var node
    func _init(at:Vector3, width:float, depth:float, height:float, k:String, item:String):
        p = at
        w = width*.5
        d = depth*.5
        bottom = at.y
        top = bottom+height
        kind = k
        loot = item
        hidden = item=="Spare"
    func overlaps(pos: Vector3, r: float) -> bool:
        if gone or absf(pos.z-p.z)>=d+r or absf(pos.x-p.x)>=w+r:
            return false
        if kind in ["Dock","Pad","Tower","Tree"]:
            return (pos.x-p.x)**2 + (pos.z-p.z)**2 < (w+r)**2
        return true

var blocks: Array[Solid] = []
var fixed: Array[Solid] = []
var cellar: Array[Solid] = []
var sectors := {}
var underground_coins: Array = []
var garden:Array[Solid]=[]
const TITLES=["","Relay Bay","Crystal Works","Cloud Orchard","Ember Keep"]
var stage:=1
var checkpoint_s:=101.0
var respawn_at:=Vector3(0,0,-101.45)
var spawns:=FOES
var limit:=199.
var lifts: Array=[]
var rings: Array=[]
var gold: Array=[]
var gates: Array=[]
var rotors: Array=[]
var bridge: Array=[]
var underwater:=false
var pearl:=Vector3.ZERO
var open_exit:=Vector3(0,2,-OUTLET)

func _init(number:=1):
    stage=number
    if stage==1:
        coast()
    else:
        preload("res://src/atlas.gd").build(self)
    for o in fixed+blocks+garden:
        var stretch=0.
        if o.kind=="Lift":
            for lift in lifts:
                if lift.body==o:stretch=absf(lift.span.z)
        for i in range(floori(-o.p.z-o.d-stretch-1),ceili(-o.p.z+o.d+stretch+1)+1):
            if not sectors.has(i):
                sectors[i]=[]
            sectors[i].append(o)
    cellar.append(Solid.new(Vector3(0,0,-7.5),4.4,7,3,"Vault",""))
    cellar.append(Solid.new(Vector3(0,10,-7.5),4.4,7,1,"Vault",""))
    cellar.append(Solid.new(Vector3(0,0,-14.5),4.4,3,11,"Outlet",""))
    for row_index in 3:
        for i in range(4+int(row_index==2),11-int(row_index==2)):
            var x=.61*sin((i-3.1)*.86+row_index*2.094)
            var pos=Vector3(x,3.54+row_index*2,-i-.5)
            if stage==2:
                pos.x=(row_index-1)*.91
                pos.y=3.64+row_index*1.72+sin((i-4.)*PI/6.)*.53
            underground_coins.append({"p":pos,"taken":false})

func coast():
    for pipe in PIPES:
        fixed.append(Solid.new(Vector3(0,0,-pipe[0]-1),PIPE_R*2,PIPE_R*2,pipe[1],"Dock",""))
    for stair in STAIRWAYS:
        var s=stair[0]
        for height in stair[1]:
            fixed.append(Solid.new(Vector3(0,0,-s-.5),4,1,height,"Step",""))
            s+=1
    # Each bridge branches off a level landing. A high route across the
    # battery stacks runs parallel to the low line on the second island.
    block(11,3,"power",-.13)
    block(19,3,"coin",.7)
    block(21,4,"coin",-.7)
    block(33,3,"multi",-.35)
    row(40,5,["coin","","power"],.51)
    block(50,3,"coin",-.4)
    block(62,3,"Spare",.5)
    row(70,4,["coin","power"],.62)
    row(76,6,["","coin",""],-.4)
    block(82,6,"Surge")
    block(94,3,"coin",.35)
    block(106,3,"power",-.64)
    row(117,4,["coin","","coin"],.64)
    block(124,4,"multi",-.29)
    block(143,5,"coin",.6)
    block(164,3,"power",-.72)
    block(169,3,"coin",.53)
    row(175,4,["","coin"],.36)
    for pad in trails.pads+trails.landmarks:
        if pad.id==1 and pad in trails.landmarks:
            garden.append(Solid.new(pad.p,2.51,2.51,4.14,"Tower",""))
            garden.append(Solid.new(pad.p+Vector3.UP*4.08,5.68,5.68,2.04,"Pad",""))
        else:
            garden.append(Solid.new(pad.p,2.*pad.r,2.*pad.r,pad.height,"Pad" if pad in trails.pads else "Tower",""))
    for b in trails.obstacles:
        garden.append(Solid.new(b[0],b[1]*2.,b[1]*2.,b[2],"Tree",""))
    rings=trails.rings

func solid(kind:String,x:float,s:float,y:float,width:float,length:float,height:float):
    var obj=Solid.new(Vector3(x,y,-s),width,length,height,kind,"")
    fixed.append(obj)
    return obj

func prize_at(x:float,s:float,y:float,rare:=false):
    var list=rings if rare else gold
    list.append({"p":Vector3(x,y,-s),"taken":false})

func platform(x:float,s:float,y:float,width:float,length:float,span:Vector3,speed:float,offset:float):
    var body=solid("Lift",x,s,y-.37,width,length,.37)
    lifts.append({"body":body,"origin":body.p,"span":span,"speed":speed,"offset":offset,"delta":Vector3.ZERO})

func animate(time:float):
    for lift in lifts:
        var body=lift.body
        var to:Vector3=lift.origin+lift.span*sin(time*lift.speed+lift.offset)
        lift.delta=to-body.p
        body.p=to
        body.bottom=to.y
        body.top=to.y+.37
    for arm in rotors:
        var angle=time*arm.rate+arm.offset
        var axis=Vector3(sin(angle),cos(angle),0) if arm.cross else Vector3(0,sin(angle),cos(angle))
        for i in arm.points.size():
            arm.points[i]=arm.p+axis*((i+1)*.49)

func row(s,y,items,slope):
    for i in items.size():
        block(s+i,y,items[i],(i-.5*(items.size()-1))*slope)

func block(s,y,item,x=0.0):
    var kind="Relay" if item in ["coin","power"] else "Brick"
    blocks.append(Solid.new(Vector3(x,y,-s-.5),1,1,1,kind,item))

func nearby(z:float,inside:bool) -> Array:
    return cellar if inside else sectors.get(floori(-z),[])

func ground(z:float,inside:bool,margin=.0) -> bool:
    if inside:
        return true
    var s=-z
    for interval in LAND:
        if s>=interval[0]-margin and s<interval[1]+margin:return true
    return false

func surface(p:Vector3,inside:bool,r:=.01) -> bool:
    if inside:return true
    if stage!=1:return false
    if absf(p.x)<=Trails.EDGE+r and ground(p.z,false,r):return true
    return trails.solid(p,r)

func floor_below(p:Vector3,inside:bool,r:=.01) -> float:
    var result := 0.0 if surface(p,inside,r) else -15.0
    for o in nearby(p.z,inside):
        if not o.hidden and o.top<=p.y+.06 and o.overlaps(p,r):
            result=maxf(result,o.top)
    return result

func reset():
    for b in blocks:
        b.gone=false
        b.hidden=b.loot in ["Spare","hidden"]
        b.bump=0.0
        b.discharge=0.0
        b.hits=0
        b.deadline=-1.0
        b.kind="Relay" if b.loot in ["coin","power"] else "Brick"
    for coin in underground_coins:
        coin.taken=false
    for piece in bridge:piece.gone=false
    underwater=false
    animate(.0)
