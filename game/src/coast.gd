extends RefCounted

const Trails=preload("res://src/trails.gd")
const PRISM=preload("res://shaders/prism.gdshader")
var art
var world:Node3D
var chart
var blades
var beacon
var bubbles=[]
var treasure=[]
var rng=RandomNumberGenerator.new()

func setup(stage):
    rng.seed=20040909
    chart=stage.course.trails
    world=stage.world
    art=stage.art
    var rocks=art.enamel({"grain":art.GRAIN},preload("res://shaders/cliffs.gdshader"))
    for land in chart.islands:
        var p=Trails.world(land.c)
        var r=land.r
        var cliff=stage.cylinder(world,p+Vector3.DOWN*2.35,4.27,r*.87,"a04c2c",0,r*.966,42)
        cliff.material_override=rocks
        stage.banks.append(Vector3(p.x,r*.898,p.z))
        art.place("Bluff",p-Vector3.UP*.048,0,Vector3(r,1.,r))
        garden(land)
        art.flush(world)
    for route in chart.bridges:
        crossing(route)
        art.flush(world)
    for row in chart.details:
        art.place(row[0],row[1],row[2],row[3])
    for platform in chart.pads:
        var kind="Plinth"
        if platform.id==1:kind="RelayPad"+str(0 if platform.height>2 else (1 if platform.p.z> -43 else 2))
        art.place(kind,platform.p,-signf(platform.p.x)*1.46,Vector3(platform.r,platform.height,platform.r))
    art.flush(world)
    for obj in chart.landmarks:landmark(stage,obj)
    for group in [chart.rings,chart.trail_coins]:
        var major=group==chart.rings
        for item in group:
            var size=1. if major else .81
            var gem=art.instance(world,"Medallion" if major else "Coin",item.p,0.,Vector3.ONE*size)
            gem.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            var shadow=stage.shadow(world)
            shadow.position=Vector3(item.p.x,item.p.y-(1.14 if major else .86)+.044,item.p.z)
            if not major and absf(item.p.x)<10.:shadow.position.y=.044
            shadow.scale=Vector3.ONE*(1.34 if major else .655)
            var light=stage.lamp(world,item.p,"ffc637",1.58,3.8) if major else null
            treasure.append([item,gem,shadow,light])

func garden(land):
    var c=land.c
    var side=signf(c.x)
    var r=land.r
    var count=95 if land.id>=0 else 31
    for j in count:
        var a=TAU*(j+.21*rng.randf())/count
        var q=c+Vector2(cos(a)*side,sin(a))*r*rng.randf_range(.882,.977)
        if absf(q.x)<2.33 or on_path(q):continue
        var pt=Trails.world(q,-.081)
        var sc=rng.randf_range(.68,1.27)
        if j%7==0 and cos(a)>.1:
            art.place("Bush"+str(j%2),pt,0.,Vector3.ONE*sc*.47)
        elif j%2==0:
            art.place("Daisy"+str((j/8+land.id+1)%4),pt,rng.randf()*TAU,Vector3.ONE*sc)
            if j%12==0:art.place("Flutter"+str((j/12)%3),pt+Vector3.UP*.21)
        else:
            art.place("Grass"+str(j%3),pt,rng.randf()*TAU,Vector3.ONE*sc)
    if land.id<0:
        if c.y<10.:
            for j in 6:
                var a=(j-2.5)*.291
                var q=c+Vector2(side*cos(a),sin(a))*r*.79
                art.place("Bush"+str(j%2),Trails.world(q,-.06),0.,Vector3.ONE*.74)
        return
    var id=land.id
    # Inlaid warm stone leads back to the second bridge.
    for j in range(24):
        var a=-1.52+j*.132
        var q=c+Vector2(-side*cos(a)*3.94,sin(a)*5.47)
        for k in 2:
            var d=Vector2(rng.randf_range(-.32,.37),rng.randf_range(-.2,.3))
            art.place("Pebble"+str((j+k)%3),Trails.world(q+d,-.054),rng.randf()*PI,Vector3.ONE*rng.randf_range(.66,1.08))
    for end in [-1,1]:
        var q=c+Vector2(side*1.74,end*5.63)
        var p=Trails.world(q)
        if id!=1:
            for j in 3:
                art.place("Bush"+str(j%2),p+Vector3(cos(j*2.1),-.06,sin(j*2.1))*.87,j*.87,Vector3.ONE*.63)
    for i in 12:
        var a=-1.28+i*.232
        if id==3 and i in [4,5,6]:continue
        var q=c+Vector2(side*cos(a),sin(a))*8.022
        art.place("Fence",Trails.world(q),side*(PI*.5+a),Vector3(1.866,1.,1.))

