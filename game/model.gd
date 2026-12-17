extends Node3D

const OAK = "w985233"
const WOOD = "wc17a47"
const DARK = "w713b31"
const CREAM = "fff0c7"
const MILK = "fff7e9"
const GOLD = "f8b544"
const LEAF = "62a078"
const INK = "38202c"
const LIT = "lffca62"
const SNOW = "e7edff"
const RED = "de4856"
const SHADER = preload("res://game/felt.gdshader")
static var materials := {}
static var shapes := {}

func group(parent, x=0.,y=0.,z=0.) -> Node3D:
	var item=Node3D.new()
	parent.add_child(item)
	item.position=Vector3(x,y,z)
	return item

func mat(c):
	if not materials.has(c):
		var m=ShaderMaterial.new()
		m.shader=SHADER
		var t=0
		if c.length()==7:
			t={"w":1,"f":2,"g":3,"l":4}[c[0]]
		m.set_shader_parameter("texture_type",t)
		m.set_shader_parameter("tint",Color(c.right(6)))
		materials[c]=m
	return materials[c]

func part(parent, mesh, x,y,z,c) -> MeshInstance3D:
	var item=MeshInstance3D.new()
	item.mesh=mesh
	item.material_override=mat(c)
	parent.add_child(item)
	item.position=Vector3(x,y,z)
	return item

# Bevel the edges of a cuboid without stretching the corners.
func rounded(size:Vector3,r:float):
	var key=Vector4(size.x,size.y,size.z,r)
	if shapes.has(key): return shapes[key]
	var half=size*.5
	r=minf(r,minf(half.x,minf(half.y,half.z))*.98)
	var inner=half-Vector3.ONE*r
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in 3:
		var u=(axis+1)%3
		var v=(axis+2)%3
		for side in [-1,1]:
			for i in 3:
				for j in 3:
					for k in ([0,2,1,1,2,3] if side==1 else [0,1,2,1,3,2]):
						var p=Vector3.ZERO
						p[axis]=side*half[axis]
						p[u]=[-half[u],-inner[u],inner[u],half[u]][i+(k%2)]
						p[v]=[-half[v],-inner[v],inner[v],half[v]][j+(k>>1)]
						var core=p.clamp(-inner,inner)
						var n=(p-core).normalized()
						st.set_normal(n)
						st.add_vertex(core+n*r)
	st.index()
	shapes[key]=st.commit()
	return shapes[key]

func box(parent,x,y,z,w,h,d,c,r=.065) -> MeshInstance3D:
	return part(parent,rounded(Vector3(w,h,d),r),x,y,z,c)

func ball(parent,x,y,z,w,h,d,c) -> MeshInstance3D:
	if not shapes.has("ball"):
		var sphere=SphereMesh.new()
		sphere.radial_segments=32
		sphere.rings=18
		shapes.ball=sphere
	var b=part(parent,shapes.ball,x,y,z,c)
	b.scale=Vector3(w,h,d)
	return b

func drum(parent,x,y,z,w,h,c,ratio=1.) -> MeshInstance3D:
	if not shapes.has(ratio):
		var cyl=CylinderMesh.new()
		cyl.height=1.
		cyl.top_radius=ratio*.5
		cyl.radial_segments=40
		shapes[ratio]=cyl
	var b=part(parent,shapes[ratio],x,y,z,c)
	b.scale=Vector3(w,h,w)
	return b

func lamp(parent,x,y,z,r,energy):
	var light=OmniLight3D.new()
	parent.add_child(light)
	light.position=Vector3(x,y,z)
	light.omni_range=r
	light.light_color=Color("ffb76b")
	light.light_energy=energy
	light.omni_attenuation=1.35
	return light

func shadow(parent,x,y,z,w,d):
	if not materials.has("shade"):
		var m=StandardMaterial3D.new()
		var g=GradientTexture2D.new()
		g.fill=GradientTexture2D.FILL_RADIAL
		g.fill_from=Vector2(.5,.5)
		g.fill_to=Vector2(.5,1.)
		g.gradient=Gradient.new()
		g.gradient.colors=PackedColorArray([Color(.12,.015,.01,.62), Color(.1,0,0,0)])
		m.albedo_texture=g
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		materials.shade=m
		shapes.shade=PlaneMesh.new()
	var b=MeshInstance3D.new()
	parent.add_child(b)
	b.mesh=shapes.shade
	b.material_override=materials.shade
	b.position=Vector3(x,y,z)
	b.scale=Vector3(w*.5,1,d*.5)
	b.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func berry(parent,x,y,z,s):
	var b=group(parent,x,y,z)
	b.scale=Vector3.ONE*s
	ball(b,0,0,0,.48,.53,.46,"fcf3045")
	for i in 5:
		ball(b,sin(i*1.34)*.07,.235,cos(i*1.34)*.07,.13,.09,.31,LEAF).rotation.y=i*1.34
	for i in 3:
		ball(b,(i-1)*.13,.04 if i!=1 else -.1,.189,.036,.063,.026,"ffdf88")
	return b
