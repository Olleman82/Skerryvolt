extends Control

const PILOT_ICON=preload("res://art/k7.png")
const LOGO=preload("res://art/wordmark.png")
const NUM=preload("res://art/pixels.png")
const GLYPHS="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-:.!+/?×ÅÄÖ "
const INK=Color("0a2337")
const PAPER=Color("fff9e6")
const GOLD=Color("ffc442")
const DARK=Color("102440f5")
const KEYS=[
    ["W A S D","Move in any direction","Left stick"],
    ["Mouse","Look around","Right stick"],
    ["Space","Hold to jump higher or swim up","A"],
    ["Shift","Sprint","X"],
    ["E  /  Ctrl","Crouch or enter a dock","B"],
    ["Left click","Send a pulse with the Pulse Cell","RT"],
    ["Right click","Face the finish line","Y"],
    ["Esc","Pause or resume","Start"]
]
var strong:Font
var body:Font
var title_clock=0.
var now=.0
var prompt=""
var prompt_time=.0
var flash=.0
var flash_color=Color.WHITE
var badges=[]
var game
var data
var buttons=[]
var ww=1920.
var hh=1080.
var cx=960.
var cy=540.
var mark_t=.0
var new_best=false
var iris=.0
var selected=0
var focus=-1
var helper_t=.0
var camera
var pickup_view:SubViewport
var pickup_mesh:MeshInstance3D
var pickup_t=.0
var pickup_total=.0

func setup(g):
    game=g
    data=g.sim
    camera=g.cam
    var layer=CanvasLayer.new()
    g.add_child(layer)
    layer.add_child(self)
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    strong=system(["Arial Black","Segoe UI Black","Arial","DejaVu Sans"],900)
    body=system(["Segoe UI","Arial","DejaVu Sans"],720)
    build_pickups()

func build_pickups():
    # Show the actual 3D object in the HUD while it emerges above the camera.
    pickup_view=SubViewport.new()
    pickup_view.own_world_3d=true
    pickup_view.transparent_bg=true
    pickup_view.size=Vector2i(168,168)
    pickup_view.msaa_3d=Viewport.MSAA_2X
    pickup_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
    add_child(pickup_view)
    var cam=Camera3D.new()
    cam.projection=Camera3D.PROJECTION_ORTHOGONAL
    cam.size=1.28
    pickup_view.add_child(cam)
    cam.position=Vector3(0,.617,2.4)
    cam.look_at(Vector3(0,.5,0))
    var sun=DirectionalLight3D.new()
    pickup_view.add_child(sun)
    sun.rotation_degrees=Vector3(-36,-32,0)
    sun.light_energy=1.33
    var env=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("f7edff")
    env.ambient_light_energy=.537
    cam.environment=env
    pickup_mesh=game.island.art.instance(pickup_view,"Shield")

func show_pickup(kind,t=1.1):
    pickup_total=t
    pickup_t=t
    game.island.art.swap(pickup_mesh,kind)
    pickup_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func reward():
    var t=pickup_total-pickup_t
    var scale=minf(smoothstep(0,.126,t)*1.12,1.12-.12*smoothstep(.13,.317,t))*smoothstep(0,.186,pickup_t)
    if scale<.03:return
    var p=Vector2(cx,193.+sin(t*5.)*6.)
    if pickup_total>1.12:p.x-=maxf(217.,prompt.length()*18.8+30.)
    draw_circle(p,57.*scale,Color("14142be7"),true,-1,true)
    draw_arc(p,55.*scale,.0,TAU,48,GOLD,4.81,true)
    draw_texture_rect(pickup_view.get_texture(),box(p-Vector2(0,7.),129.*scale,129.*scale),false)
    for j in 3:
        var q=Vector2.from_angle(t*1.912+j*2.091)*69*scale
        sparkle(p+q,(13.+8.*sin(t*12.+j))*scale,PAPER)

func overhead():
    if data.underground or not game.settings.hints or not data.player.grounded:return
    var a=data.player
    var d=3.-a.height
    var lead=(14.95-sqrt(14.95*14.95-2.*23.45*d))/23.45
    var at=a.p+a.v*lead
    for b in data.course.nearby(at.z,false):
        if b.kind=="Used" or b.hidden or b.gone or (b.loot=="" and data.state==0):
            continue
        if absf(b.bottom-3.-at.y)>.05 or not b.overlaps(at,.19):continue
        var p=Vector2(cx,cy-39.+sin(now*10.)*4.)
        path(p,[[-19,7],[0,-9],[19,7],[19,18],[0,4],[-19,18]],INK)
        path(p,[[-14,8],[0,-4],[14,8],[14,12],[0,1],[-14,12]],GOLD if b.loot!="" else PAPER)
        return

