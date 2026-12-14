extends RefCounted

# Screen space is the same 1080-unit reference height as the HUD. A floating
# left thumbstick supports analog walking, with a run zone at the outer edge.
var enabled=false
var stick=Vector2.ZERO
var center=Vector2.ZERO
var fingers={}
var move_id=-1
var look_id=-1

func reset():
    stick=Vector2.ZERO
    fingers.clear()
    move_id=-1
    look_id=-1

func held(name):
    return name in fingers.values()

func controls(ui):
    var w=ui.ww
    var h=ui.hh
    var keys=[
        ["jump",Vector2(w-205,h-207),125.,"JUMP"],
        ["down",Vector2(w-475,h-138),86.,"DOCK" if ui.data.can_warp() else "DUCK"],
        ["pause",Vector2(w-97,189.),60.,"II"],
        ["face",Vector2(w-245,189.),61.,"AIM"],
        ["retro",Vector2(117,268.),67.,"8-BIT"]]
    if ui.data.state==2:keys.append(["fire",Vector2(w-438,h-373),101.,"PULSE"])
    return keys

func handle(game,e):
    if not (e is InputEventScreenTouch or e is InputEventScreenDrag):return false
    enabled=true
    game.pad_used=false
    var ui=game.ui
    var p=e.position
    if e is InputEventScreenTouch:
        if not e.pressed:
            if move_id==e.index:
                move_id=-1
                stick=Vector2.ZERO
            if look_id==e.index:look_id=-1
            if fingers.get(e.index,"")=="retro":game.retro=false
            fingers.erase(e.index)
            return true
        if game.mode=="replay":
            if p.x>ui.cx:game.leave_replay()
            else:game.stopped=not game.stopped
            return true
        if game.menu_active():
            var opt=ui.mouse_at(p,true)
            game.choose(opt,-1 if game.mode=="options" and p.x<ui.cx+251 else 1)
            return true
        for key in controls(ui):
            if p.distance_to(key[1])<=key[2]+20.:
                fingers[e.index]=key[0]
                match key[0]:
                    "jump":game.pending_jump=true
                    "down":game.pending_down=true
                    "fire":game.pending_fire=true
                    "pause":game.set_mode("pause")
                    "face":game.director.point_ahead()
                    "retro":game.retro=true
                return true
        if p.x<ui.cx and move_id<0:
            move_id=e.index
            center=p
            stick=Vector2.ZERO
        elif look_id<0:look_id=e.index
    elif e.index==move_id:
        stick=((p-center)/147.).limit_length()
    elif e.index==look_id and not game.menu_active() and not game.retro:
        game.director.look(e.relative*.00222*game.settings.sensitivity/100.)
    return true

func render(ui):
    var anchor=center if move_id>=0 else Vector2(282.,ui.hh-233.)
    ui.draw_circle(anchor,158.,Color("101c42a9"),true,-1,true)
    ui.draw_arc(anchor,145.,0,TAU,55,Color("fffffff5") if stick.length()<.89 else ui.GOLD,7.,true)
    var knob=anchor+stick*98.
    ui.draw_circle(knob,63.,Color("f7f9ffe6"),true,-1,true)
    if move_id<0:ui.label("MOVE",anchor,30,ui.INK,0,ui.strong)
    for k in controls(ui):
        var fill=Color("f32645e6") if k[0]=="jump" else Color("102047bc")
        if held(k[0]):fill=Color("ffc825")
        ui.draw_circle(k[1],k[2],fill,true,-1,true)
        ui.draw_arc(k[1],k[2]-5,0,TAU,52,Color("ffffffde"),5.,true)
        ui.label(k[3],k[1],41 if k[0]=="jump" else 31,ui.INK if held(k[0]) else Color.WHITE,0,ui.strong)
