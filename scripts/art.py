"""Gera os fundos originais em resolução QHD."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import random,math
root=Path(__file__).resolve().parents[1]/'assets/wallpapers'
def rgb(c):return bytes.fromhex(c)
def blend(a,b,t):return tuple(round(x+(y-x)*t) for x,y in zip(rgb(a),rgb(b)))
for i,(name,sky,horizon,moon,rock) in enumerate([
    ("Eclipse","0F101C","736A9A","FBE3CB","0E101A"),
    ("Aurora","A4B8D7","FFE2DC","FFF9ED","585473"),
    ("Maré","101822","566F87","BED9ED","10151E"),
    ("Gelo","CBCBD1","F3F1EE","FFFFFF","494954"),
    ("Órbita","151323","584961","E9BFB0","12121B"),
    ("Névoa","606073","DCD8E8","F6F5FF","2A2936")]):
    w,h=2560,1440
    r=random.Random(i)
    im=Image.new('RGB',(w,h));d=ImageDraw.Draw(im)
    for y in range(h):d.line((0,y,w,y),blend(sky,horizon,min(1,y/1070)**1.6))
    if i%2==0:
        for _ in range(390):
            x,y=r.randrange(w),r.randrange(850)
            d.ellipse((x,y,x+r.choice([1,1,2]),y+1),fill=blend(sky,moon,r.uniform(.15,.75)))
    x,y=(1640,482) if i%2==0 else (900,490)
    radius=[226,156,131,198,380,148][i]
    glow=Image.new('L',im.size)
    ImageDraw.Draw(glow).ellipse((x-radius,y-radius,x+radius,y+radius),fill=136)
    im.paste('#'+moon,mask=glow.filter(ImageFilter.GaussianBlur(95)))
    d.ellipse((x-radius,y-radius,x+radius,y+radius),fill='#'+moon)
    if i%2==0:
        offset=[10,0,62,0,30,0][i]
        d.ellipse((x-radius+offset,y-radius-offset,x+radius+offset,y+radius-offset),fill='#'+sky)
    for layer in range(6):
        phase=r.uniform(0,6)
        def height(t):
            curve=110*math.sin(phase+t/380)+48*math.cos(t/220+phase)
            grain=sum(50/k*math.sin(t*k/150+phase*k) for k in [2,5,11,19,37,79,163]) if i in (0,1,3,5) else 0
            return int(822+layer*106+curve+grain)
        d.polygon([(0,h)]+[(j,height(j)) for j in range(w)]+[(w,h)],blend(horizon,rock,(layer+1)/6))
    im.save(root/(name+".png"))