func system(names,weight):
    var font=SystemFont.new()
    font.font_names=PackedStringArray(names)
    font.font_weight=weight
    font.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
    font.oversampling=1.25
    return font

func pixel(value,pos,h,color=Color.WHITE,align=0):
    var text=str(value).to_upper()
    var unit=h/49.
    var step=unit*57.55
    var x=pos.x
    if align==0:x-=text.length()*step*.5
    if align==1:x-=text.length()*step
    for ch in text:
        var idx=GLYPHS.find(ch)
        if idx>=0:
            var region=Rect2((idx%12)*64,(idx/12)*72,64,72)
            draw_texture_rect_region(NUM,Rect2(x-6*unit,pos.y-7*unit,64*unit,72*unit),region,color)
        x+=step

func label(text,p,font_size,col=Color.WHITE,align=0,font=null,outline=.0):
    if font==null:font=body
    var w=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
    var pos=Vector2(p.x-(w*.5 if align==0 else (w if align==1 else 0.)),p.y+(font.get_ascent(font_size)-font.get_descent(font_size))*.5)
    if outline>0.:
        draw_string_outline(font,pos+Vector2(0,2),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,int(outline),INK)
    draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,col)

func panel(rect,color,radius=18,border=.0,edge=INK):
    var style=StyleBoxFlat.new()
    style.bg_color=color
    style.set_corner_radius_all(int(radius))
    style.set_border_width_all(int(border))
    style.border_color=edge
    style.corner_detail=10
    draw_style_box(style,rect)

func box(p,w,h):
    return Rect2(p-Vector2(w*.5,h*.5),Vector2(w,h))

func path(center,points,color):
    var poly=PackedVector2Array()
    for p in points:poly.append(center+Vector2(p[0],p[1]))
    draw_colored_polygon(poly,color)

func sparkle(p,r,col):
    if r<1.6:return
    var poly=PackedVector2Array()
    for j in 8:
        var q=Vector2.from_angle(j*PI*.25)
        poly.append(p+q*Vector2(.786,1.123)*r*(.253 if j%2 else 1.))
    draw_colored_polygon(poly,col)

func coin(p,r):
    var k=.55+.45*absf(cos(now*3.1))
    var rim=PackedVector2Array([p+Vector2(0,-r*1.14),p+Vector2(k*r,0),p+Vector2(0,r*1.14),p-Vector2(k*r,0)])
    draw_colored_polygon(rim,Color("ff9226"))
    rim.append(rim[0])
    draw_polyline(rim,GOLD,4.,true)
    path(p,[[-4,1],[4,-10],[2,-1],[6,-1],[-4,10],[-1,1]],PAPER)

func bind(action,r):
    var i=buttons.size()
    buttons.append([action,r])
    return selected==i

func link(action,text,p,w=284):
    var hot=bind(action,box(p,w,68))
    panel(box(p,w,62),GOLD if hot else DARK,31,3,PAPER if hot else Color("ffffffa6"))
    label(text,p,27,INK if hot else PAPER,0,strong)

func cta(action,text,p,w):
    var active=bind(action,box(p,w,111))
    var off=Vector2(0.,-4. if active else 0.)
    var q=p+off
    panel(box(q+Vector2(0,9),w,99),INK,49)
    panel(box(q,w,102),PAPER,51,5,INK)
    panel(box(q,w-20,82),Color("00786c") if active else Color("172858"),41)
    if active:
        draw_arc(q-Vector2(w*.5-51,0),35.,PI*1.14,PI*1.49,14,Color("48f0bc"),4.4,true)
        var a=q+Vector2(-w*.5+63+sin(now*6.4)*4,0)
        path(a,[[-11,-18],[15,0],[-11,18]],Color("0a4347"))
        path(a+Vector2(0,-3),[[-11,-18],[15,0],[-11,18]],GOLD)
    label(text,q+Vector2(8,3),40,Color("00373a") if active else INK,0,strong)
    label(text,q+Vector2(8,-2),40,Color.WHITE,0,strong)

func change(mode):
    buttons.clear()
    selected=0
    focus=-1
    if mode=="menu":
        title_clock=.0
        prompt_time=0.
        flash=0.
        badges.clear()

func cycle(dir):
    if buttons.is_empty():return
    selected=wrapi(selected+dir,0,buttons.size())
    game.sound.play("select",-8.5)

func action():
    return buttons[selected][0] if selected>=0 and selected<buttons.size() else ""

func mouse_at(pos,clicked):
    var hovered=-1
    for i in buttons.size():
        if buttons[i][1].has_point(pos):hovered=i
    Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hovered!=-1 else Input.CURSOR_ARROW)
    if hovered!=focus and hovered!=-1:
        if hovered!=selected:game.sound.play("select",-13.)
        selected=hovered
    focus=hovered
    if clicked and hovered!=-1:return buttons[hovered][0]
    return ""

