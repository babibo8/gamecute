"""Bake the three plush rigs to GLB. Requires numpy; no runtime Python dependency.

All measurements are in game units. Coordinates inside a named part are local
to its animated pivot. Strand roots are sampled on the final sculpted surface.
"""
from collections import defaultdict
from pathlib import Path
import json
import struct

import numpy as np
from numpy import sin, cos, sqrt, pi, exp, clip

ROOT = Path(__file__).resolve().parents[1] / 'assets' / 'spirits'
CREAM, PINK, DARK = 'fff1dc', 'ff8d92', '482139'
COAT = ['fbe9da', 'ee812c', '494c7c']


def rgb(c):
    if isinstance(c, str):
        return np.frombuffer(bytes.fromhex(c), dtype=np.uint8) / 255.
    return np.asarray(c)


def mix(a, b, t):
    return rgb(a) + (rgb(b) - rgb(a)) * np.asarray(t)[..., None]


def ramp(x):
    x = clip(x, 0, 1)
    return x*x*(3-2*x)


def vec(x, y, z):
    return np.stack(np.broadcast_arrays(x, y, z), -1)


def unit(v):
    return v / np.maximum(1.e-10, np.linalg.norm(v, axis=-1, keepdims=True))


def turn(p, angle, axes=(0, 1)):
    q = p.copy()
    a, b = axes
    q[..., a] = p[..., a]*cos(angle) - p[..., b]*sin(angle)
    q[..., b] = p[..., b]*cos(angle) + p[..., a]*sin(angle)
    return q


def rings(n=48, m=30):
    return np.meshgrid(np.arange(n)*(2*pi/n), np.linspace(0, 1, m))


