extends Node

# The score and cues live on different buses. Music changes take place on
# two decks, so the end of one cue can ring into the next.
var library={}
var decks=[]
var chips=[]
var chip_mix=0.
var voices=[]
var objects=[]
var now=""
var which=0
var voice=0
var object=0
var wind
var next_step=0
var duck=.0
var fade=.0
var rng=RandomNumberGenerator.new()
var muted=false
var returning=0.
var walk_track=.0
var flat=false
const SCORE=["title","overworld","vault","star","victory","wind","overworld8","vault8","star8",
    "works","works8","orchard","orchard8","keep","keep8","grotto","grotto8"]
var resume_song=""
const CUES=["coin","jump","spring","land","step0","step1","step2","step3","bump","break","stomp","kick","pipe","fire","burst","firework","tally","select","ok","pause","reveal","power","life","hurt","die","over","hurry","flag"]

func setup(parent):
    parent.add_child(self)
    rng.seed=427811
    for bus in ["Music","Effects","Air","Cavern"]:
        AudioServer.add_bus()
        AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
    var limit=AudioEffectLimiter.new()
    limit.ceiling_db=-1.24
    limit.threshold_db=-1.4
    AudioServer.add_bus_effect(0,limit)
    var echo=AudioEffectReverb.new()
    echo.room_size=.671
    echo.damping=.498
    echo.wet=.27
    echo.dry=.94
    AudioServer.add_bus_effect(AudioServer.get_bus_index("Cavern"),echo)
    AudioServer.set_bus_send(AudioServer.get_bus_index("Cavern"),"Effects")
    for song in SCORE:
        var stream=load("res://sounds/"+song+".ogg")
        stream.loop=song!="victory"
        library[song]=stream
    for cue in CUES+["patter","clack","spin","alarm","bell","splash8","clink","furnace","rumble"]:
        library[cue]=load("res://sounds/"+cue+".wav")
    for i in 2:
        for pair in [decks,chips]:
            var deck=AudioStreamPlayer.new()
            add_child(deck)
            deck.bus="Music"
            pair.append(deck)
    wind=AudioStreamPlayer.new()
    add_child(wind)
    wind.bus="Air"
    wind.stream=library.wind
    wind.volume_db=-13.6
    wind.play()
    for i in 16:
        var p=AudioStreamPlayer.new()
        p.bus="Effects"
        add_child(p)
        voices.append(p)
    for i in 9:
        var p=AudioStreamPlayer3D.new()
        add_child(p)
        p.bus="Effects"
        p.max_distance=27.
        p.unit_size=4.2
        p.max_db=1.
        p.panning_strength=.72
        objects.append(p)

func volume(music,effects,silent=false):
    muted=silent
    AudioServer.set_bus_mute(0,muted)
    AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"),linear_to_db(maxf(.00001,music))-4.)
    AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Effects"),linear_to_db(maxf(.00001,effects))-.63)
    AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Air"),linear_to_db(maxf(.00001,effects))-2.)

func track(song):
    if song==now:return
    var prev=decks[which]
    if now in ["overworld","works","orchard","keep","vault","grotto"] and song=="star":
        resume_song=now
        walk_track=prev.get_playback_position()
    elif now!="star" or song!=resume_song:
        walk_track=0.
    which=(which+1)%2
    fade=1.
    # The two orchestrations start together. Keep the inaudible player
    # running at the same rate so switching view never restarts a phrase.
    for channel in [0,1]:
        var p=decks[which] if channel==0 else chips[which]
        var id=song if channel==0 else song+"8"
        p.stop()
        if library.has(id):
            p.stream=library[id]
            p.volume_db=-80.
            p.pitch_scale=1.
            p.play(walk_track if now=="star" and song==resume_song else 0.)
    now=song

func play(key,level=.0,rate=1.,cave=false,loc=null):
    if not library.has(key):return
    var p
    if loc!=null and not flat:
        p=objects[object]
        object=(object+1)%objects.size()
        p.global_position=loc
    else:
        p=voices[voice]
        voice=(voice+1)%voices.size()
    p.stop()
    p.stream=library[key]
    p.volume_db=level
    p.pitch_scale=rate
    p.bus="Cavern" if cave else "Effects"
    p.play()

func theme(sim):
    if sim.underground:return "vault"
    if sim.course.underwater:return "grotto"
    if sim.stage==2 and sim.destination.z== -175.:return "overworld"
    return ["","overworld","works","orchard","keep"][sim.stage]

