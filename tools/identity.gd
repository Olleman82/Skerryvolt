extends SceneTree

# The lettering is fitted to a 10 by 14 grid with diagonal terminals.
const GLYPHS={
"S":"M10 0H2L0 2V7L2 9H6V11H0V14H8L10 12V7L8 5H4V3H10Z",
"K":"M0 0H4V5L7 0H11L6.5 6.7L11 14H6.5L4 9.2V14H0Z",
"E":"M0 0H10V3.4H4V5.3H9V8.6H4V10.6H10V14H0Z",
"R":"M0 0H8L10 2V7L8 9L11 14H6.4L4 9V14H0ZM4 3V6H6.4V3Z",
"Y":"M0 0H4L5.5 5.2L7.4 0H11.4L7.4 8.6V14H3.5V8.6Z",
"V":"M0 0H4L5.8 9L8 0H12L8.1 14H3.1Z",
"O":"M2 0H9L11 2V12L9 14H2L0 12V2ZM4 3.4V10.6H7V3.4Z",
"L":"M0 0H4V10.4H10V14H0Z",
"T":"M0 0H11V3.8H7.5V14H3.5V3.8H0Z"
}

func row(word,x,y,unit,tint,width):
    var result=""
    var offset=0.
    for ch in word:
        result+='<path d="%s" transform="translate(%s %s) skewX(-10) scale(%s)" fill-rule="evenodd" fill="#%s" stroke="#%s" stroke-linejoin="round" stroke-width="%s"/>'%[GLYPHS[ch],x+unit*offset,y,unit,tint,tint,width]
        offset+=13 if ch=="V" else (12.35 if ch in ["K","R","O"] else 11.6)
    return result

func logo():
    var svg='<svg xmlns="http://www.w3.org/2000/svg" width="1300" height="875" viewBox="0 0 1300 875">'
    svg+='<g transform="rotate(-5 650 438)">'
    for pair in [[46,"102440",4.8],[29,"007989",4.35],[0,"102440",4.35],[0,"49f5d0",3.42],[0,"102440",2.63],[8,"a6cfcd",0],[0,"fff9df",0]]:
        svg+=row("SKERRY",135,112+pair[0],14.95,pair[1],pair[2])
    for pair in [[52,"102440",3.56],[30,"007989",3.32],[0,"102440",3.4],[0,"49f5d0",2.68],[0,"102440",2.07],[11,"ff632e",0],[0,"ffc43c",0]]:
        svg+=row("VOLT",164,369+pair[0],21.6,pair[1],pair[2])
    svg+='<path d="M88 551L209 544L165 599H210L42 731L94 640H42Z" fill="#65ffdc" stroke="#102440" stroke-width="16" stroke-linejoin="round"/>'
    return svg+'</g></svg>'

func symbol():
    return """<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256">
    <rect x="3" y="3" width="250" height="250" rx="60" fill="#102440"/>
    <path d="M123 79L151 35" stroke="#1dd9c3" stroke-width="10"/>
    <circle cx="153" cy="33" r="15" fill="#ffb729"/>
    <path d="M24 128L10 56L57 97M232 128L246 56L199 97" fill="#ff6554"/>
    <rect x="72" y="179" width="112" height="45" rx="23" fill="#ffb729"/>
    <rect x="26" y="62" width="204" height="145" rx="56" fill="#17cebb"/>
    <rect x="40" y="82" width="176" height="111" rx="42" stroke="#f6ffdc" stroke-width="8" fill="#102440"/>
    <path d="M94 118V142M162 118V142M118 160Q128 172 138 160" fill="none" stroke="#6bfff1" stroke-width="13" stroke-linecap="round"/>
    </svg>"""

func _init():
    var art="res://art/"
    var image=Image.new()
    if image.load_svg_from_string(logo())!=OK or image.save_png(art+"wordmark.png")!=OK:
        quit(1)
        return
    if image.load_svg_from_string(symbol())!=OK or image.save_png(art+"k7.png")!=OK:
        quit(1)
        return
    var ico=FileAccess.open(art+"k7.ico",FileAccess.WRITE)
    var sizes=[16,32,48,64,128,256]
    var images=[]
    var offset=6+sizes.size()*16
    for word in [0,1,sizes.size()]:ico.store_16(word)
    for width in sizes:
        image.load_svg_from_string(symbol(),float(width)/256.)
        var png=image.save_png_to_buffer()
        images.append(png)
        ico.store_8(width%256)
        ico.store_8(width%256)
        for word in [0,1,32]:ico.store_16(word)
        ico.store_32(png.size())
        ico.store_32(offset)
        offset+=png.size()
    for png in images:ico.store_buffer(png)
    ico.close()
    quit()