func toast(text,duration=1.65):
    prompt=text
    prompt_time=duration

func react(ev):
    var key=ev[0]
    var p=ev[1]
    var n=ev[2]
    match key:
        "spawn":
            pickup_t=.0
            pickup_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
            iris=1.
            flash=.0
            badges.clear()
            prompt_time=0.
            helper_t=6.9 if not data.checkpoint else 1.56
            if data.checkpoint:toast("CHECKPOINT",1.33)
            elif data.stage>1:toast("S%d   %s"%[data.stage,data.course.TITLES[data.stage].to_upper()],2.14)
        "checkpoint":toast("CHECKPOINT",1.33)
        "roof":toast("SKY DOCKS",1.42)
        "alarm":toast("THE FURNACE GUARD",1.63)
        "damage":
            mark_t=.17
            if n==0:toast("GUARD DOWN!  +5000",1.9)
        "harvest":
            show_pickup("Spare",1.64)
            toast("23 OF 23!  EXTRA LIFE!",1.92)
        "pearl":
            flash=.24
            flash_color=Color("78feff")
            show_pickup("Spare",1.64)
            toast("SEA PEARL!  EXTRA LIFE!",1.85)
        "reveal":
            show_pickup(n)
        "power":
            show_pickup("Pulse" if n==2 else "Shield",1.56)
            flash=.48
            flash_color=Color("fff68b")
            toast("PULSE CELL" if n==2 else "SHIELD ONLINE")
        "life":
            show_pickup("Spare",1.56)
            toast("EXTRA LIFE!")
            flash=.41
            flash_color=Color("9eff56")
        "star":
            show_pickup("Surge",1.56)
            toast("SURGE!")
            flash=.46
            flash_color=GOLD
        "hurt":
            flash=.51
            flash_color=Color("ff2733")
        "stomp","kick","bump":mark_t=.15
        "hurry":toast("HURRY UP!",1.6)
        "bay":toast(data.course.trails.NAMES[n].to_upper(),1.72)
        "medal":
            flash=.39
            flash_color=GOLD
            toast("PRISM "+str(n)+"/4   +30",1.77)
        "collection":
            show_pickup("Spare",1.64)
            toast("ALL FOUR! EXTRA LIFE!",1.83)
        "splash":
            iris=.76
            flash=.26
            flash_color=Color("2af8ff")
        "points":
            if badges.size()>=6:badges.pop_front()
            var q=Vector2(cx,cy-66)
            if not camera.is_position_behind(p):
                var candidate=camera.unproject_position(p)
                if candidate.distance_to(Vector2(cx,cy))<minf(cx,cy)*.84:q=candidate
            if not badges.is_empty() and badges[-1][0].distance_to(q)<82 and badges[-1][2]<.215:
                badges[-1][1]=str(int(badges[-1][1])+int(n))
                badges[-1][2]=.0
            else:
                badges.append([q,str(n),.0])
        "cellar":toast("SPARK VAULT",1.44)
        "surface":
            if data.pearl_visible():toast("THE HIDDEN PEARL",1.71)
            elif data.course.underwater:toast("BLUE GROTTO",1.56)
            elif data.vault_count==19:toast("19 OF 19!",1.66)
            elif data.stage==2 and -data.player.p.z>170.:toast("DAYLIGHT",1.2)
        "fire":mark_t=.24
        "goal":
            prompt_time=0.
            badges.clear()
        "pipe":
            badges.clear()
            prompt_time=0.

func update(dt):
    now+=dt
    title_clock+=dt
    if game.mode=="play":
        if pickup_t>0.:
            pickup_t=maxf(0,pickup_t-dt)
            pickup_mesh.rotation.y=.34*sin((pickup_total-pickup_t)*5.86)
            pickup_mesh.rotation.z=.093*cos((pickup_total-pickup_t)*5.73)
            if pickup_t<=0.:pickup_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
        for i in range(badges.size()-1,-1,-1):
            badges[i][2]+=dt
            if badges[i][2]>.754:badges.remove_at(i)
        if data.status=="play":
            helper_t-=dt
        iris=move_toward(iris,0.,dt*1.96)
        mark_t=maxf(0,mark_t-dt)
        prompt_time=maxf(0,prompt_time-dt)
        flash=maxf(0,flash-dt*2.39)
    queue_redraw()

