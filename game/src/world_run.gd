extends RefCounted

# A controller for reproducible play tests. Only the six player actions and
# the direction of view enter the simulation. No position or inventory writes.
var commands=[]
var index=0
var ticks=0
var hold=0
var error=""
var log=[]
var route=""
var stage=0

func go(s,x=0.,fast=false):
    commands.append(["go",s,x,fast])
func stop(s,x=0.,fast=false):
    commands.append(["stop",s,x,fast])
func leap(s,x=0.,fast=false,duration=.72):
    go(s,x,fast)
    commands.append(["jump",s,x,fast,duration])
func hop(x=0.,fast=false,duration=.72):
    commands.append(["jump",0.,x,fast,duration])
func upgrade(s,x=.0):
    stop(s,x)
    hop(x,false,.15)
    pause(.79)
    if s<12.:
        stop(s+3.37,x)
        pause(.69)
    else:
        stop(s,x+1.23)
        hop(x+1.23)
        pause(.39)
        stop(s,x)
func enter(s,x=0.):
    stop(s,x)
    commands.append(["enter",s,x])
func pause(t):
    commands.append(["pause",t,0.])
func ride(s,x=.0):
    stop(s,x)
    commands.append(["rise",s,x])
func _init(number,variant="normal"):
    stage=number
    route=variant
    match number:
        1:coast()
        2:works()
        3:orchard()
        4:keep()

func bay(i):
    var chart=preload("res://src/trails.gd").new()
    var arrive=chart.bridges[i*2]
    var leave=chart.bridges[i*2+1]
    var prism=chart.rings[i].p
    stop(arrive.a.y,arrive.a.x)
    stop(arrive.b.y,arrive.b.x)
    hop(prism.x)
    stop(-prism.z,prism.x)
    hop(leave.b.x)
    stop(leave.b.y,leave.b.x)
    stop(leave.a.y,leave.a.x)

func coast():
    if route=="islands":bay(0)
    leap(25.8,1.52)
    if route=="islands":bay(1)
    else:leap(33.8,-1.55)
    leap(53.88,-1.03)
    if route=="vault":
        enter(58.)
        pause(1.)
        leap(2.)
        go(12.59)
        go(148.)
    else:
        leap(63.,-1.42)
        leap(71.,1.4)
        leap(77.,1.44)
        leap(85.,1.54)
        if route=="islands":bay(2)
        else:leap(110.3,1.47)
        leap(123.73,1.54)
        leap(132.4,1.54)
        leap(139.,1.41)
        go(145.5,1.42)
        stop(147.55,1.03)
        go(151.,1.47)
    leap(152.54,1.47)
    if route=="islands":bay(3)
    leap(181.22,1.52)
    leap(188.55,0.)
    go(198.35)

func works():
    go(12.,-2.)
    if route=="crystals":
        leap(15.7,1.58)
        stop(22.,5.75)
        hop(5.75)
        stop(25.,1.62)
        leap(26.,1.62)
        leap(33.,2.)
        go(42.,2.)
        leap(52.,2.)
        go(69.,2.)
        leap(76.,2.)
        leap(83.,.51)
        stop(88.)
        hop()
        pause(1.42)
        leap(98.)
        ride(105.4)
        leap(105.5,0.,true)
        roof()
        return
    leap(26.,-2.)
    leap(33.,-2.)
    go(42.,-2.)
    if route=="vault":
        leap(47.75,-1.92)
        enter(53.)
        pause(1.)
        leap(2.)
        # Sweep the three stacked rows, including the elevated center coins.
        for i in range(4,11):
            stop(i+.5)
            hop()
        go(12.59)
        go(88.)
    else:
        leap(52.,-2.)
        go(61.,-2.)
        if route in ["swim","loop"]:
            leap(62.7,-3.3)
            enter(68.,-5.)
            swim()
            return
        if route=="early":
            leap(68.,2.)
            leap(76.8,2.38)
            stop(85.5,2.5)
            leap(85.5,2.5)
            pause(.73)
            stop(85.5,2.5)
            leap(85.22,2.5)
            pause(.411)
            go(90.5,2.5)
            leap(97.,2.74)
            leap(106.5,4.15)
            roof()
            return
        leap(68.,-2.)
        leap(76.,-2.)
        go(92.,-2.)
    leap(98.,0.)
    if route in ["sky","skip","roof"]:
        ride(105.4)
        leap(105.5,0.,true)
        roof()
        return
    stop(105.43)
    leap(105.52,-.41,true)
    go(114.,-1.96,true)
    leap(127.,-1.9)
    if route=="late":
        leap(135.,-1.7)
        ride(141.)
        leap(141.)
        sky_pipes()
        return
    leap(135.,-1.7)
    leap(141.51,-1.53,false,.16 if route=="vault" else .72)
    go(149.1,-1.92)
    leap(151.2)
    enter(157.)
    stairs()

