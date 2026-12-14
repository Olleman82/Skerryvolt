extends RefCounted

var meshes := {}
var paint := {}
var variants := {}
var batches := {}
const GRAIN=preload("res://art/grain.png")
const DEFAULT=preload("res://shaders/material.gdshader")

func enamel(data: Dictionary, shader=DEFAULT) -> ShaderMaterial:
    var code=hash([data,shader])
    if not variants.has(code):
        var m=ShaderMaterial.new()
        m.shader=shader
        if shader==DEFAULT:
            m.set_shader_parameter("grain",GRAIN)
        for key in data:
            m.set_shader_parameter(key,data[key])
        variants[code]=m
    return variants[code]

func surface(id: String):
    if id.begins_with("Flutter"):
        return enamel({},preload("res://shaders/flutter.gdshader"))
    if id.begins_with("Tile") or id in ["Step","Chunk","Station","Rock","Slate"]:
        return enamel({"micro":.52,"rough":.76,"masonry":true,"scale":.718,"tint_variation":.36,"tint":Color("e7fffb") if id.begins_with("Tile") else Color.WHITE})
    if id.begins_with("Grass"):
        return enamel({},preload("res://shaders/grass.gdshader"))
    if id.begins_with("Cloud"):
        return enamel({"micro":0.0,"rough":.97,"cloud":true})
    if id.begins_with("Dock"):
        return enamel({"micro":.018,"coat":.23,"rough":.248,"pipe":true,"shine":.08,"metallic":.12})
    if id.begins_with("Hill") or id in ["Lawn","Ivy","Bluff"]:
        return enamel({"micro":.245,"scale":.61,"tint_variation":.42,"rough":.85,"light_wrap":.074})
    if id.begins_with("Daisy"):
        return enamel({"micro":.0,"rough":.6,"light_wrap":.18,"sway":.15,"glow":.12})
    if id.begins_with("Bush") or id.begins_with("Topiary"):
        return enamel({"micro":.17,"rough":.76,"scale":.34,"sway":.013,"light_wrap":.135,"tint_variation":.35})
    match id:
        "Board0","Board1","Board2","Mooring","Hawser":
            return enamel({"micro":.35,"rough":.71,"tint_variation":.36,"scale":.58})
        "Medallion":return enamel({"micro":.075,"rough":.193,"metallic":.61,"glow":.47,"shine":.623,"coat":.49})
        "Coin":return enamel({"micro":.058,"rough":.211,"metallic":.56,"glow":.43,"shine":.46,"coat":.33})
        "Surge":return enamel({"micro":.0,"rough":.217,"glow":.59,"shine":.48})
        "PodLive":return enamel({"micro":.09,"rough":.306,"glow":.24,"coat":.19,"shine":.105})
        "PodCore":return enamel({"micro":.0,"rough":.23,"glow":1.28,"coat":.3,"shine":.22})
        "PodIris","PodOff","StrutDrum":return enamel({"metallic":.32,"rough":.46,"coat":.2})
        "Gauntlet","Sleeve","Chassis","HeroArm","HeroLeg","Hero":
            return enamel({"micro":.137,"rough":.584,"fabric":true,"scale":1.5,"shine":.105,"light_wrap":.071})
        "Pincer","Cycler","Shoe","Strut","Rotor":
            return enamel({"micro":.076,"rough":.444,"shine":.14,"light_wrap":.04})
        _:
            return enamel({"micro":.073,"rough":.344,"shine":.15,"light_wrap":.12})

func _init():
    var library = preload("res://art/skerries.glb").instantiate()
    for part in library.get_children():
        if not part is MeshInstance3D:
            continue
        meshes[String(part.name)] = part.mesh
        var id=String(part.name)
        paint[id] = surface(id)
    library.free()
    for id in ["FireSuit","Flame","Fist","FlameHero"]:
        paint[id]=enamel({"micro":.164,"rough":.56,"fabric":true,"scale":1.5,"shine":.098,"light_wrap":.12,"glow":.093,"hands":id in ["Fist","Flame"],"fired":id!="Fist","snow":id=="FlameHero"})

func place(id:String,p:Vector3,yaw:=.0,scale:=Vector3.ONE):
    if not batches.has(id):
        batches[id]=[]
    batches[id].append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(scale),p))

# Groups run along the course in short batches. Distant plants and stones
# are culled by the engine without issuing an individual draw call per leaf.
func flush(parent):
    for id in batches:
        var batch=batches[id]
        var mm=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        mm.mesh=meshes[id]
        mm.instance_count=batch.size()
        var i=0
        for tr in batch:
            mm.set_instance_transform(i,tr)
            i+=1
        var obj=MultiMeshInstance3D.new()
        obj.multimesh=mm
        obj.material_override=paint[id]
        obj.name=id
        parent.add_child(obj)
        if id.begins_with("Cloud") or id.begins_with("Grass") or id.begins_with("Daisy") or id.begins_with("Ivy"):
            obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if id.begins_with("Grass") or id.begins_with("Daisy") or id.begins_with("Ivy"):
            obj.visibility_range_end=23
        if id.begins_with("Tile") or id in ["Rock","Step","Lawn"]:
            obj.visibility_range_end=112
        if id.begins_with("Hill"):obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if id.begins_with("Pebble") or id=="Hawser":obj.visibility_range_end=26
        if id.begins_with("Board") or id=="Mooring":obj.visibility_range_end=55
        if id.begins_with("Bush") or id.begins_with("Topiary"):obj.visibility_range_end=75
        if id.begins_with("Flutter"):
            obj.extra_cull_margin=2.
            obj.visibility_range_end=19.
            obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    batches.clear()

func swap(m,id):
    m.mesh=meshes[id]
    m.material_override=paint[id]

func instance(parent, id: String, p := Vector3.ZERO, yaw := 0.0, xyz := Vector3.ONE):
    var m := MeshInstance3D.new()
    m.mesh = meshes[id]
    m.material_override = paint[id]
    m.name = id
    parent.add_child(m)
    m.transform = Transform3D(Basis(Vector3.UP,yaw).scaled_local(xyz),p)
    return m

func actor(parent, type: String):
    var root := Node3D.new()
    root.name = type
    parent.add_child(root)
    if type in ["Pincer","Cycler","Hero"]:
        var head = instance(root,type)
        head.name="head"
        if type == "Cycler":
            var shell = instance(root,"Rotor",Vector3(0,.63,-.077))
            shell.rotation.x=-1.52
            shell.scale=Vector3.ONE*.89
        if type=="Hero":
            instance(root,"Chassis")
        for i in [-1,1]:
            var shoe
            match type:
                "Pincer":
                    shoe=instance(root,"Shoe",Vector3(i*.205,0,.063),.21*i)
                "Cycler":
                    shoe=instance(root,"Strut",Vector3(i*.155,0,.087),.16*i)
                "Hero":
                    shoe=instance(root,"HeroLeg",Vector3(i*.166,.409,0),.14*i)
                    var hand = instance(root,"HeroArm",Vector3(i*.303,.883,0))
                    hand.name="arm"+str(i)
                    hand.rotation.z=i*.42
            shoe.name="foot"+str(i)
    else:
        instance(root,type)
    return root
