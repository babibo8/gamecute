"""Small counter props and their contacts in the traveller's orthographic rig.
Dimensions are local, Y up, Z toward the customer. The wrist goals and props
are sampled together before Cycles evaluates shadows and occlusion.
"""
from math import sin, cos, pi, tau
import bpy
from mathutils import Vector
import numpy as np
from sculpt import vec, rings, ramp

LENGTH={'knead':16,'arrange':18,'shelve':18,'brew':16,'stir':16,'polish':16}
GOLD='ffbe53'


def box(r,name,center,span,color):
    # Soft turned corners keep the edges of the timber and book jackets lit.
    u,v=rings(32,22)
    a=(v-.5)*pi
    p=vec(np.sin(u)*np.cos(a),np.sin(a),np.cos(u)*np.cos(a))
    r.surface(name,center+np.sign(p)*np.abs(p)**.20*np.array(span),color)


def flower(r,name,x,y,z,color,angle,scale=1.):
    o=r.oval
    t=np.linspace(0,1,18)
    r.tube(name,vec(x-.15*sin(angle)*(1-t),y*t,z-.055*(1-t)),.016,'55853e')
    o(name,(x-.06,y*.57,z),(.103,.042,.023),'87b84d',-.61)
    o(name,(x+.059,y*.45,z),(.113,.041,.026),'528d48',.69)
    for j in range(8):
        a=tau*j/8+angle
        o(name,(x-.092*scale*sin(a),y+.092*scale*cos(a),z),
          (.054*scale,.096*scale,.046),color,a,n=16,m=10)
    o(name,(x,y,z+.037),(.071*scale,.071*scale,.057),'ff9f2e')
    for a in range(5):
        o(name,(x+.039*scale*cos(a*1.26),y+.039*scale*sin(a*1.26),z+.08),
          (.013,.013,.012),'ffdc61',n=10,m=6)


def volume(r,name,x,y,h,color):
    box(r,name,(x,y+h*.5,0),(.099,h*.5,.144),color)
    box(r,name,(x,y+h*.5,.145),(.092,h*.485,.027),color)
    for k in (.12,.18,.83):
        box(r,name,(x,y+h*k,.17),(.088,.008,.008),GOLD)
    for j in range(4):
        a=j*pi/2
        r.oval(name,(x+.022*sin(a),y+h*.57+.022*cos(a),.178),
               (.016,.038,.009),'ffe095',a,n=12,m=8)


