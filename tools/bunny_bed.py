"""A curved quilt, pillow and piping for the tucked-in pose."""
from math import pi, sin, cos
import bpy
import numpy as np


def bedding(obj,actor):
    quilt=obj('Quilt')
    def cushion(name,center,radii,dye,tilt=0.,plaid=False):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=120,ring_count=72,radius=1.)
        piece=bpy.context.object
        piece.name=name
        piece.parent=quilt
        piece.location=center
        piece.rotation_euler.y=tilt
        mat=bpy.data.materials.new(name)
        mat.diffuse_color=(*dye,1.)
        bsdf=mat.node_tree.nodes.get('Principled BSDF')
        bsdf.inputs['Base Color'].default_value=(*dye,1.)
        bsdf.inputs['Sheen Weight'].default_value=.31
        bsdf.inputs['Roughness'].default_value=.84
        for v in piece.data.vertices:
            x,y,z=[np.sign(k)*abs(k)**.57 for k in v.co]
            if plaid:
                y*=1.+.027*cos(pi*x*7)*cos(pi*z*4)
                z+=.11*cos(2*x)
            v.co=(x*radii[0],y*radii[1],z*radii[2])
        for f in piece.data.polygons:
            f.use_smooth=True
        if plaid:
            data=piece.data.color_attributes.new('Check','FLOAT_COLOR','POINT')
            for i,v in enumerate(piece.data.vertices):
                x,_,z=v.co
                amt=.5+.246*np.tanh(7*sin(21*x))+.246*np.tanh(6*sin(21*z))
                data.data[i].color=[(.98,.15+.432*amt,.17+.342*amt,1.),
                    (.12+.29*amt,.45+.37*amt,.41+.36*amt,1.),
                    (.24+.27*amt,.18+.31*amt,.54+.38*amt,1.)][actor]
            node=mat.node_tree.nodes.new('ShaderNodeAttribute')
            node.attribute_name='Check'
            mat.node_tree.links.new(node.outputs[0],bsdf.inputs[0])
        piece.data.materials.append(mat)
        return piece
    pillow=cushion('Pillow',(-.38,.257,1.482),(1.405,.663,.281),(.925,.737,.493),.071)
    cover=cushion('Duvet',(.995,-.177,1.752),(.727,1.02,.501),(.925,.22,.154),-.103,True)
    edge=cushion('Welt',(.395,-.692,1.794),(.107,.527,.532),(.96,.734,.571),-.15)
    def settle(name,index,n):
        snoozing=name=='sleep'
        for part in quilt.children:
            part.hide_render=not snoozing
        if snoozing:
            parts=bpy.data.objects
            body=parts['Spirit']
            f=.5-.5*cos(pi*index/(n-1))
            body.rotation_euler=(0.,-1.34,0.)
            body.location=(1.358,-.082,1.912)
            body.scale=(.953,.937,.932+.012*f)
            head=parts['Head pivot']
            head.rotation_euler=(.136,.496-.027*f,-.015)
            head.location.z=1.757
            head.location.x=.028*f
            parts['Left ear'].rotation_euler=(.18,-.45,.04)
            parts['Right ear'].rotation_euler=(.295,.541,-.14)
            parts['Right paw'].location=(-.024,-.774,1.025)
            parts['Right paw'].rotation_euler=(-1.041,-.772,.12)
            cover.location.z=1.751+.023*f
            edge.location.z=1.793+.018*f
        for k in ['LeftFoot','RightFoot','LeftArm','Core','Tail']:
            for suffix in ['', ' down']:
                part=bpy.data.objects.get(k+suffix)
                if part: part.hide_render=snoozing
    return settle
