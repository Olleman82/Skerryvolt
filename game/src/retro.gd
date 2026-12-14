extends RefCounted

const MINI=preload("res://art/mini.png")
const PLAN=preload("res://src/course.gd")
const ALPHABET="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-:.!+/?×ÅÄÖ "
var art=preload("res://src/cels.gd").new()
var canvas
var origin=0.
var bottom=208.
var w=0
var anim=0
var t=0.
var flip=false
var pop=[]

func tile(id,x,y,mirror=false,factor=1.,tint=Color.WHITE):
    var im=art.tex[id]
    if x<-80 or x>w+80:return
    var sz=im.get_size()
    var v=Rect2(roundf(x),roundf(y),(-1 if mirror else 1)*sz.x,roundf(sz.y*factor))
    canvas.draw_texture_rect(im,v,false,tint)

func paint(x,y,width,height,hex):
    canvas.draw_rect(Rect2(roundf(x),roundf(y),width,height),Color(hex))

func text(x,y,value):
    for c in value:
        var idx=ALPHABET.find(c)
        if idx>=0:
            var r=Rect2(idx%12*8,idx/12*8,8,8)
            canvas.draw_texture_rect_region(MINI,Rect2(roundf(x),roundf(y),8,8),r)
        x+=8

func sx(v):return -v.z*16.-origin
func sy(v):return bottom-v.y*16.

func handle(ev):
    match ev[0]:
        "spawn","cellar","surface":
            flip=false
            pop.clear()
        "points","life","break","pop","firework":pop.append([ev[0],ev[1],ev[2],.0])

func update(sim,dt):
    if sim.player.v.z<-.21:flip=false
    if sim.player.v.z>.21:flip=true
    for i in range(pop.size()-1,-1,-1):
        pop[i][3]+=dt
        if pop[i][3]>.622:pop.remove_at(i)

func backdrop():
    for i in 11:
        paint(0,39+i*16,w+1,17,["268fb3","329cb9","48afc6","58c4d2","7ed5d7","93e0da","c9e6d4","ffdfa3","f9c192","23b5bc","087c98"][i])
    var sun=Vector2(w*.72,136.)
    map_disc(sun,24,"ffe7a7")
    map_disc(sun,20,"fff6ce")
    for k in range(-1,10):
        var left=389*k-fmod(origin*.29,389.)
        var light=left+72
        paint(light-5,bottom-82,11,45,"e4f6db")
        for i in 3:paint(light-5,bottom-80+i*14,11,7,"e56346")
        paint(light-8,bottom-83,17,3,"143456")
        paint(light-5,bottom-92,11,9,"ffce56")
        paint(light-7,bottom-94,15,3,"173957")
        paint(light-4,bottom-96,9,2,"173957")
        paint(light-3,bottom-89,7,5,"fffbd4")
        for i in 5:
            var x=left+fposmod(90+i*77+t*6,389)
            var y=50+fmod(i*43.,82.)+sin(t+i)*4
            paint(x,y,3,1,"13547b")
            paint(x+3,y+1,2,1,"13547b")
            paint(x+5,y,3,1,"13547b")
        tile("hill36",left+36,bottom-46)
        tile("hill24",left+202,bottom-36)
        tile("cloud2",left+110,75)
        tile("cloud3",left+280,104)
        for j in 10:paint(left+j*40,bottom-7+sin(t+j)*2,21,2,"8beadd")
    for segment in PLAN.LAND:
        for i in range(maxi(floori(origin/16.)-1,segment[0]),mini(segment[1],ceili((origin+w)/16.)+1)):
            for h in range(2):tile("Tile",i*16-origin,bottom+16*h)
    for o in PLAN.PIPES:
        var x=o[0]*16-origin
        tile("tube32",x,bottom-o[1]*16)
        for h in range(1,o[1]):tile("tube30",x+1,bottom-h*16)
    for row in PLAN.STAIRWAYS:
        for i in row[1].size():
            for j in row[1][i]:
                tile("Step",(i+row[0])*16-origin,bottom-16-j*16)