func _draw():
    ww=size.x
    hh=size.y
    cx=ww*.5
    cy=hh*.5
    buttons.clear()
    if not game:return
    var mode=game.mode
    var classic=(game.retro and data.status=="play" and mode=="play") or mode=="replay"
    texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST if classic else CanvasItem.TEXTURE_FILTER_LINEAR
    if classic:
        if mode=="replay":game.side.render(self,game.replay,true)
        else:game.side.render(self,data)
        return
    if mode=="menu":
        title()
        return
    if mode in ["pause","options","help","levels"]:
        draw_rect(Rect2(0,0,ww,hh),Color("05102ba1"))
        if mode=="pause":paused()
        elif mode=="levels":levels()
        elif mode=="options":settings()
        else:help()
        return
    if data.status=="won" or data.status=="over":
        results(data.status=="won")
        return
    if game.clean:return
    if data.status=="dead":
        var amt=smoothstep(.15,.644,data.phase)
        draw_rect(Rect2(0,0,ww,hh),Color(.023,.036,.096,amt*.61))
        if data.phase>.21:
            pixel("TIME UP" if data.death_cause=="time" else "OH NO!",Vector2(cx,cy-86),62)
            draw_texture_rect(PILOT_ICON,box(Vector2(cx-52,cy+55),90,90),false)
            pixel("×"+str(data.lives),Vector2(cx+56,cy+34),42)
        return
    if flash>.0:
        draw_rect(Rect2(0,0,ww,hh),Color(flash_color,flash*.73))
    if data.status=="goal":
        if data.phase<1.997:
            pixel(str(data.flag_bonus),Vector2(cx+152,cy-167-data.phase*41),43,GOLD)
        elif data.phase>3.02 and data.phase<5.68:
            pixel("%03d × 50"%ceili(data.timer),Vector2(cx,hh-182),34)
            pixel("%06d"%data.score,Vector2(cx,hh-125),50,GOLD)
        elif data.stage==4 and data.phase>=5.68:
            pixel("COAST ONLINE!",Vector2(cx,hh-188),57,GOLD)
        return
    counters()
    if data.status=="play":
        var arm=4.+mark_t*33.
        var color=GOLD if data.state==2 else Color.WHITE
        if data.state==2:
            for i in 4:
                var dir=Vector2.from_angle(i*PI*.5)
                draw_line(Vector2(cx,cy)+dir*arm,Vector2(cx,cy)+dir*(arm+7),INK,5.,true)
                draw_line(Vector2(cx,cy)+dir*arm,Vector2(cx,cy)+dir*(arm+7),color,2.4,true)
        if game.settings.reticle:
            draw_circle(Vector2(cx,cy),5.41,Color("172041ab"),true,-1,true)
            draw_circle(Vector2(cx,cy),3.29,color,true,-1,true)
        if data.invincible>.0:
            var r=box(Vector2(cx,126),321,13)
            panel(r,INK,7)
            r=r.grow(-3)
            r.size.x*=data.invincible/10.6
            panel(r,Color.from_hsv(fmod(now*.61,1.),.66,1.),4)
        if data.immunity>0:
            var c=Color(1.,.04,.02,(.04+.06*sin(now*24))*data.immunity*.37)
            draw_rect(Rect2(0,0,ww,hh),c)
        for badge in badges:
            var t=badge[2]/.754
            var point=badge[0]+Vector2(0,-t*121.-36)
            pixel(badge[1],point,28.+8.*sin(t*PI),Color(GOLD,1.-smoothstep(.66,1.,t)))
        overhead()
        if pickup_t>0.:reward()
        if prompt_time>0.:
            var top=169.+5.7*sin(now*5.96)
            var center=cx+49. if pickup_t>0. else cx
            pixel(prompt,Vector2(center,top),32.,Color(GOLD,minf(1,prompt_time*5.88)))
        hints()
        if game.touch.enabled:game.touch.render(self)
    var black=.0
    if data.status=="enter":black=smoothstep(.802,1.027,data.phase)
    if data.status=="exit":black=smoothstep(.41,.97,data.phase)
    if data.status=="emerge":black=1.-smoothstep(.16,1.04,data.phase)
    if data.underground and data.status=="play":black=1.-smoothstep(.0,.514,data.phase)
    if black>0:draw_rect(Rect2(0,0,ww,hh),Color(.003,.008,.024,black))
    if iris>0.:
        var d=sqrt(cx*cx+cy*cy)
        var radius=d*(1.-smoothstep(.0,1.,iris))
        draw_arc(Vector2(cx,cy),radius+d*.64,0,TAU,104,Color("0c1530"),d*1.286,true)

