"""Cycles lighting study. Run from the repository with Python 3.13, bpy 5.3.1."""
import argparse
from pathlib import Path
import bpy
from mathutils import Vector
import numpy as np
from sculpt import Rig, unit, vec

ap=argparse.ArgumentParser()
ap.add_argument('--size',type=int,default=640)
ap.add_argument('--samples',type=int,default=12)
ap.add_argument('--density',type=float,default=1.)
ap.add_argument('--actor',type=int,default=0)
ap.add_argument('--out',default='.tools/sample.png')
ap.add_argument('--blend')
ap.add_argument('--traveller',type=int,choices=range(15))
ap.add_argument('--trio',action='store_true')
ap.add_argument('--clear',action='store_true')
ap.add_argument('--metal',action='store_true')
ap.add_argument('--clips',nargs='+',help='Render bunny animation clips or all')
ap.add_argument('--pick',type=int,nargs='+',help='Only render selected frame indices')
ap.add_argument('--force',action='store_true')
args=ap.parse_args()
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine='CYCLES'
if args.metal:
    pref=bpy.context.preferences.addons['cycles'].preferences
    pref.compute_device_type='METAL'
    for dev in pref.get_devices_for_type('METAL'):
        dev.use=dev.type=='METAL'
    scene.cycles.device='GPU'
scene.cycles.samples=args.samples
scene.cycles.use_denoising=True
scene.cycles.max_bounces=5
scene.cycles.diffuse_bounces=2
scene.cycles.sample_clamp_indirect=5
scene.render.resolution_percentage=100
scene.render.resolution_x=args.size
scene.render.resolution_y=round(args.size*.53) if args.trio else args.size
scene.render.film_transparent=args.clear
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.render.filepath=str(Path(args.out).absolute())
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - High Contrast'
scene.world=bpy.data.worlds.new("Soft amber bounce")
scene.world.color=(.156,.096,.088)

# Godot has Y up and its camera looks down -Z. Cycles has Z up.
def axes(a):
    return np.asarray(a)[...,[0,2,1]]*[1,-1,1]


def obj(name,data=None,parent=None,pos=(0,0,0)):
    item=bpy.data.objects.new(name,data)
    scene.collection.objects.link(item)
    item.parent=parent
    item.location=axes(pos)
    return item


def light(name,pos,power,color,size):
    data=bpy.data.lights.new(name,'AREA')
    data.energy=power
    data.color=color
    data.shape='DISK'
    data.size=size
    lamp=obj(name,data,pos=pos)
    lamp.rotation_euler=(Vector((0,0,1.7))-lamp.location).to_track_quat('-Z','Y').to_euler()


