extends SceneTree

const Sim=preload("res://src/simulation.gd")
const Run=preload("res://src/world_run.gd")
const Journal=preload("res://src/journal.gd")
var bad=0

func trial(route):
    var sim=Sim.new()
    var pilot=Run.new(1,route)
    sim.begin(1)
    var tape=Journal.new()
    sim.journal=tape
    var events={}
    for i in 14500:
        pilot.action(sim)
        for ev in sim.events:events[ev[0]]=true
        sim.events.clear()
        if sim.status in ["won","dead"] or pilot.error!="":break
    var ok=sim.status=="won" and sim.lives>=3 and sim.warp==(route=="vault")
    if route=="islands":ok=ok and sim.medals==4 and sim.lives>=4
    if route=="vault":ok=ok and events.has("cellar") and events.has("surface")
    var other=Sim.new()
    other.begin(1)
    while tape.advance(other):other.events.clear()
    ok=ok and other.carry_over()==sim.carry_over() and other.status==sim.status and other.route_key()==sim.route_key()
    print("S1 ",route," ", "OK" if ok else "FAIL", " ",sim.status," ",sim.death_cause," ",sim.player.p," prisms ",sim.medals," sparks ",sim.coins," t ",sim.elapsed)
    if not ok:
        bad+=1
        print(pilot.log.slice(maxi(0,pilot.log.size()-3)))
        if pilot.index<pilot.commands.size():print(pilot.commands[pilot.index])

func _init():
    for key in ["coast","vault","islands"]:trial(key)
    quit(int(bad>0))