func title():
    var x=maxf(454.,cx-468)
    var y=cy-179+sin(now*2.456)*7.6
    var w=754.+sin(now*2.456)*3.1
    var size=Vector2(w,w*875./1300.)
    draw_texture_rect(LOGO,Rect2(Vector2(x,y)-size*.5,size),false)
    for i in 3:
        var pos=[Vector2(-294,-125),Vector2(315,-57),Vector2(245,153)][i]
        sparkle(Vector2(x,y)+pos,27.*pow(maxf(.0,sin(now*3.39+i*2.)),4.),PAPER)
    panel(box(Vector2(x,cy+123),468,62),DARK,22,2,Color("35d9cb"))
    pixel("LIGHT THE COAST",Vector2(x,cy+111),25.)
    var pending=not game.resume_from.is_empty()
    cta("start","RESUME  S%d"%game.resume_from.stage if pending else "PLAY",Vector2(x,cy+249),514. if pending else 443.)
    link("levels","Levels",Vector2(x-234,cy+368),213)
    link("help","Controls",Vector2(x,cy+368),222)
    link("options","Settings",Vector2(x+237,cy+368),219)
    if game.top_score>0:
        pixel("BEST  %06d"%game.top_score,Vector2(59,hh-59),23,GOLD,-1)
    elif not game.WEB:
        label("F11   Fullscreen",Vector2(56,hh-52),24,PAPER,-1,body,5)
    if not game.WEB:
        var off=bind("quit",box(Vector2(ww-126,hh-56),198,63))
        label("Quit",Vector2(ww-57,hh-53),26,GOLD if off else PAPER,1,strong,5)
    if title_clock<.35:
        draw_rect(Rect2(0,0,ww,hh),Color(.025,.069,.153,1.-smoothstep(.0,.35,title_clock)))

func star_mark(q,r,found):
    var outline=PackedVector2Array()
    for j in 4:
        outline.append(q+Vector2.from_angle(j*PI*.5)*r*Vector2(.79,1.1))
    draw_colored_polygon(outline,GOLD if found else Color("495977"))
    outline.append(outline[0])
    draw_polyline(outline,Color("fff794") if found else Color("9ba9c9"),maxf(1.6,r*.099),true)

func levels():
    panel(box(Vector2(cx,cy),1014,914),DARK,52,5,PAPER)
    pixel("STAGES",Vector2(cx,cy-380),56,GOLD)
    var total=game.collected_stars()
    label("Choose a level",Vector2(cx-423,cy-263),33,PAPER,-1,strong)
    var status=Vector2(cx+285,cy-263)
    panel(box(status,310,65),Color("564226") if total==16 else Color("1e345c"),32,2,GOLD if total==16 else Color("52678a"))
    star_mark(status-Vector2(119,0),19,total>0)
    label("%d/16 Prisms"%total,status+Vector2(24,0),26,GOLD if total==16 else PAPER,0,strong)
    if total==16:
        for side in [-1,1]:
            var off=Vector2(side*300.,-351.+6.*sin(now*2.7+side))
            sparkle(Vector2(cx,cy)+off,26.,GOLD)
            sparkle(Vector2(cx,cy)+off+Vector2(side*26.,-24.),11.,PAPER)
    var colors=["68d15c","35d5fa","ffae55","ff6655"]
    for i in 4:
        var q=Vector2(cx,cy-154+i*121)
        var rect=box(q,881,104)
        var hot=bind("stage"+str(i+1),rect)
        var accent=Color(colors[i])
        panel(rect,Color("263761") if hot else Color("152647"),27,4 if hot else 2,GOLD if hot else Color("52678a"))
        panel(box(q+Vector2(-343,0),144,70),accent,17)
        pixel("S"+str(i+1),q+Vector2(-343,-15),29)
        label(data.course.TITLES[i+1],q+Vector2(-239,-1),33,PAPER,-1,strong)
        var done=(game.completed & (1<<i))!=0
        if done:
            label("Clear",q+Vector2(184,0),25,Color("a7ffaf"),0,strong)
        var stars=game.best_stars.get(i+1,0)
        for j in 4:
            star_mark(q+Vector2(259+42*j,0),17.,j<stars)
        if hot:path(q+Vector2(-457,0),[[-15,-16],[7,0],[-15,16]],GOLD)
    link("back","Back",Vector2(cx,cy+359),352)

