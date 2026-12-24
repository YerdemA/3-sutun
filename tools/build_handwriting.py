"""Bake the close-up paper textures from the game resources and pen paths."""
import json
import math
import random
import re
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/textures/hand"
OUT.mkdir(parents=True, exist_ok=True)
R = random.Random(2013)
rand = R.uniform
S = 3
INK = (36, 30, 35)
BLUE = (20, 42, 105)
BIRO = (19, 32, 74)
# Each pair is a nib position, with ascenders at 0 and the baseline at 9.
GLYPHS = dict(line.split() for line in """
a 6443230507294967646979
b 0009062434546567583908
c 64542405073869
d 6069/645424050718495864
e 0616566454240416284968
f 2922133041/0464
g 644424050719495864695b3c1b
ı 141729
i 141729/1112
k 1019/641769
l 101829
m 04090524353835456569
n 04090524546569
o 442415072949675534
p 040c05245466683909
r 040905244454
s 642405173658493909
t 30373959/0464
u 0407184958646979
ü 0407184958646979/1112/5152
v 04273964
y 04273964/6457371b0c
z 04641969
A 093069/1656
B 0900405134054456683909
D 09003052664829
E 60000969/0454
G 61502102162849696535
I 0050/2029/0959
İ 0050/2029/0959/2x2y
K 0009/601469
M 0900356069
N 09006960
O 3020110206284968575120
R 090041524414/2469
S 615010022447583909
T 0060/3039
U 000728495860
Ü 000728495860/1x1y/5x5y
V 003960
Y 003460/3439
Z 00600969
0 302001072949675230
1 023039/0959
2 0210304152140969
3 011041522435584919
4 400666/5259
5 6001144456683909
6 50100307294966542405
7 006019/1555
8 3011034537692807155330
9 59625330110214345463
? 011041533435/3839
. 1819
· 1516/06172516
- 0565
+ 0565/3238
= 0464/0767
h 0009/0624445669
f 51302129/0454
j 242b1c0b/2122
ç 64442405082969/3a2c
ş 642405173658493909/393a4b3c2c
ğ 644424050719495864695b3c1b/11223251
ö 442415072949675534/1112/5152
C 6150200207295968
Ç 6150200207295968/3a2c
H 0009/6069/0565
Ö 3020110206284968575120/2x2y/4x4y
Ş 615010022447583909/393a4b3c2c
, 191a0b
x 0469/6409
F 600009/0454
P 090040624404
X 0069/6009
( 4012074a
) 0042470a
""".strip().splitlines())


def resource(name):
    return (ROOT / f"data/{name}.tres").read_text(encoding="utf8")


def words():
    raw = resource("trace_ink") + "\n" + resource("stress_text")
    data = dict(re.findall(r'metadata/(\w+) = "([^"]*)"', raw))
    config = resource("stress_config")
    number = int(re.search(r"note_number = (\d+)", config)[1])
    seats = json.loads(re.search(r"seats = .*?\((\[.*?\])\)", config)[1])
    data["number"] = number
    data["plan"] %= "  -  ".join(map(str, seats))
    return {k: v.replace("\\n", "\n") if isinstance(v, str) else v for k, v in data.items()}


def line(points, color=INK, width=1, alpha=120, shake=.5):
    last = None
    for x,y in points:
        cur = (round(S*(x+rand(-shake,shake))),round(S*(y+rand(-shake,shake))))
        if last:
            pressure = rand(.75,1.22)
            draw.line((last,cur), (*color,min(255,int(alpha*pressure))), max(1,round(width*S*pressure)))
        last = cur


def curve(cx,cy,rx,ry,begin=0,end=math.tau):
    return [(cx+rx*math.cos(a),cy+ry*math.sin(a))
            for a in (begin+(end-begin)*i/48 for i in range(49))]


def coord(c):
    return -2 if c == "x" else -3 if c == "y" else int(c,16)


def smooth(points):
    out=[points[0]]
    for (x,y),(u,v) in zip(points,points[1:]):
        out.extend([(.75*x+.25*u,.75*y+.25*v),(.25*x+.75*u,.25*y+.75*v)])
    return out+[points[-1]]