func finish(sim):
    var line=PLAN.END*16-origin
    if line>w+32:return
    var y=bottom-179
    for offset in [-21,18]:
        paint(line+offset,y,5,179,"102440")
        paint(line+offset+1,y+2,2,177,"63ffe2")
        for i in 5:paint(line+offset-1,y+8+i*34,7,5,"ffa633")
    paint(line-21,y,44,6,"102440")
    tile("Surge",line-8,y+7+sin(t*3.)*3)
    var x=PLAN.STATION*16-origin
    paint(x-42,bottom-56,84,56,"396187")
    paint(x-47,bottom-61,94,7,"12cbb6")
    paint(x-15,bottom-39,30,39,"102440")
    paint(x-25,bottom-98,50,37,"188985")
    paint(x-32,bottom-131,64,34,"102440")
    paint(x-28,bottom-126,56,24,"ffbf44")
    for i in [-1,0,1]:paint(x+14*i-2,bottom-129,4,30,"193757")
    for i in [-1,1]:
        for j in 3:paint(x+30*i-8,bottom-24-j*6,16,3,"ffbf44")
    if sim.status=="goal":
        if sim.phase<1.98:text(line+4,bottom-21.-sim.phase*71,str(sim.flag_bonus))
        if sim.phase>4.15:tile("Surge",x-8,bottom-153)

func treasury(sim):
    var left=-origin
    for i in 16:
        for h in 2:tile("TileB",left+i*16,bottom+h*16)
    for i in 12:tile("BrickB",left,bottom-16*(i+1))
    for k in 7:
        for y in [1,2,3,11]:tile("BrickB",left+(k+4)*16,bottom-y*16)
    for c in sim.course.underground_coins:
        if not c.taken:tile("money",sx(c.p)-4,sy(c.p)-6,false,1.,Color.WHITE if anim%4!=3 else Color("cd7958"))
    for i in range(11):tile("tube30",left+224,bottom-(i+1)*16)
    paint(left+208,bottom-32,31,32,"18130e")
    paint(left+209,bottom-31,28,30,"153657")
    paint(left+209,bottom-26,28,6,"62ebdb")
    paint(left+221,bottom-32,2,32,"0a0a05")

func map_disc(q:Vector2,r:float,hue:String):
    for j in range(-floori(r),floori(r)+1,2):
        var d=roundi(sqrt(maxf(0.,r*r-j*j)))
        paint(q.x-d,q.y+j,d*2+1,2,hue)