func roof():
    go(116.,1.61,true)
    leap(120.,1.61)
    leap(129.6,.5,false,.19)
    leap(137.7,0.,true)
    sky_pipes()

func sky_pipes():
    go(149.,0.,true)
    var x=-4.55 if route=="skip" else 4.55 if route in ["roof","crystals"] else 0.
    leap(160.,0.)
    enter(166.,x)
    if route in ["roof","crystals"]:swim()

func swim():
    if route=="loop":
        commands.append(["swim",243.,0.])
        go(254.)
        commands.append(["swim",260.,-4.7])
        enter(261.,-4.7)
    commands.append(["swim",243.,0.])
    go(256. if route=="crystals" else 254.)
    commands.append(["swim",260.,0.])
    enter(261.)
    stairs()

func stairs():
    go(178.,-1.67)
    leap(181.5,-1.67)
    leap(186.7,-1.14)
    stop(190.)
    leap(190.,0.,true)
    go(198.35,0.,true)

func harvest():
    # Take every side branch and still land on the main coin lines.
    stop(13.13)
    hop(0.,true)
    stop(17.,5.8,true)
    hop(5.8,true)
    stop(20.1,0.,true)
    stop(24.2)
    hop()
    stop(30.)
    stop(34.84)
    hop()
    stop(43.,-1.44)
    leap(49.21,-1.09)
    go(59.,.42)
    go(63.,.55)
    hop(.0,true)
    stop(69.,-5.7,true)
    hop(-5.7,true)
    stop(77.,-4.8,true)
    hop(-4.8,true)
    stop(82.,0.,true)
    stop(86.)
    leap(89.14,-1.42)
    go(102.,-1.48)
    leap(103.71)
    go(110.,-.735)
    go(114.,-.77)
    hop(-.56,true)
    stop(115.,6.87,true)
    leap(118.,6.87,true)
    stop(123.,0.,true)
    stop(126.)
    hop()
    go(135.,-1.11)
    leap(137.18,1.08,true)
    stop(142.,5.2)
    hop(5.2,true)
    stop(153.,5.9,true)
    hop(5.9,true)
    stop(156.,.69,true)
    stop(159.,.72)
    leap(163.,1.41)
    leap(174.22)
    stairs()

func orchard():
    if route=="harvest":
        harvest()
        return
    if route=="branches":
        leap(10.,1.61,true)
        stop(17.,5.8,true)
        hop(5.8,true)
        stop(23.,1.18,true)
        leap(24.26,1.18)
        leap(34.84)
        go(43.,-1.44)
        leap(49.21,-1.69)
        go(60.,-2.36)
        leap(63.,-2.44)
        stop(69.,-5.7)
        hop(-5.7,true)
        stop(77.,-4.8,true)
        hop(-4.8,true)
        stop(85.,-1.42,true)
        leap(89.14,-1.42)
        go(102.,-1.48)
        leap(103.71,1.11)
        stop(111.,2.11)
        hop(2.11)
        stop(115.,6.87)
        leap(118.,6.87,true)
        stop(125.,.74,true)
        leap(126.31)
        leap(136.,1.78)
        stop(142.,5.2)
        hop(5.2,true)
        stop(153.,5.9,true)
        hop(5.9,true)
        stop(161.,1.64,true)
        leap(163.,1.41)
        leap(174.22)
        stairs()
        return
    leap(13.23)
    leap(24.26,-.77)
    leap(34.84)
    go(43.,-1.44)
    leap(49.21,-1.09)
    leap(64.1,.64,true)
    stop(73.,0.,true)
    leap(73.,0.,true)
    go(81.,0.,true)
    leap(89.14)
    go(102.,-1.48)
    leap(103.71)
    leap(116.,-.79)
    leap(126.31)
    leap(138.03,0.,true)
    stop(147.,0.,true)
    leap(147.,0.,true)
    go(155.,0.,true)
    go(158.,.67)
    leap(163.,1.41)
    leap(174.22)
    stairs()

