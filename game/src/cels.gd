extends RefCounted

# Pixel artwork is built at native resolution. The head and chassis use
# separate layers so the four poses also work with the extended suit.
var tex={}
const INK="102440"
const SEA="12cbb6"
const FOAM="f3ffda"
const LIGHT="72fff1"
const GOLD="ffbd38"
const HOT="ff6353"
const SLATE="396187"
var im:Image

func sheet(w=16,h=16):
    im=Image.create(w,h,false,Image.FORMAT_RGBA8)

func rect(x,y,w,h,tint):
    im.fill_rect(Rect2i(int(x),int(y),int(w),int(h)),Color(tint))

func save(id):
    tex[id]=ImageTexture.create_from_image(im)

func diamond(x,y,r,c):
    for i in range(-r,r+1):
        var d=r-absi(i)
        rect(x-d,y+i,d*2+1,1,c)

func runner(k,j,large):
    var tone=[SEA,GOLD,"ad65fc"][k]
    var boot= [0,2,-1,3][j]
    var h=32 if large else 16
    sheet(16,h)
    var y=h-5
    for s in [-1,1]:
        var x=6+s*(3+boot)
        rect(x-1,y,3,4,INK)
        rect(x-1,y+3-(2 if s==1 and j>1 else 0),4,2,GOLD)
    var off=3 if large else 0
    rect(3,8+off,9,h-11-off,INK)
    rect(5,9+off,6,h-13-off,tone)
    if large:
        rect(2,15,12,10,INK)
        rect(4,16,8,7,tone)
        diamond(8,19,3,INK)
        rect(8,17,1,5,LIGHT)
        rect(0,15,3,8,SLATE)
    rect(2,10+off,11,2,GOLD)
    rect(11,h-6-(2 if j==3 else 0),4,3,SLATE)
    rect(1,h-6,4,3,SLATE)
    rect(8,0,2,2,GOLD)
    rect(7,1,1,3,INK)
    rect(2,3,12,7+off,INK)
    rect(3,2,10,9+off,tone)
    rect(4,4,11,6+off,FOAM)
    rect(5,5,10,4+off,INK)
    rect(7,6,2,2+off,LIGHT)
    rect(12,6,1,2+off,LIGHT)
    rect(1,2,2,4,HOT)
    rect(0,5,4,4,INK)
    rect(1,6,2,2,GOLD)
    save(("tall" if large else "small")+str(k)+str(j))

func machines():
    sheet()
    rect(2,6,12,8,INK)
    rect(3,5,10,8,"a04486")
    rect(4,7,9,4,INK)
    for x in [2,10]:
        rect(x,13,4,3,HOT)
        rect(x+2,8,2,2,GOLD)
    for x in [0,13]:
        rect(x,4,3,6,HOT)
        rect(x+1,3,1,3,"ff9a79")
    save("Pincer")
    sheet(16,23)
    rect(3,2,11,18,INK)
    rect(4,12,9,5,HOT)
    for x in [1,11]:
        rect(x,19,5,4,GOLD)
        rect(x,1,3,6,HOT)
    diamond(9,7,6,INK)
    diamond(9,7,4,GOLD)
    diamond(9,7,3,INK)
    diamond(9,7,2,LIGHT)
    save("Cycler")
    sheet(16,9)
    rect(1,3,14,6,INK)
    rect(3,1,10,3,HOT)
    rect(6,0,4,3,GOLD)
    rect(0,5,16,2,LIGHT)
    save("Rotor")
    for id in ["Shield","Spare","Surge","Pulse"]:
        sheet()
        diamond(8,8,7,INK)
        diamond(8,8,6,{"Shield":SEA,"Spare":HOT,"Surge":"a24fce","Pulse":GOLD}[id])
        if id=="Spare":
            rect(7,4,3,9,FOAM)
            rect(4,7,9,3,FOAM)
        elif id=="Shield":
            rect(5,6,7,2,INK)
            rect(6,8,5,2,INK)
            rect(7,10,3,2,INK)
        else:
            for j in 4:
                rect(8-j,4+j,3,1,FOAM)
                rect(9-j,8+j,3,1,FOAM)
            rect(6,7,6,2,FOAM)
        save(id)
    sheet(8,12)
    for j in 12:
        var n=mini(3,mini(j,11-j))
        rect(3-n,j,2+n*2,1,GOLD)
        rect(3,j,2,1,FOAM if j<6 else HOT)
    save("money")