func trail_map(sim):
    # The side-scroller keeps its original perspective on the main path.
    # On a spur the map is viewed from above, even during input replays.
    var chart=sim.course.trails
    var a=sim.player.p
    var zoom=6.3
    var start=Vector2(roundf(w*.5-clampf(a.x,-10.,10.)*zoom),roundf(129.-a.z*zoom))
    paint(0,0,w+1,241,"1873c6")
    for i in range(-1,15):
        for j in 6:
            var q=Vector2(fposmod(j*83+i*32+t*4,w+24)-14,fposmod(start.y+i*18,252))
            paint(q.x,q.y,9,2,"68dcf7")
            paint(q.x+9,q.y-2,6,2,"68dcf7")
    for isle in chart.islands:
        var p=start+isle.c*Vector2(1,-1)*zoom
        if p.y>315 or p.y< -62:continue
        map_disc(p+Vector2(0,5),isle.r*zoom,"7d3b20")
        map_disc(p+Vector2(0,2),isle.r*zoom,"22a02f")
        map_disc(p,isle.r*zoom,"8cd937")
    for link in chart.bridges:
        if absf(a.z+link.a.y)>29.:continue
        var p=start+link.a*Vector2(1,-1)*zoom
        var b=start+link.b*Vector2(1,-1)*zoom
        canvas.draw_line(p,b,Color("813d1a"),21.)
        for j in 16:
            var q=p.lerp(b,j/15.)
            paint(q.x-3,q.y-8,6,16,"ed9b42" if j%2==0 else "ffbd64")
    for road in PLAN.LAND:
        var y=start.y-road[1]*zoom
        paint(start.x-14,y,28,ceili(zoom*(road[1]-road[0])),"69c43a")
        for j in range(road[0],road[1]):
            var top=start.y-j*zoom
            if top<0 or top>255:continue
            paint(start.x-10,top-6,20,7,"8c441e")
            paint(start.x-10,top-6,19,5,"e9782f")
    for pipe in PLAN.PIPES:
        var p=start-Vector2(0,(pipe[0]+1)*zoom)
        if absf(p.y-120)>140:continue
        map_disc(p,10.,"15cec6")
        map_disc(p,6.,"10261c")
    for pad in chart.pads+chart.landmarks:
        var p=start+Vector2(pad.p.x,pad.p.z)*zoom
        if absf(p.y-120)>152:continue
        map_disc(p,pad.r*zoom+2.,"963a23")
        map_disc(p,pad.r*zoom,"e62c23" if pad.id==1 else "ffa345")
        if pad in chart.landmarks:tile("Core"+str(anim%6),p.x-8,p.y-5)
    for coin in chart.trail_coins+chart.rings:
        if coin.taken:continue
        var p=start+Vector2(coin.p.x,coin.p.z)*zoom
        if absf(p.y-120)>144:continue
        if coin in chart.rings:tile("Surge",p.x-8,p.y-11)
        elif anim%5!=0:tile("money",p.x-4,p.y-6,false,.81)
    for foe in sim.foes:
        if foe.gone or foe.dead>0 or absf(foe.p.z-a.z)>20:continue
        var p=start+Vector2(foe.p.x,foe.p.z)*zoom
        tile(foe.kind,p.x-8,p.y-10)
    var point=start+Vector2(a.x,a.z)*zoom
    paint(point.x-6,point.y+2,12,4,"5a3d26")
    var walk=1+int(t*11)%2 if sim.player.v.length()>.1 else 0
    tile("small0"+str(walk if sim.player.grounded else 3),point.x-8,point.y-13.-a.y*3.,sim.player.v.x<0.)
    paint(0,0,w+1,34,"101239")
    var zone=chart.in_bay(a)
    var line=chart.NAMES[zone].to_upper() if zone>=0 else "RELAY BAY"
    paint(w*.5-line.length()*4-4,38,line.length()*8+8,13,"101239")
    text(w*.5-line.length()*4,41,line)

func pipe_at(o):
    var left=sx(o.p)-16
    tile("tube32",left,bottom-o.top*16)
    for i in range(1,roundi(o.top-o.bottom)):tile("tube30",left+1,bottom-(o.bottom+i)*16)

func fireball(p):
    var x=sx(p)
    var y=sy(p)
    paint(x-4,y-4,9,9,"e42c09")
    paint(x-3,y-3,7,6,"ffc22f")
    paint(x-1,y-2,4,4,"ffffad")

func track_inset(sim):
    # A small overhead view shows which lane a pipe or a landing is in.
    # The inset leaves the side view readable and follows moving platforms.
    var p=sim.player.p
    var s=-p.z
    if w<325 or not (absf(p.x)>2.35 or (sim.stage==2 and (sim.course.underwater or s>147 and s<171)) or sim.stage==4 and s>149.):return
    var center=Vector2(w-54,171.)
    var zoom=4.2
    paint(w-104,88,100,124,"fff2d5")
    paint(w-102,90,96,120,"142747")
    var tint="55ae38" if sim.stage==3 else ("a05646" if sim.stage==4 else "3a80ab")
    for o in sim.course.fixed:
        if o.gone or o.kind in ["Dock","Wall","Step","Pivot"]:continue
        if sim.stage==2 and o.kind=="Catwalk" and p.y<4.:continue
        var q=center+Vector2(o.p.x,o.p.z-p.z)*zoom
        var y1=maxf(q.y-o.d*zoom,91.)
        var y2=minf(q.y+o.d*zoom,209.)
        if y2<=y1:continue
        if sim.stage==2 and absf(o.p.z)>171. and not sim.course.underwater:continue
        var col="f4b745" if o.kind=="Lift" else ("7191be" if o.kind=="Catwalk" else tint)
        paint(q.x-o.w*zoom,y1,roundi(o.w*zoom*2),ceili(y2-y1),col)
    for g in sim.course.gates:
        var q=center+Vector2(g.p.x,g.p.z-p.z)*zoom
        if q.y<99 or q.y>198 or (g.p.y>6.)!=(p.y>6. and not sim.course.underwater):continue
        map_disc(q,7.,"65ff3f")
        map_disc(q,4.,"034139")
    for ring in sim.course.rings:
        var q=center+Vector2(ring.p.x,ring.p.z-p.z)*zoom
        if ring.taken or q.y<99 or q.y>198:continue
        map_disc(q,4.,"ffeb35")
    if sim.stage==4:
        if sim.hp>0:
            var g=sim.guardian.p
            var q=center+Vector2(g.x,g.z-p.z)*zoom
            if q.y>=99 and q.y<=198:map_disc(q,6.,"fd3120")
        for b in sim.embers:
            var q=center+Vector2(b.p.x,b.p.z-p.z)*zoom
            if q.y>=95 and q.y<=202:map_disc(q,3.,"ffae30")
    var cursor=center+Vector2(p.x*zoom,0)
    map_disc(cursor,4.,"fffcec")
    map_disc(cursor,2.,"ff2424")

