extends Node3D
const Sim=preload("res://src/simulation.gd")
const DISPLAY_MODES=["menu","levels","options","help","pause"]
const SAVE="user://skerryvolt.cfg"
var sim=Sim.new()
var island=preload("res://src/island.gd").new()
var director=preload("res://src/director.gd").new()
var sound=preload("res://src/mixer.gd").new()
var effects=preload("res://src/fx.gd").new()
var ui=preload("res://src/hud.gd").new()
var cam=Camera3D.new()
var settings={
    "sensitivity":100,"motion":2,"fov":69,"quality":2,
    "music":75,"effects":90,"fullscreen":true,"reticle":true,
    "hints":true,"muted":false
}
var mode="menu"
var origin="menu"
var top_score=0
var records={}
var completed=0
var best_stars={}
var resume_from={}
var campaign=true
var clean=false
var retro=false
var side=preload("res://src/retro.gd").new()
var journal=preload("res://src/journal.gd").new()
var replay
var stopped=false
var pad_used=false
var connected=-1
var pending_jump=false
var pending_fire=false
var pending_down=false
var accumulator=.0
var tester=""
var ready_for_input=false
var entered_at=0
var end_delay=0.
var quality_request=-1
var WEB=OS.has_feature("web")
var touch=preload("res://src/touch.gd").new()
var had_lock=false
var web_doc

func _ready():
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--qa="):tester=arg.trim_prefix("--qa=")
    add_child(cam)
    cam.current=true
    island.setup(self,sim.course,cam)
    director.setup(cam,island)
    effects.setup(island)
    sound.setup(self)
    ui.setup(self)
    if WEB:
        web_doc=JavaScriptBridge.get_interface("document")
        settings.quality=0 if DisplayServer.is_touchscreen_available() else 1
        settings.fullscreen=false
    if tester=="":load_progress(SAVE)
    settings.quality=clampi(settings.quality,0,2)
    settings.motion=clampi(settings.motion,0,2)
    settings.fov=clampi(settings.fov,54,93)
    settings.sensitivity=clampi(settings.sensitivity,20,250)
    apply(true)
    if WEB:
        settings.fullscreen=false
    elif tester=="":
        get_tree().auto_accept_quit=false
        get_window().min_size=Vector2i(832,468)
        maximize_game()
    sim.events.clear()
    Input.joy_connection_changed.connect(pad_connect)
    devices()
    set_mode("menu")
    island.sync(sim,0.,1.,true)
    director.frame(sim,.01,1.,"menu")
    sound.track("title")
    ui.update(.0)
    print("SKERRYVOLT  /  ",RenderingServer.get_video_adapter_name(),"  /  ",DisplayServer.get_name())
    if WEB:
        await RenderingServer.frame_post_draw
        await get_tree().process_frame
        await RenderingServer.frame_post_draw
        JavaScriptBridge.eval("window.worldReady && window.worldReady()",true)
        print("WORLD READY ",Time.get_ticks_msec())
        var intro=web_doc.getElementById("intro")
        while intro and intro.open:
            await get_tree().process_frame
    ready_for_input=true
    if tester!="":
        if DisplayServer.get_name()=="headless":
            sound.shutdown()
            return
        await preload("res://src/capture.gd").new().run(self,tester)
        shutdown()

func shutdown():
    ready_for_input=false
    sound.shutdown()
    # Give the audio driver time to release the two streaming players. A tree
    # timer can consume a large startup delta before the first audio mix.
    var stopped_at=Time.get_ticks_msec()
    var frames=0
    while Time.get_ticks_msec()-stopped_at<156 or frames<6:
        await get_tree().process_frame
        frames+=1
    get_tree().quit()

