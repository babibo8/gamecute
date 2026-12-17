"""Miniature props lit and rendered in the same space as the moving paws."""
import bpy
from math import cos, sin, pi, tau
from mathutils import Vector


def props(obj,actor):
    root=bpy.data.objects['Spirit']
    fruit,book,can=[obj(k,parent=root) for k in ('Strawberry','Storybook','Watering pot')]

    def paint(c,metal=0.,rough=.51):
        mat=bpy.data.materials.new(c)
        m=mat.node_tree.nodes.get('Principled BSDF')
        m.inputs['Base Color'].default_value=tuple((int(c[i:i+2],16)/255.)**2.2 for i in (0,2,4))+(1.,)
        m.inputs['Roughness'].default_value=rough
        m.inputs['Metallic'].default_value=metal
        return mat

    def finish(p,mat,pos):
        o=bpy.context.object
        o.parent=p
        o.location=pos
        o.data.materials.append(mat)
        for f in o.data.polygons:
            f.use_smooth=True
        return o

    def ball(p,m,pos,r):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=14,radius=1)
        o=finish(p,m,pos)
        o.scale=r
        return o

    def cuboid(p,m,pos,size,bevel=.014):
        bpy.ops.mesh.primitive_cube_add(size=2)
        o=finish(p,m,pos)
        for v in o.data.vertices:
            v.co=Vector(a*b for a,b in zip(v.co,size))
        mod=o.modifiers.new('Rounded corners','BEVEL')
        mod.width=bevel
        mod.segments=4
        o.modifiers.new('Face weights','WEIGHTED_NORMAL')
        return o

    def cylinder(p,m,pos,r1,r2,height):
        bpy.ops.mesh.primitive_cone_add(vertices=48,radius1=r1,radius2=r2,depth=height)
        o=finish(p,m,pos)
        mod=o.modifiers.new('Lip','BEVEL')
        mod.width=.012
        mod.segments=3
        return o

    red=paint('d91e36',0,.25)
    leaf=paint('609831')
    green=paint(['216661','9a522d','4a427e'][actor])
    cream=paint('fff1bc')
    gilt=paint('e6aa49',.48,.25)
    body=ball(fruit,red,(0,0,0),(.246,.225,.285))
    for v in body.data.vertices:
        v.co.x*=1.+.33*v.co.z
        v.co.y*=1.+.33*v.co.z
    for j in range(4):
        z=j*.32-.61
        radius=(1.-z*z)**.5*(1.+.33*z)
        for k in range(11):
            a=tau*(k+j*.5)/11
            seed=ball(fruit,cream,(sin(a)*radius*.244,-cos(a)*radius*.224,z*.286),
                      (.011,.012,.021))
            seed.rotation_euler.y=.21*sin(a)
    for j in range(7):
        a=tau*j/7.
        l=ball(fruit,leaf,(.126*sin(a),-.126*cos(a),.251),(.062,.136,.029))
        l.rotation_euler=(.293,0,a)
    cylinder(fruit,leaf,(0,0,.296),.023,.015,.105).rotation_euler.y=.27

    for side in [-1,1]:
        half=obj('Binding',parent=book,pos=(side*.221,0,0))
        half.rotation_euler.z=side*.394
        cuboid(half,green,(0,0,0),(.244,.034,.261))
        cuboid(half,cream,(0,.063,.011),(.225,.046,.243))
        for z in [-.202,.203]:
            cuboid(half,gilt,(0,-.035,z),(.199,.006,.008),.004)
        for j in range(5):
            a=j*tau/5.
            star=ball(half,gilt,(.043*sin(a),-.041,.045*cos(a)),(.034,.009,.072))
            star.rotation_euler.y=a
    cuboid(book,green,(0,-.09,0),(.039,.049,.266))
    for z in [-.165,.16]:
        cuboid(book,gilt,(0,-.091,z),(.041,.051,.015))

    metal=paint(['388d95','ef9757','8770bc'][actor],.32,.277)
    cylinder(can,metal,(0,0,0),.283,.242,.406)
    cylinder(can,gilt,(0,0,.192),.255,.255,.046)
    cylinder(can,green,(0,0,.217),.223,.223,.014)
    cylinder(can,gilt,(0,0,-.195),.28,.28,.038)
    cylinder(can,metal,(-.431,0,.101),.097,.044,.652).rotation_euler.y=-.942
    cylinder(can,gilt,(-.701,0,.301),.081,.092,.059).rotation_euler.y=-.942
    bpy.ops.mesh.primitive_torus_add(major_radius=.165,minor_radius=.028)
    finish(can,gilt,(.311,0,0)).rotation_euler.x=pi/2

    def update(name,frame,n):
        u=.5-.5*cos(pi*frame/(n-1))
        for key,part in [('eat',fruit),('read',book),('water',can)]:
            for child in part.children_recursive:
                child.hide_render=key!=name
        fruit.location=(0,-.921-.014*u,.858+.447*u)
        fruit.rotation_euler=(.11+.37*u,-.157+.257*u,.171*u)
        book.location=(0,-.793,.671+.027*u)
        book.rotation_euler=(.208,.051*(u-.5),.034)
        can.location=(0,-.789,.716+.056*u)
        can.rotation_euler=(.012,-.169-.478*u,.174)
    return update
