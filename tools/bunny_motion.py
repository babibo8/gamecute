"""Pose the named Blender pivots, then render transparent, fixed-scale frames."""
from pathlib import Path

import bpy
from math import cos, sin, pi, tau
from mathutils import Vector

# Half cycles are played in reverse after the apex. Full loops exclude the
# duplicate end frame. Every clip shares an orthographic projection and origin.
LENGTH = {'idle': 16, 'blink': 3, 'tilt': 12, 'pet': 14, 'right': 16, 'left': 16,
          'face_r': 5, 'face_l': 5, 'eat': 13, 'sleep': 10,
          'read': 11, 'water': 10, 'snow': 10}
OUT = Path(__file__).resolve().parents[1] / 'assets'
SCALE = 4.26
CENTER = 1.86


def pose(clip, frame, actor):
    objects = bpy.data.objects
    root, head = objects['Spirit'], objects['Head pivot']
    n = LENGTH[clip]
    t = frame / (n-1)
    u = .5-.5*cos(pi*t)
    phase = tau*frame/n
    breath = u
    eyes = 'Eyes'
    tilt = .044
    pitch = .082
    yaw = 0.
    ears = .088
    lag = 0.
    paws = [.21, .21]
    lift = 0.
    lean = 0.
    hand_z = .173
    inward = -.126
    facing = 0.
    walk = clip in ('right','left')
    root.location = (0,0,0)
    if clip == 'idle':
        tilt += .054*u
        pitch += .034*u
        ears += .103*u
        yaw = -.064*u
        paws = [.234+.135*u,.231+.11*u]
    elif clip == 'blink':
        eyes = 'Doze'
        tilt += .041*u
        pitch -= .053*sin(pi*t)
        breath = .38
    elif clip == 'tilt':
        tilt -= .365*u
        pitch += .068*u
        yaw += .211*u
        ears += .184*u
        lag = .132*sin(t*pi)
        paws[1] += 1.54*u
        inward += .22*u
    elif clip == 'pet':
        eyes = 'Cheer' if frame>1 else 'Eyes'
        # Squash on anticipation, then both feet leave the floor.
        q = max(0.,(t-.17)/.83)
        lift = .238*4*q*(1.-q)
        breath = -1.44*sin(min(1.,t/.32)*pi)+.49*lift
        tilt += .247*u
        pitch = .081+.131*sin(t*pi)
        ears += .328*sin(t*pi)
        lag = .12*sin(tau*t)
        paws = [.21+1.69*u,.21+1.65*u]
        inward -= .71*u
    elif walk:
        facing = (1 if clip=='right' else -1)*1.26
        breath = .25
        pitch = .059+.035*cos(2*phase)
        tilt = .045*cos(phase)
        ears = .126+.105*sin(2*phase-.81)
        lag = .061*cos(phase)
        lift = .073*sin(phase)**2
        lean = .081
        paws = [.279-.54*cos(phase),.279+.54*cos(phase)]
    elif clip.startswith('face'):
        facing = (1 if clip=='face_r' else -1)*1.26*u
        pitch -= .041*u
        tilt *= 1-u
        lean = .081*u
        breath = 0.
        ears += .038*u
    elif clip == 'eat':
        eyes = 'Cheer' if frame>=n-3 else 'Eyes'
        paws = [1.01+.702*u]*2
        hand_z = .34
        inward = .447
        pitch = .033-.139*u
        tilt = -.044+.093*u
        ears += .094*u
    elif clip == 'read':
        paws = [1.009,1.047]
        hand_z = .363
        inward = .206
        pitch = -.135+.052*u
        yaw = (u-.5)*.227
        tilt = -.026+.068*u
        ears += .088*u
    elif clip == 'water':
        facing = -.635
        pitch = -.103-.083*u
        tilt = -.041-.131*u
        hand_z = .368
        paws = [1.105-.182*u,1.075+.213*u]
        inward = .166
    elif clip == 'snow':
        facing = 2.27
        yaw = -.339*u
        ears += .129*u
        pitch = .241+.106*u
        paws = [1.28,.362]
    elif clip == 'sleep':
        eyes = 'Doze'
        tilt = -.289-.044*u
        pitch = -.074
        ears = .473+.052*u
        paws = [1.35,1.22]
        hand_z = .279
        inward = .533
        breath = 1.53*u
    else:
        raise ValueError(clip)

    root.rotation_euler = (-lean,0.,facing)
    root.location.z = lift
    root.scale = (1.-.009*breath,1.-.009*breath,1.+.018*breath)
    head.location = (0.,-.037,1.706)
    head.rotation_euler = (pitch,tilt,yaw)
    if actor!=2: objects['Tongue'].hide_render = clip=='sleep' or (clip=='eat' and frame>=n-3)
    for name in ['Eyes','Doze','Cheer']:
        objects[name].hide_render = name != eyes
    for j,side in enumerate(['Left','Right']):
        k = 2*j-1
        ear = objects[side+' ear']
        ear.rotation_euler = (.041*sin(phase*2.) if walk else 0,k*ears+lag,0)
        arm = objects[side+' paw']
        arm.location = (k*.503,-hand_z,.936)
        arm.rotation_euler = (-paws[j],-k*inward,0)
        if clip in ("eat","sleep"):
            arm.rotation_euler = (-paws[j],0.,-k*inward)
            arm.location.y=-hand_z-.14
            arm.location.x=k*(.484-.036*u)
        foot = objects[side+' boot']
        foot.location = (k*.278,-.152,.211)
        foot.rotation_euler.x = 0.
        if walk:
            # Stance occupies half a stride. The foot moves backwards at the
            # same rate as the translating character while it is planted.
            f = (frame/n+.5*j)%1.
            p = (f*2.)%1.
            stride = .535
            if f < .5:
                forward = stride*(.5-p)
                height = -lift+.009
            else:
                forward = stride*(-.5+p-sin(tau*p)/tau)
                height = .152*sin(pi*p)-lift
                foot.rotation_euler.x = -.25*sin(tau*p)
            foot.location.y -= forward
            foot.location.z += height
    tail=objects['Tail pivot']
    if actor==0:
        tail.location = (0.,.693,.584+.036*u) if clip=='snow' else (0.,.37,.45)
        tail.rotation_euler.x = .118*breath
    else:
        # Rotate about the hip, keeping the brush behind the paws.
        swish=sin(phase) if walk else 2*u-1
        if actor==1:
            tail.rotation_euler=(.09*swish,.114-.205*swish,.024+.311*swish)
        else:
            tail.rotation_euler=(.14*swish,-.267+.25*swish,.32+.42*swish)