light('Peach softbox',(-3.4,5.3,4.2),385,(1,.77,.60),3.25)
light('Window',(3.4,3.6,3.4),178,(.78,.804,1),3.7)
light('Golden edge',(2.6,4.2,-2.3),885,(1,.49,.158),1.8)
light('Ear light',(-2.1,4.38,-1.7),532,(1,.76,.49),1.47)
cam=obj('Portrait',bpy.data.cameras.new('Long lens'),pos=(.04,2.728,9.))
cam.data.type='ORTHO'
cam.data.ortho_scale=8.12 if args.trio else 4.04
cam.rotation_euler=(Vector((0,0,1.808 if args.actor==0 else 1.619))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.camera=cam


def material(name, mode):
    mat=bpy.data.materials.new(name)
    nodes=mat.node_tree.nodes
    link=mat.node_tree.links.new
    src=nodes.new('ShaderNodeAttribute')
    src.attribute_name='pigment'
    src.location=(-470,150)
    surf=nodes.get('Principled BSDF')
    if mode=='pile':
        nodes.remove(surf)
        surf=nodes.new('ShaderNodeBsdfHairPrincipled')
        surf.inputs['Roughness'].default_value=.51
        surf.inputs['Radial Roughness'].default_value=.61
        surf.inputs['Random Roughness'].default_value=.22
        link(src.outputs['Color'],surf.inputs['Color'])
        link(surf.outputs[0],nodes.get('Material Output').inputs[0])
    else:
        link(src.outputs['Color'],surf.inputs['Base Color'])
        if mode=='glass':
            surf.inputs['Roughness'].default_value=.129
            surf.inputs['Coat Weight'].default_value=.36
        else:
            surf.inputs['Roughness'].default_value=.72
            surf.inputs['Sheen Weight'].default_value=.17
            noise=nodes.new('ShaderNodeTexNoise')
            noise.inputs['Scale'].default_value=169.
            noise.location=(-640,-150)
            bump=nodes.new('ShaderNodeBump')
            bump.location=(-270,-140)
            bump.inputs['Strength'].default_value=.28
            bump.inputs['Distance'].default_value=.012
            link(noise.outputs[0],bump.inputs['Height'])
            link(bump.outputs[0],surf.inputs['Normal'])
    return mat


pile=material('Brushed plush','pile')
linen=material('Cotton','cotton')
glass=material('Resin','glass')


def pigment(data,dye,domain):
    attr=data.attributes.new('pigment','FLOAT_COLOR',domain)
    col=np.column_stack([np.clip(dye,.001,.986)**2.2,np.ones(len(dye))])
    attr.data.foreach_set('color',col.astype('f').ravel())


class Studio(Rig):
    def surface(self,name,p,color,fur=0,density=3100,reverse=False):
        super().surface(name,p,color,0,density,reverse)
        if not fur or (name=='Core' and self.idx==0 and fur>.028):
            return
        pos,n,c,tri=self.parts[name][-1]
        v=pos[tri]
        a=np.linalg.norm(np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]),axis=1)*.5
        count=int(a.sum()*density*args.density*4.45)
        ids=tri[self.rng.choice(len(a),count,p=a/a.sum())]
        w=self.rng.dirichlet([1,1,1],count)[...,None]
        roots,norm,dye=[(d[ids]*w).sum(axis=1) for d in (pos,n,c)]
        norm=unit(norm)
        x,y,z=roots.T
        r=self.rng
        # Keep eyes, stitching and blush clear. Guide the nap down and outward.
        length=fur*2.29*r.uniform(.49,1.43,count)
        if name=='Head':
            distance=np.minimum(np.hypot(abs(x)-.31,y+.024),np.hypot(x,y+.166))
            length*=np.where(z>.27,np.clip((distance-.105)*4.4,.085,1),1)
            length*=np.where((y>.18)&(z>.2),.79,1.)
        flow=vec(1.14*x,-.839+.23*np.sin(16*x+8*z),-.24)
        if name.endswith('Ear'):
            flow=vec(.2*x,.968,-.15)
        if name=='Tail':
            flow=vec(.68,y+.63,-.17)
        flow=flow-(flow*norm).sum(axis=1,keepdims=True)*norm
        curl=r.normal(size=roots.shape)*.222
        scatter=vec(np.sin(54*y+15*z),np.cos(68*x-29*z),np.sin(53*x+21*y))*.131
        lengths=length[:,None]
        root=roots-norm*.003
        mid=roots+lengths*(.41*norm+.31*flow+.28*scatter+curl*.32)
        tip=roots+lengths*(.648*norm+.887*flow+scatter+curl)
        strands=np.stack([root,mid,tip],axis=1)
        dye=dye*r.uniform(.804,1.016,(count,1))
        if name=='Head':
            dye*=1.-.075*(y<-.5)[:,None]
        self.grooms[name].append((strands,dye))


def model(idx):
    from collections import defaultdict
    rig=Studio(idx)
    rig.grooms=defaultdict(list)
    rig.face()
    if args.clips and idx!=2:
        # Move the open mouth to its own visibility track without changing
        # the smile stitches on the cheeks.
        rig.parts['Tongue']=rig.parts['Head'][-5:-3]
        del rig.parts['Head'][-5:-3]
    rig.body()
    root=obj('Spirit')
    if args.trio:
        root.location.x=(idx-1)*2.525
        root.location.y=[.04,-.084,.03][idx]
    root.rotation_euler.z=[.225,-.094,-.31][idx]
    head=obj('Head pivot',parent=root,pos=(0,1.706,.037))
    head.rotation_euler.y=[.102,-.173,.106][idx]
    head.rotation_euler.x=[.054,.129,.034][idx]
    pivots={'Core':root,'Head':head,'Eyes':head}
    pivots['Tail']=obj('Tail pivot',parent=root,pos=(.323 if idx else 0,.45,-.37))
    for side,k in [('Left',-1),('Right',1)]:
        ear=obj(side+' ear',parent=head,pos=(k*(.495 if idx else .362),.44,-.122))
        ear.rotation_euler.y=k*.109
        arm=obj(side+' paw',parent=root,pos=(k*.503,.936,.173))
        arm.rotation_euler.x=[-.37,-.61,-1.07][idx] if k==1 else [-1.78,-.354,-1.14][idx]
        arm.rotation_euler.y=[-.309,-.14,-.69][idx] if k==1 else [-.66,.27,-.81][idx]
        arm.rotation_euler.z=[.29,.04,-.44][idx] if k==1 else [-.047,.04,.051][idx]
        pivots[side+'Ear']=ear
        pivots[side+'Arm']=arm
        pivots[side+'Foot']=obj(side+' boot',parent=root,pos=(k*.278,.211,.152))
    if args.clips:
        pivots.update(Doze=head,Cheer=head)
        if idx!=2: pivots["Tongue"]=head
    if idx==2:
        pivots['Tail'].rotation_euler.y=-.61
        pivots['Tail'].rotation_euler.z=.328
    if idx==1:
        pivots['Tail'].rotation_euler.y=.191
        pivots['Tail'].rotation_euler.z=-.255
    emit(rig,pivots)
    return pivots