func load_progress(path):
    var cfg=ConfigFile.new()
    if cfg.load(path)!=OK:return false
    for key in settings:
        var v=cfg.get_value("settings",key,settings[key])
        if typeof(v)==typeof(settings[key]):settings[key]=v
    var high=cfg.get_value("best","score",0)
    top_score=maxi(0,high) if high is int else 0
    records={}
    var times=cfg.get_value("best","routes",{})
    if times is Dictionary:
        for key in times:
            var value=times[key]
            if key is String and (value is float or value is int) and is_finite(value) and value>0:records[key]=float(value)
    var flags=cfg.get_value("world","cleared",0)
    completed=(flags & 15) if flags is int else 0
    best_stars={}
    var stars=cfg.get_value("world","stars",{})
    if stars is Dictionary:
        for i in range(1,5):
            var count=stars.get(i,0)
            if count is int and count>0 and count<=4:best_stars[i]=count
    resume_from=cfg.get_value("world","resume",{})
    if not resume_from is Dictionary or not resume_from.get("stage",0) is int or resume_from.get("stage",0) not in [2,3,4] or not resume_from.get("carry",null) is Dictionary:
        resume_from={}
        return true
    var items=resume_from.carry
    for key in ["lives","coins","score","state"]:
        if not items.get(key,null) is int:
            resume_from={}
            return true
    if items.lives<1 or items.coins<0 or items.coins>=100 or items.score<0 or items.state not in [0,1,2]:
        resume_from={}
    else:
        # A save only transfers inventory, never transient gameplay state.
        resume_from={"stage":resume_from.stage,"carry":{"lives":items.lives,"coins":items.coins,"score":items.score,"state":items.state}}
    return true

func collected_stars() -> int:
    var result=0
    for i in range(1,5):result+=best_stars.get(i,0)
    return result

func write_progress(path):
    var cfg=ConfigFile.new()
    for key in settings:cfg.set_value("settings",key,settings[key])
    cfg.set_value("best","score",top_score)
    cfg.set_value("best","routes",records)
    cfg.set_value("world","cleared",completed)
    cfg.set_value("world","stars",best_stars)
    cfg.set_value("world","resume",resume_from)
    return cfg.save(path)==OK

func save():
    if tester!="":return
    if not write_progress(SAVE):ui.toast("SAVE FAILED")

func maximize_game():
    if tester!="":return
    if WEB:
        get_window().mode=Window.MODE_FULLSCREEN if settings.fullscreen else Window.MODE_WINDOWED
        return
    if settings.fullscreen:
        get_window().mode=Window.MODE_FULLSCREEN
    else:
        get_window().mode=Window.MODE_WINDOWED
        var screen=DisplayServer.screen_get_usable_rect(get_window().current_screen)
        var width=mini(1440,mini(int(screen.size.x*.94),int((screen.size.y-74)*16./9.)))
        get_window().size=Vector2i(width,int(width*9./16))
        get_window().position=screen.position+(screen.size-get_window().size)/2

func apply(first=false):
    if first or quality_request!=settings.quality:
        quality_request=settings.quality
        island.set_quality(settings.quality)
    director.intensity=[.0,.32,.78][settings.motion]
    director.base_fov=settings.fov
    sound.volume(settings.music/100.,settings.effects/100.,settings.muted)

func set_mode(to):
    mode=to
    touch.reset()
    had_lock=false
    retro=false
    accumulator=0.
    pending_jump=false
    pending_fire=false
    pending_down=false
    ui.change(mode)
    if tester=="":
        Input.set_default_cursor_shape(Input.CURSOR_ARROW)
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if mode=="play" and sim.status not in ["won","over"] and not touch.enabled else Input.MOUSE_MODE_VISIBLE
    if mode=="play" and sim.status=="play":entered_at=Time.get_ticks_msec()
    if mode=="menu":
        clean=false
        journal.reset()
        effects.reset()
        island.flush_actors()
        sim.begin()
        sim.events.clear()
        sim.player.p=Vector3(0,0,-2.61)
        sim.player.prev=sim.player.p

func start(stage=1,carry:Dictionary={},full_run=true):
    journal.reset()
    sim.journal=journal
    campaign=full_run
    sim.begin(stage,carry)
    ui.new_best=false
    end_delay=0
    clean=false
    set_mode("play")
    receive()
    director.frame(sim,.0,1.,"play")
    sound.play("ok",-7.)

func watch():
    if journal.ticks==0:return
    journal.rewind_run()
    replay=Sim.new()
    replay.begin(sim.stage,sim.entry)
    stopped=false
    set_mode("replay")
    sound.flat=true
    sound.play("select",-6.)