func counters():
    var l=cx-minf(cx-60,866)
    var r=ww-l
    var top=38.
    draw_texture_rect(PILOT_ICON,box(Vector2(l+38,top+34),87,87),false)
    pixel("×%02d"%data.lives,Vector2(l+91,top+22),30.,Color.WHITE,-1)
    var score_at=Vector2(l+359,top+36)
    panel(box(score_at,238,63),DARK,22,2,Color("35d9cb"))
    pixel("%06d"%data.score,score_at-Vector2(0,16),31.)
    panel(box(Vector2(cx,top+36),199,63),DARK,22,2,Color("35d9cb"))
    coin(Vector2(cx-54,top+36),20.)
    pixel("%02d"%data.coins,Vector2(cx+26,top+20),31.,GOLD)
    panel(box(Vector2(r-182,top+36),350,63),DARK,22,2,Color("35d9cb"))
    pixel("S"+str(data.stage),Vector2(r-282,top+20),30.,Color("66ffe1"))
    pixel("%03dS"%ceili(data.timer),Vector2(r-117,top+20),30.,Color("ff715d") if data.hurry else Color.WHITE)
    if not data.underground and (data.medals>0 or absf(data.player.p.x)>1.93):
        trail_indicator(Vector2(l+99,top+120))
    if data.stage==3 or data.underground:
        var amount=data.vault_count if data.underground else data.found
        var max_sparks=data.course.underground_coins.size() if data.underground else data.course.gold.size()
        var q=Vector2(r-(358 if game.touch.enabled else 99),top+120)
        panel(box(q,182,54),Color("0d1934c7"),27,2,Color("fffff977"))
        coin(q-Vector2(57,0),17)
        pixel("%02d/%02d"%[amount,max_sparks],q+Vector2(22,-10),20,GOLD if amount==max_sparks else PAPER)
    if data.stage==4 and data.warned and data.hp>0 and data.status=="play":
        var q=Vector2(cx,hh-169)
        panel(box(q,312,39),DARK,18,2,Color("ffd998"))
        for i in 5:panel(box(q+Vector2((i-2)*57,0),51,21),Color("ff5539") if i<data.hp else Color("4c3642"),8)

func trail_indicator(p):
    panel(box(p,193,58),Color("0d1934c7"),29,2,Color("fffff977"))
    for i in 4:
        var q=p+Vector2((i-1.5)*43.,0)
        var found=data.course.rings[i].taken
        star_mark(q,16.,found)
    if data.stage==1 and game.settings.hints and absf(data.player.p.x)>3.46:
        var chart=data.course.trails
        var zone=chart.in_bay(data.player.p)
        if zone<0:return
        var anchor=Vector2(ww-171.,419. if game.touch.enabled else hh-173.)
        var side=signf(chart.centers[zone].x)
        var c=Vector2(side*10.,-chart.centers[zone].y)
        draw_circle(anchor,126,Color("07192ed5"),true,-1,true)
        draw_arc(anchor,126.,0,TAU,72,Color("fff5d8d0"),4,true)
        var ax=anchor.x-c.x*6.67
        draw_line(Vector2(ax,anchor.y+96),Vector2(ax,anchor.y-96),Color("d98042"),22,true)
        path(Vector2(ax,anchor.y-101),[[-14,9],[0,-9],[14,9]],PAPER)
        for j in 2:
            var d=chart.bridges[zone*2+j]
            draw_line(anchor+(d.a*Vector2(1,-1)-c)*6.67,anchor+(d.b*Vector2(1,-1)-c)*6.67,Color("ffe490"),16.,true)
        draw_circle(anchor+(chart.centers[zone]*Vector2(1,-1)-c)*6.67,56.,Color("69c444"),true,-1,true)
        var v=chart.rings[zone]
        if not v.taken:
            var pos=anchor+(Vector2(v.p.x,v.p.z)-c)*6.67
            draw_circle(pos,11,INK,true,-1,true)
            sparkle(pos,10.,GOLD)
        var pointer=anchor+(Vector2(data.player.p.x,data.player.p.z)-c)*6.67
        draw_set_transform(pointer,-game.director.yaw)
        path(Vector2.ZERO,[[-13,14],[0,-18],[13,14],[0,9]],PAPER)
        path(Vector2.ZERO,[[-8,10],[0,-12],[8,10],[0,5]],Color("ff6842"))
        draw_set_transform(Vector2.ZERO)

func hint_line(text):
    var font_size=28.
    var room=minf(ww-80.,ww-1200. if game.touch.enabled else ww)
    var length=body.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x
    if length>room-70.:font_size=maxf(20.,floorf(28.*(room-70.)/length))
    var w=body.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+70.
    var p=Vector2(cx,hh-82.)
    panel(box(p,w,64),Color("0b1434d9"),32,1,Color("ffffff83"))
    label(text,p,font_size,PAPER,0,body)