class Rig:
    def __init__(self, idx):
        self.idx = idx
        self.coat = COAT[idx]
        self.rng = np.random.default_rng(809+idx)
        self.parts = defaultdict(list)

    def surface(self, name, p, color, fur=0, density=3100, reverse=False):
        m, n = p.shape[:2]
        du = np.roll(p, -1, axis=1)-np.roll(p, 1, axis=1)
        dv = np.gradient(p, axis=0)
        normal = unit(np.cross(du, dv))
        if reverse:
            normal = -normal
        c = np.broadcast_to(rgb(color), p.shape)
        a = np.arange(n*(m-1)).reshape(-1, n)
        b = np.roll(a, -1, axis=1)
        tri = np.stack([a,b,a+n, a+n,b,b+n], -1).reshape(-1, 3)
        if reverse:
            tri = tri[:, ::-1]
        p, normal, c = [x.reshape(-1, 3) for x in (p, normal, c)]
        self.parts[name].append((p, normal, c, tri))
        if not fur:
            return
        # Sample by triangle area so seams and poles don't receive extra pile.
        v = p[tri]
        area = np.linalg.norm(np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]), axis=1)*.5
        count = int(area.sum()*density)
        ids = tri[self.rng.choice(len(tri), count, p=area/area.sum())]
        t = self.rng.dirichlet([1.,1.,1.], count)[:, :, None]
        pos, norm, dye = [(x[ids]*t).sum(axis=1) for x in (p,normal,c)]
        norm = unit(norm)
        strand = unit(self.rng.normal(size=pos.shape))
        across = unit(np.cross(norm, strand))
        # The outer coat follows gravity and fans out from the cheeks.
        down = vec(pos[:,0]*.42, -.54, -.09)
        brush = down - (down*norm).sum(axis=1,keepdims=True)*norm
        length = self.rng.uniform(.38,1.27,(count,1))*fur
        if name == 'Head':
            # Short pile around the glass eyes and embroidered smile.
            ax = abs(pos[:,0:1])
            y = pos[:,1:2]
            clip_eye = ramp(((ax-.309)**2 + (y+.026)**2 - .009)/.019)
            clip_mouth = ramp((ax**2 + (y+.16)**2 - .01)/.034)
            length *= .23+.77*np.minimum(clip_eye,clip_mouth)
        tip = pos + length*(norm+brush*1.35+strand*.32)
        width = self.rng.uniform(.0019,.0048,(count,1))
        roots = pos-.002*norm
        hair = np.stack([roots-width*across,roots+width*across,tip],1)
        dye = dye*self.rng.uniform(.89,1.066,(count,1))
        tint = np.stack([dye*.88,dye*.88,dye*1.09],1)
        normal = np.repeat(unit(norm+.139*strand), 3, axis=0)
        self.parts[name+'Fuzz'].append((hair.reshape(-1,3),normal,tint.reshape(-1,3),
                                        np.arange(count*3).reshape(-1,3)))

    def oval(self, node, pos, radii, col, angle=0., fur=0., n=24, m=16, taper=0., yaw=0.):
        u,v = rings(n,m)
        y = sin((v-.5)*3.14)
        r = sqrt(1-y*y)*(1+taper*y)
        p = vec(r*sin(u), y, r*cos(u))*radii
        p = turn(turn(p, angle), yaw, (2,0))
        self.surface(node,p+pos,col,fur)

    def tube(self, node, path, radius, color, sides=9, fur=0):
        path = np.asarray(path)
        forward = unit(np.gradient(path,axis=0))
        right = unit(np.cross(forward,[0,0,1]))
        up = np.cross(right,forward)
        t, v = rings(sides,len(path))
        p = (cos(t)[...,None]*right[:,None]+sin(t)[...,None]*up[:,None])
        p = path[:,None]+p*np.broadcast_to(radius,(len(path),))[:,None,None]
        self.surface(node,p,color,fur,reverse=True)

    def write(self, path):
        # glTF uses linear vertex colors. Pack colors as UNORM bytes.
        data = bytearray()
        gltf = dict(asset=dict(version='2.0',generator='Snowhouse'),bufferViews=[],
                    accessors=[],meshes=[],nodes=[],scenes=[dict(nodes=[])],scene=0)

        def array(values, fmt, kind, code, normalized=False, bounds=False):
            a = np.ascontiguousarray(values, dtype=fmt)
            data.extend(bytes(-len(data)%4))
            view = dict(buffer=0,byteLength=a.nbytes,byteOffset=len(data))
            data.extend(a.tobytes())
            entry = dict(bufferView=len(gltf['bufferViews']),componentType=code,
                         count=len(a),type=kind)
            if bounds:
                entry.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
            if normalized:
                entry['normalized'] = True
            gltf['bufferViews'].append(view)
            gltf['accessors'].append(entry)
            return len(gltf['accessors'])-1

        for key,surfaces in self.parts.items():
            offsets = np.cumsum([0]+[len(x[0]) for x in surfaces])
            p,n,c = [np.concatenate([x[i] for x in surfaces]) for i in range(3)]
            triangles = np.concatenate([x[3]+o for x,o in zip(surfaces,offsets)])
            assert np.isfinite(p).all() and np.isfinite(n).all()
            linear = np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
            colors = np.column_stack([clip(linear,0,1),np.ones(len(p))])
            attrs = dict(POSITION=array(p,'<f4','VEC3',5126,bounds=True),
                         NORMAL=array(n,'<f4','VEC3',5126),
                         COLOR_0=array(np.round(colors*255),'u1','VEC4',5121,True))
            prim = dict(attributes=attrs,indices=array(triangles.ravel(),'<u4','SCALAR',5125))
            gltf['scenes'][0]['nodes'].append(len(gltf['nodes']))
            gltf['nodes'].append(dict(name=key,mesh=len(gltf['meshes'])))
            gltf['meshes'].append(dict(name=key,primitives=[prim]))
        gltf['buffers']=[dict(byteLength=len(data))]
        header=json.dumps(gltf,separators=(',',':')).encode()
        header+=b' '*(-len(header)%4)
        with path.open('wb') as f:
            f.write(struct.pack('<4sIII4s',b'glTF',2,28+len(header)+len(data),len(header),b'JSON'))
            f.write(header)
            f.write(struct.pack('<I4s',len(data),b'BIN\0'))
            f.write(data)
        print(path.name,len(data)//1024,'KiB')

    def width(self,y):
        v = y/.765
        r = np.maximum(.000001, 1-np.abs(v)**2.18)**.49
        return r*([.883,.899,.909][self.idx]-.061*v +
                  [.035,.115,.059][self.idx]*exp(-((y+.22)/.214)**2))

    def depth(self,x,y):
        r = np.maximum(.00001, 1-(y/.765)**2)**.5
        z = .731*r*sqrt(clip(1-(x/self.width(y))**2,0,1))
        muzzle = exp(-((abs(x)-.088)/.21)**2-((y+.18)/.157)**2)
        socket = exp(-((abs(x)-.329)/.16)**2-((y+.041)/.164)**2)
        return z+[.067,.144,.081][self.idx]*muzzle-.034*socket

    def face(self):
        i=self.idx
        u,v=rings(144,86)
        y=sin((v-.5)*3.138)*.765
        x=self.width(y)*sin(u)
        a=abs(x)
        z=np.where(cos(u)>0,self.depth(x,y),.73*cos(u)*sqrt(1-(y/.765)**2))
        front=ramp(z/.23)
        c=mix(self.coat,['efc7a5','ca4c21','393456'][i],.33*ramp(-y/.73))
        if i==1:
            # White ruff rises along the side of the face, with a dip below each eye.
            border=-.186+.199*exp(-(x/.17)**2)+.17*ramp((a-.344)/.551)
            c=mix(c,CREAM,ramp((border-y+.026)/.064)*ramp((z+.1)/.33))
            c=mix(c,'ffe0aa',.25*front*exp(-(x/.082)**2-((y-.15)/.27)**2))
        if i==2:
            for k in range(3):
                stripe=exp(-((x-(k-1)*.228)/.075)**2-((y-.675+(.07 if k==1 else 0))/.29)**4)
                c=mix(c,'363660',stripe*.69*front)
            c=mix(c,'b3a7da',.73*exp(-((a-.115)/.243)**2-((y+.194)/.181)**2)*front)
        eye=exp(-((a-.325)/.158)**2-((y+.037)/.147)**2)*front
        c=mix(c,'76283a' if i!=2 else '282341',.29*eye)
        blush=exp(-((a-.528)/.154)**2-((y+.174)/.084)**2)*front
        c=mix(c,['ff777c','ff9079','ff9db7'][i],blush*.88)
        self.surface('Head',vec(x,y,z),c,.026 if i==0 else .033,4450)
        for s in [-1,1]:
            # Fit the sockets, embroidery and mouth to the curved face.
            def patch(node, cx, cy, radius, color, lift, angle=0.):
                self.oval(node,(cx,cy,self.depth(cx,cy)+lift),radius,color,angle=angle,yaw=cx*.88)

            ex,ey=s*.309,-.025
            patch('Eyes',ex,ey,(.098,.102,.061),'3e1e28',.019)
            patch('Eyes',ex,ey+.014,(.091,.090,.064),'211622',.023)
            patch('Eyes',ex-.024,ey+.039,(.027,.027,.014),'fff9e9',.083)
            patch('Eyes',ex+.037,ey-.023,(.011,.011,.011),'ffebcc',.078)
            t=np.linspace(-1,1,18)
            def line(node,x,y,width,dye,h=.025):
                self.tube(node,vec(x,y,self.depth(x,y)+h),width,dye)

            line('Cheer',ex+t*.09,ey+.039*(1-t*t),.015*(1-.62*t*t),'381525')
            line('Doze',ex+t*.092,ey-.037*(1-t*t),.014*(1-.62*t*t),'381525')
            if i!=1:
                line('Head',ex+.069*t,.163+.015*(1.-t*t)-s*.012*t,
                     .013*sqrt(1.01-t*t),'d7ad94' if i==0 else '302f54',.031)
            if i==2:
                for j in range(2):
                    # Whiskers project past the cheek.
                    v=(t+1.)*.5
                    self.tube('Head',vec(s*(.592+v*.49),-.22-.062*j+(.029-.114*j)*v,
                              .55-.21*v),.008*(1.02-v**4),'f6c7b8')
            else:
                for j in range(2):
                    patch('Head',s*(.493+j*.061),-.17+j*.017,(.012,.017,.009),'fff0cd',.026,-.36)

            v=(t+1.)*.5
            mx=s*(.007+.118*v)
            my=-.181-.053*sin(v*pi)+.012*v
            line('Head',mx,my,.014*(1.-.51*v**5),'4b2430',.034)
            self.oval('Head',(mx[-1],my[-1],self.depth(mx[-1],my[-1])+.032),
                      (.012,.016,.012),'4b2430')
            self.ear(s)
        if i!=2:
            self.oval('Head',(0,-.231,self.depth(0,-.231)+.015),(.072,.073,.027),'602633')
            self.oval('Head',(0,-.258,self.depth(0,-.258)+.049),(.048,.025,.019),'f77c80')
        patch('Head',0,-.115,(.065 if i==0 else .084,.049,.045),
              '692e37' if i==0 else '371d2b',.035)
        patch('Head',-.017,-.099,(.019,.009,.009),'e59c87',.077)
        self.tube('Head',vec(t*0,-.148+t*.038,self.depth(0,-.148+t*.038)+.036),.012,'4e2431')

    def ear(self,s):
        u,v=rings(56,48)
        i=self.idx
        if i==0:
            # One ear stands up, the other folds over a curved center line.
            t=(v-.5)*3.139
            f=.5+.5*sin(t)
            r=cos(t)*(.89+.21*f)
            fold=1. if s==1 else 0.
            bend=fold*2.78*ramp((f-.37)/.67)+.1
            h=1.3*f
            dx=np.cumsum(np.gradient(h,axis=0)*sin(bend),axis=0)
            dy=np.cumsum(np.gradient(h,axis=0)*cos(bend),axis=0)
            x=s*dx+r*sin(u)*.253*cos(bend)
            y=dy-.174-s*r*sin(u)*.253*sin(bend)
            z=r*cos(u)*.224+.293*fold*f*f
            inner=ramp((.68-np.abs(sin(u)))*9)*ramp((f-.187)*15)*ramp((.89-f)*21)*ramp(cos(u)*2)
            z-=.099*inner
            dye=mix(self.coat,'ff9da6',inner)
        else:
            # Rounded triangular pinnae with a padded outer rim and recessed lining.
            f=.5+.5*sin((v-.5)*3.14)
            r=(1.-f)**.65*ramp(f/.225)**.35
            x=s*(.008+.193*f)+.447*r*sin(u)
            y=-.217+f*(1.051 if i==1 else .902)
            z=r*cos(u)*.376+.098*f
            inner=ramp((f-.196)*18)*ramp((.846-f)*11)*ramp((.74-abs(sin(u)))*6)*ramp(cos(u)*3)
            z-=.071*inner
            c=mix(self.coat,'422837' if i==1 else '262240',ramp((f-.55)/.305))
            dye=mix(c,'faad9c' if i==1 else 'd88083',inner)
        self.surface('LeftEar' if s<0 else 'RightEar',vec(x,y,z),dye,.023,3800)

    def body(self):
        u,v=rings(60,42)
        y=sin((v-.5)*3.14)
        r=sqrt(1.-y*y)*(1.-.16*y)
        x=.557*r*sin(u)
        z=.519*r*cos(u)
        c=mix(self.coat,CREAM,ramp((.68-(x/.59)**2-(y+.19)**2)*12)*ramp(z*5))
        self.surface('Core',vec(x,.729+y*.625,z),c,.031)
        for s,side in [(-1,'Left'),(1,'Right')]:
            x=r*.182*sin(u)
            z=r*.189*cos(u)+.066*(1.-y)
            paw=['f9dfc8','432534','ffefde'][self.idx]
            dye=mix(self.coat,paw,ramp((-y-.12)*3.6))
            self.surface(side+'Arm',vec(x,-.232+.363*y,z),dye,.023)
            for k in [-1,0,1]:
                self.oval(side+'Arm',(k*.071,-.507+.01*abs(k),.209),(.056,.064,.058),paw)
            self.oval(side+'Foot',(0,-.016,.01),(.242,.191,.316),paw if self.idx==1 else self.coat,fur=.022)
            for k in [-1,0,1]:
                self.oval(side+'Foot',(k*.099,-.041,.249-.023*abs(k)),
                          (.087,.093-.012*abs(k),.093),paw if self.idx==1 else self.coat,fur=.014)
        if self.idx==0:
            self.oval('Tail',(0,0,0),(.249,.233,.234),CREAM,fur=.051)
            self.dress()
        elif self.idx==1:
            self.scarf()
            theta=v*1.69-.15
            r=sin(pi*v)**.68*(.241+.209*v)
            x=.89*sin(theta)+.117+r*sin(u)*sin(theta)
            y=.843*(1-cos(theta))-r*sin(u)*cos(theta)
            z=r*cos(u)-.123
            dye=mix('e56622',CREAM,ramp((v-.675+.022*cos(u*7))*33))
            self.surface('Tail',vec(x,y,z),dye,.046,3200)
        else:
            # Upturned, striped cat tail and a stargazer's bell.
            t=np.linspace(0,1,60)
            p=vec(.67*sin(2.77*t),1.18*t-.131*sin(5*t),-.188*t)
            r=(.112+.05*t)*np.minimum(1.,sqrt(9*(1-t)+.0001))
            self.tube('Tail',p,r,mix(self.coat,'393868',ramp(4*cos(t*26.))[:,None]),32,.03)
            self.oval('Core',(0,1.003,0),(.603,.153,.563),'b72749',fur=.008)
            self.oval('Core',(0,.856,.573),(.122,.119,.111),'ec8c24')
            self.oval('Core',(0,.87,.579),(.129,.02,.115),'ffcc48')
            self.oval('Core',(0,.816,.687),(.025,.033,.011),'903628')
            self.oval('Core',(-.041,.926,.671),(.039,.021,.018),'fff2a9',.4)
            for j in range(5):
                a=j*2*pi/5+.185
                self.oval('Head',(.238+.089*sin(a),.431+.088*cos(a),.595-.054*cos(a)-.032*sin(a)),
                          (.081,.139,.059),'ffc348',-a,taper=-.42)
            self.oval('Head',(.238,.431,.605),(.095,.081,.073),'ffce5a')

    def dress(self):
        u,v=rings(112,32)
        frill=.5+.5*cos(u*16)
        r=.712-.293*v+.03*frill*(1.-v)
        p=vec(sin(u)*r,.288+.779*v+.043*frill*(1-v),cos(u)*r*.946)
        check=(ramp(sin(u*19)*8)+ramp(sin(31*v)*6))*.47
        c=mix('d7244b','ff9e91',check)
        self.surface('Core',p,c)
        for j in range(34):
            a=2*pi*j/34
            self.oval('Core',(.687*sin(a),.313,.648*cos(a)),(.083,.066,.083),CREAM,n=12,m=8)
        self.oval('Core',(0,.964,0),(.579,.169,.563),'eb4e5c')
        self.oval('Core',(0,.991,0),(.597,.107,.583),CREAM)
        self.oval('Core',(0,.656,.547),(.303,.314,.153),'fff2d7')
        self.oval('Core',(0,.649,.709),(.087,.083,.034),'ed4350',taper=.31)
        for s in [-1,1]:
            self.oval('Core',(s*.041,.731,.704),(.034,.066,.03),'579d68',-.86*s)
            u,v=rings(38,28)
            f=.5+.5*sin(pi*(v-.5))
            r=(1.-abs(2*f-1)**4)**.5
            x=.43+s*(.018+.295*f)
            y=.543-.084*s*f+sin(u)*(.078+.118*f)*r
            z=.46+cos(u)*r*.119-.073*s*f
            self.surface('Head',vec(x,y,z),'bd263c',.01,reverse=s>0)
            self.oval('Head',(.431,.53,.308),(.19,.136,.173),'b5293a')
            for k in range(4):
                a=k*1.58
                self.oval('Head',(.43+s*(.21+.06*cos(a)),.546-s*.058+.079*sin(a),.564-.052*s),
                          (.019,.019,.014),'fff4c8',n=10,m=7)
        self.oval('Head',(.43,.532,.56),(.125,.139,.105),'f6424a',taper=.25)
        for k in range(3):
            self.oval('Head',(.43+.051*(k-1),.528-.044*(k%2),.659),(.011,.018,.012),'ffdf8f')
            self.oval('Head',(.43+.058*(k-1),.662,.591),(.036,.073,.04),'67994c',1-k)

    def scarf(self):
        u,v=rings(120,38)
        for j in range(2):
            y=sin((v-.5)*3.14)
            r=.501+(.147+.004*cos(u*56))*sqrt(1-y*y)
            c=mix('195c60','58a699',.31+.15*cos(u*56)+.12*j)
            self.surface('Core',vec(sin(u)*r,.864+j*.164+.116*y+.059*sin(u+j*2),cos(u)*r*.947),c,.009)
        for j in range(2):
            f=.5+.5*sin((v-.5)*3.14)
            r=(1.-abs(2*f-1.)**7)**.46
            x=.232+f*(.206 if j else -.132)+sin(u)*r*.148
            y=.978-f*(.49 if j else .649)
            z=.537+.084*cos(u)+.108*sin(pi*f)-.111*j
            stripe=ramp((.04-abs(f-.8))*110)+ramp((.022-abs(f-.709))*120)
            self.surface('Core',vec(x,y,z),mix('237d82','ffcf67',stripe),reverse=True)
            for k in range(6):
                self.oval('Core',(.003+j*.338+k*.041,.31+j*.16,.598-j*.111),
                          (.019,.056,.022),'257e76',n=10,m=8)
        self.oval('Core',(.203,1.,.526),(.188,.142,.154),'308f87',.3,fur=.014)


if __name__=='__main__':
    ROOT.mkdir(parents=True,exist_ok=True)
    for idx, animal in enumerate(['bunny','fox','kitten']):
        rig=Rig(idx)
        rig.face()
        rig.body()
        rig.write(ROOT/(animal+'.glb'))