func leave_replay():
    replay=null
    sound.flat=false
    end_delay=0.
    set_mode("play")
    ui.change(sim.status)

func play_recording(dt):
    if not stopped:
        accumulator+=minf(dt,Sim.STEP*16.)
        while accumulator>=Sim.STEP:
            if not journal.advance(replay):
                leave_replay()
                return
            for ev in replay.events:
                side.handle(ev)
                sound.react(ev,replay)
            replay.events.clear()
            side.update(replay,Sim.STEP)
            accumulator-=Sim.STEP
    sound.update(replay,"pause" if stopped else "play",dt,true)

func devices():
    var all=Input.get_connected_joypads()
    connected=all[0] if not all.is_empty() else -1
    if connected==-1:pad_used=false

func pad_connect(_id,active):
    if not active and pad_used and mode=="play" and sim.status=="play":set_mode("pause")
    devices()

func pad(button):
    return connected>=0 and Input.is_joy_button_pressed(connected,button)

func axis(a,b):
    if connected<0:return Vector2.ZERO
    var v=Vector2(Input.get_joy_axis(connected,a),Input.get_joy_axis(connected,b))
    return v.normalized()*clampf((v.length()-.187)/.813,0.,1.)

func _notification(what):
    if not ready_for_input or tester!="":return
    if what==NOTIFICATION_WM_CLOSE_REQUEST:
        shutdown()
        return
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="replay":
        stopped=true
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="play" and sim.status not in ["won","over"]:
        if settings.fullscreen and Time.get_ticks_msec()-entered_at<250:return
        set_mode("pause")

func menu_active():
    return mode in DISPLAY_MODES or sim.status in ["over","won"]

func adjust(key,direction):
    match key:
        "music","effects":
            settings[key]=clampi(int(roundf(settings[key]/5.))*5+direction*5,0,100)
            settings.muted=false
        "fov":settings.fov=clampi(settings.fov+direction*3,54,93)
        "sensitivity":settings.sensitivity=clampi(settings.sensitivity+direction*10,20,250)
        "motion","quality":settings[key]=wrapi(settings[key]+direction,0,3)
        "fullscreen","hints","reticle":
            settings[key]=not settings[key]
            if key=="fullscreen":maximize_game()
        _:return
    apply()
    save()
    sound.play("select",-4.)

func choose(what,dir=1):
    if what=="":return
    if sim.status in ["won","over"] and end_delay<.32:return
    match what:
        "watch":watch()
        "quit":shutdown()
        "back":
            if mode=="pause":set_mode("play")
            elif mode in ["help","options","levels"]:set_mode(origin)
            elif sim.status in ["won","over"]:set_mode("menu")
            elif mode=="menu":
                ui.selected=maxi(0,ui.buttons.size()-1)
            else:set_mode("pause")
            sound.play("pause",-6.)
        "home":
            sound.play("pause",-6.)
            set_mode("menu")
        "help","options","levels":
            origin=mode
            set_mode(what)
            sound.play("select",-6.)
        "start":
            if resume_from.is_empty():start()
            else:start(resume_from.stage,resume_from.carry)
        "stage1","stage2","stage3","stage4":
            start(int(what[-1]),{},what=="stage1")
        "advance":
            if sim.status=="won" and sim.next_stage<=4:start(sim.next_stage,sim.carry_over(),campaign)
        "restart":start(sim.stage,sim.entry,campaign)
        "again":start()
        _:adjust(what,dir)

func _input(e):
    if not ready_for_input or tester!="":return
    input_event(e)