def script(text,y,size,style,decay=0,middle=192,broad=1):
    school = style == "biro"
    old = style == "ink"
    pigment = BIRO if school else BLUE if old else INK
    for row, sentence in enumerate(text.split("\n")):
        # Words on a wall need more room between them than on ruled paper.
        advances = [(6.5 if style=="graphite" else 5) if c==" " else 4 if c in "ıi.l·," else 9.6 for c in sentence]
        unit = min(size,336/max(1,sum(advances)))
        left = middle-unit*sum(advances)*.5+rand(-6,5)
        slant = .41 if old else .17 if school else -.035
        for char,advance in zip(sentence,advances):
            if char != " ":
                scale = unit * rand(.87,1.09)
                base = y+rand(-1,1)*(1.4+decay)+math.sin(left/43)*(1+decay)
                angle = slant+rand(-.09,.09)*(1+decay*.65)
                for path in GLYPHS[char].split("/"):
                    path = [(coord(x),coord(h)) for x,h in zip(path[::2],path[1::2])]
                    if not school:
                        path = smooth(smooth(path))
                    elif char in "SGÜOUD26nçÇCÖöğ":
                        path = smooth(path)
                    else:
                        path = [pt for a,b in zip(path,path[1:]) for pt in (a,((a[0]+b[0])/2+rand(-.18,.18),(a[1]+b[1])/2+rand(-.15,.15)))]+[path[-1]]
                    pts=[(left+scale*(x+angle*(9-h)),base+h*scale) for x,h in path]
                    for _ in range(2 if old or school else 4):
                        line(pts,pigment,unit*broad*(.60 if school else .82 if old else .62),157 if school else 108,.4+decay*.24)
                    if old and char.islower() and rand(0,1)<.65:
                        line([pts[-1],(left+advance*unit,base+unit*7)],BLUE,.85,104)
            left += advance*unit
        y+=size*14+rand(-2,3)


def paper():
    draw.rectangle((0,0,384*S,512*S),fill=(231,222,199))
    for y in range(42,511,29):
        line([(0,y),(383,y+rand(-1,1))],(82,105,137),.8,85)
    line([(32,0),(31,511)],(174,68,66),1,70)
    for i in range(15):
        x=rand(0,383)
        line([(x,0),(x+rand(-7,7),512)],(143,120,91),rand(1,5),9)
    for y in range(27,512,58):
        draw.ellipse((5*S,(y-4)*S,13*S,(y+5)*S),fill=(93,76,64))
        line([(0,y-1),(11,y)],(112,92,71),1,128)


def lecture(text,plan):
    for i in range(19):
        line(curve(331,391,70+rand(-3,3),73+rand(-4,4),rand(.1,1.8),rand(4,6.2)),(111,56,21),rand(.5,2),19,1.5)
    for i in range(35):
        x,y=rand(235,318),rand(396,480)
        line([(x,y),(x+1,y+1)],(107,53,28),rand(.6,3),rand(15,90))
    title,formula=text.split("\n\n")
    script(title,55,4.2,"biro")
    y=168 if plan else 110
    for j in range(2):
        line([(51,y+j*3),(222,y-5),(335,y-9+j)],BIRO,1.7,187)
    script(formula,226 if plan else 192,4.3,"biro")
    for j in range(3):
        line([(rand(52,105),rand(336,361)) for _ in range(19)],BIRO,.86,120)
    for i in range(4):
        line([(44,355+i),(116,340+rand(-3,4))],BIRO,1.5,195)
    line([(127,364),(258,357),(272,344),(253,345)],BIRO,1.6,186)
    line([(272,344),(267,361)],BIRO,1.4,189)


def torn():
    """The lower part is gone, and with it the number after "n =". A room stands in the corner."""
    script(data_room, 121, 4.4, "biro", 0, 312)
    for i in range(3):
        line(curve(312,141,66+rand(-3,3),34+rand(-3,3),rand(0,1),rand(6.4,7.4)),BIRO,1.3,170,1.2)
    edge=[(384,247),(341,256),(300,241),(262,244),(246,262),(251,291),(222,309),(170,318),(121,307),(66,329),(0,318)]
    rough=[]
    for a,b in zip(edge,edge[1:]):
        for k in range(7):
            rough.append((a[0]+(b[0]-a[0])*k/7+rand(-2,2),a[1]+(b[1]-a[1])*k/7+rand(-3,3)))
    rough.append(edge[-1])
    draw.polygon([(x*S,(y-5)*S) for x,y in rough]+[(0,512*S),(384*S,512*S)],fill=(247,242,228))
    return rough