func hints():
    if not game.settings.hints:return
    var p=data.player.p
    var key=game.pad_used
    if data.underground:
        var button="JUMP" if game.touch.enabled else ("A" if key else "Space")
        if -p.z>10.9 or data.vault_count==19:
            hint_line("Walk into the dock at the far end of the vault")
        elif data.player.grounded and p.y<1.:
            hint_line("Hold "+button+" to reach the sparks")
        elif data.stage==2 and data.vault_count>0:
            hint_line("Jump straight up in the center to reach all three rows")
        return
    if data.stage>1:
        var jump="JUMP" if game.touch.enabled else ("A" if key else "Space")
        var s=-p.z
        var gate=data.current_gate()
        if not gate.is_empty() and gate.name=="Loop" and not data.pearl_taken:
            hint_line(("DOCK" if game.touch.enabled else ("B" if key else "E"))+"    Loop back for the hidden pearl")
        elif not gate.is_empty():
            hint_line(("DOCK" if game.touch.enabled else ("B" if key else "E"))+"    "+gate.name)
        elif data.course.underwater:
            if data.pearl_visible() and s<244.:hint_line("Catch the pearl above the first reef for an extra life")
            elif s>251.:hint_line("Left   Swim again     •     Straight ahead   Daylight")
            elif s>244.:hint_line("Release "+jump+" to swim under the arch")
            else:hint_line("Hold "+jump+" to swim up     •     Release to dive")
        elif absf(game.director.yaw)>2.24:
            hint_line(("Y" if key else "Right click")+"    Face the finish line" if not game.touch.enabled else "Swipe to face the finish line")
        elif data.stage==2:
            if s<12:hint_line("Look for the glowing rings above open docks")
            elif s>42 and s<56:hint_line("Jump on the dock to visit the spark vault")
            elif s>58 and s<70:hint_line("The dock on your left leads underwater")
            elif s>76. and s<88.:hint_line("Power up to break the bricks on the right")
            elif p.y<6.45 and ((s>94 and s<109) or (s>133 and s<145)):
                hint_line("Ride the lift up to reach the high walkway")
            elif s>144 and s<162 and p.y<6.45:hint_line("Enter the last dock to reach daylight")
            elif s>144 and s<172:hint_line("Left   S4      •      Center   S3      •      Right   Grotto")
        elif data.stage==3:
            if s<12:hint_line("Collect all 23 sparks for an extra life")
            elif (s>58 and s<76) or (s>133 and s<150):hint_line("Land on the moving deck or try the side branches")
            elif s>17 and s<41:hint_line("Hold "+jump+" for a longer jump")
        elif data.stage==4:
            if s<16:hint_line("Watch the rotors     •     Jump or slip past")
            elif s>78 and s<95:hint_line("Try jumping just right of center")
            elif s>142:
                if data.hp==0 or s>175.:hint_line("Touch the glowing switch at the far end of the bridge")
                elif data.state==2:hint_line("Hit the guard five times or run past to the switch")
                else:hint_line("Jump over the guard or run under it when it leaps")
        return
    if game.touch.enabled:
        if data.can_warp():hint_line("Tap DOCK to enter")
        elif -p.z<11. and helper_t>0.:hint_line("Drag left to move    •    Swipe right to look")
        return
    if absf(p.x)>2.24:
        var bay=data.course.trails.in_bay(p)
        if bay>=0:
            if not data.course.trails.rings[bay].taken:
                hint_line("Jump for the Prism     •     +30 seconds")
            else:
                hint_line("Take the far bridge back to Relay Bay")
        else:
            hint_line(("Y" if key else "R")+"    Face the finish line")
        return
    if data.can_warp():
        hint_line(("B" if key else "E")+"    Enter dock")
    elif data.state==2 and prompt=="PULSE CELL" and prompt_time>0:
        hint_line(("RT" if key else "Left click")+"    Send a pulse")
    elif -p.z>5.1 and -p.z<10. and not data.visited&1:
        hint_line(("Right stick" if key else "Mouse")+"    Look left     •     Follow the sparks to Windmill Bay")
    elif not data.checkpoint and -p.z<11. and helper_t>0.:
        hint_line("Left stick   Move      •      A   Jump      •      X   Sprint" if key else "WASD   Move      •      Space   Jump      •      Shift   Sprint")
    elif -p.z<22. and -p.z>11. and data.score==0:
        hint_line("Jump into the glowing capsule from below")
    elif -p.z<49.2 and -p.z>25.4 and data.player.grounded and p.y<1.34:
        hint_line("Hold A for a high jump" if key else "Hold Space for a high jump")
    elif absf(game.director.yaw)>2.24:
        hint_line(("Y" if key else "Right click")+"    Face the finish line")

func paused():
    panel(box(Vector2(cx,cy),742,821),DARK,52,5,PAPER)
    pixel("PAUSED",Vector2(cx,cy-315),64,GOLD)
    cta("back","RESUME",Vector2(cx,cy-136),516.)
    link("help","Controls",Vector2(cx,cy-11),502)
    link("options","Settings",Vector2(cx,cy+79),502)
    link("restart","Restart level",Vector2(cx,cy+169),502)
    link("home","Return to title",Vector2(cx,cy+259),502)
    label("Hold "+("8-BIT" if game.touch.enabled else ("LB" if game.pad_used else "Tab"))+" to play in 8-bit mode",Vector2(cx,cy+353),26,Color("bee5ff"))