func districts(sim):
    var c=sim.course
    var s=-sim.player.p.z
    var sun=sim.stage==3 or (sim.stage==2 and sim.destination.z== -175. and not c.underwater)
    var hot=sim.stage==4
    if sun:
        for i in range(13):
            var x=i*319.-origin*.66
            tile("cloud3",x,52)
            tile("cloud1",x+115,97)
            tile("cloud2",x+201,79)
        if sim.stage==3:
            for i in range(20):
                var x=i*167.-origin*.86
                tile("cloud3",x,bottom+1)
                tile("cloud2",x+80,bottom+18)
    else:
        paint(0,0,w+1,241,"270e2b" if hot else ("0864b4" if c.underwater else "091440"))
        for i in range(-1,ceili(w/94.)+2):
            var x=i*94.-fmod(origin*.46,94.)
            if hot:
                paint(x-5,33,23,bottom-34,"421b32")
                paint(x-2,60,17,59,"d14513")
                for j in [1,6,11]:paint(x+j,60,2,59,"52152b")
            elif c.underwater:
                for k in 6:
                    var y=32+fmod(k*41.+i*61.-t*18.+20000.,172.)
                    paint(x+sin(i+y*.34)*16+k*7,y,2,2,"8beeff")
            else:
                paint(x-6,32,12,bottom-29,"182357")
                paint(x-4,46,8,7,"ffe58e")
                for k in 7:paint(x+24+k*2,167-k*3,11,30,"4647b7")
        if hot:
            paint(0,bottom+23,w+2,43,"ff5228")
            for i in range(-1,ceili(w/8.)+2):
                var y=bottom+16+3*sin(i*.88+t*5.)
                paint(i*8,y,8,10,"ff8928")
                paint(i*8,y,8,3,"fffb80")
    var layer=sim.player.p.x
    var high=s>100. and s<172. and sim.player.p.y>5.86
    for o in c.fixed:
        if o.gone or o.kind=="Dock":continue
        var x=sx(o.p)-o.d*16.
        var len_x=o.d*32.
        var y=bottom-o.top*16.
        if x>w or x+len_x<0:continue
        var in_lane=absf(o.p.x-layer)<o.w+.15
        match o.kind:
            "Crown":
                if not in_lane:
                    paint(x,y,len_x,5,"38713a")
                    continue
                paint(x+7,y+11,len_x-14,256,"c85319")
                for j in range(12,int(len_x)-5,16):
                    paint(x+j,y+11,4,254,"ec7930")
                paint(x,y+3,len_x,10,"159445")
                paint(x+2,y,len_x-4,4,"85dd29")
                for j in range(2,int(len_x)-5,11):paint(x+j,y+4,8,4,"b8fa3b")
            "Rock","Wall","Keep","Meadow","Reef":
                if sim.stage==2 and s>173.5 and -o.p.z<173.5:continue
                if sim.stage==2 and not sun and -o.p.z>173.5 and not c.underwater:continue
                if not in_lane:
                    paint(x,y,len_x,5,"077381")
                    continue
                var height=(o.top-o.bottom)*16.
                paint(x,y,len_x,height,"824031" if hot else "09266a")
                for i in ceili(o.d*2):
                    for j in mini(ceili(o.top-o.bottom),14 if o.kind=="Wall" else 3):
                        tile("Brick" if hot else ("Tile" if o.kind=="Meadow" else "TileB"),x+i*16,y+j*16,false,1.,Color("b1bdd0") if hot else Color.WHITE)
            "Catwalk","Lift","Bridge":
                var lift=o.kind=="Lift"
                var metal=o.kind=="Catwalk"
                paint(x,y,len_x,7,"512f27" if not metal else "4c5980")
                paint(x,y,len_x,3,"fff974" if lift else ("abbcf3" if metal else "ed7623"))
                for i in range(3,int(len_x)-2,8):paint(x+i,y+4,3,2,"efb44c")
            "Pivot","Step":
                for i in ceili(o.top):tile("Step",x,bottom-16-i*16)
    for o in c.fixed:
        if o.kind!="Dock" or absf(o.p.x-layer)>1.8:continue
        if sim.stage==2 and (s>173.5)!=(-o.p.z>173.5):continue
        pipe_at(o)
    for c1 in c.gold+c.rings:
        if c1.taken or absf(c1.p.x-layer)>2.17:continue
        tile("Surge" if c1 in c.rings else "money",sx(c1.p)-(8 if c1 in c.rings else 4),sy(c1.p)-7)
    if c.underwater:
        var p=Vector2(sx(c.pearl),sy(c.pearl))
        for j in range(-3,4):
            paint(p.x+j*3.-1,bottom-58.+absf(j),3,5,"ff9bb5" if j%2==0 else "e04d82")
        if sim.pearl_visible():
            p.y+=roundf(2.*sin(t*3.))
            map_disc(p,10.,"ffa039")
            map_disc(p,8.,"ffbeeb")
            map_disc(p-Vector2(2,3),3.,"fffde1")
        for i in range(-1,2):
            var x=sx(Vector3(0,0,-251.))+i*8
            for j in range(-3,4):
                paint(x+j,bottom-58-absf(j),1,2,"aaffff")
    for m in c.rotors:
        for k in m.points:
            var center=Vector2(sx(k),sy(k))
            for j in range(-4,5):
                var span=4-absi(j)
                paint(center.x-span,center.y+j,span*2+1,1,"ee4bad" if absi(j)>1 else "ffe489")
    if hot:
        var g=sim.guardian
        var u=sx(g.p)
        var v=sy(g.p)
        if g.p.y> -3.1:
            for side in [-1,1]:
                paint(u+side*9-6,v-8,12,8,"9e4228")
                paint(u+side*16-4,v-30,8,16,"eb7423")
                paint(u+side*9-3,v-48,6,11,"ff9c20")
            paint(u-15,v-39,30,31,"70274c")
            paint(u-12,v-36,24,24,"230f23" if g.cooldown==0. else "f46a28")
            for i in [-1,1]:paint(u+i*6-3,v-32,6,5,"fff665")
            for i in range(-2,3):paint(u+i*4-1,v-23,2,8,"ff6718")
            if sim.warned:
                for i in 5:paint(w*.5-29+i*12,36,10,4,"ff4025" if i<sim.hp else "602341")
        for b in sim.embers:fireball(b.p+Vector3.UP*.26)
        paint(183*16.-origin-11,bottom-6,22,6,"f74612")
        if sim.status=="goal":
            for j in 20:
                if sim.phase>.19+j*.054:paint((180-j)*16.-origin,bottom,14,4,"5effeb")
        if sim.status=="play":paint(183*16.-origin-5,bottom-22,10,12,"ffdd44")
        if sim.status=="goal" and sim.phase>3.7:
            map_disc(Vector2(197*16.-origin,bottom-41),18,"ffed52")
            for i in [-1,1]:paint(197*16.-origin+i*6,bottom-45,3,6,"492335")
    if sim.stage==2 and high and s>149.:
        var tag="S4" if layer< -2.29 else ("GROTTO" if layer>2.29 else "S3")
        text(166.*16.-origin-4*tag.length(),bottom-169,tag)
    if sim.can_warp() and sim.status=="play":
        var tag="DOCK  "+sim.current_gate().name.to_upper()
        paint(w*.5-tag.length()*4.-5,36,tag.length()*8.+10,14,"12101f")
        text(w*.5-tag.length()*4.,39,tag)