class Bench:
    def __init__(self,r,i,scale,clips,obj,pivots):
        marine=i in (3,4,5)
        height=97 if i<3 else (92 if marine else 81)
        cy=1.56 if marine else (1.41 if i==1 else 1.312)
        px=(316 if i<3 else 356)/scale
        self.floor=cy-height/px+.1022*.96+.046
        self.size=.84 if marine else 1.
        self.nodes={}
        o=r.oval
        for job in LENGTH:
            if job not in clips: continue
            base=job+' base'
            prop=job+' held'
            fixed=obj(base+' pivot')
            active=obj(prop+' pivot')
            pivots[base]=fixed
            pivots[prop]=active
            self.nodes[job]=(fixed,active)
            for node in (fixed,active):
                node.scale=(self.size,)*3
                node.location=(0,-.96,self.floor)
            if job in ('brew','stir'):
                cafe=job=='brew'
                w=.302 if cafe else .43
                o(base,(-.12,.035,0),(w+.083,.038,w+.083),'fff1ce')
                o(base,(-.12,.19,0),(w,.178,w),'308c7b' if cafe else 'b32921',taper=-.32)
                o(base,(-.12,.304,0),(w,.039,w),'ffcf7e')
                o(base,(-.12,.327,0),(w*.91,.021,w*.91),'82451d' if cafe else 'df7425')
                if cafe:
                    o(base,(-.12,.195,.29),(.075,.075,.018),'ffcc79')
                    a=np.linspace(0,tau,32)
                    r.tube(base,vec(-.40+.145*np.cos(a),.183+.116*np.sin(a),0*a),.036,'2c7967')
                    for k in range(3):
                        o(base,(-.2+k*.065,.348,.092),(.063,.012,.040),'fff2cc',k*.3)
                else:
                    for j in range(5):
                        a=np.linspace(-1.9,1.9,26)
                        r.tube(base,vec(-.16+.23*np.sin(a),.343+.014*np.sin(4*a+j),.06+.045*np.cos(a*2)+.046*(j-2)),.014,'ffe287')
                    o(base,(-.31,.357,.082),(.122,.038,.135),'ffedd2')
                    o(base,(-.31,.389,.082),(.074,.031,.078),'ffb215')
                    for k in range(4):
                        o(base,(-.33+k*.15,.361,-.145),(.045,.018,.048),'73ac38')
                t=np.linspace(0,1,14)
                for dx in ([0] if cafe else [-.039,.039]):
                    r.tube(prop,vec(dx+.375*t,.46*t,t*0),.023,GOLD if cafe else '732a19')
                    o(prop,(dx+.375,.46,0),(.034,.036,.032),'ffe885')
            elif job=='polish':
                for x in (-.36,.36):
                    for z in (-.16,.16):
                        o(base,(x,.104,z),(.064,.144,.064),'ae5124')
                box(r,base,(0,.234,0),(.47,.092,.265),'b55920')
                box(r,base,(0,.296,0),(.5,.05,.28),'ffb64c')
                for x in (-.3,0,.3):
                    o(base,(x,.218,.257),(.026,.026,.012),'ffe6ac')
                box(r,prop,(0,0,0),(.188,.062,.164),'34a598')
                box(r,prop,(0,.057,0),(.148,.033,.128),'a1f7d5')
            elif job=='knead':
                box(r,base,(0,-.033,0),(.91,.046,.354),'b9622e')
                box(r,base,(0,.002,0),(.895,.019,.35),'efb364')
                rng=np.random.default_rng(317)
                for _ in range(57):
                    x,z=rng.uniform(-.85,.85),rng.uniform(-.26,.335)
                    o(base,(x,.024,z),(rng.uniform(.012,.047),.008,.018),'ffebc9',n=9,m=6)
                # Flatten the underside. Anisotropic scaling preserves volume.
                u,v=rings(60,35)
                a=(v-.5)*pi
                y=np.maximum(.022,.11+.266*np.sin(a))
                r.surface(prop,vec(.449*np.cos(a)*np.sin(u),y,
                                   .304*np.cos(a)*np.cos(u)),'ffdb9b')
                for j in range(4):
                    o(prop,(-.146+j*.09,.282,.202),(.026,.015,.022),'fff1c3',.3)
            elif job=='arrange':
                for x,y,c,ang in [(-.672,.52,'ffbe42',-.8),(-.477,.67,'fff6e1',-.3),
                                   (-.279,.485,'f78ca7',.68)]:
                    flower(r,base,x,y,-.06,c,ang,.79)
                o(base,(-.468,.17,.06),(.266,.199,.202),'36877b',taper=-.26)
                o(base,(-.468,.29,.06),(.237,.038,.193),'ffbd5a')
                o(base,(-.468,.146,.255),(.076,.077,.015),'ffd469')
                o(base,(-.468,.146,.269),(.05,.051,.012),'fff3cf')
                flower(r,prop,0,.462,0,'ff6371',.18)
            else:
                box(r,base,(-.38,0,0),(.572,.05,.242),'884720')
                box(r,base,(-.91,.355,0),(.04,.339,.23),'a7542e')
                box(r,base,(-.38,.056,.197),(.57,.018,.042),'edac53')
                for j,c in enumerate(['38767b','b54339','544688']):
                    volume(r,base,-.754+j*.211,.05,[.591,.678,.538][j],c)
                volume(r,prop,0,-.276,.552,'e57a28')

    def pose(self,clip,t,head):
        for job in self.nodes:
            for part in (' base',' held'):
                bpy.data.objects[job+part].hide_render=job!=clip
        if clip not in self.nodes: return None
        base,prop=self.nodes[clip]
        pitch=.16
        size=self.size
        def wrist(x,y,depth=.76):
            return Vector((x*size,-depth,self.floor+size*y))
        if clip=='knead':
            pulse=.5-.5*cos(tau*t*2)
            lean=sin(tau*t)
            h=1.-.39*pulse
            prop.scale=Vector((h**-.55,h**-.45,h))*size
            prop.location=(.067*lean*size,-.94-.056*pulse,self.floor)
            head.rotation_euler.y+=.095*lean
            head.location.z-=.058*pulse
            pitch+=.087*pulse
            hands=[wrist(k*(.245+.084*pulse)+.088*lean,.348*h+.125-.046*k*lean,.88+.064*pulse)
                   for k in (-1,1)]
        elif clip in ('brew','stir','polish'):
            phase=tau*t
            if clip=='polish':
                x=.055+.263*cos(phase)
                y=.402
                z=.988+.077*sin(phase)
                right=wrist(x,y+.128,z-.122)
            else:
                x=.02+.103*sin(phase)
                y=.297+.025*sin(phase*2)
                z=.974+.109*cos(phase)
                right=wrist(x+.347,y+.353,z-.098)
            prop.location=(x*size,-z,self.floor+y*size)
            head.rotation_euler.y+=.088*sin(phase-.47)
            head.rotation_euler.z+=.106*cos(phase)
            head.location.z-=.021*cos(phase*2)
            hands=[wrist(-.491,.276,.824),right]
        elif clip=='arrange':
            carry=float(ramp((t-.11)/.55))
            place=float(ramp((t-.58)/.25))
            height=.04+.157*sin(pi*carry)+.225*carry-.099*place
            x=.57-.902*carry
            tilt=.61*(1.-carry)-.27*carry+.06*sin(4*pi*t)
            prop.rotation_euler.y=tilt
            prop.location=(x*size,-1.082,self.floor+height*size)
            head.rotation_euler.z=.32-.51*carry
            head.rotation_euler.y+=.12*sin(tau*t)
            hands=[wrist(-.711,.25+.036*sin(pi*t),.86),
                   wrist(x+.123+.118*sin(tilt),height+.18,.906)]
        else:
            sweep=float(ramp((t-.14)/.56))
            lean=.5-.5*cos(tau*sweep)
            x=.552-.676*sweep
            y=.156+.187*sweep+.19*lean
            prop.rotation_euler.y=1.57*(1.-sweep)
            prop.location=(x*size,-.98,self.floor+y*size)
            head.rotation_euler.z=.268-.447*sweep
            head.location.z-=.06*sweep
            hands=[wrist(-.61,.35+.113*lean,.672),
                   wrist(x+.156+.105*(1.-sweep),y+.098*(1.-sweep),.83)]
        head.rotation_euler.x+=pitch
        return hands