func pod_art():
    # Separate ends leave open sky between the shell and the spinning core.
    for spent in [true,false]:
        for top in [true,false]:
            sheet(16,5)
            for i in 5:
                var inset=[5,3,1,0,2][i]
                var line=i if top else 4-i
                rect(inset,line,16-inset*2,1,INK)
                if i in [1,2,3]:
                    rect(inset+1,line,14-2*inset,1,SLATE if spent else [INK,LIGHT,SEA,GOLD][i])
                    rect(5,line,2,1,"8aa1ab" if spent else FOAM)
            save(("CapOff" if spent else "CapOn")+("T" if top else "B"))
    for k in 6:
        sheet(16,10)
        var s=[0,1,2,1,0,-1][k]
        for i in range(1,9):
            var x=absi(i-4)
            rect(3+x,i,10-2*x,1,INK)
            if x<4:rect(4+x,i,8-2*x,1,HOT if i>5 else GOLD)
        rect(6+s,3,2,3,FOAM)
        for x in range(1,15):
            var y=5+roundi(sin(k*PI/3.)*(x-8)*.39)
            if x<5 or x>10 or k<3:rect(x,y,1,1,LIGHT if x<5 or x>10 else FOAM)
        save("Core"+str(k))
    sheet()
    for i in 16:
        var inset=2 if i in [0,15] else (0 if i in [1,2,13,14] else 3)
        rect(inset,i,16-inset*2,1,INK)
        rect(inset+1,i,14-inset*2,1,GOLD if inset==0 else "bd5952")
    for i in range(4,12):rect(6+absi(i-8),i,2,1,"ffad65")
    save("Drum")

func landscape():
    pod_art()
    for id in ["Tile","TileB","Step","Brick","BrickB"]:
        sheet()
        rect(0,0,16,16,INK)
        var tone=SLATE if id.ends_with("B") else ("538998" if id=="Tile" else "9f5665")
        if id=="Step":tone="348399"
        rect(1,1,14,13,tone)
        rect(1,1,14,2,LIGHT if id=="Step" else "c3e3da")
        if id.begins_with("Brick"):
            for i in 11:
                rect(i+2,i+3,2,1,GOLD)
                rect(12-i,i+3,2,1,GOLD)
        else:
            rect(2,4,2,2,INK)
            rect(11,10,2,2,INK)
        save(id)
    for n in [30,32]:
        sheet(n,16)
        rect(0,0,n,16,INK)
        for x in [2,10,18,26]:
            rect(x,0,3,16,SLATE)
            rect(x,1,1,13,LIGHT)
        if n==32:
            rect(0,0,n,3,GOLD)
            rect(0,4,n,2,SEA)
        save("tube"+str(n))
    for j in range(1,4):
        sheet(18*j,16)
        rect(1,10,18*j-2,4,"ace3ee")
        for i in j:
            rect(i*18+2,6,15,6,"e9fffd")
            rect(i*18+7,2,7,6,"e9fffd")
        save("cloud"+str(j))
        sheet(18*j,16)
        for i in j:
            diamond(i*18+8,9,6,"178974")
            diamond(i*18+6,10,4,"93dc75")
        save("shrub"+str(j))
    for h in [24,36]:
        sheet(72,h)
        for i in 5:
            var y=absi(i-2)*7
            rect(14*i,y+1,14,h-y-1,"2a7f96")
            rect(14*i,y+1,4,h-y-1,"429fae")
            rect(14*i,y,14,3,"a1dd87")
        save("hill"+str(h))

func _init():
    for k in 3:
        for j in 4:
            runner(k,j,false)
            runner(k,j,true)
    machines()
    landscape()
