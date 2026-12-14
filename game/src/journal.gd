extends RefCounted

# A replay stores controls at 120 Hz, never pictures. Repeated inputs are
# run-length encoded. Resimulating on a separate course keeps the result intact.
var motions=PackedVector3Array()
var aims=PackedVector3Array()
var repeats=PackedInt32Array()
var read_index=0
var remaining=0
var ticks=0

func reset():
    motions.clear()
    aims.clear()
    repeats.clear()
    ticks=0
    rewind_run()

func capture(stick:Vector2,run:bool,jump:bool,held:bool,down:bool,shoot:bool,facing:Vector3):
    var keys=int(run)+int(jump)*2+int(held)*4+int(down)*8+int(shoot)*16
    var m=Vector3(stick.x,stick.y,keys)
    var last=motions.size()-1
    if last>=0 and motions[last]==m and aims[last]==facing:
        repeats[last]+=1
    else:
        motions.append(m)
        aims.append(facing)
        repeats.append(1)
    ticks+=1

func rewind_run():
    read_index=0
    remaining=0

func advance(sim):
    if read_index>=motions.size():return false
    if remaining==0:remaining=repeats[read_index]
    var m=motions[read_index]
    var key=int(m.z)
    sim.facing=aims[read_index]
    sim.tick(Vector2(m.x,m.y),bool(key&1),bool(key&2),bool(key&4),bool(key&8),bool(key&16))
    remaining-=1
    if remaining==0:read_index+=1
    return true
