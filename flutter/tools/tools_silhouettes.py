#!/usr/bin/env python3
"""Silhouettes pictogramme technique MuscuApp v3.
Aucun visage, aucune texture: silhouette unie + machine en lignes sobres.
Genere PNG + videos MP4 boucle (interpolation des articulations)."""
import math, os, subprocess, shutil
from PIL import Image, ImageDraw

W,H=1200,900
BG=(10,10,10); BODY=(232,232,232); FAR=(120,120,120); MACH=(95,95,95); MACH2=(60,60,60)
VOLT=(212,255,63); FLOOR=(45,45,45)
_BASE=os.environ.get("MUSCU_ASSETS_DIR") or os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "assets")
OUT=os.path.join(_BASE, "silhouettes")
VID=os.path.join(_BASE, "videos")
os.makedirs(OUT,exist_ok=True); os.makedirs(VID,exist_ok=True)

def lerp(a,b,t): return (a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t)
def pose_lerp(A,B,t): return {k:lerp(A[k],B[k],t) for k in A}

def limb(d,a,b,w,c): d.line([a,b],fill=c,width=w); 
def joint(d,p,r,c): d.ellipse([p[0]-r,p[1]-r,p[0]+r,p[1]+r],fill=c)

def figure(d,p,accent=None):
    # far side (offset)
    off=(-48,6)
    def o(q): return (q[0]+off[0],q[1]+off[1])
    for a,b in [('shoulder','elbow'),('elbow','wrist'),('hip','knee'),('knee','ankle')]:
        limb(d,o(p[a]),o(p[b]),38,FAR); joint(d,o(p[b]),19,FAR)
    # torso
    limb(d,p['neck'],p['hip'],72,BODY); joint(d,p['neck'],36,BODY); joint(d,p['hip'],36,BODY)
    # near limbs
    for a,b in [('shoulder','elbow'),('elbow','wrist'),('hip','knee'),('knee','ankle')]:
        limb(d,p[a],p[b],44,BODY); joint(d,p[a],22,BODY); joint(d,p[b],22,BODY)
    # head: cercle uni, sans visage
    joint(d,p['head'],47,BODY)
    if accent and accent in p:
        joint(d,p[accent],20,VOLT)

def base():
    img=Image.new('RGB',(W,H),BG); d=ImageDraw.Draw(img)
    d.line([(90,762),(1110,762)],fill=FLOOR,width=6)
    return img,d