func on_path(q):
    for deck in chart.bridges:
        if q.distance_to(Geometry2D.get_closest_point_to_segment(q,deck.a,deck.b))<2.:return true
    return false

func crossing(deck):
    var a=Trails.world(deck.a)
    var b=Trails.world(deck.b)
    var v=b-a
    var side=signf(v.x)
    var angle=atan2(-v.x,-v.z)
    var edge=Vector3.RIGHT.rotated(Vector3.UP,angle)
    var n=ceili(v.length()/.483)
    for j in n:
        var at=a.lerp(b,(j+.5)/n)
        art.place("Board"+str(j%3),at,angle,Vector3(1.,1.,v.length()/(n*.476)))
    var posts=maxi(2,roundi(v.length()/2.29))
    for s in [-1,1]:
        for j in range(posts+1):
            var p=a.lerp(b,j*1./posts)+s*edge*1.57
            if absf(p.x)<1.86:p.x=side*1.86
            art.place("Mooring",p)
            if j<posts:
                art.place("Hawser",p,angle,Vector3(1.,1.,v.length()/posts))
    var dock=Vector3(side*2.05,0.,a.z-2.09)
    if not deck.exit:
        art.instance(world,"TrailSign",dock,-side*.54)
    else:
        art.instance(world,"Sign",b+edge*1.25,PI*.5 if side<0 else -PI*.5,Vector3.ONE*1.19)

func landmark(stage,o):
    var side=signf(o.p.x)
    var angle=-side*1.34
    var center=Node3D.new()
    world.add_child(center)
    center.position=o.p
    center.rotation.y=angle
    match o.id:
        0:
            art.instance(center,"Windmill")
            blades=art.instance(center,"Sails",Vector3(0,4.811,2.256))
        1:
            art.instance(center,"RelayPad0",Vector3.ZERO,0.,Vector3(2.84,6.12,2.84))
        2:
            art.instance(center,"Falls")
            var sheet=QuadMesh.new()
            sheet.size=Vector2(1.87,6.74)
            stage.obj(center,sheet,Vector3(0,3.365,1.269),art.enamel({"grain":art.GRAIN},preload("res://shaders/cascade.gdshader")))
            var rainbow=QuadMesh.new()
            rainbow.size=Vector2(15.,7.5)
            var mist=stage.obj(center,rainbow,Vector3(0,3.97,1.78),art.enamel({},PRISM))
            mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            for k in 16:
                var q=Vector3(rng.randf_range(-1.32,1.32),.0,rng.randf_range(1.39,2.136))
                var puff=stage.ball(center,q,rng.randf_range(.14,.343),"d6fcff",.117,10)
                puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                bubbles.append(puff)
            var pool=stage.cylinder(center,Vector3(0,0.,1.447),.081,1.911,"42ddf8",.23)
            pool.scale.z=.737
        3:
            art.instance(center,"Beacon")
            stage.ball(center,Vector3(0,7.757,0),.68,"fff2aa",3.9)
            stage.lamp(center,Vector3(0,7.757,0),"ffda86",4.98,5.92)
            beacon=Node3D.new()
            center.add_child(beacon)
            beacon.position=Vector3.UP*7.777
            for d in [-1,1]:
                var light=stage.cylinder(beacon,Vector3(0,0,d*7.5),14.,2.11,"ffd361",0.,.464,24)
                light.rotation.x=-d*PI*.5
                light.material_override=art.enamel({"beam":true},PRISM)
                light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func sync(t,cam):
    blades.rotation.z=t*.643+.416
    beacon.rotation.y=t*1.31
    for j in bubbles.size():
        bubbles[j].position.y=.12+.172*sin(t*3.56+j*38.723)
    var j=0
    for pair in treasure:
        j+=1
        var c=pair[0]
        var mesh=pair[1]
        var show=not c.taken and absf(cam.z-c.p.z)<43.
        mesh.visible=show
        pair[2].visible=show
        if pair[3]!=null:pair[3].visible=show and cam.distance_squared_to(c.p)<195
        if not show:continue
        mesh.rotation.y=t*(1.73 if pair[3]!=null else 2.45)+j*.581
        mesh.position.y=c.p.y+.103*sin(t*2.862+j*.83)