func capsule(b):
    var x=roundi(sx(b.p))
    if x < -20 or x>w+20:return
    var y=roundi(sy(b.p))-8
    if b.loot=="":
        tile("Drum",x-8,y-8)
        return
    var u=1.-b.discharge
    var spread=roundi(3.*sin(PI*minf(u*1.52,1.)))
    var spent=b.kind=="Used" and u>.58
    var gap=8+spread-(1 if spent else 0)
    if spent:
        paint(x-6,y-4,12,8,"102440")
        paint(x-5,y-3,10,6,"396187")
        paint(x-6,y,12,1,"102440")
    else:
        tile("Core"+str((anim+absi(y))%6),x-8,y-5)
    var cap="CapOff" if spent else "CapOn"
    tile(cap+"T",x-8,y-gap)
    tile(cap+"B",x-8,y+gap-5)
    if b.discharge>.58:
        for side in [-1,1]:
            for j in 9:
                var dy=[0,1,2,0,-2,-1,0,1,0][j]
                paint(x+side*(6+j),y+dy*side,1,2,"e4ffff" if j%2 else "38ffea")

func render(target,sim,recorded=false):
    canvas=target
    var a=sim.player
    var scale=canvas.size.y/240.
    w=roundi(canvas.size.x/scale)
    origin=roundf(clampf(-a.p.z*16.-w*.393,.0,maxf(0.,214.*16.-w)))
    if sim.course.underwater:origin=roundf(clampf(-a.p.z*16.-w*.393,225.*16.,maxf(225.*16.,269.*16.-w)))
    t=sim.world_time
    # Keep the antenna in frame even on a full running jump from the final step.
    bottom=208.+roundf(maxf(0.,a.p.y-9.)*16.)
    anim=int(t*7.)
    canvas.draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*scale)
    paint(0,0,w+1,241,"030309" if sim.underground else "2486af")
    if sim.underground:
        origin=roundf(128-w*.5)
        treasury(sim)
    else:
        if sim.stage==1:backdrop()
        else:districts(sim)
        if sim.stage<4 and not sim.course.underwater:finish(sim)
        for item in sim.drops:
            if not item.gone:
                tile(item.kind,sx(item.p)-8,sy(item.p)-16,false,1.,Color("ffe5a0") if item.kind=="Surge" and anim%2 else Color.WHITE)
        for b in sim.course.blocks:
            if b.gone or b.hidden:continue
            capsule(b)
        for f in sim.foes:
            if f.gone:continue
            if f.kind=="Vent":
                if f.p.y>f.home.y-1.17:
                    map_disc(Vector2(sx(f.p),sy(f.p)-14),8,"f64625")
                    paint(sx(f.p)-5,sy(f.p)-18,4,4,"fff16b")
                continue
            var which="Cycler" if f.kind=="Glider" else f.kind
            if f.kind=="Glider":
                for i in [-1,1]:paint(sx(f.p)+i*9-4,sy(f.p)-14+sin(t*16.)*4,9,6,"fff2de")
            var h=art.tex[which].get_height()
            var k=.29 if f.dead>0 and not f.flip else 1.
            var rev=sin(f.phase)<.0 if f.kind=="Pincer" else f.v.z<0.
            tile(which,sx(f.p)-8,sy(f.p)-h*k,rev,k)
        for b in sim.shots:
            paint(sx(b.p)-3,sy(b.p)-5,6,6,"f53605")
            paint(sx(b.p)-2,sy(b.p)-4,4,4,"ffdb52")
    var suit=1 if sim.state==2 else 0
    if sim.invincible>0:suit=int(t*12.)%3
    var motion=(1+int(t*11)%2) if absf(a.v.z)>.1 else 0
    if not a.grounded:motion=3
    var big=sim.state>0 and not sim.crouch
    if sim.status=="goal":
        big=false
        motion=3 if sim.phase<2.58 else (1+int(t*11+sim.phase*11)%2)
    var shown=sim.status!="goal" or sim.phase<4.2 or sim.stage==4
    if sim.status=="dead":shown=sim.phase<1.45
    if shown and (sim.immunity<=0 or int(t*14)%2==0):
        var py=sy(a.p)-(32 if big else 16)
        if sim.status=="dead":
            motion=3
            py+=maxf(0.,sim.phase-.17)*(sim.phase*293.-226.)
        tile(("tall" if big else "small")+str(suit)+str(motion),sx(a.p)-8,py,flip)
        if sim.status in ["enter","emerge"] and sim.stage==2:
            for tube in sim.course.fixed:
                if tube.kind=="Dock" and absf(tube.p.z-a.p.z)<1.9 and absf(tube.p.x-a.p.x)<1.88:pipe_at(tube)
        elif sim.status in ["enter","emerge"]:
            var entrance=PLAN.ENTRANCE if sim.status=="enter" else PLAN.OUTLET
            var h=4 if sim.status=="enter" else 2
            tile("tube32",entrance*16-origin-16,bottom-16*h)
            for i in range(1,h):tile("tube30",entrance*16-origin-15,bottom-16*i)
        if sim.status=="exit":treasury(sim)
    for p in pop:
        var x=sx(p[1])
        var y=sy(p[1])
        match p[0]:
            "life","points":
                var caption="+1" if p[0]=="life" else str(p[2])
                var label_x=x-caption.length()*4.
                var label_y=y-11.-p[3]*24
                if absf(x-sx(a.p))<24. and label_y>sy(a.p)-(44. if big else 28.) and label_y<sy(a.p)+8.:
                    label_x=sx(a.p)+14. if not flip else sx(a.p)-14.-caption.length()*8.
                text(label_x,label_y,caption)
            "break":
                for j in 4:
                    var sign=1 if j%2==0 else -1
                    paint(x+sign*p[3]*35,y+p[3]*p[3]*199-p[3]*(87 if j<2 else 45),7,8,"ba4610")
            "pop":
                if p[3]<.455:tile("money",x-4,y-12-24*sin(p[3]*PI/.455))
            "firework":
                for j in 12:
                    var q=Vector2.from_angle(j*PI/6.)*p[3]*47.
                    paint(x+q.x+p[1].x*10.,y+q.y,4,4,"ffcf24" if ((anim+j)%2) else "fffdf0")
    if sim.stage==1 and not sim.underground and absf(a.p.x)>2.23 and sim.status=="play":trail_map(sim)
    if sim.stage>1 and not sim.underground and sim.status=="play":track_inset(sim)
    var center=w*.5
    if w<236:
        text(center-36,12,"STAGE "+str(sim.stage))
        if recorded:text(center-24,224,"REPLAY")
        canvas.draw_set_transform(Vector2.ZERO)
        canvas=null
        return
    paint(center-117,6,234,21,"102440")
    paint(center-117,26,234,1,"55ebca")
    text(center-111,13,"S"+str(sim.stage))
    text(center-83,13,"%06d"%sim.score)
    tile("money",center-18,11,false,.87)
    text(center-6,13,"%02d"%sim.coins)
    text(center+27,13,"+"+str(sim.lives))
    text(center+70,13,"%03d"%ceili(sim.timer)+"S")
    if sim.underground or sim.stage==3:
        var count=sim.vault_count if sim.underground else sim.found
        var total=sim.course.underground_coins.size() if sim.underground else sim.course.gold.size()
        var line="%02d/%02d"%[count,total]
        paint(center-62,29,60,11,"10204e" if count<total else "086540")
        tile("money",center-58,30,false,.6)
        text(center-47,31,line)
    if recorded:
        var pad=target.game.pad_used
        var line="A PAUSE   B EXIT" if pad else "SPACE PAUSE   ESC EXIT"
        if target.game.stopped:
            paint(center-32,99,64,28,"12101f")
            text(center-24,109,"PAUSED")
            line="A RESUME   B EXIT" if pad else "SPACE RESUME   ESC EXIT"
        if target.game.touch.enabled:line="LEFT PAUSE   RIGHT EXIT" if not target.game.stopped else "LEFT RESUME   RIGHT EXIT"
        line="REPLAY    "+line
        paint(0,221,w+1,19,"12101f")
        text(center-line.length()*4.,226,line)
    canvas.draw_set_transform(Vector2.ZERO)
    canvas=null
