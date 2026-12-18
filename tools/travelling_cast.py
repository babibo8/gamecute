"""Orthographic plush rigs. Local part coordinates use Rig's Y-up convention."""
from collections import defaultdict
from math import sin, cos, pi, tau
from pathlib import Path
import bpy
import meadow
import wildlife
import crafts
import nest
import hospitality
import numpy as np
from mathutils import Vector
from sculpt import vec, mix, ramp, rings

FUR = ['b56b3d','ffe0b3','d97731','ffadae','7eb9ec','fff5ed','ffd151','fff1e5','89d8af']
CREAM, GOLD = 'fff1da','ffbf46'
PARTS = [(-1,'L'),(1,'R')]
LENGTH = dict(idle=10, blink=3, cheer=17, work=21, turn=5, move=12, **crafts.LENGTH, **nest.LENGTH, **hospitality.LENGTH)


def body(r,i,actor):
    extra=actor>=9
    color=wildlife.COAT[(actor-15)//3] if actor>=15 else meadow.COAT[actor-9] if extra else FUR[i]
    paws=meadow.INK if actor==9 else '754029' if actor==10 else color
    r.coat=color
    r.ear=lambda side:None
    r.face()
    o=r.oval
    if i in (3,4):
        # Embroidered U smile instead of a mammal's muzzle.
        r.parts['Head']=r.parts['Head'][:4]+r.parts['Head'][6:9]
        x=np.linspace(-.114,.114,28)
        y=-.14+.069*((x/.114)**2-1.)
        r.tube('Head',vec(x,y,r.depth(x,y)+.041),.018,'532133')
    # Dye the muzzle and forehead before emitting the same vertex colours on hair.
    def tint(x,y,z,c):
        front=ramp(z*4)
        if actor>=15: return wildlife.dye(actor,x,y,z,c)
        if extra: return meadow.markings(actor,x,y,z,c)
        if i in [0,2,7,8]:
            d=(x/.34)**2+((y+.19)/.205)**2
            if i==7: d=np.minimum(d,((abs(x)-.31)/.34)**2+((y+.02)/.42)**2)
            c=mix(c,'f7c68e' if i==0 else CREAM,front*ramp((1.-d)*4))
        if i==4: c=mix(c,CREAM,ramp((-y-.29+.12*x*x)*22))
        return c
    p,_,c,_=r.parts['Head'][0]
    r.parts['Head'][0]=(p,r.parts['Head'][0][1],tint(*p.T,c),r.parts['Head'][0][3])
    a,c=r.grooms['Head'][0]
    r.grooms['Head'][0]=(a,tint(*a[:,0,:].T,c))
    for k,side in PARTS:
        if not extra and i in (0,1,2,7):
            tip=i in (2,7)
            o(side+'Ear',(0,.077,0),(.214,.276 if tip else .211,.14),color,-k*.18,.031,taper=-.53 if tip else 0)
            if i!=7: o(side+'Ear',(0,.088,.106),(.133,.167 if tip else .132,.057),'f6aa88' if i!=0 else '82422c',-k*.2,.013)
        if i not in (3,4,5):
            foot='fc9327' if i in (6,7) else paws
            o(side+'Foot',(0,0,0),(.234,.17,.29),foot,fur=.023)
    if i in (3,4,5):
        if actor>=15: wildlife.details(r,actor,color)
        elif extra: meadow.water(r,actor,color)
        else: ocean(r,i)
    else:
        o('Core',(0,.716,0),(.595,.62,.54),color,fur=.024,taper=-.14,n=48,m=32)
        o('Core',(0,.641,.298),(.422,.454,.287),CREAM,fur=.018)
        for k,side in PARTS:
            if i in (6,7): continue
            o(side+'Arm',(0,-.215,.055),(.174,.346,.19),paws,fur=.024)
            for j in [-1,0,1]:
                o(side+'Arm',(.064*j,-.41,.19),(.055,.061,.042),paws,fur=.013)
        if actor>=15: wildlife.details(r,actor,color)
        elif extra and i<3: meadow.land(r,actor)
        elif extra: meadow.sky(r,actor,color)
        elif i<3: forest(r,i)
        else: cloud(r,i)


def forest(r,i):
    o=r.oval
    if i==0:
        # Ribbed moss cardigan and carved wooden buttons.
        u,v=rings(160,42)
        y=np.sin((v-.5)*3.14)
        a=np.sqrt(1-y*y)*(.657-.067*y+.008*np.cos(58*u))
        r.surface('Core',vec(a*np.sin(u),.65+.58*y,.95*a*np.cos(u)),
                  mix('51612e','97aa56',.49+.27*np.cos(58*u)*np.sin(66*v)),.008)
        for j in [-1,1]:
            o('Core',(0,.99+.051*j,0),(.646,.096,.604),'75843d',fur=.012)
            o('Core',(0,.632+.124*j,.627),(.083,.083,.038),'bd682e')
            for k in [-1,1]: o('Core',(.032*k,.632+.124*j,.664),(.012,.012,.011),'53281c')
    elif i==1:
        o('Core',(0,.74,-.29),(.709,.703,.614),'7e432c',fur=.082)
        o('Head',(0,.493,0),(1.054,.194,.885),'ffd5a1',fur=.011,n=56)
        o('Head',(0,.649,0),(1.072,.568,.917),'c73942',fur=.021,n=68,m=38,taper=-.33)
        for j in range(12):
            a=j*tau/12
            o('Head',(1.06*sin(a),.664,.913*cos(a)),(.108,.104,.036),CREAM,fur=.009,yaw=a)
        for j in range(7):
            a=(j+.4)*tau/7
            o('Head',(.733*sin(a),.983,.64*cos(a)),(.117,.075,.112),CREAM,fur=.009)
        o('Head',(0,1.205,0),(.152,.036,.136),CREAM)
    else:
        for k in range(2):
            o('Core',(0,.925+.126*k,0),(.644,.116,.61),'ffb52b',fur=.009)
        r.tube('Core',vec(np.linspace(-.43,.454,24),np.linspace(.88,.409,24),.571),.027,'754122')
        o('Core',(.325,.494,.545),(.167,.18,.085),'c57b3c')
        o('Core',(.325,.593,.553),(.179,.104,.086),'74402a',fur=.01)
        o('Core',(.32,.687,.57),(.025,.052,.029),'563423',.34)
        for k in [-1,1]:
            o('Head',(.109*k,.647,.37),(.109,.102,.22),'9c4924',.07)
        t=np.linspace(0,1,52)
        path=vec(.86*np.sin(t*2.9),1.31*t,-.39*t)
        r.tube('Tail',path,.111+.348*np.sin(pi*t)**.52,'c76029',32,.044)
        o('Tail',(.204,1.286,-.38),(.19,.158,.19),'f6bd74',fur=.036)


def bake(scene,cam,args,obj,light,Studio,emit):
    actor=args.traveller
    wild=actor>=15
    species,age=divmod(actor-15,3)
    i=wildlife.RIG[species] if wild else meadow.RIG[actor-9] if actor>=9 else actor
    r=Studio(0)
    r.grooms=defaultdict(list)
    r.rng=np.random.default_rng(912+actor-age if wild else 912+actor)
    body(r,i,actor)
    if wild: r.season=species
    paw=meadow.INK if actor==9 else '754029' if actor==10 else r.coat
    # The forepaw tucks inside the sleeve in the relaxed pose.
    if i in (0,1,2,8):
        for k,s in PARTS:
            r.oval(s+'Paw',(0,0,0),(.164,.159,.192),paw,fur=.022)
            for d in (-1,0,1):
                r.oval(s+'Paw',(.071*d,-.018,.133),(.059,.08,.056),paw,fur=.012)
    root=obj('Body pivot')
    marine=i in (3,4,5)
    head=obj('Neck',parent=root,pos=(0,1.715,.038))
    if wild: head.scale=(1.105-.0525*age,)*3
    pivots={'Core':root,'Head':head,'Eyes':head,'Cheer':head,'Doze':head}
    joints={}
    def joint(name,parent,xyz):
        if name in r.parts:
            pivots[name]=joints[name]=obj(name+' pivot',parent=parent,pos=xyz)
    joint('Tail',root,(.28,.36,-.396) if not marine else (.32,1.12,-.36))
    for k,s in PARTS:
        joint(s+'Ear',head,(k*(.84 if i==3 else .574),.054 if i==3 else .478,-.095))
        joint(s+'Arm',root,(k*.518,1.288 if marine else .948,.159))
        joint(s+'Paw',root,(0,0,0))
        joint(s+'Wing',root,(k*.506,.867,-.174))
        joint(s+'Foot',root,(k*.269,.189,.115))
    bench=crafts.Bench(r,i,SCALE[i],args.clips or LENGTH,obj,pivots)
    bench.evening=nest.Evening(r,i,args.clips or LENGTH,obj,pivots,root)
    bench.hotel=hospitality.Hotel(r,i,args.clips or LENGTH,obj,pivots)
    emit(r,pivots)
    scene.render.use_persistent_data=True
    scene.cycles.use_animated_seed=False
    scene.cycles.seed=377
    cam.data.ortho_scale=SCALE[i]
    cy=1.41 if i==1 else (1.56 if marine else 1.312)
    cam.location=(0,-9.,cy+.92)
    cam.rotation_euler=(Vector((0,0,cy))-cam.location).to_track_quat('-Z','Y').to_euler()
    light('Bounce',(-.24,-1.35,2.05),108,(1.,.694,.503),3.1)
    if args.blend: bpy.ops.wm.save_as_mainfile(filepath=str(Path(args.blend).absolute()),compress=True)
    for clip in (args.clips or LENGTH):
        if args.size==352:
            size=384 if clip in hospitality.LENGTH or clip in ('sit','taste','link','cuddle') else args.size
            scene.render.resolution_x=scene.render.resolution_y=size
        cam.data.ortho_scale=4.32 if clip in ('roll','tuck') else SCALE[i]
        cam.location.x=-.19 if clip=='roll' else 0.
        cam.location.z=(1.43 if clip in ('roll','tuck') else cy)+.92
        if wild: cam.data.ortho_scale=wildlife.SCALE[species]
        n=LENGTH[clip]
        for j in args.pick if args.pick is not None else range(n):
            file=Path(args.out)/str(actor)/clip/f'{j:02}.png'
            if file.exists() and not args.force: continue
            file.parent.mkdir(parents=True,exist_ok=True)
            pose(i,root,head,joints,clip,j,n,bench)
            if wild:
                head.location.z-=.094*(2-age)
                if clip=='move' and species==1:
                    root.location.z+=.111*(1.-cos(tau*j/n))
            # Hair curves are siblings of their fabric mesh. Hide them together,
            # even when all prop sets are rendered in one invocation.
            for name in r.grooms:
                bpy.data.objects[name+' down'].hide_render=bpy.data.objects[name].hide_render
            if actor>=9:
                # Finish the weight transfer with a delayed ear, fin or wing beat.
                phase=tau*j/n
                breath=.5-.5*cos(pi*j/(n-1)) if clip=='idle' else 0.
                pulse=sin(phase-.52) if clip in ('move','roll') else sin(phase)*breath
                if clip=='cheer': pulse=sin(2*phase)*sin(pi*j/(n-1))
                head.rotation_euler.z+=.064*pulse
                for k,s in PARTS:
                    if s+'Ear' in joints:
                        joints[s+'Ear'].rotation_euler.x=.19*pulse*(1. if k<0 else -.55)
                    if s+'Wing' in joints and (actor==14 or clip in ('idle','move','cheer','turn','blink')):
                        joints[s+'Wing'].rotation_euler.z+=k*.22*pulse
                if 'Tail' in joints: joints['Tail'].rotation_euler.x+=.24*pulse
            scene.render.filepath=str(file.absolute())
            bpy.ops.render.render(write_still=True)


SCALE = [3.19,3.59,3.66,3.81,4.08,3.95,3.52,3.53,3.52]


def envelope(t,start,peak,hold,end):
    return float(ramp((t-start)/(peak-start))*ramp((end-t)/(end-hold)))


def gesture(i,k,s,joints,reach,lift,joy,flutter,lead,hands):
    # Invert the orthographic shop camera at the depth of the serving rim.
    # Left and right contacts stay on the same rigid dish throughout its lift.
    marine=i in (3,4,5)
    bird=i in (6,7)
    px=(316 if i<3 else 356)/SCALE[i]
    center=1.56 if marine else (1.41 if i==1 else 1.312)
    height=97 if i<3 else (92 if marine else 81)
    depth=.716 if not bird else .614
    contact=Vector(((k*50.-11.*lift)/px,-depth,
                    center+(6.-height+32.*lift)/px+.1022*depth))
    if hands: contact=hands[0 if k<0 else 1]
    if bird:
        wing=joints[s+'Wing']
        # Fold from the shoulder, with the leading feathers following the rim.
        origin=Vector((k*.506,.174,.867))
        wing.location=origin.lerp(Vector((k*.54,-.11,.82)),reach)
        neutral=wing.rotation_euler.to_quaternion()
        axis=neutral @ Vector((k*.71,-.05,.055))
        direction=contact-wing.location
        q=axis.rotation_difference(direction) @ neutral
        wing.rotation_euler=neutral.slerp(q,reach).to_euler()
        wing.scale.x=1.+reach*(direction.length/.71-1.)
        return
    arm=joints[s+'Arm']
    neutral=arm.rotation_euler.to_quaternion()
    if marine:
        fin=neutral @ Vector((k*.238,-.13,-.395))
        arm.location.y=-.16-.182*reach
        arm.location.z=1.288-.106*reach
        if hands:
            arm.location.y-=.128*reach
            arm.location.z-=.061*reach
        direction=contact-arm.location
        q=fin.rotation_difference(direction) @ neutral
        arm.rotation_euler=neutral.slerp(q,reach).to_euler()
        arm.scale=Vector((1,1,1))*(1.+reach*(min(1.11,direction.length/.49)-1.))
        return
    paw=joints[s+'Paw']
    # Keep the shoulder planted, round the elbow to the outside and turn
    # the wrist inward. Never slide the whole arm forward through the torso.
    origin=arm.location.copy()
    relaxed=neutral @ Vector((0,-.074,-.383))
    weight=max(reach,joy)
    wave=Vector((k*(.90+.084*flutter),-.45,1.14+.18*flutter))
    other=Vector((k*.354,-.676,.827+.058*flutter))
    goal=contact if reach else (wave if lead else other)
    hand=(origin+relaxed).lerp(goal,weight)
    elbow=origin.lerp(hand,.54)+Vector((k*.128,.032,-.094))*weight
    q=relaxed.rotation_difference(elbow-origin) @ neutral
    arm.rotation_euler=q.to_euler()
    arm.scale.z=1.-.08*weight
    paw.location=hand
    paw.rotation_euler=Vector((0,-1,0)).rotation_difference(hand-elbow).to_euler()
    paw.scale=Vector((1,1,1))*(.27+.73*weight)
    bpy.data.objects[s+'Paw'].hide_render=weight<.01


def pose(i,root,head,joints,clip,j,n,bench):
    move=clip in ('move','roll')
    u=.5-.5*cos(pi*j/(n-1))
    a=tau*j/n
    walk=move and i<3
    turn=1 if move else u if clip=='turn' else 0
    t=j/(n-1)
    happy=envelope(t,.02,.39,.59,1.) if clip=='cheer' else 0.
    work=envelope(t,0.,.27,.75,1.) if clip=='work' else 0.
    lift=envelope(t,.25,.52,.60,.79) if clip=='work' else 0.
    flutter=sin(t*tau*2.1)*happy
    dip=envelope(t,0.,.12,.13,.29) if clip=='cheer' else 0.
    bounce=envelope(t,.16,.36,.38,.62) if clip=='cheer' else 0.
    idle=u if clip=='idle' else 0
    wave=sin(a) if move else 0
    look=[.18,-.17,.2,-.16,.19,-.17,.17,-.21,.164][i]
    root.rotation_euler=(-.064*turn if i<3 else .094*wave,.048*wave,turn*(1.14 if i<3 else .96))
    root.location.x=.314*turn if i in (3,4,5) else (.54*turn if i==2 else (.20*turn if i==8 else 0.))
    root.location.z=.059*wave**2 if walk else .081*wave
    root.location.z+=.132*bounce-.022*dip
    head.rotation_euler=(.067+.063*idle+.159*work-.19*lift-.070*happy+.14*dip,
                         look*(idle+1.25*happy)-.098*wave+.084*work-.085*flutter,
                         -.108*idle-.121*work-.069*wave+.09*happy)
    head.location.z=1.715+.044*idle-.059*work+.083*lift-.057*dip
    hands=bench.pose(clip,j/n if clip in ('knead','brew','stir','polish') else t,head)
    # Close about the eye line; the lids meet in an embroidered arc.
    resting,opening=bench.evening.pose(i,clip,t,head,root)
    if clip in hospitality.LENGTH:
        resting,opening=bench.hotel.pose(i,clip,a,t,head,root)
    else:
        bench.hotel.pose(i,clip,a,t,head,root)
    if resting: hands=resting
    blinking=clip=='blink'
    aperture=(.43,.0,.62)[j] if blinking else opening
    bpy.data.objects['Eyes'].scale.z=max(.01,aperture)
    bpy.data.objects['Eyes'].location.z=-.025*(1.-aperture)
    if blinking: head.rotation_euler.x-=(.014,.037,.02)[j]
    eyes='Doze' if aperture==0 else 'Cheer' if happy>.23 else 'Eyes'
    for name in ('Eyes','Cheer','Doze'): bpy.data.objects[name].hide_render=name!=eyes
    for k,s in PARTS:
        lead=k==(-1 if i in (0,2,4,7) else 1)
        reach=envelope(t,.0 if lead else .037,.21 if lead else .25,.81 if lead else .79,1.) if clip=='work' else 0.
        if hands:
            reach=1. if resting or clip in ('knead','brew','stir','polish') else envelope(t,-.05,.145,.81,1.02)
        joy=envelope(t,.10 if lead else .17,.35 if lead else .42,.68 if lead else .58,1.) if clip=='cheer' else 0.
        if clip=='nap': idle=.73*u
        if s+'Ear' in joints:
            joints[s+'Ear'].rotation_euler.y=k*(.086+.15*idle+.226*happy+.143*wave)
        if s+'Foot' in joints:
            foot=joints[s+'Foot']
            foot.location.z=.189+.045*k*wave
            foot.location.y=-.115
            foot.rotation_euler.x=.35*k*wave
            if clip in ('sit','taste'):
                foot.location.y=-.512
                foot.location.z=.314+.034*sin(t*tau+k*.5)
                foot.rotation_euler.x=.87
            if walk:
                # Swing through, then plant and travel back at a constant rate.
                phase=(j/n+(.5 if k==1 else 0.))%1.
                step=(phase*2.)%1.
                swing=phase>=.5
                stride=.54
                forward=stride*(step-.5-sin(tau*step)/tau if swing else .5-step)
                height=.157*sin(pi*step) if swing else 0.
                # Cancel the body lean and bounce during ground contact.
                foot.location.z=.189+height-root.location.z-.064*(.115+forward)+.013*k*wave
                foot.location.y-=forward
                foot.rotation_euler.x=.064-(.305*sin(pi*step) if swing else 0.)
        if s+'Arm' in joints:
            arm=joints[s+'Arm']
            arm.rotation_euler=(-.23-.12*idle+k*.68*wave,k*(.17+.31*wave),0.)
            if walk:
                arm.rotation_euler.x=-.36-.54*k*cos(a-.16)
            arm.location.y=-.16
            if i in (3,4,5):
                arm.rotation_euler.y+=k*(.361+.304*idle+.16*wave+.54*joy)
                arm.rotation_euler.x-=.274+joy*(.52+.43*flutter*(1 if lead else -.56))
        if s+'Wing' in joints:
            wing=joints[s+'Wing']
            wing.rotation_euler=(.14,k*(-.26+.52*wave+.283*idle+joy*(.12+.56*flutter)),-k*(.22+.23*joy))
        if clip=='roll' and k>0:
            gesture(i,k,s,joints,0.,0.,0.,0.,False,None)
        else:
            gesture(i,k,s,joints,reach,lift,joy,flutter,lead,hands)
    if 'Tail' in joints:
        tail=joints['Tail']
        tail.rotation_euler=(.159*wave,.206*wave-.135*idle-.25*happy,.35*wave-.16*idle+1.81*turn)
        tail.location.x=(.32 if i in (3,4,5) else .28)-.535*turn
        tail.location.y=.376+.159*turn


def ocean(r,i):
    o=r.oval
    color=FUR[i]
    # Soft pear belly and hind tail, an independently hinged pair of flippers.
    o('Core',(0,1.189,-.123),(.711,.574,.807),color,fur=.026,n=48,m=32)
    o('Core',(0,1.047,.302),(.548,.428,.325),CREAM if i!=3 else 'ffdad4',fur=.02)
    o('Tail',(.305,.036,-.102),(.575,.313,.386),color,.246,.025)
    for k,s in PARTS:
        o(s+'Arm',(.12*k,-.203,.13),(.161,.369,.167),color,.52*k,.025,taper=.18)
        if i==3:
            for j in range(3):
                a=(j-1)*.88+.12
                o(s+'Ear',(k*.197*cos(a),.27*sin(a),0),(.27,.106,.11),
                  'ee577b',a*k,.026)
                o(s+'Ear',(k*.198*cos(a),.269*sin(a),.091),(.174,.023,.034),
                  'ff99a1',a*k,.009)
        elif i==4:
            o('Tail',(.819+.198*k,.85+.16,-.27),(.209,.363,.143),color,-k*.87,.022)
        else:
            o('Tail',(.893+.068*k,.13+.106*k,-.199),(.314,.129,.15),color,.32+.32*k,.018)
            t=np.linspace(0,1,20)
            r.tube('Head',vec(k*(.111+.344*t),-.18-.066*t,.786-.077*t),.008,'75454a')
    if i==3:
        o('Tail',(.772,.326,-.227),(.236,.512,.105),'ffb8c6',-.771,.018)
        o('Core',(0,1.03,0),(.678,.126,.662),'f7ce94')
        o('Core',(0,1.047,.668),(.142,.142,.056),'e49a37')
        o('Core',(0,1.049,.716),(.105,.105,.059),'fff8ee')
    elif i==4:
        o('Tail',(.676,.348,-.257),(.244,.564,.215),color,-.383,.023)
        for j in range(5):
            a=j*tau/5+.16
            o('Head',(-.217+.1*sin(a),.487+.1*cos(a),.599-.065*cos(a)+.025*sin(a)),
              (.081,.145,.061),GOLD,-a,taper=-.45)
        o('Head',(-.217,.487,.61),(.122,.105,.074),GOLD)
    else:
        o('Core',(0,1.016,.036),(.719,.131,.644),'71cdd4',fur=.009)
        o('Core',(0,.954,.636),(.122,.119,.105),'e5971f')
        o('Core',(0,.973,.647),(.128,.019,.109),'ffda66')


def cloud(r,i):
    o=r.oval
    color=FUR[i]
    for k,s in PARTS:
        wing=s+'Wing'
        if i==8:
            # Scalloped dragon wing. The curved leading edge and ribs rotate together.
            for j in range(3):
                o(wing,(k*(.278+.153*j),.092*j,.008),(.31,.193,.072),'a8e4bf',k*(.49-.22*j),.01)
            t=np.linspace(0,1,22)
            r.tube(wing,vec(k*.829*t,.347*np.sin(t*2.4),.077*t),.052-.036*t,'5db484')
            o(s+'Arm',(0,-.213,.13),(.166,.341,.156),color,fur=.024)
            o('Head',(.49*k,.677,-.138),(.138,.262,.14),GOLD,-.229*k,.015,taper=-.43)
            o('Head',(.797*k,.213,-.144),(.248,.131,.096),color,k*.413,.023)
        else:
            o(wing,(k*.302,-.017,0),(.417,.273,.211),color,k*.34,.021)
            for j in range(4):
                o(wing,(k*(.356+j*.106),-.193+.103*j,.05),(.275,.115,.159),
                  color,k*(-.84+.39*j),.024)
            o('Head',(0,-.14,.816),(.107,.066,.092),'ff9426',fur=.005,taper=.12)
    if i==6:
        o('Core',(0,.985,0),(.637,.144,.611),'d42a3d',fur=.014)
        o('Core',(.423,.821,.444),(.146,.348,.085),'e23644',.451,.01)
        o('Head',(0,.477,0),(.797,.107,.626),'6e3724')
        for k in [-1,1]:
            for z,size,c in [(.496,.247,'713c21'),(.533,.217,'ef9b3d'),(.565,.176,'423749')]:
                o('Head',(.268*k,.507,z),(size,size*.784,.089),c,.166*k,yaw=k*.28)
            o('Head',(.268*k-.047,.55,.652),(.058,.017,.009),'fbe6d5',.52)
        for k in [-1,0,1]:
            o('Head',(.069*k,.743,0),(.061,.108-.015*abs(k),.082),color,-.46*k,.02)
    elif i==7:
        for k in [-1,1]:
            o('Core',(.143*k,.939,.555),(.19,.142,.087),'b191d4',.37*k,.012)
            o('Core',(.109*k,.776,.549),(.074,.161,.055),'a184c7',.4*k)
        o('Core',(0,.928,.635),(.105,.105,.059),GOLD)
        for j in [-1,0,1]:
            o('Core',(.157*j,.622+.068*abs(j),.566-.02*abs(j)),(.053,.065,.02),'dfc3b7',j*.413)
    else:
        for k in range(3):
            o('Core',(0,.495+.153*k,.554),(.26,.082,.041),'ffe4a7')
        t=np.linspace(0,1,32)
        o('Tail',(0,0,0),(.223,.211,.214),color,fur=.014)
        r.tube('Tail',vec(.837*t,.534*t**2,-.418*t),.206-.183*t,color,24,.015)
        o('Tail',(.818,.527,-.404),(.098,.144,.063),GOLD,-.54)