func input_event(e):
    if touch.handle(self,e):return
    if touch.enabled and e is InputEventMouse:
        if e.device==InputEvent.DEVICE_ID_EMULATION or e is InputEventMouseMotion:return
        touch.enabled=false
        touch.reset()
    if touch.enabled and (e is InputEventJoypadButton or e is InputEventKey) and e.pressed:
        touch.enabled=false
        touch.reset()
    if mode=="replay":
        if e is InputEventKey and e.pressed and not e.echo:
            if e.keycode==KEY_ESCAPE:leave_replay()
            if e.keycode in [KEY_SPACE,KEY_ENTER]:stopped=not stopped
        elif e is InputEventJoypadButton and e.pressed:
            if e.button_index==JOY_BUTTON_B:leave_replay()
            if e.button_index in [JOY_BUTTON_A,JOY_BUTTON_START]:stopped=not stopped
        elif e is InputEventMouseButton and e.pressed:
            if e.button_index==MOUSE_BUTTON_RIGHT:leave_replay()
            if e.button_index==MOUSE_BUTTON_LEFT:stopped=not stopped
        return
    if not menu_active() and ((e is InputEventKey and e.keycode==KEY_TAB) or (e is InputEventJoypadButton and e.button_index==JOY_BUTTON_LEFT_SHOULDER)):
        if e.pressed and not retro and sim.status=="play":sound.play("select",-6.,.83)
        if not e.pressed and retro:sound.play("select",-8.,1.43)
        retro=e.pressed
        return
    if e is InputEventMouseMotion:
        if e.relative.length_squared()>2:pad_used=false
        if not menu_active() and sim.status=="play" and not retro:
            var delta=e.screen_relative
            if delta==Vector2.ZERO:delta=e.relative
            director.look(delta*.00191*settings.sensitivity/100.)
        elif menu_active():ui.mouse_at(e.position,false)
        return
    if e is InputEventMouseButton and e.pressed:
        pad_used=false
        if menu_active():
            if e.button_index==MOUSE_BUTTON_LEFT:
                var opt=ui.mouse_at(e.position,true)
                choose(opt,-1 if mode=="options" and e.position.x<ui.cx+251 else 1)
            if e.button_index==MOUSE_BUTTON_RIGHT:choose("back")
            if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and mode=="options":
                adjust(ui.action(),1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
        elif e.button_index==MOUSE_BUTTON_LEFT:pending_fire=true
        elif e.button_index==MOUSE_BUTTON_RIGHT:director.point_ahead()
        return
    var k=0
    var j=-1
    if e is InputEventKey and e.pressed and not e.echo:
        pad_used=false
        k=e.keycode
    elif e is InputEventJoypadButton and e.pressed:
        pad_used=true
        connected=e.device
        j=e.button_index
    else:return
    if k==KEY_F11 and not WEB:
        adjust("fullscreen",1)
        return
    if k==KEY_M:
        settings.muted=not settings.muted
        apply()
        save()
        ui.toast("SOUND OFF" if settings.muted else "SOUND ON",1.)
        return
    if k in [KEY_ESCAPE,KEY_P] or j==JOY_BUTTON_START or (menu_active() and j==JOY_BUTTON_B):
        if j==JOY_BUTTON_START and mode=="menu":choose("start")
        else:choose("back")
        return
    if menu_active():
        if k in [KEY_UP,KEY_W] or j==JOY_BUTTON_DPAD_UP:ui.cycle(-1)
        if k in [KEY_DOWN,KEY_S,KEY_TAB] or j==JOY_BUTTON_DPAD_DOWN:ui.cycle(1)
        if k in [KEY_A,KEY_LEFT] or j==JOY_BUTTON_DPAD_LEFT:
            if mode=="options":adjust(ui.action(),-1)
            else:ui.cycle(-1)
        if k in [KEY_D,KEY_RIGHT] or j==JOY_BUTTON_DPAD_RIGHT:
            if mode=="options":adjust(ui.action(),1)
            else:ui.cycle(1)
        if k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] or j==JOY_BUTTON_A:choose(ui.action())
        return
    if k==KEY_F2:clean=not clean
    if k==KEY_E or k==KEY_CTRL or j==JOY_BUTTON_B or (retro and k==KEY_DOWN):pending_down=true
    if k==KEY_SPACE or j==JOY_BUTTON_A:pending_jump=true
    if k==KEY_R or j==JOY_BUTTON_Y:director.point_ahead()
    if k==KEY_F or j==JOY_BUTTON_RIGHT_SHOULDER:pending_fire=true

