extends Node3D

# Travel stays inside a fixed one-metre contact volume. The little shift
# outwards on a pulse is visual only, so standing on a pod remains stable.
var lid
var foot
var rotor
var iris
var lamp
var live=true
var art

func mount(host,parent,b):
    parent.add_child(self)
    position=b.p+Vector3.UP*.5
    visible=not b.hidden
    art=host.art
    if b.loot=="":
        art.instance(self,"StrutDrum")
        return
    lid=art.instance(self,"PodLive")
    foot=art.instance(self,"PodLive")
    foot.rotation.x=PI
    rotor=art.instance(self,"PodCore")
    rotor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    iris=art.instance(self,"PodIris")
    lamp=host.lamp(self,Vector3.DOWN*.6,"39ffeb",.52,2.7)
    lamp.distance_fade_enabled=true
    lamp.distance_fade_begin=9.
    lamp.distance_fade_length=4.
    animate(b,0.)

func animate(b,t):
    if not rotor:
        rotation.y=sin(PI*b.bump/.184)*.17
        return
    var u=1.-b.discharge
    var open=sin(PI*minf(u*1.52,1.))
    var seal=smoothstep(.35,1.,u) if b.kind=="Used" else 0.
    var on=seal<.58
    if on!=live:
        live=on
        for part in [lid,foot]:art.swap(part,"PodLive" if live else "PodOff")
    var phase=t*3.1+position.z
    var gap=.367+.125*open-.093*seal
    lid.position.y=gap
    foot.position.y=-gap
    lid.rotation.y=.72*open+.52*seal
    foot.rotation.y=-lid.rotation.y
    iris.visible=seal>.01
    if iris.visible:
        iris.scale=Vector3(seal,.44+.56*seal,seal)
        iris.rotation.y=1.5*seal
    rotor.visible=seal<.96
    if rotor.visible:
        rotor.rotation.y=phase+open*2.7
        rotor.rotation.z=.14*sin(phase)
        rotor.scale=Vector3.ONE*(1.+open*.32+.052*sin(phase*1.7))*(1.-seal)
    lamp.visible=live
    if live:lamp.light_energy=.45+.07*sin(phase)+1.55*open