def sums(i,n):
    """Pages of somebody who tried every number but the right one."""
    tries=[k for k in range(1,9) if k!=n]
    R.shuffle(tries)
    y=26
    if i==3:
        # The same line over itself until nothing is left to read.
        for j in range(26):
            script(TORN_FORMULA,rand(30,410),rand(2.2,4.8),"biro",3,rand(120,265))
        for j in range(16):
            line([(rand(30,350),rand(60,470)) for _ in range(14)],BIRO,1.2,95)
        return
    for j in range(8 if i==1 else 10):
        k=tries[j%len(tries)]
        size=rand(2.3,2.9)
        x=rand(150,225)
        script(f"{k} · ({k} + 1) = {k*(k+1)}",y,size,"biro",1.3,x)
        for q in range(rand(0,1)<.8 and 3):
            line([(x-105,y+rand(4,20)),(x+rand(70,120),y+rand(4,20))],BIRO,1.3,150)
        y+=rand(43,50) if i==2 else rand(54,60)
    line(curve(rand(120,260),rand(200,320),66,31),BIRO,1.4,140,2)


def tally(n):
    """One stroke for every night, cut into the plaster."""
    for k in range(n):
        x=192+(k-(n-1)/2)*58
        for j in range(9):
            line([(x+rand(-5,5),rand(118,132)),(x+rand(-4,4),205),(x+rand(-7,7),rand(278,300))],INK,rand(1.4,3.4),110,1.2)


def shade(points,weight=1,shade=INK):
    for i in range(weight):
        line(points,shade,rand(.55,1.65),rand(24,102),rand(.4,2.9))


def figure(x,y,w,h,blank=False):
    # Irregular shoulders; the lines overshoot and return through the same grooves.
    for i in range(int(w*2.45)):
        u=rand(-1,1)
        side=-1 if u<0 else 1
        shoulder=(x+w*u*.95,y+h*.24+abs(u)*9)
        wrist=(x+w*u*1.43,y+h*rand(.55,.95))
        tip=(x+w*(u*.38+side*.33),y+h*rand(.95,1.12))
        waist=(x+w*u*.79,y+h*.59)
        neck=(x+w*u*.31,y+h*.17)
        if abs(u)>.8:
            shade([wrist,shoulder,neck])
        else:
            shade([tip,waist,shoulder,neck,waist,tip])
            if i%2:
                shade([shoulder, (x+w*rand(-.52,.54),y+h*.53),neck],2)
    for i in range(13):
        shade(curve(x,y+h*.115,w*.43,h*.108))
    if not blank:
        for j in range(int(w*4)):
            a=rand(0,math.tau)
            shade([(x+math.cos(a)*w*.48,y+h*.117+math.sin(a)*h*.11),
                   (x+rand(-.37,.37)*w,y+h*rand(.02,.23)),(x+rand(-.26,.26)*w,y+h*.21)])
    else:
        for j in range(21):
            u=rand(-1,1)
            line([(x+u*w*.33,y+h*.061),(x+u*w*.22,y+h*.186)],(240,232,213),3,98)


def market():
    for x in (5,74,122,234,299,370):
        for i in range(30):
            shade([(x+rand(-10,10),45),(x-5,189),(x+rand(-14,14),283)])
    for i in range(28):
        shade([(14,rand(79,110)),(103,74),(365,rand(65,90))])
    for x in (15,75,127,263,337):
        direction=-1 if x<190 else 1
        y=rand(310,390)
        for i in range(87):
            u=rand(-1,1)
            shade([(x+u*43,-10),(x+direction*7+u*29,103),(x+u*16,211),
                   (x+u*12,y-24),(x-direction*rand(1,44),y),(x+u*21,y-4)])
        shade([(x-36,0),(x-47,132),(x+49,123),(x+45,0)],9)
    figure(192,239,11,69,True)
    shade([(178,253),(190,259),(204,254)],6,(111,44,47))
    for j in range(42):
        shade([(rand(64,172),rand(318,347)),(194,310),(rand(220,324),rand(305,325))])


def doorway():
    for x in range(20,365,9):
        shade([(x,472),(192+(x-192)*.52,393)],2)
    for i in range(16):
        d=rand(-6,6)
        shade([(80+d,411),(85+d,68),(291-d,61),(296-d,416)])
    shade([(104,393),(102,89),(272,84),(276,400),(104,393)],8)
    shade([(151,135),(224,132),(224,170),(151,174),(151,135)],5)
    for j in range(41):
        shade([(rand(144,221),rand(127,144)),(rand(155,233),rand(158,179))],2)
    shade([(254,242),(228,244),(251,249)],9)
    shade(curve(252,244,7,9),6)
    shade([(251,249),(246,262),(254,294),(245,315),(259,359),(251,402),(320,458)],4,(116,41,46))
    shade([(62,410),(179,397),(364,416)],10)