func react(event,sim):
    var key=event[0]
    var p=event[1]
    var v=event[2]
    var sub=sim.underground or sim.stage==4 or (sim.stage==2 and (sim.course.underwater or -sim.player.p.z<171.))
    match key:
        "spawn":
            walk_track=0.
            duck=.0
            track(theme(sim))
        "jump":play("jump" if v==0 else "spring",-4.1,1.,sub)
        "foot":
            next_step=(next_step+1)%4
            play("step"+str(next_step),-17.+v*3.,rng.randf_range(.91,1.14),sub)
        "land":play("land",-12.+float(v)*3.,rng.randf_range(.89,1.121),sub)
        "patter","clack","spin":
            if not flat:play(key,-17.5 if key=="spin" else -21.,rng.randf_range(.94,1.055),false,p)
        "bump","stomp","kick":
            play(key,-4.5,rng.randf_range(.957,1.049),sub,p)
        "break":play(key,-3.6,.982,sub,p)
        "coin":play(key,-3.1,rng.randf_range(.98,1.03),sub)
        "medal":play("power",-3.,1.24,true)
        "collection","harvest","pearl":play("life",-2.2,1.03)
        "swim":play("splash8",-8.1,rng.randf_range(.85,1.12),true)
        "checkpoint","roof":play("bell",-5.8,1. if key=="checkpoint" else 1.24,sub)
        "alarm":play("alarm",-2.1,1.,true)
        "spit":play("furnace",-.6,1.,true,p)
        "damage":play("clink",.0,1.13-v*.064,true,p)
        "switch":play("clink",1.3,.74,true)
        "recharge":play("power",-3.2,1.21,true,p)
        "splash":play("burst",-4.6,.64,true)
        "bay":play("select",-8.,.78+.12*float(v))
        "tally":play(key,-16.3,1.243)
        "die","over","hurt","life","power","hurry":
            play(key,-1.4)
            duck=.928
        "pipe":play(key,-3.4,1.,true)
        "fire":play(key,-2.67,rng.randf_range(.952,1.023))
        "burst":play(key,-3.,1.,sub,p)
        "reveal":play(key,-4.,1.)
        "firework":play(key,-5.,rng.randf_range(.81,1.039),false,p)
        "goal":play("flag",-6.8)

func update(sim,mode,dt,classic=false,origin="menu"):
    var menu=mode in ["menu","levels"] or (mode in ["options","help"] and origin=="menu")
    var silent=mode in ["pause","options","help"]
    if menu:track("title")
    elif sim.status in ["over","dead","won","enter","exit","emerge"]:track("")
    elif sim.status=="goal":track("victory")
    elif sim.invincible>.0:track("star")
    else:track(theme(sim))
    var current=decks[which]
    var faded=classic or (theme(sim) in ["works","keep","vault","grotto"] and not menu)
    wind.volume_db=lerpf(wind.volume_db,-54. if faded else (-30. if silent else -13.),1.-exp(-dt*5.4))
    fade=move_toward(fade,0.,dt*(4.7 if now!="" else 7.3))
    duck=maxf(0,duck-dt*1.28)
    returning=lerpf(returning,1. if silent else 0.,1.-exp(-dt*11.))
    chip_mix=move_toward(chip_mix,1. if classic and chips[which].playing else .0,dt*10.)
    for i in [0,1]:
        var turn=chip_mix*PI*.5 if chips[i].playing else .0
        var level=linear_to_db(maxf(.0001,1.-fade))-3.2-duck*9.5-returning*10.4 if i==which else linear_to_db(maxf(.0001,fade))-6.
        decks[i].volume_db=level+linear_to_db(maxf(.0001,cos(turn)))
        chips[i].volume_db=level+linear_to_db(maxf(.0001,sin(turn)))
        if i!=which and fade<=0.:
            if decks[i].playing:decks[i].stop()
            if chips[i].playing:chips[i].stop()
    var faster=sim.hurry and now in ["overworld","vault","works","orchard","keep","grotto"]
    current.pitch_scale=lerpf(current.pitch_scale,1.19 if faster else 1.,1.-exp(-dt*3.1))
    chips[which].pitch_scale=current.pitch_scale


func shutdown():
    for node in get_children():
        node.stop()
        node.stream=null
    library.clear()
