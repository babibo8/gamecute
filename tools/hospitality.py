"""Hotel props share the pose sample with the paws, including wheel contacts."""
from math import pi, tau, sin, cos
import bpy
from mathutils import Vector
import numpy as np
from crafts import box
from sculpt import vec

LENGTH = dict(lantern=20, soak=18, roll=16, checkin=12, tuck=12)
GOLD='ffbc4d'

class Hotel:
    def __init__(self,r,i,clips,obj,pivots):
        self.parts={}
        def node(name):
            self.parts[name]=pivots[name]=obj(name+' anchor')
        if 'lantern' in clips:
            node('lantern')
            a=np.linspace(0,tau,36)
            r.tube('lantern',vec(.139*np.sin(a),.143*np.cos(a)-.142,a*0),.022,GOLD)
            r.oval('lantern',(0,-.474,0),(.256,.233,.235),'ff522b',fur=.009)
            for y in (-.275,-.678):
                r.oval('lantern',(0,y,0),(.165,.048,.152),GOLD)
            for x in (-.152,0.,.152):
                r.oval('lantern',(x,-.47,.153-.37*abs(x)),(.073,.193,.095),'ffae31')
            r.oval('lantern',(0,-.473,.246),(.083,.095,.022),'fff3a8')
            r.oval('lantern',(0,-.776,0),(.047,.093,.042),'d82b2b')
        if 'roll' in clips:
            node('case')
            hue=['a94727','387d77','b04254'][i%3]
            box(r,'case',(0,.46,0),(.408,.335,.22),hue)
            box(r,'case',(0,.536,0),(.413,.029,.225),'602b22')
            for side in (-1,1):
                box(r,'case',(.258*side,.461,0),(.039,.338,.226),'6a3021')
                box(r,'case',(.258*side,.534,.222),(.068,.089,.022),GOLD)
                box(r,'case',(.258*side,.548,.245),(.032,.052,.016),'71361e')
                wheel='roller'+str(side)
                node(wheel)
                r.oval(wheel,(0,0,0),(.101,.101,.067),'4d2622')
                r.oval(wheel,(0,0,.057),(.063,.063,.02),GOLD)
                r.oval(wheel,(.035,0,.078),(.016,.016,.014),'734130')
            r.oval('case',(0,.336,.22),(.115,.115,.021),'ffdf97')
            r.oval('case',(0,.309,.243),(.045,.035,.017),hue)
            for x in (-.053,0,.053): r.oval('case',(x,.37-.3*abs(x),.244),(.021,.023,.017),hue)
            node('handle')
            box(r,'handle',(.5,0,0),(.5,.026,.026),GOLD)
        if 'checkin' in clips:
            node('key')
            a=np.linspace(0,tau,42)
            r.tube('key',vec(.16*np.sin(a),.16*np.cos(a),a*0),.041,GOLD)
            box(r,'key',(.3,0,0),(.18,.03,.03),GOLD)
            for x in (.371,.452): box(r,'key',(x,-.05,0),(.025,.07,.03),GOLD)
            r.oval('key',(-.146,-.02,0),(.094,.106,.045),'b83439')
        if 'tuck' in clips:
            node('quilt')
            # Round the foot end, arch the quilt over the tummy and drape the
            # front hem down onto the mattress. Piping follows the same folds.
            color=['388c83','d95953','8565bc'][i%3]
            u=np.linspace(0,tau,96,endpoint=False)[None,:]
            def cloth(x,angle):
                loft=np.sqrt(np.maximum(.0001,1.-np.maximum(0.,(x-1.)/.37)**2))
                wave=.046*np.sin(18.*x+np.sin(4.*angle))
                height=.69+.09*np.cos(2.3*x)+wave
                sn,cs=np.sin(angle),np.cos(angle)
                z=loft*(.80+wave)*np.sign(sn)*abs(sn)**.52
                y=loft*height*np.sign(cs)*abs(cs)**.81-.17*z*z-.095*x
                return vec(x+.06*np.cos(2*angle),y,z)
            r.surface('quilt',cloth(np.linspace(-.02,1.37,96)[:,None],u),color,fur=.018)
            for x,radius,dye in [(.012,.115,'fff2d6'),(.172,.022,GOLD),(1.08,.022,GOLD)]:
                r.tube('quilt',cloth(x,np.linspace(0,tau,90)),radius,dye,fur=.014)
            for j in range(3):
                for k in range(3):
                    x=.366+j*.258
                    point=cloth(x,1.12+.412*k)
                    r.oval('quilt',point,(.046,.046,.039),'ffe1ab')
    def pose(self,i,clip,a,t,head,root):
        wanted={'lantern':['lantern'],'roll':['case','roller1','roller-1','handle'],'checkin':['key'],'tuck':['quilt']}.get(clip,[])
        for key in self.parts: bpy.data.objects[key].hide_render=key not in wanted
        if clip=='lantern':
            # One beat for the shoulder, the lantern pendulum follows the wrist.
            rise=.5-.5*cos(a)
            head.rotation_euler=(.16-.125*rise,.139*sin(a-.5),.18+.094*rise)
            grip=Vector((.677+.106*sin(a),-.635,1.028+.214*rise))
            lamp=self.parts['lantern']
            lamp.location=grip+Vector((.02,-.096,0))
            lamp.rotation_euler=(0,.226*sin(a-.75),0.)
            return [Vector((-.503,-.539,.88+.072*sin(a))),grip],max(0.,min(1.,(cos(a)+.882)*6.))
        if clip=='soak':
            # Sink gently into the water, with a half-beat delay in the head.
            relax=.5-.5*cos(a)
            root.location.z=-.081*relax
            head.rotation_euler=(-.038-.119*relax,.088*sin(a-.4),-.082*cos(a))
            head.location.z+=.027*sin(a-.47)
            aperture=max(0.,min(1.,(cos(a)+.08)*3.4))
            hands=[Vector((k*(.615+.065*sin(a)), -.529+.04*k*cos(a),1.072+.041*sin(a+k))) for k in (-1,1)]
            return hands,aperture
        if clip=='roll':
            marine=i in (3,4,5)
            root.location.x=.12
            head.rotation_euler.z=-.24+.059*sin(a)
            grip=Vector((-.747,.157 if not marine else -.087,.982 if marine else .782))
            hand=root.location+root.rotation_euler.to_matrix()@grip
            case=Vector((-1.14,-.687,0.))
            self.parts['case'].location=case
            for side in (-1,1):
                wheel=self.parts['roller'+str(side)]
                wheel.location=case+Vector((.277*side,-.132,.098))
                wheel.rotation_euler.y=a*1.5
            rod=self.parts['handle']
            rod.location=case+Vector((.208,0,.726))
            d=hand-rod.location
            rod.rotation_euler=Vector((1,0,0)).rotation_difference(d).to_euler()
            rod.scale.x=d.length
            return [grip,None],1.
        if clip=='checkin':
            lift=.5-.5*cos(tau*t)
            head.rotation_euler=(.12+.11*lift,-.09*lift,.15*lift)
            grip=Vector((.445+.24*lift,-.597,.76+.246*lift))
            key=self.parts['key']
            key.location=grip+Vector((.018,-.147,.0))
            key.rotation_euler=(0,.79-.49*lift,.04)
            return [Vector((-.427,-.492,.674)),grip],1.-sin(pi*t)**32
        if clip=='tuck':
            breath=.5-.5*cos(a)
            root.rotation_euler=(.03,-1.43,.1)
            root.location=(1.006,.02,1.06)
            head.rotation_euler=(.036,.13+.023*breath,-.058)
            head.location.z-=.155
            bed=self.parts['quilt']
            bed.location=(.21,-.49,1.18+.033*breath)
            return [Vector((k*.409,-.706,1.077)) for k in (-1,1)],0.
        return None,1.