func receive():
    for ev in sim.events:
        var key=ev[0]
        if key=="spawn":
            effects.reset()
            island.flush_actors()
        if key in ["cellar","surface"]:effects.reset()
        if key=="die":
            if sim.score>top_score and sim.lives==0:
                ui.new_best=true
                top_score=sim.score
                save()
        if key in ["won","over"]:
            end_delay=0.
            if key=="won":
                ui.new_best=sim.score>top_score
                top_score=maxi(top_score,sim.score)
                var route=sim.route_key()
                records[route]=minf(records.get(route,99999.),sim.route_time)
                completed|=1<<(sim.stage-1)
                best_stars[sim.stage]=maxi(sim.medals,best_stars.get(sim.stage,0))
                if campaign:
                    resume_from={"stage":sim.next_stage,"carry":sim.carry_over()} if sim.next_stage<=4 else {}
                save()
            if tester=="":Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
            ui.change(key)
        director.handle(key,ev[2])
        side.handle(ev)
        effects.handle(key,ev[1],ev[2])
        sound.react(ev,sim)
        ui.react(ev)
    sim.events.clear()

func live_controls(dt):
    var movement=axis(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
    var look=axis(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
    if movement.length()>.1 or look.length()>.1:pad_used=true
    if look.length()>.048 and sim.status=="play" and not retro:
        director.look(look*look.length()*Vector2(3.21,2.52)*dt*settings.sensitivity/100.)
    var x=float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
    var y=float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
    if retro:
        x=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
        y=float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_LEFT))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_RIGHT))
        if absf(movement.x)>absf(movement.y):movement=Vector2(0,-movement.x)
    movement=(movement+Vector2(x,y)+touch.stick).limit_length(1.)
    var sprint=Input.is_key_pressed(KEY_SHIFT) or pad(JOY_BUTTON_X) or touch.stick.length()>=.89
    var held=Input.is_key_pressed(KEY_SPACE) or pad(JOY_BUTTON_A) or touch.held("jump")
    var down=Input.is_physical_key_pressed(KEY_E) or Input.is_key_pressed(KEY_CTRL) or pad(JOY_BUTTON_B) or (retro and Input.is_key_pressed(KEY_DOWN)) or touch.held("down")
    var shoot=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or pad(JOY_BUTTON_RIGHT_SHOULDER) or Input.is_physical_key_pressed(KEY_F) or (connected>=0 and Input.get_joy_axis(connected,JOY_AXIS_TRIGGER_RIGHT)>.35) or touch.held("fire")
    return [movement if retro else movement.rotated(-director.yaw),sprint,held,down,shoot]

func simulate(dt,control):
    accumulator+=minf(dt,Sim.STEP*16.)
    while accumulator>=Sim.STEP:
        var aim=clampf(director.pitch+director.follow,-1.42,1.42)
        sim.facing=Vector3(-sin(director.yaw)*cos(aim),sin(aim),-cos(director.yaw)*cos(aim))
        if retro:sim.facing=Vector3.BACK if side.flip else Vector3.FORWARD
        sim.tick(control[0],control[1],pending_jump,control[2],control[3] or pending_down,control[4] or pending_fire)
        pending_jump=false
        pending_fire=false
        pending_down=false
        accumulator-=Sim.STEP

func render_frame(dt):
    if mode=="replay":
        play_recording(dt)
        ui.update(dt)
        return
    var alpha=clampf(accumulator/Sim.STEP,.0,1.)
    if mode=="play":
        receive()
        side.update(sim,dt)
        if sim.status in ["over","won"]:end_delay+=dt
        island.sync(sim,dt,alpha)
        director.frame(sim,dt,alpha,mode)
        effects.update(sim,dt)
    elif mode=="menu":
        island.sync(sim,dt,alpha,true)
        director.frame(sim,dt,alpha,mode)
        effects.update(sim,dt)
    sound.update(sim,mode,dt,retro and sim.status=="play",origin)
    ui.update(dt)

func _process(delta):
    if not ready_for_input or tester!="":return
    if WEB:
        settings.fullscreen=get_window().mode==Window.MODE_FULLSCREEN
        if mode=="play" and sim.status=="play" and not touch.enabled and web_doc:
            if web_doc.pointerLockElement!=null:had_lock=true
            elif had_lock:set_mode("pause")
    var dt=minf(delta,.12)
    if mode=="play" and not menu_active():simulate(dt,live_controls(dt))
    render_frame(dt)
