"""A reading break, warm milk and drowsy breathing for the nine Cycles rigs."""
from math import sin, cos, tau, pi
from mathutils import Vector
import bpy
import numpy as np
from crafts import box
from sculpt import vec

LENGTH={'sip':18,'book':18,'nap':14}

def ease(t):
    u=max(0.,min(1.,t))
    return u*u*(3-2*u)

class Evening:
    def __init__(self,r,i,clips,obj,pivots,root):
        self.nodes={}
        for key in ['sip','book']:
            if key not in clips: continue
            self.nodes[key]=pivots[key]=obj(key+' pivot',parent=root)
            if key=='book':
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
        prop=self.nodes[clip]
        marine=i in [3,4,5]
        lift=ease(t/.42)*ease((1.-t)/.35)
        h=.81 if not marine else .942
        blink=1.-ease((t-.38)/.1)*ease((.74-t)/.13)
        if clip=='sip':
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