func keep():
    if route=="power":
        upgrade(9.5)
    leap(15.71,2.1)
    if route=="treasure":
        leap(23.51,-2.14)
        stop(31.,-2.28)
        leap(32.4,-2.12)
        go(44.,2.15)
        leap(52.5,2.22)
        go(61.,5.8)
        leap(62.,5.67,true)
        go(73.,4.4,true)
        stop(76.,4.4)
        hop(4.4)
        stop(84.5,1.3)
        for i in 6:
            stop(84.5+2*i,1.3)
            hop(1.3)
            pause(.71)
        stop(91.,2.67)
        hop(2.67)
        pause(.42)
        stop(90.5,1.3)
        hop(1.3,true)
        stop(100.,-1.38,true)
        leap(101.,-1.85)
        leap(109.1,-1.81)
        leap(118.56,-1.76)
        go(136.,-2.25)
        leap(137.93,-1.91)
        bypass()
        return
    leap(23.51,2.1)
    leap(32.4,1.92)
    go(44.,2.15)
    if route=="power":
        upgrade(45.5,-.96)
    leap(52.5,2.22)
    go(61.,-1.93)
    leap(65.,-1.91)
    leap(77.,-1.91)
    leap(101.,-1.85)
    leap(109.1,-1.81)
    leap(118.56,-1.76)
    leap(130.,-1.86)
    leap(137.93,-1.91)
    bypass()

func bypass():
    go(154.,-2.04)
    if route in ["fire","power"]:
        leap(155.1,-2.)
        stop(162.)
        commands.append(["battle",160.,0.])
        go(183.)
    else:
        go(159.,-2.26,true)
        leap(165.,-2.33,true)
        go(177.,-2.22,true)
        go(183.,0.,true)

func action(g):
    if g.status!="play" or index>=commands.size():
        g.tick()
        return
    var a=g.player
    var s=-a.p.z
    var cmd=commands[index]
    var target=Vector2(cmd[2],-cmd[1])
    var here=Vector2(a.p.x,a.p.z)
    var d=target-here
    var stick=Vector2.ZERO
    var speed=Vector2(a.v.x,a.v.z)
    var run=false
    var jump=false
    var down=false
    var fire=false
    var advance=false
    var swim=false
    ticks+=1
    match cmd[0]:
        "go","jump","stop":
            var stop_at=cmd[0]=="stop"
            run=cmd[3]
            var max_speed=9.18 if run else 6.18
            var max_accel=36. if a.grounded else 18.1
            var wanted=Vector2(clampf(d.x*7.,-max_speed,max_speed),-max_speed)
            if stop_at:
                if d.length()>.025:
                    wanted=d.normalized()*minf(sqrt(d.length()*2.*max_accel),d.length()*9.)
                else:wanted=Vector2.ZERO
                if d.length()<.083 and speed.length()<.47 and a.grounded:advance=true
            elif s>=cmd[1]-.02:
                if cmd[0]=="jump":
                    if a.grounded:
                        hold=roundi(cmd[4]*120)
                        jump=true
                        advance=true
                else:advance=true
            stick=wanted.limit_length(max_speed)/max_speed
        "enter":
            down=g.can_warp()
            advance=down
        "pause":advance=ticks>=cmd[1]*120
        "rise":advance=a.p.y>3.32
        "swim":
            stick=Vector2(clampf(d.x*2.,-1.,1.),-1.).normalized()
            swim=a.p.y<4.64
            advance=s>=cmd[1]
        "battle":
            var delta=g.guardian.p-a.p
            var aim=Vector3(delta.x,0.,delta.z).normalized()
            g.facing=aim
            fire=true
            if g.hp<=0:advance=true
            for b in g.embers:
                if b.p.z<a.p.z and b.p.z>a.p.z-3.13 and a.grounded:
                    jump=true
                    hold=43
    if cmd[0]!="battle":g.facing=Vector3.FORWARD
    if advance:
        log.append("%3d  %.2f  %-6s  s %6.2f x%5.2f y%4.2f  %d coins  %d hp"%[index,g.elapsed,cmd[0],s,a.p.x,a.p.y,g.found,g.hp])
        index+=1
        ticks=0
    if ticks>=1240 and error=="":error="stall at "+str(cmd)
    g.tick(stick,run,jump,hold>0 or swim,down,fire)
    hold=maxi(0,hold-1)