def barbell(d,cx,cy,length=340,plate=78):
    d.line([(cx-length//2,cy),(cx+length//2,cy)],fill=MACH,width=14)
    for s in (-1,1):
        x=cx+s*(length//2-28)
        d.rounded_rectangle([x-20,cy-plate,x+20,cy+plate],radius=14,fill=MACH2,outline=MACH,width=4)
        x2=cx+s*(length//2-72)
        d.rounded_rectangle([x2-15,cy-plate*0.72,x2+15,cy+plate*0.72],radius=12,fill=MACH2,outline=MACH,width=4)

def dumbbell(d,cx,cy):
    d.line([(cx-52,cy),(cx+52,cy)],fill=MACH,width=12)
    for s in (-1,1):
        x=cx+s*46; d.rounded_rectangle([x-16,cy-44,x+16,cy+44],radius=10,fill=MACH2,outline=MACH,width=4)

# ---- poses A (depart) / B (fin), vue de profil ----
P={}
P['bench-press']=(
 dict(head=(315,505),neck=(385,522),shoulder=(410,528),elbow=(475,430),wrist=(475,300),hip=(625,540),knee=(765,610),ankle=(805,752)),
 dict(head=(315,505),neck=(385,522),shoulder=(410,528),elbow=(540,565),wrist=(475,440),hip=(625,540),knee=(765,610),ankle=(805,752)),'shoulder')
P['lat-pulldown']=(
 dict(head=(545,285),neck=(550,355),shoulder=(555,375),elbow=(640,300),wrist=(700,205),hip=(560,565),knee=(715,585),ankle=(720,752)),
 dict(head=(545,300),neck=(550,370),shoulder=(555,390),elbow=(665,470),wrist=(625,395),hip=(560,565),knee=(715,585),ankle=(720,752)),'shoulder')
P['leg-press']=(
 dict(head=(300,455),neck=(360,510),shoulder=(380,525),elbow=(480,600),wrist=(545,645),hip=(470,615),knee=(690,520),ankle=(845,565)),
 dict(head=(300,455),neck=(360,510),shoulder=(380,525),elbow=(480,600),wrist=(545,645),hip=(470,615),knee=(620,430),ankle=(735,540)),'knee')
P['barbell-squat']=(
 dict(head=(565,215),neck=(570,290),shoulder=(575,310),elbow=(660,360),wrist=(650,300),hip=(565,500),knee=(575,635),ankle=(580,752)),
 dict(head=(520,330),neck=(530,405),shoulder=(540,425),elbow=(625,475),wrist=(615,415),hip=(430,545),knee=(590,620),ankle=(585,752)),'knee')
P['deadlift']=(
 dict(head=(760,330),neck=(700,385),shoulder=(680,405),elbow=(665,540),wrist=(655,665),hip=(500,470),knee=(560,620),ankle=(545,752)),
 dict(head=(585,205),neck=(580,285),shoulder=(580,310),elbow=(590,450),wrist=(595,575),hip=(575,500),knee=(580,635),ankle=(580,752)),'hip')
P['overhead-press']=(
 dict(head=(580,300),neck=(582,375),shoulder=(585,395),elbow=(680,430),wrist=(665,330),hip=(580,565),knee=(585,660),ankle=(588,752)),
 dict(head=(580,320),neck=(582,395),shoulder=(585,415),elbow=(625,300),wrist=(600,180),hip=(580,565),knee=(585,660),ankle=(588,752)),'shoulder')
P['dumbbell-curl']=(
 dict(head=(575,225),neck=(578,300),shoulder=(582,325),elbow=(600,470),wrist=(610,610),hip=(575,510),knee=(580,640),ankle=(585,752)),
 dict(head=(575,225),neck=(578,300),shoulder=(582,325),elbow=(600,470),wrist=(665,385),hip=(575,510),knee=(580,640),ankle=(585,752)),'elbow')
P['pushup']=(
 dict(head=(300,430),neck=(370,465),shoulder=(395,475),elbow=(430,590),wrist=(420,700),hip=(650,540),knee=(820,620),ankle=(950,690)),
 dict(head=(300,520),neck=(370,555),shoulder=(395,565),elbow=(520,620),wrist=(420,700),hip=(650,615),knee=(820,675),ankle=(950,715)),'shoulder')
P['barbell-row']=(
 dict(head=(800,340),neck=(735,390),shoulder=(715,410),elbow=(700,545),wrist=(690,665),hip=(525,475),knee=(575,625),ankle=(560,752)),
 dict(head=(800,340),neck=(735,390),shoulder=(715,410),elbow=(590,500),wrist=(660,545),hip=(525,475),knee=(575,625),ankle=(560,752)),'shoulder')
P['lunge']=(
 dict(head=(555,215),neck=(558,290),shoulder=(562,315),elbow=(640,420),wrist=(635,545),hip=(555,500),knee=(560,635),ankle=(565,752)),
 dict(head=(520,300),neck=(525,375),shoulder=(530,400),elbow=(610,500),wrist=(605,620),hip=(520,540),knee=(665,600),ankle=(675,752)),'knee')
P['triceps-pushdown']=(
 dict(head=(500,225),neck=(503,300),shoulder=(508,325),elbow=(545,465),wrist=(650,420),hip=(500,510),knee=(505,640),ankle=(510,752)),
 dict(head=(500,225),neck=(503,300),shoulder=(508,325),elbow=(545,465),wrist=(560,610),hip=(500,510),knee=(505,640),ankle=(510,752)),'elbow')
P['crunch']=(
 dict(head=(330,600),neck=(405,625),shoulder=(430,632),elbow=(520,560),wrist=(430,545),hip=(640,650),knee=(790,545),ankle=(860,720)),
 dict(head=(430,500),neck=(495,560),shoulder=(515,575),elbow=(600,500),wrist=(520,470),hip=(640,650),knee=(790,545),ankle=(860,720)),'hip')
P['plank']=(
 dict(head=(300,470),neck=(375,500),shoulder=(400,510),elbow=(405,640),wrist=(500,690),hip=(655,565),knee=(825,635),ankle=(955,700)),
 dict(head=(300,485),neck=(375,515),shoulder=(400,525),elbow=(405,650),wrist=(500,695),hip=(655,580),knee=(825,645),ankle=(955,705)),'hip')
P['hero']=P['deadlift']


# ---- bibliothèque élargie (par type de mouvement) ----
def _stand(wristA,wristB,elbowA=None,elbowB=None,head=(575,225)):
    eA=elbowA or (600,470); eB=elbowB or eA
    return (dict(head=head,neck=(578,300),shoulder=(582,325),elbow=eA,wrist=wristA,hip=(575,510),knee=(580,640),ankle=(585,752)),
            dict(head=head,neck=(578,300),shoulder=(582,325),elbow=eB,wrist=wristB,hip=(575,510),knee=(580,640),ankle=(585,752)))
def _seated(wristA,wristB,elbowA,elbowB):
    return (dict(head=(520,270),neck=(525,345),shoulder=(530,368),elbow=elbowA,wrist=wristA,hip=(535,560),knee=(690,585),ankle=(695,752)),
            dict(head=(520,270),neck=(525,345),shoulder=(530,368),elbow=elbowB,wrist=wristB,hip=(535,560),knee=(690,585),ankle=(695,752)))
P['incline-bench-press']=(dict(head=(320,430),neck=(395,485),shoulder=(420,500),elbow=(480,400),wrist=(480,275),hip=(625,575),knee=(765,635),ankle=(805,752)),
 dict(head=(320,430),neck=(395,485),shoulder=(420,500),elbow=(545,540),wrist=(480,410),hip=(625,575),knee=(765,635),ankle=(805,752)),'shoulder')
P['dumbbell-bench-press']=P['bench-press']
P['seated-chest-press']=(*_seated((640,430),(810,420),(560,520),(700,500)),'shoulder')
P['pec-deck']=(*_seated((720,400),(820,430),(640,470),(720,480)),'shoulder')
P['cable-fly']=(dict(head=(575,225),neck=(578,300),shoulder=(582,325),elbow=(500,420),wrist=(420,500),hip=(575,510),knee=(580,640),ankle=(585,752)),
 dict(head=(575,225),neck=(578,300),shoulder=(582,325),elbow=(680,430),wrist=(760,470),hip=(575,510),knee=(580,640),ankle=(585,752)),'shoulder')
P['dips']=(dict(head=(560,260),neck=(562,335),shoulder=(565,358),elbow=(570,480),wrist=(575,590),hip=(560,540),knee=(640,640),ankle=(600,745)),
 dict(head=(560,360),neck=(562,435),shoulder=(565,458),elbow=(480,520),wrist=(575,590),hip=(560,640),knee=(650,720),ankle=(600,760)),'shoulder')
P['pullup']=(dict(head=(575,330),neck=(578,405),shoulder=(582,428),elbow=(640,330),wrist=(660,205),hip=(575,610),knee=(600,720),ankle=(565,760)),
 dict(head=(575,205),neck=(578,280),shoulder=(582,303),elbow=(700,360),wrist=(660,205),hip=(575,485),knee=(610,600),ankle=(570,700)),'shoulder')
P['seated-cable-row']=(*_seated((820,500),(620,520),(720,470),(520,480)),'shoulder')
P['one-arm-row']=(dict(head=(760,360),neck=(695,410),shoulder=(675,430),elbow=(660,560),wrist=(650,675),hip=(510,485),knee=(560,625),ankle=(545,752)),
 dict(head=(760,360),neck=(695,410),shoulder=(675,430),elbow=(540,480),wrist=(620,540),hip=(510,485),knee=(560,625),ankle=(545,752)),'shoulder')
P['machine-row']=(*_seated((800,470),(640,500),(700,440),(540,470)),'shoulder')
P['leg-extension']=(dict(head=(500,270),neck=(505,345),shoulder=(510,368),elbow=(590,470),wrist=(620,560),hip=(520,560),knee=(690,575),ankle=(700,735)),
 dict(head=(500,270),neck=(505,345),shoulder=(510,368),elbow=(590,470),wrist=(620,560),hip=(520,560),knee=(690,575),ankle=(860,560)),'knee')
P['leg-curl']=(dict(head=(300,540),neck=(375,560),shoulder=(400,568),elbow=(430,665),wrist=(500,700),hip=(640,585),knee=(800,610),ankle=(945,640)),
 dict(head=(300,540),neck=(375,560),shoulder=(400,568),elbow=(430,665),wrist=(500,700),hip=(640,585),knee=(800,610),ankle=(790,430)),'knee')
P['hack-squat']=(dict(head=(470,250),neck=(500,330),shoulder=(515,355),elbow=(590,450),wrist=(600,560),hip=(540,530),knee=(560,650),ankle=(575,752)),
 dict(head=(430,360),neck=(465,440),shoulder=(480,465),elbow=(555,555),wrist=(565,650),hip=(470,590),knee=(610,640),ankle=(585,752)),'knee')
P['calf-raise']=(dict(head=(575,240),neck=(578,315),shoulder=(582,340),elbow=(650,430),wrist=(645,300),hip=(575,525),knee=(580,650),ankle=(585,735)),
 dict(head=(575,205),neck=(578,280),shoulder=(582,305),elbow=(650,400),wrist=(645,270),hip=(575,490),knee=(580,615),ankle=(585,720)),'ankle')
P['lateral-raise']=(*_stand((610,610),(760,420),(600,470),(680,460)),'shoulder')
P['rear-delt-fly']=(dict(head=(760,350),neck=(695,400),shoulder=(675,420),elbow=(660,545),wrist=(650,660),hip=(515,480),knee=(565,625),ankle=(550,752)),
 dict(head=(760,350),neck=(695,400),shoulder=(675,420),elbow=(760,500),wrist=(855,540),hip=(515,480),knee=(565,625),ankle=(550,752)),'shoulder')
P['shoulder-press-machine']=(*_seated((650,330),(620,175),(575,450),(600,300)),'shoulder')
P['dumbbell-shoulder-press']=P['overhead-press']
P['barbell-curl']=(*_stand((610,610),(665,385)),'elbow')
P['cable-curl']=(*_stand((640,620),(700,400)),'elbow')
P['skull-crusher']=(dict(head=(315,505),neck=(385,522),shoulder=(410,528),elbow=(470,400),wrist=(470,275),hip=(625,540),knee=(765,610),ankle=(805,752)),
 dict(head=(315,505),neck=(385,522),shoulder=(410,528),elbow=(470,400),wrist=(350,320),hip=(625,540),knee=(765,610),ankle=(805,752)),'elbow')
P['ab-crunch-machine']=(*_seated((700,330),(700,470),(610,400),(610,520)),'hip')
P['hanging-leg-raise']=(dict(head=(575,330),neck=(578,405),shoulder=(582,428),elbow=(640,330),wrist=(660,205),hip=(575,610),knee=(585,720),ankle=(590,760)),
 dict(head=(575,330),neck=(578,405),shoulder=(582,428),elbow=(640,330),wrist=(660,205),hip=(575,610),knee=(740,600),ankle=(880,590)),'hip')
P['treadmill']=(dict(head=(560,240),neck=(565,315),shoulder=(570,340),elbow=(650,430),wrist=(610,520),hip=(560,525),knee=(660,620),ankle=(760,720)),
 dict(head=(560,240),neck=(565,315),shoulder=(570,340),elbow=(500,430),wrist=(560,520),hip=(560,525),knee=(480,630),ankle=(400,735)),'knee')
P['rowing-machine']=(dict(head=(480,330),neck=(510,405),shoulder=(525,428),elbow=(640,450),wrist=(760,470),hip=(520,575),knee=(700,590),ankle=(830,640)),
 dict(head=(420,360),neck=(465,430),shoulder=(485,452),elbow=(560,520),wrist=(620,540),hip=(520,575),knee=(640,480),ankle=(830,640)),'hip')
P['stationary-bike']=(dict(head=(500,280),neck=(540,350),shoulder=(560,372),elbow=(660,430),wrist=(740,470),hip=(520,545),knee=(680,560),ankle=(640,700)),
 dict(head=(500,280),neck=(540,350),shoulder=(560,372),elbow=(660,430),wrist=(740,470),hip=(520,545),knee=(620,650),ankle=(760,690)),'knee')

# ---- exercices exacts du programme d'Arsene ----
P['seated-dip-machine']=(*_seated((660,560),(660,690),(575,470),(575,470)),'shoulder')
P['overhead-triceps-extension']=(dict(head=(575,260),neck=(578,335),shoulder=(582,360),elbow=(640,270),wrist=(560,180),hip=(575,545),knee=(580,650),ankle=(585,752)),
 dict(head=(575,260),neck=(578,335),shoulder=(582,360),elbow=(640,270),wrist=(665,120),hip=(575,545),knee=(580,650),ankle=(585,752)),'elbow')
P['cable-crunch']=(dict(head=(560,300),neck=(575,375),shoulder=(585,400),elbow=(660,470),wrist=(610,380),hip=(545,600),knee=(560,720),ankle=(430,745)),
 dict(head=(650,430),neck=(640,500),shoulder=(635,525),elbow=(700,580),wrist=(650,500),hip=(545,600),knee=(560,720),ankle=(430,745)),'hip')
P['shrug']=(dict(head=(575,235),neck=(578,310),shoulder=(582,335),elbow=(600,470),wrist=(610,600),hip=(575,515),knee=(580,645),ankle=(585,752)),
 dict(head=(575,235),neck=(578,295),shoulder=(582,300),elbow=(600,440),wrist=(610,570),hip=(575,515),knee=(580,645),ankle=(585,752)),'neck')
P['front-raise']=(*_stand((610,610),(760,360),(600,470),(685,430)),'shoulder')
P['cable-hammer-curl']=(*_stand((640,620),(700,400)),'elbow')
P['pec-fly']=P['pec-deck']

def machine(d,name,p,t):
    if name=='seated-dip-machine':
        d.line([(450,300),(450,752)],fill=MACH,width=20)
        d.rounded_rectangle([425,280,490,590],radius=14,fill=MACH2,outline=MACH,width=4)
        d.line([(440,600),(720,600)],fill=MACH,width=20); d.line([(540,600),(540,752)],fill=MACH,width=16)
        d.line([(490,470),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=14)
        joint(d,p['wrist'],17,MACH)
    elif name=='overhead-triceps-extension':
        d.line([(900,110),(900,752)],fill=MACH,width=18)
        d.line([(900,150),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=8)
    elif name=='cable-crunch':
        d.line([(920,110),(920,752)],fill=MACH,width=18)
        d.line([(920,150),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=8)
        d.rounded_rectangle([430,720,680,752],radius=10,fill=MACH2,outline=MACH,width=4)
    elif name=='shrug':
        dumbbell(d,p['wrist'][0],p['wrist'][1])
    elif name=='front-raise':
        dumbbell(d,p['wrist'][0],p['wrist'][1])
    elif name=='cable-hammer-curl':
        d.line([(920,300),(920,752)],fill=MACH,width=18)
        d.line([(920,690),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=8)
        d.line([(p['wrist'][0]-8,p['wrist'][1]-40),(p['wrist'][0]-8,p['wrist'][1]+40)],fill=MACH,width=11)
    elif name=='pec-fly':
        d.line([(470,300),(470,752)],fill=MACH,width=20)
        d.line([(440,600),(720,600)],fill=MACH,width=20); d.line([(540,600),(540,752)],fill=MACH,width=16)
        d.rounded_rectangle([420,250,485,590],radius=14,fill=MACH2,outline=MACH,width=4)
        d.line([(485,330),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=13)
    elif name in ('seated-chest-press','pec-deck','machine-row','shoulder-press-machine','ab-crunch-machine'):
        d.line([(470,300),(470,752)],fill=MACH,width=20)
        d.line([(440,600),(720,600)],fill=MACH,width=20); d.line([(540,600),(540,752)],fill=MACH,width=16)
        d.rounded_rectangle([420,250,485,590],radius=14,fill=MACH2,outline=MACH,width=4)
        d.line([(485,330),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=13)
        joint(d,p['wrist'],17,MACH)
    elif name=='incline-bench-press':
        d.line([(280,500),(680,610)],fill=MACH,width=22)
        d.line([(340,530),(340,752)],fill=MACH,width=16); d.line([(640,600),(640,752)],fill=MACH,width=16)
        barbell(d,p['wrist'][0],p['wrist'][1],360,82)
    elif name in ('dumbbell-bench-press','skull-crusher'):
        d.line([(255,565),(700,565)],fill=MACH,width=22)
        d.line([(320,565),(320,752)],fill=MACH,width=16); d.line([(640,565),(640,752)],fill=MACH,width=16)
        dumbbell(d,p['wrist'][0],p['wrist'][1]) if name=='skull-crusher' else barbell(d,p['wrist'][0],p['wrist'][1],300,60)
    elif name=='cable-fly':
        for x in (300,900):
            d.line([(x,110),(x,752)],fill=MACH,width=16)
        d.line([(300,180),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=7)
    elif name=='dips':
        for x in (430,720):
            d.line([(x,590),(x,752)],fill=MACH,width=16)
        d.line([(430,590),(720,590)],fill=MACH,width=14)
    elif name in ('pullup','hanging-leg-raise'):
        d.line([(380,205),(880,205)],fill=MACH,width=16)
        d.line([(420,205),(420,752)],fill=MACH,width=14); d.line([(840,205),(840,752)],fill=MACH,width=14)
    elif name=='seated-cable-row':
        d.line([(920,300),(920,752)],fill=MACH,width=18)
        d.line([(920,500),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=8)
        d.line([(440,600),(760,600)],fill=MACH,width=20); d.line([(540,600),(540,752)],fill=MACH,width=16)
    elif name=='one-arm-row':
        d.line([(330,585),(760,585)],fill=MACH,width=20)
        d.line([(400,585),(400,752)],fill=MACH,width=15); d.line([(690,585),(690,752)],fill=MACH,width=15)
        dumbbell(d,p['wrist'][0],p['wrist'][1])
    elif name=='leg-extension':
        d.line([(430,600),(760,600)],fill=MACH,width=20); d.line([(520,600),(520,752)],fill=MACH,width=16)
        d.rounded_rectangle([445,280,505,590],radius=14,fill=MACH2,outline=MACH,width=4)
        d.line([(690,600),(p['ankle'][0],p['ankle'][1])],fill=MACH,width=13)
        joint(d,p['ankle'],24,MACH2)
    elif name=='leg-curl':
        d.line([(250,620),(900,620)],fill=MACH,width=22)
        d.line([(350,620),(350,752)],fill=MACH,width=15); d.line([(820,620),(820,752)],fill=MACH,width=15)
        joint(d,p['ankle'],26,MACH2)
    elif name=='hack-squat':
        d.line([(360,180),(620,752)],fill=MACH,width=16); d.line([(520,180),(780,752)],fill=MACH,width=16)
        d.line([(300,752),(900,752)],fill=MACH,width=18)
    elif name=='calf-raise':
        d.rounded_rectangle([480,735,700,762],radius=8,fill=MACH2,outline=MACH,width=4)
        d.line([(645,180),(645,752)],fill=MACH,width=14)
    elif name in ('lateral-raise','rear-delt-fly','dumbbell-shoulder-press'):
        dumbbell(d,p['wrist'][0],p['wrist'][1])
    elif name=='barbell-curl':
        barbell(d,p['wrist'][0],p['wrist'][1],320,62)
    elif name=='cable-curl':
        d.line([(920,300),(920,752)],fill=MACH,width=18)
        d.line([(920,690),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=8)
    elif name=='treadmill':
        d.line([(280,745),(940,745)],fill=MACH,width=26)
        d.line([(880,745),(820,470)],fill=MACH,width=16); d.line([(820,470),(700,470)],fill=MACH,width=14)
    elif name=='rowing-machine':
        d.line([(300,680),(960,680)],fill=MACH,width=20)
        d.rounded_rectangle([850,600,960,700],radius=14,fill=MACH2,outline=MACH,width=4)
        d.line([(900,640),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=7)
    elif name=='stationary-bike':
        d.ellipse([560,560,800,760],outline=MACH,width=16)
        d.line([(680,660),(520,545)],fill=MACH,width=14); d.line([(680,660),(740,470)],fill=MACH,width=14)
        d.line([(470,545),(570,545)],fill=MACH,width=18)
    elif name=='bench-press':
        d.line([(255,565),(700,565)],fill=MACH,width=22)
        d.line([(320,565),(320,752)],fill=MACH,width=16); d.line([(640,565),(640,752)],fill=MACH,width=16)
        d.line([(255,565),(255,300)],fill=MACH,width=14)
        barbell(d,p['wrist'][0],p['wrist'][1],360,82)
    elif name=='lat-pulldown':
        d.line([(880,120),(880,752)],fill=MACH,width=18)
        d.line([(560,140),(880,140)],fill=MACH,width=14)
        d.line([(700,140),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=8)
        d.line([(p['wrist'][0]-110,p['wrist'][1]),(p['wrist'][0]+110,p['wrist'][1])],fill=MACH,width=13)
        d.line([(455,600),(700,600)],fill=MACH,width=20); d.line([(560,600),(560,752)],fill=MACH,width=16)
        d.rounded_rectangle([845,300,915,560],radius=10,fill=MACH2,outline=MACH,width=4)
    elif name=='leg-press':
        d.line([(250,700),(560,700)],fill=MACH,width=20)
        d.line([(285,470),(470,640)],fill=MACH,width=26)  # dossier incline
        px=p['ankle'][0]+55; py=p['ankle'][1]-40
        d.line([(px,py-190),(px,py+190)],fill=MACH,width=30)
        d.line([(px,py+190),(980,752)],fill=MACH,width=14)
        for i in range(3):
            d.rounded_rectangle([px+35,py-120+i*95,px+95,py-45+i*95],radius=10,fill=MACH2,outline=MACH,width=4)
    elif name=='barbell-squat':
        barbell(d,p['shoulder'][0]+55,p['shoulder'][1]-28,380,88)
    elif name in ('deadlift','hero','barbell-row'):
        barbell(d,p['wrist'][0],p['wrist'][1]+18,400,95)
    elif name=='overhead-press':
        barbell(d,p['wrist'][0],p['wrist'][1],380,80)
    elif name=='dumbbell-curl':
        dumbbell(d,p['wrist'][0],p['wrist'][1])
    elif name=='lunge':
        dumbbell(d,p['wrist'][0],p['wrist'][1])
    elif name=='triceps-pushdown':
        d.line([(900,110),(900,752)],fill=MACH,width=18)
        d.line([(700,130),(900,130)],fill=MACH,width=14)
        d.line([(700,130),(p['wrist'][0],p['wrist'][1])],fill=MACH,width=8)
        d.line([(p['wrist'][0]-55,p['wrist'][1]),(p['wrist'][0]+55,p['wrist'][1])],fill=MACH,width=12)
        d.rounded_rectangle([865,320,935,580],radius=10,fill=MACH2,outline=MACH,width=4)
    elif name in ('crunch',):
        d.line([(250,705),(920,705)],fill=MACH,width=14)

def render(name,t):
    A,B,acc=P[name]; p=pose_lerp(A,B,t)
    img,d=base()
    # machine derriere sauf barre tenue dessinee apres pour lisibilite
    if name not in ('barbell-squat','overhead-press','deadlift','hero','barbell-row','dumbbell-curl','lunge','barbell-curl','lateral-raise','rear-delt-fly','dumbbell-shoulder-press','shrug','front-raise'):
        machine(d,name,p,t)
    figure(d,p,acc)
    if name in ('barbell-squat','overhead-press','deadlift','hero','barbell-row','dumbbell-curl','lunge','barbell-curl','lateral-raise','rear-delt-fly','dumbbell-shoulder-press','shrug','front-raise'):
        machine(d,name,p,t)
        joint(d,p['wrist'],20,BODY)
    return img

import sys
NAMES=sys.argv[1:] or list(P.keys())
for name in NAMES:
    render(name,0.45).save(os.path.join(OUT,name+'.png'))
    print('png',name)

# videos boucle aller-retour, 4s, 24fps
tmp='/tmp/silh_frames'
for name in NAMES:
    if name=='hero': continue
    shutil.rmtree(tmp,ignore_errors=True); os.makedirs(tmp)
    N=96
    for i in range(N):
        ph=i/N; t=0.5-0.5*math.cos(2*math.pi*ph)  # 0->1->0 doux
        render(name,t).resize((960,720)).save(f'{tmp}/{i:03d}.png')
    out=os.path.join(VID,name+'.mp4')
    subprocess.run(['ffmpeg','-y','-framerate','24','-i',f'{tmp}/%03d.png',
      '-c:v','libx264','-pix_fmt','yuv420p','-crf','20','-movflags','+faststart',out],
      check=True,capture_output=True)
    print('mp4',name,os.path.getsize(out))
print('done')
