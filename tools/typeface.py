"""Small hand-plotted 7x7 pixel font for the in-game counters."""
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter
abc={
"0":"3e63676b73633e","1":"0c1c3c0c0c0c3f","2":"3e63030e38607f","3":"7e03061c03633e",
"4":"060e1e36667f06","5":"7f607e0303633e","6":"1e30607e63633e","7":"7f6303060c1818",
"8":"3e63633e63633e","9":"3e63633f03063c","A":"1c3663637f6363","B":"7e63637e63637e",
"C":"1e33606060331e","D":"7c66636363667c","E":"7f60607e60607f","F":"7f60607e606060",
"G":"1f30606763331f","H":"6363637f636363","I":"3f0c0c0c0c0c3f","J":"0f03030363633e",
"K":"63666c786c6663","L":"6060606060607f","M":"63777f6b636363","N":"63737b6f676363",
"O":"3e63636363633e","P":"7e63637e606060","Q":"3e6363636b663d","R":"7e63637e6c6663",
"S":"3f60603e03037e","T":"7f181818181818","U":"6363636363633e","V":"63636363361c08",
"W":"6363636b7f7763","X":"6363361c366363","Y":"6363361c181818","Z":"7f03060c18307f",
"-":"0000007f000000",":":"00181800181800",".":"00000000001818","!":"18181818180018",
"+":"0018187e181800","/":"0103060c183060","?":"3e63030e180018","×":"0000361c1c3600",
"Å":"1c141c36637f63","Ä":"36001c36637f63","Ö":"36003e6363633e"," ":"00000000000000"
}
sheet=Image.new("RGBA",(64*12,72*4))
mini=Image.new('RGBA',(8*12,8*4))
for i,(c,b) in enumerate(abc.items()):
    mask=Image.new('L',(64,72))
    draw=ImageDraw.Draw(mask)
    for y,v in enumerate(bytes.fromhex(b)):
        for x in range(7):
            if v & (64>>x):
                mini.putpixel((i%12*8+x,i//12*8+y),(255,255,255,255))
                x0=7*x+7+(3 if c=='1' else 0);y0=7*y+7
                draw.rectangle([x0,y0,x0+6,y0+6],255)
    tmp=Image.new("RGBA",mask.size)
    out=mask.filter(ImageFilter.MaxFilter(11))
    for k in range(8):
        tmp.paste((19,22,44,255),(0,k,64,72+k),out)
    tmp.paste((183,198,219,255),(0,3,64,75),mask)
    tmp.paste((255,255,255,255),(0,0,64,72),mask)
    sheet.alpha_composite(tmp,(i%12*64,i//12*72))
sheet.save(Path(__file__).resolve().parents[1]/'game/art/pixels.png')
mini.save(Path(__file__).resolve().parents[1]/'game/art/mini.png')
print(''.join(abc))