def emit(rig,pivots):
    count=0
    for key,anchor in pivots.items():
        chunks=rig.parts[key]
        offset=np.cumsum([0]+[len(v[0]) for v in chunks])
        p,n,c=[np.concatenate([v[k] for v in chunks]) for k in range(3)]
        tri=np.concatenate([v[3]+o for o,v in zip(offset,chunks)])
        mesh=bpy.data.meshes.new(key)
        mesh.from_pydata(axes(p).tolist(),[],tri.tolist(),shade_flat=False)
        mesh.update()
        pigment(mesh,c,'POINT')
        mesh.materials.append(glass if key=='Eyes' else linen)
        obj(key,mesh,anchor)
        if key not in rig.grooms:
            continue
        strands,dye=[np.concatenate(v) for v in zip(*rig.grooms[key])]
        count+=len(dye)
        hair=bpy.data.hair_curves.new(key+' comb')
        hair.add_curves([3]*len(strands))
        hair.attributes['position'].data.foreach_set('vector',axes(strands).astype('f').ravel())
        radius=hair.attributes.new("radius","FLOAT","POINT")
        radius.data.foreach_set("value",np.tile(np.array([.00157,.00111,.00019],'f'),len(dye)))
        pigment(hair,dye,'CURVE')
        hair.materials.append(pile)
        obj(key+' down',hair,anchor)
    print('strands',count,flush=True)


if args.traveller is not None:
    from travelling_cast import bake
    bake(scene,cam,args,obj,light,Studio,emit)
    quit()

if not args.clear:
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.008))
    mat=bpy.data.materials.new('Mocha')
    bsdf=mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value=(.155,.07,.043,1.)
    bsdf.inputs['Roughness'].default_value=.699
    bpy.context.object.data.materials.append(mat)
    if args.trio:
        cam.data.dof.use_dof=True
        cam.data.dof.focus_distance=8.62
        cam.data.dof.aperture_fstop=5.6
        for i in range(18):
            bpy.ops.mesh.primitive_cube_add(location=(-8.5+i,5.6,2.45),scale=(.49,.125,3.3))
            slat=bpy.context.object
            slat.data.materials.append(mat)
            bevel=slat.modifiers.new('Bevel','BEVEL')
            bevel.width=.068
            bevel.segments=4
        bulbs=bpy.data.materials.new('Lights')
        bsdf=bulbs.node_tree.nodes.get('Principled BSDF')
        bsdf.inputs['Emission Color'].default_value=(1.,.46,.093,1.)
        bsdf.inputs['Emission Strength'].default_value=8.
        for i in range(18):
            bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=.079+(i%4)*.018,
                location=(-4.83+i*.571,4.68,3.52+.47*np.cos(.96*i)))
            bpy.context.object.data.materials.append(bulbs)
        light('Wall wash',(-.9,4.,-4.),68,(1,.58,.332),3.4)
if args.trio:
    for idx in range(3):
        model(idx)
else:
    model(args.actor)
if args.blend:
    bpy.ops.wm.save_as_mainfile(filepath=str(Path(args.blend).absolute()),compress=True)
if args.clips:
    from bunny_motion import render
    render(scene,cam,args,obj,light)
else:
    bpy.ops.render.render(write_still=True)