func settings():
    panel(box(Vector2(cx,cy),1064,952),DARK,45,5,PAPER)
    pixel("SETTINGS",Vector2(cx,cy-416),42,GOLD)
    var opt=game.settings
    var rows=[
        ["music","Music","%d %%"%opt.music],
        ["effects","Sound effects","%d %%"%opt.effects],
        ["sensitivity","Look sensitivity","%d %%"%opt.sensitivity],
        ["fov","Field of view","%d°"%opt.fov],
        ["motion","Camera motion",["Off","Reduced","Normal"][opt.motion]],
        ["quality","Graphics",["Performance","Balanced","Ultra"][opt.quality]],
        ["fullscreen","Fullscreen","On" if opt.fullscreen else "Off"],
        ["reticle","Crosshair","On" if opt.reticle else "Off"],
        ["hints","Hints","On" if opt.hints else "Off"]
    ]
    for i in rows.size():
        var row=rows[i]
        var p=Vector2(cx,cy-305.+i*73)
        var r=box(p,912,64)
        var hot=bind(row[0],r)
        var col=INK if hot else Color.WHITE
        panel(r,GOLD if hot else Color("ffffff10"),18)
        label(row[1],p+Vector2(-422,0),30,col,-1,body)
        label(row[2],p+Vector2(251,0),29,col,0,strong)
        for side in [-1,1]:
            var n=p+Vector2(251+side*167,0)
            path(n,[[-6*side,-11],[8*side,0],[-6*side,11]],col)
    link("back","Back",Vector2(cx,cy+382),389)

func help():
    panel(box(Vector2(cx,cy),1363,932),DARK,49,5,PAPER)
    pixel("CONTROLS",Vector2(cx,cy-396),43,GOLD)
    for i in KEYS.size():
        var y=cy-260+i*69
        if i%2==0:panel(box(Vector2(cx,y),1231,68),Color("ffffff0b"),15)
        label(KEYS[i][0],Vector2(cx-576,y),27,GOLD,-1,strong)
        label(KEYS[i][1],Vector2(cx-277,y),28,PAPER,-1,body)
        label(KEYS[i][2],Vector2(cx+575,y),26,Color("8fddff"),1,strong)
    var helper="Hold Tab or LB for 8-bit mode      •      F11   Fullscreen      •      M   Mute      •      F2   Hide HUD"
    if game.touch.enabled:helper="Slide farther to sprint     •     Swipe to look     •     Hold 8-BIT for a second view"
    label(helper,Vector2(cx,cy+294),25,Color("bee5ff"))
    link("back","Back",Vector2(cx,cy+388),364)

func results(win):
    var left=cx-(411 if win else 0)
    var area=box(Vector2(left,cy),808,865)
    panel(area,DARK,48,5,PAPER)
    pixel("STAGE "+str(data.stage),Vector2(left,cy-352),29,GOLD)
    var last=win and data.stage==4
    pixel("COAST ONLINE!" if last else ("CLEAR!" if win else "GAME OVER"),Vector2(left,cy-270),45 if last else (65 if win else 52))
    var desc=(data.route_label()+"    •    %d/4 Prisms"%data.medals) if win else "Out of lives"
    label(desc,Vector2(left,cy-141),32,PAPER,0,body)
    pixel("%06d"%data.score,Vector2(left,cy-73),63,GOLD)
    var best_text="New high score!" if new_best else ("High score   %06d"%game.top_score)
    label(best_text,Vector2(left,cy+39),30,Color("ffdc47") if new_best else PAPER,0,strong)
    if win:
        var best=game.records.get(data.route_key(),data.route_time)
        var info="%d sparks     •     %s     •     %d bonus"%[data.coins,time_text(data.route_time),data.flag_bonus]
        label(info,Vector2(left,cy+102),26,PAPER)
        label("Best time on this route   "+time_text(best),Vector2(left,cy+149),24,Color("a4ddff"))
    cta("again" if last else ("advance" if win else "restart"),"PLAY AGAIN" if last else ("NEXT   S"+str(data.next_stage) if win else "TRY AGAIN"),Vector2(left,cy+238),525)
    if game.journal.ticks>0:
        link("watch","8-bit replay",Vector2(left-161,cy+357),330)
        link("home","Main menu",Vector2(left+177,cy+357),292)
    else:
        link("home","Return to title",Vector2(left,cy+357),439)

func time_text(seconds):
    var ticks=roundi(seconds*100.)
    return "%d:%02d.%02d"%[ticks/6000,ticks/100%60,ticks%100]