def render(scene, cam, args, obj, light):
    scene.render.use_persistent_data=True
    scene.cycles.use_animated_seed=False
    scene.cycles.seed=713
    scene.render.resolution_x=round(args.size*2/3)
    cam.data.ortho_scale=SCALE
    cam.location=(0,-9.,CENTER+.98)
    cam.rotation_euler=(Vector((0,0,CENTER))-cam.location).to_track_quat('-Z','Y').to_euler()
    # A transparent film has no floor bounce. Recreate it with a broad softbox.
    light('Carpet bounce',(-.24,-1.35,2.05),115,(1.,.647,.427),3.1)
    names=list(LENGTH) if 'all' in args.clips else args.clips
    if 'sleep' in names:
        from bunny_bed import bedding
        settle=bedding(obj,args.actor)
    else:
        settle=None
    if any(name in names for name in ['eat','read','water']):
        from bunny_props import props
        update = props(obj,args.actor)
    else:
        update = None
    for name in names:
        wide = name in ('sleep','tilt','pet','water')
        scene.render.resolution_x=round(args.size*(.84 if wide else 2/3))
        if name=='sleep':
            scene.render.resolution_x=round(args.size*.976)
        if args.actor:
            scene.render.resolution_x=args.size
        directory=OUT/('naifu','lili','xingmian')[args.actor]/name
        directory.mkdir(parents=True,exist_ok=True)
        for i in (args.pick if args.pick is not None else range(LENGTH[name])):
            file=directory/f'{i:02}.png'
            if file.exists() and not args.force:
                continue
            pose(name,i,args.actor)
            if settle: settle(name,i,LENGTH[name])
            if update:
                update(name,i,LENGTH[name])
            scene.render.filepath=str(file)
            bpy.ops.render.render(write_still=True)