def trace(i,text):
    if i<5:
        if i==1:
            shade([(122,286),(128,447),(249,457),(255,282),(121,286)],4)
            figure(188,293,33,142,True)
        elif i==2:
            figure(235,243,33,218)
            figure(158,275,26,181,True)
        elif i==3:
            for k in range(5):
                figure(83+55*k,260+rand(-32,24),22,211,k%2==0)
        else:
            figure(289,256,59,263)
            figure(179,287,35,228)
            figure(81,254,28,250)
        script(text,55,3.45,"ink")
    elif i==5:
        market()
        script(text,421,2.8,"graphite",1)
    elif i==6:
        for x in (33,118,267,364):
            figure(x,rand(-56,32),47,481)
        figure(190,61,62,473,True)
        for j in range(17):
            shade([(134,255+j),(186,201),(266,178+j)])
    else:
        doorway()
    for j in range(max(0,i-3)):
        x,y=rand(32,344),rand(292,355) if i==5 else rand(292,466)
        edges=[(x+rand(-6,6),y+k*6) for k in range(9)]
        line(edges,INK,4,175)
        line([(a+2,b-1) for a,b in edges],(255,252,233),2.8,232)


def wall(i,text):
    if text:
        script(text,72,3.7,"graphite",i*.95)
    strokes=[curve(187,235,24,37),[(173,243),(181,247),(189,247),(196,244),(205,232)],
             [(184,267),(181,316),(157,372),(206,366),(181,316)],
             [(151,353),(172,288),(193,293),(216,377)],[(173,367),(165,455)],[(199,368),(215,452)]]
    for j in range(19):
        for stroke in strokes:
            if R.random()>(i-1)*.25:
                line(stroke,INK,rand(.5,1.7),int(77/i),i+1)
    for j in range(128):
        x=rand(155,208)
        end=x+rand(-12,17)
        line([(x,rand(169,206)),(x+rand(-8,8),224),(end,rand(224,245))],INK,1.15,81/(i*i))
    for j in range(25):
        shade([(182,308),(rand(158,207),rand(354,375)),(187,308)],1 if i<3 else 0)
    for k in range(33):
        line([(rand(103,142),rand(257,368)),(rand(230,281),rand(200,379))],INK,1,30,3)


def bake():
    global draw
    data=words()
    sheet=Image.new("RGB",(512,640),(98,89,76))
    global data_room, TORN_FORMULA
    data_room=data["lost_room"]
    TORN_FORMULA=data["note"].split("\n")[2]
    ids=["note","plan"]+[f"page_{i}" for i in range(1,8)]+[f"writing_{i}" for i in range(1,5)]+["sums_1","sums_2","sums_3","tally"]
    for index,key in enumerate(ids):
        is_wall=key.startswith(("writing","tally"))
        cut=None
        img=Image.new("RGB",(384*S,512*S),"white")
        draw=ImageDraw.Draw(img,"RGBA")
        if not is_wall:
            paper()
        text=data.get(key,"")
        if key=="tally":
            tally(data["number"])
            script(data["tally"],345,5.6,"graphite",1)
        elif is_wall:
            wall(int(key[-1]),text)
        elif key.startswith("page"):
            trace(int(key[-1]),text)
        elif key.startswith("sums"):
            sums(int(key[-1]),data["number"])
        else:
            lecture(text,key=="plan")
            cut=torn() if key=="note" else None
        img=img.resize((384,512),Image.Resampling.LANCZOS)
        if is_wall:
            mask=img.convert("L").point(lambda v: min(255,(255-v)*1.32))
            img=Image.new("RGBA",img.size,INK)
            img.putalpha(mask)
        else:
            pixels=img.load()
            for y in range(512):
                for x in range(384):
                    noise=int(R.gauss(0,4)-9*(abs(x-192)/192)**6)
                    pixels[x,y]=tuple(v+noise for v in pixels[x,y])
        if cut:
            mask=Image.new("L",(384*S,512*S),255)
            ImageDraw.Draw(mask).polygon([(x*S,y*S) for x,y in cut]+[(0,512*S),(384*S,512*S)],fill=0)
            img=img.convert("RGBA")
            img.putalpha(mask.resize(img.size,Image.Resampling.LANCZOS))
        img.save(OUT/f"{key}.png")
        tile=Image.new("RGB",(120,120),(199,191,176))
        thumb=img.resize((90,120),Image.Resampling.LANCZOS)
        tile.paste(thumb,(15,0),thumb if thumb.mode=="RGBA" else None)
        sheet.paste(tile,(4+127*(index%4),4+127*(index//4)))
    sheet.save(OUT/"test_sheet.png")


if __name__=="__main__":
    bake()
