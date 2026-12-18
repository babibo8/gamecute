"""A reading break, warm milk and drowsy breathing for the traveller rigs."""
from math import sin, cos, tau, pi
from mathutils import Vector
import bpy
import numpy as np
from crafts import box
from sculpt import vec

LENGTH={'sip':18,'book':18,'nap':14,'taste':16,'sit':12,'cuddle':12,'link':10}

def ease(t):
    u=max(0.,min(1.,t))
    return u*u*(3-2*u)

class Evening:
    def __init__(self,r,i,clips,obj,pivots,root):
        self.nodes={}
        for key in ['sip','book','taste']:
            if key not in clips: continue
            self.nodes[key]=pivots[key]=obj(key+' pivot',parent=root)
            if key=='taste' and hasattr(r,'season'):
                # Painted ceramic bowl and a different snack for each season.
                s=r.season
                r.oval(key,(0,-.02,0),(.312,.167,.269),['589ace','bd4e74','27797b','9c513b'][s])
                r.oval(key,(0,.071,0),(.298,.059,.262),'ffe6af')
                if s==0:
                    r.oval(key,(0,.182,0),(.148,.166,.144),'ffd667',taper=-.35)
                    r.oval(key,(.068,.341,0),(.049,.104,.039),'80b74d',-.89)
                elif s==1:
                    for n in range(5):
                        a=n*tau/5
                        r.oval(key,(.118*sin(a),.177,.116*cos(a)),(.104,.106,.101),'ff96a9')
                    r.oval(key,(0,.226,0),(.097,.083,.083),'ffbb43')
                elif s==2:
                    r.oval(key,(0,.159,0),(.185,.151,.164),'84eeeb')
                    r.oval(key,(.062,.226,.126),(.035,.028,.019),'fff6dc')
                else:
                    for j in range(3):
                        r.oval(key,(0,.134+.061*j,0),(.206,.045,.205),'e48b43')
                    r.oval(key,(0,.283,0),(.086,.039,.081),'ffdc7b')
            elif key=='taste':
                # Strawberry cream bun. Its origin is the centre of both grips.
                r.oval(key,(0,-.018,0),(.315,.161,.269),'e89841')
                r.oval(key,(0,.048,0),(.313,.055,.268),'ffeed3')
                for a in np.arange(7)*tau/7:
                    r.oval(key,(.184*sin(a),.114,.169*cos(a)),(.098,.095,.094),'fff3d9')
                r.oval(key,(0,.183,.029),(.119,.133,.12),'e83230',taper=-.17)
                for k in [-1,1]:
                    r.oval(key,(k*.046,.3,.034),(.041,.075,.052),'5ba541',-k*.9)
            elif key=='book':
                for k in [-1,1]:
                    box(r,key,(k*.242,.0,0),(.242,.286,.086),'fff3c9')
                    box(r,key,(k*.253,-.004,.086),(.256,.303,.024),'297374' if i%2 else 'a64553')
                    for y in [-.23,.23]:
                        box(r,key,(k*.25,y,.113),(.215,.009,.01),'ffcc64')
                    for a in np.arange(5)*tau/5:
                        r.oval(key,(k*.25+sin(a)*.061,cos(a)*.061,.121),(.036,.071,.013),'ffda86',-a)
                box(r,key,(0,0,.101),(.045,.31,.031),'d08b46')
                box(r,key,(.105,-.293,.054),(.035,.088,.014),'f45648')
            else:
                r.oval(key,(0,0,0),(.32,.258,.287),'f68e5b',taper=.15)
                r.oval(key,(0,.176,0),(.327,.076,.286),'fff5d0')
                r.oval(key,(0,.22,0),(.283,.035,.248),'99552e')
                for x in [-.089,.089]:
                    r.oval(key,(x,.248,.037),(.074,.046,.068),'fff4d8')
                for k in [-1,1]:
                    a=np.linspace(0,pi,19)
                    r.tube(key,vec(k*(.248+.17*np.sin(a)),.122*np.cos(a),a*0),.046,'ffe6ae')
                    r.oval(key,(k*.041,.015,.28),(.062,.104,.023),'fff4cc',-k*.73)

    def pose(self,i,clip,t,head,root):
        for key in self.nodes: bpy.data.objects[key].hide_render=key!=clip
        if clip not in LENGTH: return None,1.
        side=-1 if i%2 else 1
        if clip=='nap':
            # Ease into a supported curl, then cycle frames 7..13 in both directions.
            curl=ease(t*2)
            breath=.5-.5*cos(pi*max(0,t*2-1))
            head.rotation_euler=(.067+.247*curl+.019*breath,side*(.305*curl-.042*breath),-.119*curl)
            head.location.z-=.185*curl-.039*breath
            root.rotation_euler.y=.071*side*curl
            return None,1.-ease(t*4.7)
        if clip in ('sit','cuddle','link'):
            # Always face a partner on the right. Mirror the entire pose for the left.
            u=.5-.5*cos(tau*t)
            h=1.18 if i in (3,4,5) else .89
            head.rotation_euler.z=.19+.115*u
            head.rotation_euler.y=.087*u
            head.location.z+=.033*u
            if clip=='sit':
                head.rotation_euler.x=.09+.085*u
                root.rotation_euler.z=.14
                return [Vector((k*.354,-.534,h-.23+.035*u)) for k in [-1,1]],1.-ease((t-.34)/.09)*ease((.56-t)/.09)
            if clip=='link':
                root.rotation_euler.z=.165
                return [Vector((-.394,-.481,h-.19)),Vector((.87,-.52,h+.077*u))],1.
            root.rotation_euler.z=.38+.39*u
            root.rotation_euler.y=.031+.125*u
            head.rotation_euler.y=-.18*u
            return [Vector((k*(.58-.161*u),-.581-.269*u,h+.083+.08*u)) for k in [-1,1]],1.-ease((t-.24)/.11)*ease((.8-t)/.12)
        prop=self.nodes[clip]
        marine=i in [3,4,5]
        lift=ease(t/.42)*ease((1.-t)/.35)
        h=.81 if not marine else .942
        blink=1.-ease((t-.38)/.1)*ease((.74-t)/.13)
        if clip=='taste':
            h+=lift*(.383 if marine else .468)
            prop.location=(0,-.805-.191*lift,h)
            prop.rotation_euler.x=-.136*lift
            prop.scale=(1.,1.,1.)
            head.rotation_euler.x=.061+.168*lift+.032*sin(tau*t*3)*lift
            head.location.z+=.027*lift
            reach=.31
        elif clip=='sip':
            h+=lift*(.415 if marine else .508)
            prop.rotation_euler.x=-.21*lift
            prop.location=(0,-.803-.146*lift,h)
            head.rotation_euler.x+=.162*sin(pi*lift)-.101*lift
            head.location.z+=.063*lift
            reach=.367
        else:
            h+=.074*lift
            prop.location=(0,-.868,h)
            prop.rotation_euler.x=.197+.084*lift
            head.rotation_euler.x+=.229*lift
            head.rotation_euler.z+=.152*sin(t*tau)
            head.rotation_euler.y+=side*.093*lift
            blink=1.-ease((t-.62)/.07)*ease((.78-t)/.08)
            reach=.504
        return [Vector((k*reach,prop.location.y+.015,h-.033)) for k in [-1,1]],blink
